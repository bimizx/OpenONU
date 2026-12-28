## Summary

Fixes three XG-PON O5 stability issues observed on OLTs that deactivated the ONU shortly after O4→O5 ranging:

1. **Active PIK index in upstream PLOAM (`airoha-xpon-ploam.c`, `airoha-xpon-regs.h`)**: Populate byte 3 of upstream `ACKNOWLEDGE` and `REGISTRATION` PLOAM messages with `!!(AIROHA_XGPON_CUR_KIDX & AIROHA_XGPON_CUR_PIK_INDEX)`.
2. **Latch EqD & TX sync before queueing O5 ranging ACK (`airoha_xpon_accept_ranging_time()`)**: Wait two XG-PON frame boundaries (`250..400 us`) and poll `AIROHA_XGPON_TX_SYNC_READY` (matching vendor `gponDevGetTxSyncRdy`) after writing EqD and transitioning to O5 before sending `AIROHA_XGPON_PLOAM_ACK_OK`.
3. **Acknowledge unicast `PLOAMD_PROFILE` in O5**: Reply with `AIROHA_XGPON_PLOAM_ACK_OK` when a unicast `PROFILE` message is received while already in O5.
