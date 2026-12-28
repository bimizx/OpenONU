## Summary

Fixes a cascading PCIe dual-HIF regression on ZX279133 boards equipped with dual-HIF MT7916 Wi-Fi (e.g. ZTE F7615TV3) caused by two ZX279132-targeted additions in `pcie-zx279133.c` not being gated by `is_zx279132`.

## Root Cause

1. **`zx279133_pcie_config_dbi_lanes()`** unconditionally wrote `ZX_PCIE_DBI_LNKCAP2 (0x9c)` on ZX279133 even though `SPEED_CHANGE` stays asserted during initial link training (unlike ZX279132 `pcie0` which starts Gen1-only and promotes after L0). On dual-HIF MT7916 boards this left `pcie1` (`15202000.pcie`) stalling in `POLL_ACTIVE` / `POLL_COMPLIANCE`.
2. **`zx279133_pcie_rescan_one_port()`** then triggered 3 unrequested `stop_link()` → `msleep(20)` → `start_link()` retries via `stuck_poll` on ZX279133.
3. **`zx279133_pcie_stop_link()`** only skipped clearing `SYSCTRL + perst_off` on ZX279132; on ZX279133 clearing `SYSCTRL + 0x48 BIT(0)` pulled the shared PHY/controller reset bit, wiping both root ports' DBI bridge configuration back to `[bus 00-00]` and tearing down the already-enumerated `pcie0` (`14c3:7906`) Gen.2 x1 link — causing `mt7915e` probe to fail with `of_irq_parse_pci` error `0x86` (`PCIBIOS_DEVICE_NOT_FOUND`) and `PCI_PM_CTRL = 0xffff` (D3cold, `-EINVAL`).

## Changes

- Scope the `ZX_PCIE_DBI_LNKCAP2` override in `zx279133_pcie_config_dbi_lanes()` to `if (pcie->is_zx279132)`.
- Stop clearing `SYSCTRL + perst_off` inside `zx279133_pcie_stop_link()` on both ZX279132 and ZX279133 (boards requiring a PERST# pulse already issue it inside `start_link()` after DBI/MSI setup).
- Scope `stuck_poll` automatic retries in `zx279133_pcie_rescan_one_port()` to `port->is_zx279132` (ZX279133 only retries when explicitly opted in via `zte,pcie-retrain`).
- Keep all ZX279132 (G7615) Gen2 unlock and `POLL_COMPLIANCE` recovery logic intact.

## Verification

- Verified `242-pci-zx279133-pcie.patch` hunk line counts (`+1,1693`), brace/paren balance, and clean patch application.
- Preserved ZWRT's exact Linux 7.3 DWC macro names (`PCIE_LINK_WIDTH_SPEED_CONTROL`, `PORT_LOGIC_SPEED_CHANGE`, `PCIE_PORT_FORCE`, `GEN3_EQ_CONTROL_OFF`).

Reported-by: @yangyan666
