## Summary

On ISP OLTs that push continuous downstream IPTV multicast traffic over a shared OMCI Class 281 multicast GEM (e.g. GEM 4095), keeping the multicast GEM hardware RX entry permanently enabled floods the CPU RX path even when no local IPTV client is subscribed; meanwhile, toggling multicast GEMs via full data-path teardown previously dropped `pon0` carrier and interrupted active PPPoE/broadband sessions.

## Changes

- **Hitless multicast-only updates (`airoha-xpon-ploam.c`)**: When all unicast paths are unchanged during a data-path update, update shared multicast GEM entries directly in `AIROHA_XGPON_GEM_PORT_CFG` without dropping `pon0` carrier or touching unicast QDMA/ETH flows.
- **Hardware multicast GEM RX gate (`auto` [default] / `on` / `off`)**:
  - In `auto` mode, `mcast_work` polls `pon_netdev->mc` every 100 ms, opens shared multicast GEM RX immediately when a local multicast listener joins (including VLAN subinterfaces synced via `vlan_dev_set_rx_mode`), and closes it after a 5 s idle grace period.
  - Exposes sysfs `multicast_gem_rx` (RW: `auto`/`on`/`off`) and `multicast_gem_active` (RO), plus debugfs telemetry in `airoha-xpon-control.c`.
  - Unicast GEM traffic (PPPoE/IPv4/IPv6/NDP/ARP/DHCP) is never gated or disrupted.

## Verification

- Cleanly rebased onto `pbs05/openwrt-pon-drivers` `main` (`bea1486`, using `xpon->stopping` only) and syntax/balance verified across all modified files.
- Field-tested on AN7581/AN7583 XG-PON ONUs with IPTV multicast GEM 4095.
