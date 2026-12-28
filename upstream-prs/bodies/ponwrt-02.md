## Summary

On Airoha AN7581 hardware using `mt7530-mmio` (`REGMAP_IRQ`), enabling internal GSW PHY interrupts (`131-v7.0-net-phy-mediatek-enable-interrupts-on-AN7581.patch` + `interrupts = <1..4>` on `&gsw_phy1..4`) causes link-change interrupts on GICv3 63 to stall with `MT7530_SYS_INT_STS` bit 19 stuck high until an MMIO read hits the `0x7000` register page, leaving internal 1GbE GSW ports stuck in `NO-CARRIER` after link flaps.

## Changes

- Drop `target/linux/airoha/patches-6.18/131-v7.0-net-phy-mediatek-enable-interrupts-on-AN7581.patch`.
- Remove `interrupts = <1..4>;` from `&gsw_phy1..4` across all 8 AN7581 board DTS/DTSI files so `phylib` cleanly uses polling (matching EN7528 and AN7583).

Reported-by: @0x79H
