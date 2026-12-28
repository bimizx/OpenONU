## Summary

Adds version-guarded compatibility for Linux 7.0–7.4 (with zero change on Linux 6.18):

1. **`kmod/dpi_parse.c`**: Linux 7.0+ replaced `struct crypto_aes_ctx` + `aes_expandkey()` with `struct aes_enckey` + `aes_prepareenckey()` for `aes_encrypt()`. Guard declarations and both QUIC key-expansion calls with `#if LINUX_VERSION_CODE >= KERNEL_VERSION(7, 0, 0)`.
2. **`kmod/dpi_proc.c`**: Include `<linux/hex.h>` explicitly for `mac_pton()` on Linux 7.3+ (header present since Linux 6.12+).

## Verification

- Exact API boundaries verified against `torvalds/linux` tags `v6.12`, `v6.18`, `v7.0`, `v7.3`, `v7.4`.
- Built and verified on RTL9617C Linux 7.4.
