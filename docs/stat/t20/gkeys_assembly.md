# gkeys_assembly — synthesis statistics for `T20Q144C3`

Generated: `scripts/stat/stat_gkeys_assembly.py`, 2026-12-24 15:33

| Parameter | Value |
|---|---|
| Source | `src/gkeys/gkeys_assembly.v` |
| Top module | `gkeys_assembly` |
| Chip | `T20Q144C3` (Efinix Trion T20, `t20`) |
| Package / speed | Q144 / C3 |
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Synthesis | `synth_efinix -top gkeys_assembly` |

Flow `synth_efinix` does not insert I/O buffers: only internal logic is considered (no I/O buffers and PLL/DCM).

Note: `gkeys_assembly` logic is accounted for (key field assembly, masking of unused bytes, address counter); external `DPORT_RAM_256x36` is not part of the module.

## Resources

| Resource | Count | Capacity | Utilization |
|---|---:|---:|---:|
| LUT4 (EFX_LUT4) | 57 | 19728 | 0.3% |
| ADD (EFX_ADD) | 7 | — | — |
| LE (estimate max(LUT+ADD, FF)) | 81 | 19728 | 0.4% |
| Flip-flops (EFX_FF, shared LE) | 81 | 19728 | 0.4% |
| BRAM (EFX_RAM_5K, 5.12 Kbit) | 0 bl. (0 Kbit) | 204×5.12 Kbit (1 044.48 Kbit) | 0.0% |
| DSP/MULT (not output by Yosys 0.33) | 0 | 36 | 0.0% |

Note: EFX_LUT4 = 57, EFX_ADD = 7, EFX_FF = 81; LE estimate = max(LUT+ADD, FF) = 81. DSP/multipliers not output by Yosys 0.33.

### Cell type breakdown

| Cell type | Count |
|---|---:|
| `EFX_FF` | 81 |
| `EFX_LUT4` | 57 |
| `EFX_ADD` | 7 |
| `EFX_GBUFCE` | 1 |

## Timing and Fmax estimate

> **Note:** Yosys does not perform static timing analysis (STA) and does not contain a vendor timing model for Trion T20. Values below are preliminary/uncalibrated estimate based on netlist logical structure (model `synth_stat_lib.py`, speed grade `C3`). Real timings and Fmax for `T20Q144C3` should be obtained in Efinity after Place & Route.

Estimation model: Efinix (preliminary): EFX_LUT4 0.34, EFX_ADD 0.50, INV 0.15; route 0.65; clk-to-Q 0.50; setup 0.30; speed grade multiplier 1.1. Estimation tool: Yosys 0.33 (git sha1 2584903a060) + `synth_stat_lib.py` (approximate estimate, not STA).

For this family the delay model is preliminary (uncalibrated): use Fmax only for relative estimation.

| Indicator | Value |
|---|---|
| Longest reg → reg path | `key_idx[0]` → `key_idx[5]` (D) |
| Cells on path / of which LUT | 6 / 0 |
| Cell types on path | `EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD → EFX_ADD` |
| Estimated period | 8.47 ns |
| Fmax estimate | **118.1 MHz** |

### Top reg → reg paths

| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |
|---|---:|---:|---:|---:|
| `key_idx[0]` → `key_idx[5]` (D) | 6 | 0 | 8.47 | 118.1 |
| `key_idx[0]` → `key_idx[4]` (D) | 5 | 0 | 7.21 | 138.8 |
| `key_idx[0]` → `key_idx[3]` (D) | 4 | 0 | 5.94 | 168.4 |
| `key_idx[0]` → `key_idx[2]` (D) | 3 | 0 | 4.68 | 213.9 |
| `key_idx[0]` → `key_idx[1]` (D) | 2 | 0 | 3.41 | 293.3 |

| Other worst path | Estimate, ns | Cells / LUT |
|---|---:|---:|
| in → reg: `intype[0]` → `out1[0]` (D) | 3.60 | 3 / 3 |
| reg → out: `outL[0]` → `outL[0]` (out) | 0.55 | 0 / 0 |

Combinational cells in graph analysis: 64; processed: 63.

The estimate does not account for real placement, routing, fanout, clock skew, and I/O delays; actual Fmax in the vendor tool may differ significantly.

### Export for Efinity (EDIF/JSON)

```bash
yosys -p "read_verilog -noautowire -icells src/gkeys/gkeys_assembly.v; synth_efinix -top gkeys_assembly -edif tmp/gkeys_assembly_efinix.edif"
```

For the JSON flow you can use `-json tmp/gkeys_assembly_efinix.json`.
