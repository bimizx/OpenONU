## Summary

Adds `pending-6.18/489-mtd-spinand-xtx-add-XT26G01C-XT26G02C-XT26G04C-support.patch` supporting XTX C-series SPI NAND chips commonly used in modern PON ONUs and routers:

- **XT26G01C** (ID `0x11`): 1 Gbit, 2048+128 page, 64 pages/block, 1024 blocks, 8-bit/512B ECC
- **XT26G02C** (ID `0x12`): 2 Gbit, 2048+128 page, 64 pages/block, 2048 blocks, 8-bit/512B ECC
- **XT26G04C** (ID `0x13`): 4 Gbit, 4096+256 page, 64 pages/block, 2048 blocks, 8-bit/512B ECC

## Why a dedicated ECC decoder (`xt26g0xc_ecc_get_status`) is required

While XTX C-series shares the 128/256-byte OOB layout with D-series and retains the A-series QE bit (`B0h[0]`), its ECC status register `C0h[7:4]` encodes a **4-bit bitflip count** (`0..8` corrected bitflips, `0xf` uncorrectable).

Reusing the D-series `xt26xxxd_ecc_get_status()` misinterprets 2 or 6 corrected bitflips (`C0h[5:4] == 2`) as `-EBADMSG` (triggering spurious UBI/SquashFS read failures) and misreports `0xf` uncorrectable errors as 8 corrected bits. Adding `xt26g0xc_ecc_get_status()` matches the XTX C-series datasheet exactly.

## Verification

- Verified `patch --dry-run --fuzz=0` cleanly against Linux `v6.18.68` `drivers/mtd/nand/spi/xtx.c`.
- Verified on physical XTX C-series SPI-NAND ONU flash (UBI/SquashFS boot and stress reads).
