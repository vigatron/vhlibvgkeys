# gkeys_fsm — synthesis statistics for `T20Q144C3`

Generated: `scripts/stat/stat_gkeys_fsm.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_fsm.v` |
| Top module | `gkeys_fsm` |
| Chip | `T20Q144C3` (Efinix Trion T20, `t20`) |
| Package / speed | Q144 / C3 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_efinix -top gkeys_fsm` |

Flow `synth_efinix` does not insert I/O buffers: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: GKeys parsing FSM logic is accounted for (fields, errors, statuses, gkeys_assembly commands); external gkeys_dbuff, gkeys_assembly and RAM are not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (EFX_LUT4) | 165 | 19728 | 0.8% |
| ADD (EFX_ADD) | 27 | — | — |
| LE (estimate max(LUT+ADD, FF)) | 192 | 19728 | 1.0% |
| Flip-flops (EFX_FF, shared LE) | 81 | 19728 | 0.4% |
| BRAM (EFX_RAM_5K, 5.12 Kbit) | 0 bl. (0 Kbit) | 204×5.12 Kbit (1 044.48 Kbit) | 0.0% |
| DSP/MULT (not output by Yosys 0.33) | 0 | 36 | 0.0% |

Note: EFX_LUT4 = 165, EFX_ADD = 27, EFX_FF = 81; LE estimate = max(LUT+ADD, FF) = 192. DSP/multipliers not output by Yosys 0.33.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `EFX_LUT4` | 165 |
| `EFX_FF` | 81 |
| `EFX_ADD` | 27 |
| `EFX_GBUFCE` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Trion T20. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C3`). Real timings and Fmax for `T20Q144C3` should be obtained in Efinity after Place & Route.

Estimation model: Efinix (preliminary): EFX_LUT4 0.34, EFX_ADD 0.50, INV 0.15; route 0.65; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1.1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `up_cur[0]` → `up_cur[7]` (D) |
| Cells on path / of which LUT | 9 / 1 |
| Cell types on path | `EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_LUT4` |
| Estimated period | 12.09 ns |
| Fmax estimate | **82.7 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `up_cur[0]` → `up_cur[7]` (D) | 9 | 1 | 12.09 | 82.7 |
| `keys_left[0]` → `keys_left[6]` (D) | 8 | 1 | 10.82 | 92.4 |
| `up_cur[0]` → `up_cur[6]` (D) | 8 | 1 | 10.82 | 92.4 |
| `reso[0]` → `asm_inbyte[0]` (D) | 8 | 4 | 10.30 | 97.1 |
| `reso[0]` → `asm_inbyte[1]` (D) | 8 | 4 | 10.30 | 97.1 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `databyte[5]` → `reso[3]` (D) | 5.39 | 4 / 0 |
| reg → out: `state[3]` → `busy` (out) | 2.73 | 2 / 2 |

Combinational cells in graph analysis: 192; processed: 188.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Efinity (EDIF/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_fsm.v; synth_efinix -top gkeys_fsm -edif tmp/gkeys_fsm_efinix.edif"
```

For the JSON flow you can use `-json tmp/gkeys_fsm_efinix.json`.
