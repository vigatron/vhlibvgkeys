# gkeys_fsm — synthesis statistics for `GW2A-LV18PG256C8/I7`

Generated: `scripts/stat/stat_gkeys_fsm.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_fsm.v` |
| Top module | `gkeys_fsm` |
| Chip | `GW2A-LV18PG256C8/I7` (Gowin GW2A-18, `gw2a-18`) |
| Package / speed | PG256 / C8/I7 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_gowin -top gkeys_fsm -noiopads` |

Option `-noiopads` disables IOB insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: GKeys parsing FSM logic is accounted for (fields, errors, statuses, gkeys_assembly commands); external gkeys_dbuff, gkeys_assembly and RAM are not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (LUT1–LUT4 + ALU) | 248 | 20736 | 1.2% |
| Flip-flops (DFF*) | 81 | 15552 | 0.5% |
| MUX2_LUT5–8 | 87 | — | — |
| BRAM, Kbit (BSRAM) | 0 (0 prim.) | 46×18 Kbit (828 Kbit) | 0.0% |
| 18×18 MULT | 0 | 48 | 0.0% |

Note: LUT4 = LUT1–LUT4 (225) + ALU (23); MUX2_LUT5–8 = 87.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `LUT4` | 83 |
| `DFFRE` | 66 |
| `LUT1` | 62 |
| `MUX2_LUT5` | 62 |
| `LUT3` | 54 |
| `LUT2` | 26 |
| `ALU` | 23 |
| `MUX2_LUT6` | 17 |
| `DFFR` | 14 |
| `MUX2_LUT7` | 6 |
| `MUX2_LUT8` | 2 |
| `DFFE` | 1 |
| `GND` | 1 |
| `VCC` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for GW2A-18. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C8/I7`). Real timings and Fmax for `GW2A-LV18PG256C8/I7` should be obtained in Gowin EDA after Place & Route.

Estimation model: Gowin (preliminary): LUT1–LUT4 0.25–0.34, ALU 0.50, MUX2_LUT* 0.25, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `up_cur[0]` → `up_cur[7]` (D) |
| Cells on path / of which LUT | 9 / 1 |
| Cell types on path | `ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU → LUT3` |
| Estimated period | 10.51 ns |
| Fmax estimate | **95.1 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `up_cur[0]` → `up_cur[7]` (D) | 9 | 1 | 10.51 | 95.1 |
| `reso[0]` → `asm_inbyte[1]` (D) | 10 | 2 | 10.42 | 96.0 |
| `reso[0]` → `asm_inbyte[0]` (D) | 10 | 2 | 10.42 | 96.0 |
| `keys_left[0]` → `keys_left[6]` (D) | 8 | 1 | 9.44 | 105.9 |
| `up_cur[0]` → `up_cur[6]` (D) | 8 | 1 | 9.41 | 106.3 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `databyte[5]` → `reso[3]` (D) | 4.70 | 4 / 0 |
| reg → out: `state[4]` → `busy` (out) | 2.35 | 2 / 2 |

Combinational cells in graph analysis: 337; processed: 276.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Gowin EDA / nextpnr-gowin (Verilog/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_fsm.v; synth_gowin -top gkeys_fsm -noiopads -vout tmp/gkeys_fsm_gowin.v"
```

For `nextpnr-gowin` you can use `-json tmp/gkeys_fsm_gowin.json` instead of `-vout`.
