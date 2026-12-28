#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="$SCRIPT_DIR/manifest.json"
APPLY=0
ONLY_IDS=""
SKIP_COMMENTS=0
ONLY_COMMENTS=0
WORKDIR="/tmp/openonu-upstream-submit"
RESULTS_FILE="$PWD/upstream-prs-results.md"

usage() {
  cat <<'USAGE'
Usage: ./upstream-prs/submit.sh [OPTIONS]

Default mode is --dry-run (verifies tools, manifest, and prints exact actions without modifying GitHub).

Options:
  --dry-run          Preview actions without modifying GitHub (default)
  --apply            Fork repos, push branches, open PRs, and post comments
  --only id1,id2     Comma-separated subset of PR/comment IDs to process
  --skip-comments    Skip posting PR review comments
  --only-comments    Only post PR review comments (skip PR creation)
  --workdir DIR      Working directory for shallow clones (default: /tmp/openonu-upstream-submit)
  -h, --help         Show this help
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) APPLY=0; shift ;;
    --apply) APPLY=1; shift ;;
    --only) ONLY_IDS="${2:-}"; shift 2 ;;
    --skip-comments) SKIP_COMMENTS=1; shift ;;
    --only-comments) ONLY_COMMENTS=1; shift ;;
    --workdir) WORKDIR="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

for cmd in gh git jq python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: required command '$cmd' not found in PATH." >&2
    exit 1
  fi
done

if [[ ! -f "$MANIFEST" ]]; then
  echo "ERROR: manifest not found at $MANIFEST" >&2
  exit 1
fi

matches_filter() {
  local id="$1"
  if [[ -z "$ONLY_IDS" ]]; then
    return 0
  fi
  local IFS=','
  for wanted in $ONLY_IDS; do
    if [[ "$wanted" == "$id" ]]; then
      return 0
    fi
  done
  return 1
}

if [[ "$APPLY" -eq 1 && -n "${GITHUB_TOKEN:-}" ]]; then
  cat >&2 <<'ERR'
ERROR: GITHUB_TOKEN is currently set in your environment.
In GitHub Codespaces, the default GITHUB_TOKEN is scoped only to OpenONU/OpenONU
and will fail with 403 when forking or opening PRs on external repositories.

Please run:
  unset GITHUB_TOKEN
  gh auth login -w

Then re-run:
  ./upstream-prs/submit.sh --apply
ERR
  exit 1
fi

GH_USER=""
if [[ "$APPLY" -eq 1 ]]; then
  if ! gh auth status >/dev/null 2>&1; then
    echo "ERROR: gh CLI is not authenticated. Run: unset GITHUB_TOKEN && gh auth login -w" >&2
    exit 1
  fi
  GH_USER="$(gh api user --jq '.login')"
  echo "==> Authenticated to GitHub as: $GH_USER"
  unset GIT_ASKPASS || true
  gh auth setup-git >/dev/null 2>&1 || true
  mkdir -p "$WORKDIR"
  {
    echo "# OpenONU Upstream PR Submission Results"
    echo ""
    echo "Submitted by \`$GH_USER\` on $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
    echo ""
  } > "$RESULTS_FILE"
else
  echo "================================================================="
  echo " DRY-RUN MODE (no forks, pushes, PRs, or comments will be made)"
  echo " Re-run with --apply after 'unset GITHUB_TOKEN && gh auth login -w'"
  echo "================================================================="
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    echo "NOTE: GITHUB_TOKEN is set in this shell. Remember to run:"
    echo "      unset GITHUB_TOKEN && gh auth login -w"
    echo "      before running with --apply."
  fi
fi

FORK_FULL=""
ensure_fork_and_clone() {
  local upstream="$1"
  local base="$2"
  local repo_name="${upstream#*/}"
  local clone_dir="$WORKDIR/${upstream//\//__}"
  FORK_FULL=""

  # Check whether GH_USER/$repo_name already exists and is actually a fork of $upstream
  if gh repo view "$GH_USER/$repo_name" >/dev/null 2>&1; then
    local parent
    parent="$(gh repo view "$GH_USER/$repo_name" --json isFork,parent --jq 'if .isFork then (.parent.owner.login + "/" + .parent.name) else "" end' 2>/dev/null || true)"
    if [[ "${parent,,}" == "${upstream,,}" ]]; then
      FORK_FULL="$GH_USER/$repo_name"
    else
      echo "  -> Existing $GH_USER/$repo_name is not a fork of $upstream; asking GitHub for fork name..."
      FORK_FULL="$(gh api "users/$GH_USER/repos?per_page=100&type=forks" --jq ".[] | select(.fork) | .full_name" 2>/dev/null | while read -r r; do
        p="$(gh repo view "$r" --json parent --jq '.parent.owner.login + "/" + .parent.name' 2>/dev/null || true)"
        if [[ "${p,,}" == "${upstream,,}" ]]; then echo "$r"; break; fi
      done)"
    fi
  fi

  if [[ -z "$FORK_FULL" ]]; then
    echo "  -> Forking $upstream into $GH_USER..."
    local attempt=1
    while true; do
      if gh repo fork "$upstream" --clone=false >/dev/null; then
        break
      fi
      if [[ "$attempt" -ge 4 ]]; then
        echo "ERROR: failed to fork $upstream after $attempt attempts" >&2
        return 1
      fi
      local wait_s=$((attempt * 30))
      echo "  -> Fork rate-limited; waiting ${wait_s}s before retry #$((attempt + 1))..."
      sleep "$wait_s"
      attempt=$((attempt + 1))
    done
    FORK_FULL="$GH_USER/$repo_name"
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
      if gh repo view "$FORK_FULL" >/dev/null 2>&1; then
        break
      fi
      sleep 2
    done
  fi

  echo "  -> Syncing $FORK_FULL ($base) with $upstream..."
  if ! gh repo sync "$FORK_FULL" -b "$base" --force >/dev/null 2>&1; then
    echo "  -> (note: gh repo sync skipped/warned for $FORK_FULL:$base; continuing)"
  fi

  if [[ ! -d "$clone_dir/.git" ]]; then
    echo "  -> Shallow-cloning $upstream ($base) into $clone_dir..."
    git clone --depth=1 --single-branch --branch "$base" \
      "https://github.com/$upstream.git" "$clone_dir" >/dev/null
    git -C "$clone_dir" remote add fork "https://github.com/$FORK_FULL.git"
    git -C "$clone_dir" config user.name "OpenONU"
    git -C "$clone_dir" config user.email "openonu@users.noreply.github.com"
  else
    git -C "$clone_dir" fetch --depth=1 origin "$base" >/dev/null
    git -C "$clone_dir" remote set-url fork "https://github.com/$FORK_FULL.git"
  fi
}

PR_COUNT=$(jq '.prs | length' "$MANIFEST")
COMMENT_COUNT=$(jq '.comments | length' "$MANIFEST")

if [[ "$ONLY_COMMENTS" -eq 0 ]]; then
  echo ""
  echo "=== Pull Requests ($PR_COUNT staged) ==="
  for ((i=0; i<PR_COUNT; i++)); do
    id="$(jq -r ".prs[$i].id" "$MANIFEST")"
    repo="$(jq -r ".prs[$i].repo" "$MANIFEST")"
    base="$(jq -r ".prs[$i].base" "$MANIFEST")"
    branch="$(jq -r ".prs[$i].branch" "$MANIFEST")"
    title="$(jq -r ".prs[$i].title" "$MANIFEST")"
    patch_rel="$(jq -r ".prs[$i].patch" "$MANIFEST")"
    body_rel="$(jq -r ".prs[$i].body_file" "$MANIFEST")"
    patch_abs="$SCRIPT_DIR/$patch_rel"
    body_abs="$SCRIPT_DIR/$body_rel"

    if ! matches_filter "$id"; then
      continue
    fi

    if [[ ! -f "$patch_abs" || ! -f "$body_abs" ]]; then
      echo "ERROR: missing patch or body for $id" >&2
      exit 1
    fi

    if [[ "$APPLY" -eq 0 ]]; then
      printf "[DRY-RUN] %-24s -> %-34s (%-8s) | %s\n" "$id" "$repo" "$base" "$title"
      continue
    fi

    echo ""
    echo "[$id] Target: $repo (base: $base, branch: $branch)"

    existing_url="$(gh api "repos/$repo/pulls?state=all&head=$GH_USER:$branch" --jq '.[0].html_url // empty')"
    if [[ -n "$existing_url" ]]; then
      echo "  -> Already exists, skipping: $existing_url"
      echo "- \`$id\` ($repo): already exists -> $existing_url" >> "$RESULTS_FILE"
      continue
    fi

    ensure_fork_and_clone "$repo" "$base"
    clone_dir="$WORKDIR/${repo//\//__}"

    git -C "$clone_dir" am --abort >/dev/null 2>&1 || true
    git -C "$clone_dir" checkout -f "origin/$base" >/dev/null 2>&1
    git -C "$clone_dir" clean -fd >/dev/null 2>&1
    git -C "$clone_dir" checkout -B "$branch" >/dev/null 2>&1

    echo "  -> Applying $patch_rel..."
    if ! git -C "$clone_dir" am --3way "$patch_abs"; then
      echo "ERROR: Failed to apply $patch_rel on $repo ($base)!" >&2
      git -C "$clone_dir" am --abort >/dev/null 2>&1 || true
      echo "- \`$id\` ($repo): FAILED to apply patch" >> "$RESULTS_FILE"
      continue
    fi

    echo "  -> Pushing $branch to $FORK_FULL..."
    if ! git -C "$clone_dir" -c credential.helper= -c 'credential.helper=!gh auth git-credential' push -f fork "HEAD:refs/heads/$branch" >/dev/null 2>&1; then
      echo "  -> Shallow push rejected; deepening history slightly and retrying..."
      git -C "$clone_dir" fetch --depth=50 origin "$base" >/dev/null 2>&1 || true
      git -C "$clone_dir" -c credential.helper= -c 'credential.helper=!gh auth git-credential' push -f fork "HEAD:refs/heads/$branch" >/dev/null
    fi

    echo "  -> Creating PR on $repo..."
    pr_url="$(gh pr create \
      --repo "$repo" \
      --base "$base" \
      --head "$GH_USER:$branch" \
      --title "$title" \
      --body-file "$body_abs")"
    echo "  -> Created: $pr_url"
    echo "- \`$id\` ($repo): $pr_url" >> "$RESULTS_FILE"
    sleep 2
  done
fi

if [[ "$SKIP_COMMENTS" -eq 0 ]]; then
  echo ""
  echo "=== PR Review Comments ($COMMENT_COUNT staged) ==="
  for ((i=0; i<COMMENT_COUNT; i++)); do
    id="$(jq -r ".comments[$i].id" "$MANIFEST")"
    repo="$(jq -r ".comments[$i].repo" "$MANIFEST")"
    pr_num="$(jq -r ".comments[$i].pr_number" "$MANIFEST")"
    body_rel="$(jq -r ".comments[$i].body_file" "$MANIFEST")"
    summary="$(jq -r ".comments[$i].summary" "$MANIFEST")"
    body_abs="$SCRIPT_DIR/$body_rel"

    if ! matches_filter "$id"; then
      continue
    fi

    if [[ ! -f "$body_abs" ]]; then
      echo "ERROR: missing comment body for $id" >&2
      exit 1
    fi

    if [[ "$APPLY" -eq 0 ]]; then
      printf "[DRY-RUN] %-24s -> %s#%-5s | %s\n" "$id" "$repo" "$pr_num" "$summary"
      continue
    fi

    echo ""
    echo "[$id] Checking existing comments on $repo#$pr_num..."
    first_line="$(head -n 1 "$body_abs")"
    already="$(gh api "repos/$repo/issues/$pr_num/comments?per_page=100" --jq --arg u "$GH_USER" --arg fl "$first_line" '[.[] | select(.user.login == $u and (.body | startswith($fl)))][0].html_url // empty' 2>/dev/null || true)"
    if [[ -n "$already" ]]; then
      echo "  -> Comment already posted, skipping: $already"
      echo "- \`$id\` ($repo#$pr_num): already posted -> $already" >> "$RESULTS_FILE"
      continue
    fi

    echo "[$id] Posting comment on $repo#$pr_num..."
    comment_url="$(gh pr comment "$pr_num" --repo "$repo" --body-file "$body_abs")"
    echo "  -> Posted: $comment_url"
    echo "- \`$id\` ($repo#$pr_num): $comment_url" >> "$RESULTS_FILE"
    sleep 2
  done
fi

if [[ "$APPLY" -eq 1 ]]; then
  echo ""
  echo "================================================================="
  echo " DONE! Summary written to: $RESULTS_FILE"
  echo "================================================================="
  cat "$RESULTS_FILE"
fi
