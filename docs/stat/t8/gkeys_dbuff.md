# gkeys_dbuff — synthesis statistics for `T8Q144C2`

Generated: `scripts/stat/stat_gkeys_dbuff.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_dbuff.v` |
| Top module | `gkeys_dbuff` |
| Chip | `T8Q144C2` (Efinix Trion T8, `t8`) |
| Package / speed | Q144 / C2 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_efinix -top gkeys_dbuff` |

Flow `synth_efinix` does not insert I/O buffers: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_dbuff` logic is accounted for (bit window, preload, and cursor control); external `DPORT_RAM_512x16` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (EFX_LUT4) | 216 | 7384 | 2.9% |
| ADD (EFX_ADD) | 42 | — | — |
| LE (estimate max(LUT+ADD, FF)) | 258 | 7384 | 3.5% |
| Flip-flops (EFX_FF, shared LE) | 75 | 7384 | 1.0% |
| BRAM (EFX_RAM_5K, 5.12 Kbit) | 0 bl. (0 Kbit) | 24×5.12 Kbit (122.88 Kbit) | 0.0% |
| DSP/MULT (not output by Yosys 0.33) | 0 | 8 | 0.0% |

Note: EFX_LUT4 = 216, EFX_ADD = 42, EFX_FF = 75; LE estimate = max(LUT+ADD, FF) = 258. DSP/multipliers not output by Yosys 0.33.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `EFX_LUT4` | 216 |
| `EFX_FF` | 75 |
| `EFX_ADD` | 42 |
| `EFX_GBUFCE` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Trion T8. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C2`). Real timings and Fmax for `T8Q144C2` should be obtained in Efinity after Place & Route.

Estimation model: Efinix (preliminary): EFX_LUT4 0.34, EFX_ADD 0.50, INV 0.15; route 0.65; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `addr_b[0]` → `rd_next[9]` (D) |
| Cells on path / of which LUT | 10 / 0 |
| Cell types on path | `EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD` |
| Estimated period | 12.30 ns |
| Fmax estimate | **81.3 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `addr_b[0]` → `rd_next[9]` (D) | 10 | 0 | 12.30 | 81.3 |
| `addr_b[0]` → `addr_b[8]` (D) | 9 | 0 | 11.15 | 89.7 |
| `addr_b[0]` → `addr_b[7]` (D) | 8 | 0 | 10.00 | 100.0 |
| `addr_b[0]` → `addr_b[6]` (D) | 7 | 0 | 8.85 | 113.0 |
| `bitptr[0]` → `datacur[0]` (CE) | 7 | 2 | 8.53 | 117.2 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `skip_bits_cnt[0]` → `databyte_q[0]` (D) | 11.00 | 10 / 5 |
| reg → out: `state[0]` → `re_b` (out) | 3.47 | 3 / 3 |

Combinational cells in graph analysis: 258; processed: 252.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Efinity (EDIF/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_dbuff.v; synth_efinix -top gkeys_dbuff -edif tmp/gkeys_dbuff_efinix.edif"
```

For the JSON flow you can use `-json tmp/gkeys_dbuff_efinix.json`.
