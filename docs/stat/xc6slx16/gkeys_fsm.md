# gkeys_fsm — synthesis statistics for `XC6SLX16-2FTG256C`

Generated: `scripts/stat/stat_gkeys_fsm.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_fsm.v` |
| Top module | `gkeys_fsm` |
| Chip | `XC6SLX16-2FTG256C` (Xilinx Spartan-6, `xc6slx16`) |
| Package / speed | FTG256 / -2 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_xilinx -family xc6s -top gkeys_fsm -noiopad` |

Option `-noiopad` disables IBUF/OBUF insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: GKeys parsing FSM logic is accounted for (fields, errors, statuses, gkeys_assembly commands); external gkeys_dbuff, gkeys_assembly and RAM are not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT (LUT1–LUT6) | 131 | 9112 | 1.4% |
| Flip-flops (FD*) | 81 | 18224 | 0.4% |
| CARRY4 | 6 | — | — |
| MUXF7/MUXF8 | 10 | — | — |
| BRAM, Kbit (primitives) | 0 (0 prim.) | 32×18 Kbit (576 Kbit) | 0.0% |
| DSP48A1 | 0 | 32 | 0.0% |

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `FDRE` | 81 |
| `LUT6` | 50 |
| `LUT2` | 38 |
| `LUT5` | 19 |
| `LUT4` | 17 |
| `INV` | 10 |
| `MUXF7` | 9 |
| `CARRY4` | 6 |
| `LUT3` | 6 |
| `BUFG` | 1 |
| `LUT1` | 1 |
| `MUXF8` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Spartan-6. Values below are approximate estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `-2`). Real timings and Fmax for `XC6SLX16-2FTG256C` should be obtained in Xilinx ISE 14.7 / Vivado after Place & Route.

Estimation model: Spartan-6: LUT1–LUT6 0.20–0.30, CARRY4 0.45, MUXF7/8 0.35, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

| Indicator | Value |
|---|---|
| Longest reg → reg path | `reso[0]` → `asm_inbyte[0]` (D) |
| Cells on path / of which LUT | 6 / 3 |
| Cell types on path | `INV → CARRY4 → LUT6 → LUT2 → LUT6 → MUXF7` |
| Estimated period | 6.17 ns |
| Fmax estimate | **162.1 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `reso[0]` → `asm_inbyte[0]` (D) | 6 | 3 | 6.17 | 162.1 |
| `reso[0]` → `asm_inbyte[1]` (D) | 6 | 3 | 6.17 | 162.1 |
| `state[4]` → `state[2]` (D) | 5 | 4 | 5.32 | 188.0 |
| `state[4]` → `state[3]` (D) | 5 | 4 | 5.32 | 188.0 |
| `up_cur[0]` → `up_cur[4]` (D) | 4 | 2 | 4.62 | 216.5 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `keyscnt[7]` → `skip_bits_cnt[0]` (D) | 5.85 | 6 / 3 |
| reg → out: `state[4]` → `busy` (out) | 1.37 | 1 / 1 |

Combinational cells in graph analysis: 157; processed: 157.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Xilinx ISE 14.7 / Vivado (EDIF)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_fsm.v; synth_xilinx -family xc6s -top gkeys_fsm -noiopad -edif tmp/gkeys_fsm_xc6s.edif"
```
