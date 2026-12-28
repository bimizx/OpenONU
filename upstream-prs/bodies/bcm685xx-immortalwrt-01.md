## Summary

Linux 7.0 changed `phy_register_fixup_for_uid()` to `void __init` (built-in only) and removed `phy_unregister_fixup_for_uid()`.

## Changes

- Mark `bcm6856_yt8821_register_fixup()` `__init` (matching its sole caller `bcm6856_xrdp_mod_init()`).
- Guard both `bcm6856_yt8821_register_fixup()` and `bcm6856_yt8821_unregister_fixup()` with `#if LINUX_VERSION_CODE >= KERNEL_VERSION(7, 0, 0)` (and `#ifndef MODULE` on 7.0+).
- Annotate `bcm6856_yt8821_phy_fixup()` with `__maybe_unused` so modular Linux 7.0+ builds emit zero unused-function warnings.
- Linux 6.18 builds remain 100% unchanged.

## Verification

- Exact API boundary (`v6.18` vs `v7.0`) verified directly against `torvalds/linux` tags.
- Built and verified on BCM6856 (TEWA-1108V) Linux 7.4.
