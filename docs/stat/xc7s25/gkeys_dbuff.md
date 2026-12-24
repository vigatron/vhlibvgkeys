# gkeys_dbuff — synthesis statistics for `XC7S25-1CSGA225C`

Generated: `scripts/stat/stat_gkeys_dbuff.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_dbuff.v` |
| Top module | `gkeys_dbuff` |
| Chip | `XC7S25-1CSGA225C` (Xilinx Spartan-7, `xc7s25`) |
| Package / speed | CSGA225 / -1 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_xilinx -family xc7 -top gkeys_dbuff -noiopad` |

Option `-noiopad` disables IBUF/OBUF insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_dbuff` logic is accounted for (bit window, preload, and cursor control); external `DPORT_RAM_512x16` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT (LUT1–LUT6) | 142 | 14600 | 1.0% |
| Flip-flops (FD*) | 75 | 29200 | 0.3% |
| CARRY4 | 12 | — | — |
| MUXF7/MUXF8 | 0 | — | — |
| BRAM, Kbit (primitives) | 0 (0 prim.) | 45×36 Kbit (1 620 Kbit) | 0.0% |
| DSP48E1 | 0 | 80 | 0.0% |

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `LUT6` | 83 |
| `FDRE` | 71 |
| `LUT2` | 29 |
| `LUT5` | 24 |
| `CARRY4` | 12 |
| `INV` | 5 |
| `LUT3` | 5 |
| `FDSE` | 4 |
| `BUFG` | 1 |
| `LUT4` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Spartan-7. Values below are approximate estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `-1`). Real timings and Fmax for `XC7S25-1CSGA225C` should be obtained in Xilinx ISE 14.7 / Vivado after Place & Route.

Estimation model: 7-series: LUT1–LUT6 0.16–0.26, CARRY4 0.38, MUXF7/8 0.30, INV 0.12; route 0.50; clk-to-Q 0.42; setup 0.25; speed grade multiplier 1.15. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

| Indicator | Value |
|---|---|
| Longest reg → reg path | `bitptr[0]` → `datacur[0]` (D) |
| Cells on path / of which LUT | 6 / 4 |
| Cell types on path | `LUT2 → CARRY4 → CARRY4 → LUT5 → LUT2 → LUT6` |
| Estimated period | 6.08 ns |
| Fmax estimate | **164.4 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `bitptr[0]` → `datacur[0]` (D) | 6 | 4 | 6.08 | 164.4 |
| `bitptr[0]` → `datacur[1]` (D) | 6 | 4 | 6.08 | 164.4 |
| `bitptr[0]` → `datacur[2]` (D) | 6 | 4 | 6.08 | 164.4 |
| `bitptr[0]` → `datacur[3]` (D) | 6 | 4 | 6.08 | 164.4 |
| `bitptr[0]` → `datacur[4]` (D) | 6 | 4 | 6.08 | 164.4 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `rdata_b[0]` → `keyscnt_q[4]` (D) | 3.90 | 4 / 1 |
| reg → out: `state[0]` → `re_b` (out) | 2.14 | 2 / 2 |

Combinational cells in graph analysis: 159; processed: 159.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Xilinx ISE 14.7 / Vivado (EDIF)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_dbuff.v; synth_xilinx -family xc7 -top gkeys_dbuff -noiopad -edif tmp/gkeys_dbuff_xc7.edif"
```
