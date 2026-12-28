## Summary

Enables line-rate hardware PPE bridging (including transparent bridged PPPoE over VLAN-aware bridges and VLAN-subinterface bridges such as `pon0.VID <-> lanX`) on both Airoha AN7581 and AN7583:

1. **Extend LAN/WAN 16K SRAM congestion threshold init to AN7583 (`947-net-airoha-initialize-{lan,wan}-sram-congestion.patch`)**: On AN7583 ONUs (such as Nokia XG-040G-MF), leaving QDMA0/QDMA1 dynamic channel/queue minima at reset `22/2` caused hardware forwarding tail-drops on 2.5G→1G bursts. Extending both helpers to `airoha_is_7581(eth) || airoha_is_7583(eth)` (still strictly gated on `LMGR_SRAM_MODE_MASK` + 16K `0x4000` descriptor pool) removes these drops.
2. **Native L2B bridge & bridged PPPoE PPE offload (`999-net-airoha-ppe-native-l2b-bridge-and-pppoe-offload.patch`)**:
   - Generalize native L2B entry layout & debugfs decoding from AN7581-only to both AN7581 and AN7583 via `airoha_is_native_l2b()`, preserving hardware-learned L2B key bytes `4..39` on commit.
   - Enable PPE aging, scan mode, bind limits, and unbind age in `airoha_ppe_hw_init()`; fix IB1 VPM outer TPID (`802.1Q` vs `802.1AD`) and classify PON flows by outer VLAN tag with P-bit 0 priority.
   - Add an RCU-safe bridge path fallback resolver on PPE L2B cache miss that resolves DSA user ports from conduit metadata, supports both VLAN-aware bridges and VLAN-subinterface bridges in both directions, gives active UP 802.1Q subinterfaces precedence over lower-port bridge masters, binds PON egress atomically under `ppe_lock`, and cleanly retires tracked bridge slots on netdev/PON changes.
   - Ensure NPU/PPE initialization runs on `FLOW_BLOCK_BIND` so pure L2 bridge setups offload immediately without requiring a routed IP flow first.

## Verification

- Rebased cleanly onto `pbs05/ponwrt` `master` (`patches-6.18`, including `998-03/04/10/11/12` intra-BSS offload & `slot_gen` tracking, using Linux 6.18 `kzalloc()` and without Linux 7.x-only helpers).
- Verified `--fuzz=0` patch application on top of all 97 preceding generic + airoha patches against Linux `v6.18.67`.
