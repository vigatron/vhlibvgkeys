# gkeys_assembly — synthesis statistics for `XC7S25-1CSGA225C`

Generated: `scripts/stat/stat_gkeys_assembly.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_assembly.v` |
| Top module | `gkeys_assembly` |
| Chip | `XC7S25-1CSGA225C` (Xilinx Spartan-7, `xc7s25`) |
| Package / speed | CSGA225 / -1 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_xilinx -family xc7 -top gkeys_assembly -noiopad` |

Option `-noiopad` disables IBUF/OBUF insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_assembly` logic is accounted for (key field assembly, masking of unused bytes, address counter); external `DPORT_RAM_256x36` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT (LUT1–LUT6) | 42 | 14600 | 0.3% |
| Flip-flops (FD*) | 81 | 29200 | 0.3% |
| CARRY4 | 2 | — | — |
| MUXF7/MUXF8 | 0 | — | — |
| BRAM, Kbit (primitives) | 0 (0 prim.) | 45×36 Kbit (1 620 Kbit) | 0.0% |
| DSP48E1 | 0 | 80 | 0.0% |

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `FDRE` | 81 |
| `LUT5` | 24 |
| `LUT6` | 10 |
| `LUT2` | 3 |
| `LUT4` | 3 |
| `CARRY4` | 2 |
| `LUT3` | 2 |
| `BUFG` | 1 |
| `INV` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Spartan-7. Values below are approximate estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `-1`). Real timings and Fmax for `XC7S25-1CSGA225C` should be obtained in Xilinx ISE 14.7 / Vivado after Place & Route.

Estimation model: 7-series: LUT1–LUT6 0.16–0.26, CARRY4 0.38, MUXF7/8 0.30, INV 0.12; route 0.50; clk-to-Q 0.42; setup 0.25; speed grade multiplier 1.15. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

| Indicator | Value |
|---|---|
| Longest reg → reg path | `key_idx[0]` → `key_idx[4]` (D) |
| Cells on path / of which LUT | 3 / 0 |
| Cell types on path | `INV → CARRY4 → CARRY4` |
| Estimated period | 3.51 ns |
| Fmax estimate | **285.1 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `key_idx[0]` → `key_idx[4]` (D) | 3 | 0 | 3.51 | 285.1 |
| `key_idx[0]` → `key_idx[5]` (D) | 3 | 0 | 3.51 | 285.1 |
| `len_w[1]` → `out2[0]` (D) | 2 | 2 | 2.52 | 397.1 |
| `len_w[1]` → `out2[1]` (D) | 2 | 2 | 2.52 | 397.1 |
| `len_w[1]` → `out2[2]` (D) | 2 | 2 | 2.52 | 397.1 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `intype[2]` → `out0[0]` (D) | 1.92 | 2 / 2 |
| reg → out: `outL[0]` → `outL[0]` (out) | 0.48 | 0 / 0 |

Combinational cells in graph analysis: 45; processed: 45.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Xilinx ISE 14.7 / Vivado (EDIF)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_assembly.v; synth_xilinx -family xc7 -top gkeys_assembly -noiopad -edif tmp/gkeys_assembly_xc7.edif"
```
