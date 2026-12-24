# gkeys_top — synthesis statistics for `T20Q144C3`

Generated: `scripts/stat/stat_gkeys_top.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_top.v`, `src/gkeys/gkeys_dbuff.v`, `src/gkeys/gkeys_fsm.v`, `src/gkeys/gkeys_assembly.v`, `src/bram/dport_ram_512x16.v`, `src/bram/dport_ram_256x36.v` |
| Top module | `gkeys_top` |
| Chip | `T20Q144C3` (Efinix Trion T20, `t20`) |
| Package / speed | Q144 / C3 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_efinix -top gkeys_top` |

Flow `synth_efinix` does not insert I/O buffers: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_top` logic is accounted for together with `gkeys_dbuff`, `gkeys_fsm`, `gkeys_assembly`, `DPORT_RAM_512x16` (stream) and `DPORT_RAM_256x36` (key table).

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (EFX_LUT4) | 417 | 19728 | 2.1% |
| ADD (EFX_ADD) | 76 | — | — |
| LE (estimate max(LUT+ADD, FF)) | 493 | 19728 | 2.5% |
| Flip-flops (EFX_FF, shared LE) | 237 | 19728 | 1.2% |
| BRAM (EFX_RAM_5K, 5.12 Kbit) | 4 bl. (20.48 Kbit) | 204×5.12 Kbit (1 044.48 Kbit) | 2.0% |
| DSP/MULT (not output by Yosys 0.33) | 0 | 36 | 0.0% |

Note: EFX_LUT4 = 417, EFX_ADD = 76, EFX_FF = 237; LE estimate = max(LUT+ADD, FF) = 493. DSP/multipliers not output by Yosys 0.33.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `EFX_LUT4` | 417 |
| `EFX_FF` | 237 |
| `EFX_ADD` | 76 |
| `EFX_RAM_5K` | 4 |
| `EFX_GBUFCE` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Trion T20. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C3`). Real timings and Fmax for `T20Q144C3` should be obtained in Efinity after Place & Route.

Estimation model: Efinix (preliminary): EFX_LUT4 0.34, EFX_ADD 0.50, INV 0.15; route 0.65; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1.1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

Note: BRAM primitives are excluded from the timing estimation graph — their internal delays and synchronous output are not modeled, paths through BRAM are not included in the estimate.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `buf_addr[0]` → `u_dbuff.rd_next[9]` (D) |
| Cells on path / of which LUT | 10 / 0 |
| Cell types on path | `EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD` |
| Estimated period | 13.53 ns |
| Fmax estimate | **73.9 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `buf_addr[0]` → `u_dbuff.rd_next[9]` (D) | 10 | 0 | 13.53 | 73.9 |
| `skip_bits_cnt[0]` → `u_dbuff.databyte_q[0]` (D) | 10 | 5 | 12.65 | 79.1 |
| `skip_bits_cnt[0]` → `u_dbuff.databyte_q[1]` (D) | 10 | 5 | 12.65 | 79.1 |
| `buf_addr[0]` → `buf_addr[8]` (D) | 9 | 0 | 12.27 | 81.5 |
| `u_fsm.up_step[0]` → `u_fsm.up_cur[7]` (D) | 9 | 1 | 12.09 | 82.7 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `rst` → `u_dbuff.state[1]` (D) | 2.51 | 2 / 2 |
| reg → out: `u_fsm.state[4]` → `busy` (out) | 2.73 | 2 / 2 |

Combinational cells in graph analysis: 493; processed: 465.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Efinity (EDIF/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_top.v src/gkeys/gkeys_dbuff.v src/gkeys/gkeys_fsm.v src/gkeys/gkeys_assembly.v src/bram/dport_ram_512x16.v src/bram/dport_ram_256x36.v; synth_efinix -top gkeys_top -edif tmp/gkeys_top_efinix.edif"
```

For the JSON flow you can use `-json tmp/gkeys_top_efinix.json`.
