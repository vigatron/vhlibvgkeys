# gkeys_dbuff — synthesis statistics for `GW2A-LV18PG256C8/I7`

Generated: `scripts/stat/stat_gkeys_dbuff.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_dbuff.v` |
| Top module | `gkeys_dbuff` |
| Chip | `GW2A-LV18PG256C8/I7` (Gowin GW2A-18, `gw2a-18`) |
| Package / speed | PG256 / C8/I7 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_gowin -top gkeys_dbuff -noiopads` |

Option `-noiopads` disables IOB insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_dbuff` logic is accounted for (bit window, preload, and cursor control); external `DPORT_RAM_512x16` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (LUT1–LUT4 + ALU) | 320 | 20736 | 1.5% |
| Flip-flops (DFF*) | 75 | 15552 | 0.5% |
| MUX2_LUT5–8 | 142 | — | — |
| BRAM, Kbit (BSRAM) | 0 (0 prim.) | 46×18 Kbit (828 Kbit) | 0.0% |
| 18×18 MULT | 0 | 48 | 0.0% |

Note: LUT4 = LUT1–LUT4 (284) + ALU (36); MUX2_LUT5–8 = 142.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `LUT1` | 181 |
| `MUX2_LUT5` | 99 |
| `DFFRE` | 66 |
| `LUT3` | 54 |
| `LUT2` | 43 |
| `MUX2_LUT6` | 43 |
| `ALU` | 36 |
| `LUT4` | 6 |
| `DFF` | 5 |
| `DFFSE` | 4 |
| `GND` | 1 |
| `VCC` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for GW2A-18. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C8/I7`). Real timings and Fmax for `GW2A-LV18PG256C8/I7` should be obtained in Gowin EDA after Place & Route.

Estimation model: Gowin (preliminary): LUT1–LUT4 0.25–0.34, ALU 0.50, MUX2_LUT* 0.25, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `addr_b[0]` → `rd_next[9]` (D) |
| Cells on path / of which LUT | 10 / 0 |
| Cell types on path | `ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU` |
| Estimated period | 11.80 ns |
| Fmax estimate | **84.7 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `addr_b[0]` → `rd_next[9]` (D) | 10 | 0 | 11.80 | 84.7 |
| `addr_b[0]` → `addr_b[8]` (D) | 9 | 0 | 10.70 | 93.5 |
| `addr_b[0]` → `addr_b[7]` (D) | 8 | 0 | 9.60 | 104.2 |
| `shift_base_q[0]` → `databyte_q[5]` (D) | 9 | 2 | 9.57 | 104.5 |
| `shift_base_q[0]` → `databyte_q[4]` (D) | 9 | 2 | 9.57 | 104.5 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `rdata_b[0]` → `keyscnt_q[6]` (D) | 8.88 | 8 / 1 |
| reg → out: `state[0]` → `re_b` (out) | 3.20 | 3 / 2 |

Combinational cells in graph analysis: 464; processed: 456.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Gowin EDA / nextpnr-gowin (Verilog/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_dbuff.v; synth_gowin -top gkeys_dbuff -noiopads -vout tmp/gkeys_dbuff_gowin.v"
```

For `nextpnr-gowin` you can use `-json tmp/gkeys_dbuff_gowin.json` instead of `-vout`.
