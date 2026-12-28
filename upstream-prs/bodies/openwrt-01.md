## Summary

Fixes broken software and hardware flow offloading on non-default untagged VLAN-filtering bridge ports (e.g. `br-lan.2` with `lan3`/`lan4` untagged PVID 2) on DSA switches that set `ds->untag_vlan_aware_bridge_pvid = true` (such as MediaTek/Airoha MT7530, MT7531, MT7988, EN7581, AN7583).

## Root Cause

On switches with `ds->untag_vlan_aware_bridge_pvid = true` and `MT7530_VLAN_EG_CONSISTENT` on the CPU port:
1. On **RX**, `dsa_software_vlan_untag()` strips the port's PVID tag in software before the DSA user port's netfilter ingress hook sees the skb.
2. On **TX**, `EG_CONSISTENT` forwards tagged skbs from the CPU out of the user port *still tagged*, so `br_handle_vlan()` strips the VLAN tag in software before xmit.

Previously, `br_vlan_fill_forward_path_mode()` returned `DEV_PATH_BR_VLAN_UNTAG_HW` because the bridge port VLAN carries `BR_VLFLAG_TAGGING_BY_SWITCHDEV`. `nft_dev_path_info()` therefore kept the VLAN in `info->encap[]` with `ingress_vlans` set, causing two failures:
- **RX lookup miss**: `flow_offload_lookup()` expected `encap[0] = { VID, 802.1Q }` on packets that had already been software-untagged.
- **Spurious TX 802.1Q tag**: `nf_flow_encap_push()` pushed the VID tag back onto the skb transmitted to the DSA user port, which MT7530 forwarded tagged out of an untagged access port where hosts dropped every reply frame.

## Fix

In `net/netfilter/nf_flow_table_path.c`, add `nft_path_dsa_untags_pvid()` (guarded by `IS_REACHABLE(CONFIG_NET_DSA)`). When `DEV_PATH_BRIDGE` hands off to a DSA user port whose switch sets `ds->untag_vlan_aware_bridge_pvid`, treat `DEV_PATH_BR_VLAN_UNTAG_HW` as `DEV_PATH_BR_VLAN_UNTAG` (`info->num_encaps--`). Switches with `!ds->untag_vlan_aware_bridge_pvid` are completely unaffected.

## Verification

- Verified `patch --dry-run --fuzz=0` cleanly on top of OpenWrt's `6.18.68` `backport-6.18` + `pending-6.18` stack (`706-01`, `706-02`, `706-03`, `708`).
- Verified `dsa_user_dev_check()`, `dsa_port_from_netdev()`, and `ds->untag_vlan_aware_bridge_pvid` in Linux `v6.18.68` `include/net/dsa.h`.
