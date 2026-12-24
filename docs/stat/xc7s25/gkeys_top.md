# gkeys_top — synthesis statistics for `XC7S25-1CSGA225C`

Generated: `scripts/stat/stat_gkeys_top.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_top.v`, `src/gkeys/gkeys_dbuff.v`, `src/gkeys/gkeys_fsm.v`, `src/gkeys/gkeys_assembly.v`, `src/bram/dport_ram_512x16.v`, `src/bram/dport_ram_256x36.v` |
| Top module | `gkeys_top` |
| Chip | `XC7S25-1CSGA225C` (Xilinx Spartan-7, `xc7s25`) |
| Package / speed | CSGA225 / -1 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_xilinx -family xc7 -top gkeys_top -noiopad` |

Option `-noiopad` disables IBUF/OBUF insertion: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_top` logic is accounted for together with `gkeys_dbuff`, `gkeys_fsm`, `gkeys_assembly`, `DPORT_RAM_512x16` (stream) and `DPORT_RAM_256x36` (key table).

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT (LUT1–LUT6) | 307 | 14600 | 2.1% |
| Flip-flops (FD*) | 237 | 29200 | 0.8% |
| CARRY4 | 20 | — | — |
| MUXF7/MUXF8 | 7 | — | — |
| BRAM, Kbit (primitives) | 36 (2 prim.) | 45×36 Kbit (1 620 Kbit) | 2.2% |
| DSP48E1 | 0 | 80 | 0.0% |

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `FDRE` | 233 |
| `LUT6` | 116 |
| `LUT5` | 56 |
| `LUT2` | 51 |
| `LUT3` | 44 |
| `LUT4` | 40 |
| `CARRY4` | 20 |
| `INV` | 16 |
| `MUXF7` | 7 |
| `FDSE` | 4 |
| `RAMB18E1` | 2 |
| `BUFG` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Spartan-7. Values below are approximate estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `-1`). Real timings and Fmax for `XC7S25-1CSGA225C` should be obtained in Xilinx ISE 14.7 / Vivado after Place & Route.

Estimation model: 7-series: LUT1–LUT6 0.16–0.26, CARRY4 0.38, MUXF7/8 0.30, INV 0.12; route 0.50; clk-to-Q 0.42; setup 0.25; speed grade multiplier 1.15. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

Note: BRAM primitives are excluded from the timing estimation graph — their internal delays and synchronous output are not modeled, paths through BRAM are not included in the estimate.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `skip_bits_cnt[0]` → `u_dbuff.datanxt[0]` (D) |
| Cells on path / of which LUT | 5 / 3 |
| Cell types on path | `LUT2 → CARRY4 → CARRY4 → LUT5 → LUT6` |
| Estimated period | 5.30 ns |
| Fmax estimate | **188.6 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `skip_bits_cnt[0]` → `u_dbuff.datanxt[0]` (D) | 5 | 3 | 5.30 | 188.6 |
| `skip_bits_cnt[0]` → `u_dbuff.datanxt[1]` (D) | 5 | 3 | 5.30 | 188.6 |
| `skip_bits_cnt[0]` → `u_dbuff.datanxt[2]` (D) | 5 | 3 | 5.30 | 188.6 |
| `skip_bits_cnt[0]` → `u_dbuff.datanxt[3]` (D) | 5 | 3 | 5.30 | 188.6 |
| `skip_bits_cnt[0]` → `u_dbuff.datanxt[4]` (D) | 5 | 3 | 5.30 | 188.6 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `rst` → `u_dbuff.state[1]` (D) | 1.87 | 2 / 2 |
| reg → out: `u_fsm.state[4]` → `busy` (out) | 1.33 | 1 / 1 |

Combinational cells in graph analysis: 350; processed: 345.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Xilinx ISE 14.7 / Vivado (EDIF)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_top.v src/gkeys/gkeys_dbuff.v src/gkeys/gkeys_fsm.v src/gkeys/gkeys_assembly.v src/bram/dport_ram_512x16.v src/bram/dport_ram_256x36.v; synth_xilinx -family xc7 -top gkeys_top -noiopad -edif tmp/gkeys_top_xc7.edif"
```
