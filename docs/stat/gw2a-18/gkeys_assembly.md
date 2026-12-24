# gkeys_assembly — synthesis statistics for `GW2A-LV18PG256C8/I7`

Generated: `scripts/stat/stat_gkeys_assembly.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_assembly.v` |
| Top module | `gkeys_assembly` |
| Chip | `GW2A-LV18PG256C8/I7` (Gowin GW2A-18, `gw2a-18`) |
| Package / speed | PG256 / C8/I7 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_gowin -top gkeys_assembly -noiopads` |

Option `-noiopads` disables IOB insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_assembly` logic is accounted for (key field assembly, masking of unused bytes, address counter); external `DPORT_RAM_256x36` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (LUT1–LUT4 + ALU) | 101 | 20736 | 0.5% |
| Flip-flops (DFF*) | 81 | 15552 | 0.5% |
| MUX2_LUT5–8 | 52 | — | — |
| BRAM, Kbit (BSRAM) | 0 (0 prim.) | 46×18 Kbit (828 Kbit) | 0.0% |
| 18×18 MULT | 0 | 48 | 0.0% |

Note: LUT4 = LUT1–LUT4 (95) + ALU (6); MUX2_LUT5–8 = 52.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `DFFRE` | 80 |
| `MUX2_LUT5` | 31 |
| `LUT2` | 30 |
| `LUT4` | 30 |
| `LUT1` | 24 |
| `MUX2_LUT6` | 15 |
| `LUT3` | 11 |
| `ALU` | 6 |
| `MUX2_LUT7` | 4 |
| `MUX2_LUT8` | 2 |
| `DFFR` | 1 |
| `GND` | 1 |
| `VCC` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for GW2A-18. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C8/I7`). Real timings and Fmax for `GW2A-LV18PG256C8/I7` should be obtained in Gowin EDA after Place & Route.

Estimation model: Gowin (preliminary): LUT1–LUT4 0.25–0.34, ALU 0.50, MUX2_LUT* 0.25, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `key_idx[0]` → `key_idx[5]` (D) |
| Cells on path / of which LUT | 6 / 0 |
| Cell types on path | `ALU → ALU → ALU → ALU → ALU → ALU` |
| Estimated period | 7.40 ns |
| Fmax estimate | **135.1 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `key_idx[0]` → `key_idx[5]` (D) | 6 | 0 | 7.40 | 135.1 |
| `key_idx[0]` → `key_idx[4]` (D) | 5 | 0 | 6.30 | 158.7 |
| `key_idx[0]` → `key_idx[3]` (D) | 4 | 0 | 5.20 | 192.3 |
| `key_idx[0]` → `key_idx[2]` (D) | 3 | 0 | 4.10 | 243.9 |
| `b2[7]` → `out2[7]` (D) | 3 | 1 | 3.38 | 295.9 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `inbyte[0]` → `out1[7]` (D) | 5.58 | 6 / 2 |
| reg → out: `outL[0]` → `outL[0]` (out) | 0.50 | 0 / 0 |

Combinational cells in graph analysis: 155; processed: 129.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Gowin EDA / nextpnr-gowin (Verilog/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_assembly.v; synth_gowin -top gkeys_assembly -noiopads -vout tmp/gkeys_assembly_gowin.v"
```

For `nextpnr-gowin` you can use `-json tmp/gkeys_assembly_gowin.json` instead of `-vout`.
