## Summary

Two focused OMCI improvements kept orthogonal to open PRs #20 and #21:

1. **Live SFF-8472 optical telemetry in `CLASS_ANI_G` (`omci/mib.rs`, `omci/mod.rs`, `runtime.rs`)**:
   - Add `parent_interface_name()` in `runtime.rs` and point `Mib` at `/sys/kernel/debug/airoha-xpon-<pon>/frontend`.
   - Parse live `temperature_8472`, `voltage_8472`, `tx_bias_8472`, `tx_power_8472`, and `rx_power_8472` fields, converting 0.1 µW SFF-8472 optical powers into ITU-T G.988 signed 0.002 dBm steps (`10 * log10(raw) - 40`) on `CLASS_ANI_G` `Get` requests so OLTs read real optical TX/RX power instead of static placeholders.
   - Note: `OpticalTelemetry` also parses `temp_256`, `vcc_20mv`, and `bias_2ua` so once PR #21's `ANI-G Test` / `TEST_RESULT` lands it can consume live DDM values directly too.
2. **Multi-GEM `VID_ANY` fallback (`omci/backend.rs`)**:
   - When an OLT provisions multiple distinct unicast GEMs with concrete VLAN rules and no explicit `DATA_PATH_VLAN_ANY` entry, append a `DATA_PATH_VLAN_ANY` fallback pointing to the first unicast GEM so untagged / native-L2B-bridged upstream frames have a valid hardware classifier fallback after concrete VID lookup.

## Verification

- `RUSTFLAGS="-D warnings" cargo test` passes **48/48** unit tests (including new `parse_frontend_telemetry_decodes_sff8472_values`).

Reported-by: @hongjing898
