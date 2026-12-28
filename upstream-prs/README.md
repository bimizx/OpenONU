# OpenONU Upstream Contributions Staging (`upstream-prs-staging`)

This temporary staging branch packages **18 verified, non-duplicate upstream Pull Requests across 11 repositories** (plus **2 PR review comments**) extracted from OpenONU's original bug fixes, features, and version-guarded Linux 7.0–7.4 compatibility work.

> **Important:** `main` is completely untouched. After submitting the PRs from a temporary GitHub Codespace, delete the Codespace and delete this `upstream-prs-staging` branch.

## Quickstart in GitHub Codespaces

1. Open a temporary Codespace on branch **`upstream-prs-staging`** of `OpenONU/OpenONU`.
2. In the Codespace terminal, drop the repo-scoped `GITHUB_TOKEN` and authenticate `gh` with your GitHub account (needs `repo` / fork + PR permissions):
   ```bash
   unset GITHUB_TOKEN
   gh auth login -w
   ```
3. Preview everything first (**safe dry-run**, makes zero GitHub changes):
   ```bash
   ./upstream-prs/submit.sh
   ```
4. Submit all 18 PRs + 2 comments (or pass `--only id1,id2` to submit a subset):
   ```bash
   ./upstream-prs/submit.sh --apply
   ```
   Optional flags:
   - `--only zwrt-01,openwrt-01` — submit only selected PR IDs
   - `--skip-comments` — create PRs only, skip posting PR review comments
   - `--only-comments` — post only the 2 PR review comments

Every submission is idempotent: if a PR for the same `<user>:<branch>` already exists on the target repository, `submit.sh` prints the existing PR URL and skips creating a duplicate. All resulting URLs are saved to `upstream-prs-results.md`.

## Staged Pull Requests (18)

| # | ID | Upstream Repo (Base) | Category | Title |
|---|---|---|---|---|
| 1 | `zwrt-01` | `fxfall/ZWRT` (`next`) | `Cat1-Bugfix` | zte: pcie-zx279133: fix ZX279133 dual-HIF MT7916 link drop and D3cold regression |
| 2 | `zwrt-02` | `fxfall/ZWRT` (`next`) | `Cat1-Bugfix` | zte-pon-tools: fix Huawei MA5800 ME 332 auto HMAC, A.3.18 ANI-G Test, and ME 350/373 |
| 3 | `zwrt-03` | `fxfall/ZWRT` (`next`) | `Cat1-BuildFix` | zte, zx279131: fix USES_SEPARATE_INITRAMFS Kconfig scoping and ubinize-part path |
| 4 | `ponwrt-01` | `pbs05/ponwrt` (`master`) | `Cat1-FeatureFix` | airoha: enable AN7583 SRAM congestion thresholds and native L2B bridge/PPPoE PPE offload |
| 5 | `ponwrt-02` | `pbs05/ponwrt` (`master`) | `Cat1-Bugfix` | airoha: disable AN7581 internal GSW PHY interrupts and use phylib polling |
| 6 | `ponwrt-03` | `pbs05/ponwrt` (`master`) | `Cat1-Bugfix` | firewall4: emit bridge flowtable only for verified HW offload |
| 7 | `pon-drivers-01` | `pbs05/openwrt-pon-drivers` (`main`) | `Cat1-Feature` | airoha-xpon: add hitless hardware multicast GEM RX gate (auto/on/off) |
| 8 | `pon-drivers-02` | `pbs05/openwrt-pon-drivers` (`main`) | `Cat1-Bugfix` | airoha-xpon: carry active PIK index in PLOAMu, wait TX_SYNC_READY in O4->O5, and ACK O5 Profile |
| 9 | `pon-userspace-01` | `pbs05/openwrt-pon-userspace` (`main`) | `Cat1-FeatureFix` | airoha-pon-daemons: wire live SFF-8472 optical telemetry into ANI-G and add multi-GEM VID_ANY fallback |
| 10 | `rtl9617c-openwrt-01` | `lyq1996/rtl9617c-openwrt` (`refactor`) | `Cat1+2-FixAnd7x` | taurus: fix Linux 7.0+ PCIe MSI target, 7.4 msi_irq_domain, and OTP SMC barrier |
| 11 | `rtl9617c-immortalwrt-01` | `crysister/rtl9617c-immortalwrt` (`master`) | `Cat1+2-FixAnd7x` | taurus: fix Linux 7.0+ PCIe MSI target, 7.4 msi_irq_domain, and OTP SMC barrier |
| 12 | `rtl9617c-pe-01` | `crysister/rtl9617c-pe-offload` (`main`) | `Cat2-Linux7Compat` | kmod: include <linux/hex.h> for hex2bin() and mac_pton() on Linux 7.3+ |
| 13 | `rtl9617c-qos-v2-01` | `crysister/luci-app-rtl9617c-qos-v2` (`main`) | `Cat2-Linux7Compat` | kmod: add Linux 7.0+ AES key API guard and include <linux/hex.h> |
| 14 | `bcm685xx-immortalwrt-01` | `crysister/bcm685xx-immortalwrt` (`master`) | `Cat2-Linux7Compat` | bcmbca: bcm6856_xrdp: guard YT8821 PHY fixup registration for Linux 7.0+ |
| 15 | `bcm685xx-packages-01` | `crysister/bcm685xx-packages` (`main`) | `Cat2-Linux7Compat` | kmod: add Linux 7.0-7.4 API compatibility (AES enckey, cpufreq max_freq_req, linux/hex.h) |
| 16 | `openwrt-01` | `openwrt/openwrt` (`main`) | `Cat1-OpenWrtMainline` | kernel: netfilter: flowtable: fix DSA untag_vlan_aware_bridge_pvid bridge VLAN offload |
| 17 | `openwrt-02` | `openwrt/openwrt` (`main`) | `Cat1-OpenWrtMainline` | kernel: mtd: spinand: xtx: add XT26G01C/XT26G02C/XT26G04C support with 4-bit ECC decoder |
| 18 | `openwrt-03` | `openwrt/openwrt` (`main`) | `Cat2-OpenWrtMainline` | build: kernel: normalize 2-segment LINUX_UNAME_VERSION for .0 releases |

## Staged PR Review Comments (2)

| ID | Target PR | Topic |
|---|---|---|
| `comment-openwrt-27866` | `openwrt/openwrt#27866` | VSOL V2902A-S EN7572 BoB NVMEM calibration offset 0x260000 in art@6c80000 |
| `comment-pon-userspace-21` | `pbs05/openwrt-pon-userspace#21` | Huawei MA5800 ME 332 Auto pre-OLT-G HMAC-SHA-256 note + ME 350/373 defaults |
