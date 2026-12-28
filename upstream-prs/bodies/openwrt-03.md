## Summary

When building a `.0` kernel release (such as `7.0` or `7.4`, where `LINUX_VERSION-X.Y` is empty), `KERNEL_BASE` is a 2-segment string (`X.Y`), causing `LINUX_UNAME_VERSION`, `KERNELRELEASE`, and runtime `uname -r` to be `X.Y` instead of `X.Y.0`.

Modern userspace tools and eBPF loaders (e.g. Aya, libbpf-based version parsers) parse `uname -r` as `MAJOR.MINOR.PATCH` and fail on 2-segment release strings, causing feature detection (such as TCX / cgroup BPF link attachment) to fail or fall back.

## Changes

- **`include/kernel.mk`**:
  - Normalize 2-segment `LINUX_UNAME_VERSION` (`X.Y` → `X.Y.0`).
  - Pass `KERNELRELEASE=$(LINUX_UNAME_VERSION)` so the built kernel release string always matches `MODULES_SUBDIR` (`lib/modules/$(LINUX_UNAME_VERSION)`).
- **`include/kernel-build.mk`**:
  - Use `$(STAGING_DIR_ROOT)/$(MODULES_SUBDIR)/*.ko` in `Kernel/CollectDebug` instead of hardcoding `lib/modules/$(LINUX_VERSION)/*.ko`.

Existing 3-segment stable releases (e.g. `6.18.68`, `7.3.11`) and `-rcN` builds are completely unaffected.
