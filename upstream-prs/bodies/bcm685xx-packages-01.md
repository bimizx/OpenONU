## Summary

Adds clean, version-guarded Linux 7.0–7.4 API compatibility across `bcm6856-pon`, `bcm6856-rnr-offload`, and `bcm6856-sys` with zero behavior change on Linux 6.18:

1. **`bcm6856-pon/kmod/bcm6856_pon_ngpon.c`** (`>= 7.0.0`): Use `struct aes_enckey` + `aes_prepareenckey()` across all three AES-128 sites (`ngpon_compute_cmac_k2`, `ngpon_aes_cmac128`, and XG-PON key exchange).
2. **`bcm6856-sys/kmod/bcm6856_sys.c`** (`>= 7.1.0`): Linux 7.1+ embeds `struct freq_qos_request max_freq_req` by value inside `struct cpufreq_policy` instead of holding a pointer. Extract a small helper `bcm6856_policy_user_max_khz()` using `freq_qos_request_active(&policy->max_freq_req)` and `.pnode.prio` on Linux 7.1+, preserving exact pointer semantics on Linux 6.18 / 7.0.
3. **`bcm6856-pon/kmod/{bcm6856_pon_bob.c,bcm6856_pon_main.c}` & `bcm6856-rnr-offload/kmod/bcm6856_natc.c`**: Explicitly include `<linux/hex.h>` for `hex_to_bin()` and `mac_pton()` on Linux 7.3+ (header present since Linux 6.12+).

## Verification

- Exact API version boundaries (`v6.12` `<linux/hex.h>`, `v7.0` `aes_enckey`, `v7.1` embedded `max_freq_req`) verified directly against `torvalds/linux` release tags so OpenWrt 6.18, 7.3 LTS, and 7.4 all build cleanly.
- Built and verified on BCM6856 (TEWA-1108V) Linux 7.4.
