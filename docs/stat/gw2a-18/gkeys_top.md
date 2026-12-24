# gkeys_top — synthesis statistics for `GW2A-LV18PG256C8/I7`

Generated: `scripts/stat/stat_gkeys_top.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_top.v`, `src/gkeys/gkeys_dbuff.v`, `src/gkeys/gkeys_fsm.v`, `src/gkeys/gkeys_assembly.v`, `src/bram/dport_ram_512x16.v`, `src/bram/dport_ram_256x36.v` |
| Top module | `gkeys_top` |
| Chip | `GW2A-LV18PG256C8/I7` (Gowin GW2A-18, `gw2a-18`) |
| Package / speed | PG256 / C8/I7 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_gowin -top gkeys_top -noiopads` |

Option `-noiopads` disables IOB insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_top` logic is accounted for together with `gkeys_dbuff`, `gkeys_fsm`, `gkeys_assembly`, `DPORT_RAM_512x16` (stream) and `DPORT_RAM_256x36` (key table).

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (LUT1–LUT4 + ALU) | 692 | 20736 | 3.3% |
| Flip-flops (DFF*) | 356 | 15552 | 2.3% |
| MUX2_LUT5–8 | 251 | — | — |
| BRAM, Kbit (BSRAM) | 36 (2 prim.) | 46×18 Kbit (828 Kbit) | 4.3% |
| 18×18 MULT | 0 | 48 | 0.0% |

Note: LUT4 = LUT1–LUT4 (627) + ALU (65); MUX2_LUT5–8 = 251.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `LUT1` | 259 |
| `DFFRE` | 212 |
| `MUX2_LUT5` | 192 |
| `LUT3` | 152 |
| `LUT4` | 135 |
| `LUT2` | 81 |
| `DFF` | 72 |
| `ALU` | 65 |
| `MUX2_LUT6` | 56 |
| `DFFE` | 53 |
| `DFFR` | 15 |
| `DFFSE` | 4 |
| `MUX2_LUT7` | 3 |
| `DPX9` | 1 |
| `GND` | 1 |
| `SDPX9` | 1 |
| `VCC` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for GW2A-18. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C8/I7`). Real timings and Fmax for `GW2A-LV18PG256C8/I7` should be obtained in Gowin EDA after Place & Route.

Estimation model: Gowin (preliminary): LUT1–LUT4 0.25–0.34, ALU 0.50, MUX2_LUT* 0.25, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

Note: BRAM primitives are excluded from the timing estimation graph — their internal delays and synchronous output are not modeled, paths through BRAM are not included in the estimate.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `buf_addr[0]` → `u_dbuff.rd_next[9]` (D) |
| Cells on path / of which LUT | 10 / 0 |
| Cell types on path | `ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU → ALU` |
| Estimated period | 11.80 ns |
| Fmax estimate | **84.7 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `buf_addr[0]` → `u_dbuff.rd_next[9]` (D) | 10 | 0 | 11.80 | 84.7 |
| `u_ram_stream.mem.0.0_DOB_16[0]` → `u_dbuff.keyscnt_q[6]` (D) | 10 | 2 | 11.20 | 89.3 |
| `buf_addr[0]` → `buf_addr[8]` (D) | 9 | 0 | 10.70 | 93.5 |
| `u_fsm.reso[0]` → `asm_inbyte[7]` (D) | 10 | 3 | 10.51 | 95.1 |
| `u_fsm.reso[0]` → `asm_inbyte[6]` (D) | 10 | 3 | 10.51 | 95.1 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `rst` → `u_dbuff.state[1]` (D) | 2.09 | 2 / 2 |
| reg → out: `u_fsm.state[4]` → `busy` (out) | 2.29 | 2 / 1 |

Combinational cells in graph analysis: 945; processed: 868.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Gowin EDA / nextpnr-gowin (Verilog/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_top.v src/gkeys/gkeys_dbuff.v src/gkeys/gkeys_fsm.v src/gkeys/gkeys_assembly.v src/bram/dport_ram_512x16.v src/bram/dport_ram_256x36.v; synth_gowin -top gkeys_top -noiopads -vout tmp/gkeys_top_gowin.v"
```

For `nextpnr-gowin` you can use `-json tmp/gkeys_top_gowin.json` instead of `-vout`.
