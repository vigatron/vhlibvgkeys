# gkeys_dbuff — synthesis statistics for `XC6SLX16-2FTG256C`

Generated: `scripts/stat/stat_gkeys_dbuff.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_dbuff.v` |
| Top module | `gkeys_dbuff` |
| Chip | `XC6SLX16-2FTG256C` (Xilinx Spartan-6, `xc6slx16`) |
| Package / speed | FTG256 / -2 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_xilinx -family xc6s -top gkeys_dbuff -noiopad` |

Option `-noiopad` disables IBUF/OBUF insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_dbuff` logic is accounted for (bit window, preload, and cursor control); external `DPORT_RAM_512x16` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT (LUT1–LUT6) | 142 | 9112 | 1.6% |
| Flip-flops (FD*) | 75 | 18224 | 0.4% |
| CARRY4 | 12 | — | — |
| MUXF7/MUXF8 | 0 | — | — |
| BRAM, Kbit (primitives) | 0 (0 prim.) | 32×18 Kbit (576 Kbit) | 0.0% |
| DSP48A1 | 0 | 32 | 0.0% |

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

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Spartan-6. Values below are approximate estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `-2`). Real timings and Fmax for `XC6SLX16-2FTG256C` should be obtained in Xilinx ISE 14.7 / Vivado after Place & Route.

Estimation model: Spartan-6: LUT1–LUT6 0.20–0.30, CARRY4 0.45, MUXF7/8 0.35, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

| Indicator | Value |
|---|---|
| Longest reg → reg path | `bitptr[0]` → `datacur[0]` (D) |
| Cells on path / of which LUT | 6 / 4 |
| Cell types on path | `LUT2 → CARRY4 → CARRY4 → LUT5 → LUT2 → LUT6` |
| Estimated period | 6.31 ns |
| Fmax estimate | **158.5 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `bitptr[0]` → `datacur[0]` (D) | 6 | 4 | 6.31 | 158.5 |
| `bitptr[0]` → `datacur[1]` (D) | 6 | 4 | 6.31 | 158.5 |
| `bitptr[0]` → `datacur[2]` (D) | 6 | 4 | 6.31 | 158.5 |
| `bitptr[0]` → `datacur[3]` (D) | 6 | 4 | 6.31 | 158.5 |
| `bitptr[0]` → `datacur[4]` (D) | 6 | 4 | 6.31 | 158.5 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `rdata_b[0]` → `keyscnt_q[4]` (D) | 4.05 | 4 / 1 |
| reg → out: `state[0]` → `re_b` (out) | 2.21 | 2 / 2 |

Combinational cells in graph analysis: 159; processed: 159.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Xilinx ISE 14.7 / Vivado (EDIF)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_dbuff.v; synth_xilinx -family xc6s -top gkeys_dbuff -noiopad -edif tmp/gkeys_dbuff_xc6s.edif"
```
