Quick hardware note on `target/linux/airoha/dts/an7583-vsol-common.dtsi` for future optical front-end (`airoha,en7572`) / PON bring-up on the VSOL V2902A-S:

From real hardware dumps of both XG-PON and XGS-PON V2902A-S units (verified with @H1447005189), the 512-byte EN7572 A0/A2 per-device BoB calibration block lives at offset **`0x260000`** inside the `art@6c80000` partition (making `art` read-only and exposing an NVMEM fixed-layout cell):

```dts
art@6c80000 {
	label = "art";
	reg = <0x06c80000 0x00380000>;
	read-only;

	nvmem-layout {
		compatible = "fixed-layout";
		#address-cells = <1>;
		#size-cells = <1>;

		en7572_bob: calibration@260000 {
			reg = <0x260000 0x200>;
		};
	};
};
```

Sharing this here as a verified hardware reference in case you want to mark `art@6c80000` `read-only` or expose the `en7572_bob` NVMEM cell directly in this PR or a follow-up. Thanks for bringing VSOL AN7583 support to mainline!
