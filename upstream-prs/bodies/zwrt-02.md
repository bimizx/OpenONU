## Summary

Fixes three OMCI interoperability issues observed on Huawei MA5800 Combo/XG-PON OLTs in `zte-pon-tools`:

1. **ME 332 `AUTO` pre-OLT-G HMAC-SHA-256 negotiation (`omci_mib.c`)**: Huawei MA5800 triggers ME 332 Step 1 *before* setting OLT-G (class 131), so `ctx->olt_vendor_id` is still empty during Step 1. Previously `me332_resolve_mode_and_crypto()` required `olt_vendor_id == "HWTC"` when both bit 1 and bit 2 were advertised, falling through to AES-CMAC-128 instead of HMAC-SHA-256. Checking `ZTEG` first and otherwise selecting ITU-HMAC-SHA256 whenever bit 2 (`0x02`) is advertised matches ITU-T G.988 §9.13.11 strongest mutual algorithm selection while keeping ZTE OLT (`ZTEG`) behavior unchanged.
2. **ITU-T G.988 A.2.18/A.3.18 ANI-G & ONU-G Test framing (`omci_mib.c`)**: Support both 1-byte (`payload[0] & 0x0f == 0x07`) and 3-byte optical line supervision framing (2-byte test config header + `payload[2] & 0x0f == 0x07`) used by Huawei MA5800 OLTs.
3. **Runtime-only MIB singletons for Huawei ME 350 & ME 373 (`omci_mib.c`, `uci_cfg.c`, `zte_pond.h`)**: Replace the Get-only `HWTC`-gated virtual ME 350 hook with full runtime-only MIB singletons for both ME 350 (ONT Image Mode, Get/Set, preserving HG8321R defaults from #599) and ME 373 (Extended ONT2 Ability, Get), excluded from MIB Upload and ME 287 entity tables, with optional UCI overrides (`huawei_ont_image_mode` / `huawei_me350_attr7`, `huawei_ext_ont2_ability` / `huawei_me373_attr14`, numeric or `hex:`). This ensures OLTs querying ME 350/373 before setting OLT-G or issuing `Set` succeed cleanly.

## Verification

- Compiled and ran `package/zte/zte-pon-tools/tests/run_tests.sh` with `-Wall -Wextra -Werror`: `fttr_event`, `test_olt_reboot`, `test_mgmt_vlan`, `test_epon_reset`, and `test_omci_redact` all pass with zero warnings.
