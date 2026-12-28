## Summary

Layers three practical fixes on top of `001-add-bridge-flowtable-support.patch` in `package/network/config/firewall4/patches/`:

1. **Skip `table bridge fw4` in software-only mode (`flow_offloading=1, flow_offloading_hw=0`)**: Attaching `nf_conntrack_bridge` + a software bridge flowtable adds per-packet bridge conntrack overhead without activating hardware PPE/L2B offload and cannot match bridged PPPoE (`ETH_P_PPP_SES`), making software offloading measurably slower than disabling offload on dual-core AN7583 ONUs.
2. **Support pure-bridge HW offload**: Emit `table bridge fw4` whenever `flow_offloading=1` and `flow_offloading_hw=1` even if routed `flowtable_devices` is empty.
3. **Probe bridge HW offload via `nft -c` (with per-device fallback) and exclude virtual tunnel/proxy interfaces**: Prevents non-offloadable bridge ports (e.g. Wi-Fi, USB, `tun`/`tap`/`utun`/`dae`) or missing `nf_conntrack_bridge` from breaking atomic `fw4` ruleset reload.

## Verification

- Verified `--fuzz=0` patch application on top of `001-add-bridge-flowtable-support.patch` and `001-firewall4-add-support-for-fullcone-nat.patch` against `openwrt/firewall4`.
