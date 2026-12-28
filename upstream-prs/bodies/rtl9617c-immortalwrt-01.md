## Summary

Adds version-guarded Linux 7.0–7.4 PCIe MSI compatibility to `pcie-taurus.c` (with zero change on Linux 6.18) and explicit cache-coherency barriers to `taurus-otp.c`:

1. **`pcie-taurus.c` (strictly version-guarded; Linux 6.18 build & behavior 100% unchanged)**:
   - **`LINUX_VERSION_CODE >= KERNEL_VERSION(7, 0, 0)`**: Linux 7.0 changed `dw_pcie_msi_host_init()` to default `pp->msi_data` to `pp->cfg0_base` (`0xa0001000` / `0xb0001000` on Taurus) whenever it fits in 32 bits. Because Taurus's inbound PCIe ATU only maps DDR (`0x00000000..0x9fffffff`), MSI writes targeting `cfg0_base` never reach `iMSI-RX`, leaving PCIe Wi-Fi (`rtw89`) completely without interrupts. Provide `.msi_init = taurus_pcie_msi_init` on Linux 7.0+ to allocate a 32-bit DDR coherent target address and set `pp->use_imsi_rx = true`.
   - **`LINUX_VERSION_CODE >= KERNEL_VERSION(7, 4, 0)`**: Guard `pp->msi_irq_domain` vs `pp->irq_domain` (`dw_pcie_rp::irq_domain` was renamed in Linux 7.4).
2. **`taurus-otp.c`**:
   - Add `dsb(sy)` barriers immediately before `arm_smccc_smc()` and after `arch_sync_dma_for_cpu()` so cache maintenance completes globally across EL1/EL3 boundaries.

## Verification

- Exact kernel version boundaries verified directly against `torvalds/linux` tags (`v6.18`, `v7.0`, `v7.3`, `v7.4`).
- Hardware-verified on RTL9617C (`rtw89` PCIe Wi-Fi MSI interrupts + OTP GPHY patch load) running Linux 7.4.
