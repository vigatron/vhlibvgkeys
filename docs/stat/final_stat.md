# FPGA Synthesis Statistics (`yosys`)

Generated: `scripts/stat/run_stat.py`, 2026-12-24 15:46

| Parameter | Value |
|---|---|
| Tool | Yosys 0.33 (git sha1 2584903a060) |
| Fmax estimate | `synth_stat_lib.py`, approximate (not STA) |
| Reports | `docs/stat/<chip>/<component>.md` |
| Coverage | 40 of 40 reports |

> **Note:** Fmax values are approximate estimates based on netlist logical structure (model `synth_stat_lib.py`), not STA. For Gowin and Efinix the model is preliminary/uncalibrated. Real timings should be obtained in the vendor tool after Place & Route.

## 1. TOP Module (gkeys_top) — Resources and Performance

Summary table for the top-level module: estimated Fmax, LUT count, and flip-flop count for all supported chips.

| Chip | LUT | LUT Total | LUT % | FF | FF Total | FF % | Fmax, MHz |
|---|---:|---:|---:|---:|---:|---:|---:|
| [`XC6SLX9-2TQG144C`](xc6slx9/gkeys_top.md) | 307 | 5720 | 5.4% | 237 | 11440 | 2.1% | 182.1 |
| [`XC6SLX16-2FTG256C`](xc6slx16/gkeys_top.md) | 307 | 9112 | 3.4% | 237 | 18224 | 1.3% | 182.1 |
| [`XC7S15-1FTGB196C`](xc7s15/gkeys_top.md) | 307 | 8000 | 3.8% | 237 | 16000 | 1.5% | 188.6 |
| [`XC7S25-1CSGA225C`](xc7s25/gkeys_top.md) | 307 | 14600 | 2.1% | 237 | 29200 | 0.8% | 188.6 |
| [`XC7A15T-2FGG484C`](xc7a15t/gkeys_top.md) | 307 | 10400 | 3.0% | 237 | 20800 | 1.1% | 216.9 |
| [`XC7A35T-2FGG484C`](xc7a35t/gkeys_top.md) | 307 | 20800 | 1.5% | 237 | 41600 | 0.6% | 216.9 |
| [`T8Q144C2`](t8/gkeys_top.md) | 493 | 7384 | 6.7% | 237 | 7384 | 3.2% | — |
| [`T20Q144C3`](t20/gkeys_top.md) | 493 | 19728 | 2.5% | 237 | 19728 | 1.2% | — |
| [`GW1N-LV9LQ144C6/I5`](gw1n-9/gkeys_top.md) | 692 | 8640 | 8.0% | 356 | 6480 | 5.5% | — |
| [`GW2A-LV18PG256C8/I7`](gw2a-18/gkeys_top.md) | 692 | 20736 | 3.3% | 356 | 15552 | 2.3% | — |

> Fmax cannot be measured reliably with yosys for non-Xilinx chips (Gowin, Efinix). The delay model is preliminary/uncalibrated. Real timings should be obtained in the vendor tool after P&R.

## 2. Other Components

Resource format: `% (used / capacity)`; BRAM in Kbit. For Efinix LUT — LE estimate = max(EFX_LUT4 + EFX_ADD, EFX_FF); DSP/multipliers not output by Yosys 0.33.

### gkeys_assembly

| Chip | LUT % | FF % | BRAM % | DSP % |
|---|---:|---:|---:|---:|
| [`XC6SLX9-2TQG144C`](xc6slx9/gkeys_assembly.md) | 0.7% (42/5720) | 0.7% (81/11440) | 0.0% (0/576 Kbit) | 0.0% (0/16) |
| [`XC6SLX16-2FTG256C`](xc6slx16/gkeys_assembly.md) | 0.5% (42/9112) | 0.4% (81/18224) | 0.0% (0/576 Kbit) | 0.0% (0/32) |
| [`XC7S15-1FTGB196C`](xc7s15/gkeys_assembly.md) | 0.5% (42/8000) | 0.5% (81/16000) | 0.0% (0/360 Kbit) | 0.0% (0/20) |
| [`XC7S25-1CSGA225C`](xc7s25/gkeys_assembly.md) | 0.3% (42/14600) | 0.3% (81/29200) | 0.0% (0/1620 Kbit) | 0.0% (0/80) |
| [`XC7A15T-2FGG484C`](xc7a15t/gkeys_assembly.md) | 0.4% (42/10400) | 0.4% (81/20800) | 0.0% (0/900 Kbit) | 0.0% (0/45) |
| [`XC7A35T-2FGG484C`](xc7a35t/gkeys_assembly.md) | 0.2% (42/20800) | 0.2% (81/41600) | 0.0% (0/1800 Kbit) | 0.0% (0/90) |
| [`T8Q144C2`](t8/gkeys_assembly.md) | 1.1% (81/7384) | 1.1% (81/7384) | 0.0% (0/122.88 Kbit) | 0.0% (0/8) |
| [`T20Q144C3`](t20/gkeys_assembly.md) | 0.4% (81/19728) | 0.4% (81/19728) | 0.0% (0/1044.48 Kbit) | 0.0% (0/36) |
| [`GW1N-LV9LQ144C6/I5`](gw1n-9/gkeys_assembly.md) | 1.2% (101/8640) | 1.2% (81/6480) | 0.0% (0/468 Kbit) | 0.0% (0/20) |
| [`GW2A-LV18PG256C8/I7`](gw2a-18/gkeys_assembly.md) | 0.5% (101/20736) | 0.5% (81/15552) | 0.0% (0/828 Kbit) | 0.0% (0/48) |

### gkeys_dbuff

| Chip | LUT % | FF % | BRAM % | DSP % |
|---|---:|---:|---:|---:|
| [`XC6SLX9-2TQG144C`](xc6slx9/gkeys_dbuff.md) | 2.5% (142/5720) | 0.7% (75/11440) | 0.0% (0/576 Kbit) | 0.0% (0/16) |
| [`XC6SLX16-2FTG256C`](xc6slx16/gkeys_dbuff.md) | 1.6% (142/9112) | 0.4% (75/18224) | 0.0% (0/576 Kbit) | 0.0% (0/32) |
| [`XC7S15-1FTGB196C`](xc7s15/gkeys_dbuff.md) | 1.8% (142/8000) | 0.5% (75/16000) | 0.0% (0/360 Kbit) | 0.0% (0/20) |
| [`XC7S25-1CSGA225C`](xc7s25/gkeys_dbuff.md) | 1.0% (142/14600) | 0.3% (75/29200) | 0.0% (0/1620 Kbit) | 0.0% (0/80) |
| [`XC7A15T-2FGG484C`](xc7a15t/gkeys_dbuff.md) | 1.4% (142/10400) | 0.4% (75/20800) | 0.0% (0/900 Kbit) | 0.0% (0/45) |
| [`XC7A35T-2FGG484C`](xc7a35t/gkeys_dbuff.md) | 0.7% (142/20800) | 0.2% (75/41600) | 0.0% (0/1800 Kbit) | 0.0% (0/90) |
| [`T8Q144C2`](t8/gkeys_dbuff.md) | 3.5% (258/7384) | 1.0% (75/7384) | 0.0% (0/122.88 Kbit) | 0.0% (0/8) |
| [`T20Q144C3`](t20/gkeys_dbuff.md) | 1.3% (258/19728) | 0.4% (75/19728) | 0.0% (0/1044.48 Kbit) | 0.0% (0/36) |
| [`GW1N-LV9LQ144C6/I5`](gw1n-9/gkeys_dbuff.md) | 3.7% (320/8640) | 1.2% (75/6480) | 0.0% (0/468 Kbit) | 0.0% (0/20) |
| [`GW2A-LV18PG256C8/I7`](gw2a-18/gkeys_dbuff.md) | 1.5% (320/20736) | 0.5% (75/15552) | 0.0% (0/828 Kbit) | 0.0% (0/48) |

### gkeys_fsm

| Chip | LUT % | FF % | BRAM % | DSP % |
|---|---:|---:|---:|---:|
| [`XC6SLX9-2TQG144C`](xc6slx9/gkeys_fsm.md) | 2.3% (131/5720) | 0.7% (81/11440) | 0.0% (0/576 Kbit) | 0.0% (0/16) |
| [`XC6SLX16-2FTG256C`](xc6slx16/gkeys_fsm.md) | 1.4% (131/9112) | 0.4% (81/18224) | 0.0% (0/576 Kbit) | 0.0% (0/32) |
| [`XC7S15-1FTGB196C`](xc7s15/gkeys_fsm.md) | 1.6% (131/8000) | 0.5% (81/16000) | 0.0% (0/360 Kbit) | 0.0% (0/20) |
| [`XC7S25-1CSGA225C`](xc7s25/gkeys_fsm.md) | 0.9% (131/14600) | 0.3% (81/29200) | 0.0% (0/1620 Kbit) | 0.0% (0/80) |
| [`XC7A15T-2FGG484C`](xc7a15t/gkeys_fsm.md) | 1.3% (131/10400) | 0.4% (81/20800) | 0.0% (0/900 Kbit) | 0.0% (0/45) |
| [`XC7A35T-2FGG484C`](xc7a35t/gkeys_fsm.md) | 0.6% (131/20800) | 0.2% (81/41600) | 0.0% (0/1800 Kbit) | 0.0% (0/90) |
| [`T8Q144C2`](t8/gkeys_fsm.md) | 2.6% (192/7384) | 1.1% (81/7384) | 0.0% (0/122.88 Kbit) | 0.0% (0/8) |
| [`T20Q144C3`](t20/gkeys_fsm.md) | 1.0% (192/19728) | 0.4% (81/19728) | 0.0% (0/1044.48 Kbit) | 0.0% (0/36) |
| [`GW1N-LV9LQ144C6/I5`](gw1n-9/gkeys_fsm.md) | 2.9% (248/8640) | 1.2% (81/6480) | 0.0% (0/468 Kbit) | 0.0% (0/20) |
| [`GW2A-LV18PG256C8/I7`](gw2a-18/gkeys_fsm.md) | 1.2% (248/20736) | 0.5% (81/15552) | 0.0% (0/828 Kbit) | 0.0% (0/48) |

## 3. Features

| Chip | Family | LUT | Registers (FF) | BRAM | DSP / MULT | Package / speed |
|---|---|---|---|---|---|---|
| [`XC6SLX9-2TQG144C`](xc6slx9/gkeys_top.md) | Xilinx Spartan-6 | 5 720 LUT6 | 11 440 FD* | 32×18 Kbit (576 Kbit) | 16 DSP48A1 | TQG144 / -2 |
| [`XC6SLX16-2FTG256C`](xc6slx16/gkeys_top.md) | Xilinx Spartan-6 | 9 112 LUT6 | 18 224 FD* | 32×18 Kbit (576 Kbit) | 32 DSP48A1 | FTG256 / -2 |
| [`XC7S15-1FTGB196C`](xc7s15/gkeys_top.md) | Xilinx Spartan-7 | 8 000 LUT6 | 16 000 FD* | 10×36 Kbit (360 Kbit) | 20 DSP48E1 | FTGB196 / -1 |
| [`XC7S25-1CSGA225C`](xc7s25/gkeys_top.md) | Xilinx Spartan-7 | 14 600 LUT6 | 29 200 FD* | 45×36 Kbit (1 620 Kbit) | 80 DSP48E1 | CSGA225 / -1 |
| [`XC7A15T-2FGG484C`](xc7a15t/gkeys_top.md) | Xilinx Artix-7 | 10 400 LUT6 | 20 800 FD* | 25×36 Kbit (900 Kbit) | 45 DSP48E1 | FGG484 / -2 |
| [`XC7A35T-2FGG484C`](xc7a35t/gkeys_top.md) | Xilinx Artix-7 | 20 800 LUT6 | 41 600 FD* | 50×36 Kbit (1 800 Kbit) | 90 DSP48E1 | FGG484 / -2 |
| [`T8Q144C2`](t8/gkeys_top.md) | Efinix Trion T8 | 7 384 LE/LUT4 | 7 384 EFX_FF (shared LE) | 24×5.12 Kbit (122.88 Kbit) | 8×18×18 | Q144 / C2 |
| [`T20Q144C3`](t20/gkeys_top.md) | Efinix Trion T20 | 19 728 LE/LUT4 | 19 728 EFX_FF (shared LE) | 204×5.12 Kbit (1 044.48 Kbit) | 36×18×18 | Q144 / C3 |
| [`GW1N-LV9LQ144C6/I5`](gw1n-9/gkeys_top.md) | Gowin GW1N-9 | 8 640 LUT4 | 6 480 DFF* | 26×18 Kbit (468 Kbit) | 20×18×18 | LQ144 / C6/I5 |
| [`GW2A-LV18PG256C8/I7`](gw2a-18/gkeys_top.md) | Gowin GW2A-18 | 20 736 LUT4 | 15 552 DFF* | 46×18 Kbit (828 Kbit) | 48×18×18 | PG256 / C8/I7 |

| Chip | Yosys flow | Features / limitations | P&R / STA |
|---|---|---|---|
| [`XC6SLX9-2TQG144C`](xc6slx9/gkeys_top.md) | `synth_xilinx -family xc6s -top <top> -noiopad` | BRAM in Yosys: RAMB8BWER = 0.5 block of 18 Kbit (9 Kbit); `-noiopad`; Fmax — approximate estimate, not STA | Xilinx ISE 14.7 / Vivado (EDIF) |
| [`XC6SLX16-2FTG256C`](xc6slx16/gkeys_top.md) | `synth_xilinx -family xc6s -top <top> -noiopad` | BRAM in Yosys: RAMB8BWER = 0.5 block of 18 Kbit (9 Kbit); `-noiopad`; Fmax — approximate estimate, not STA | Xilinx ISE 14.7 / Vivado (EDIF) |
| [`XC7S15-1FTGB196C`](xc7s15/gkeys_top.md) | `synth_xilinx -family xc7 -top <top> -noiopad` | LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; speed -1 (multiplier 1.15); Fmax — approximate estimate, not STA | Xilinx ISE 14.7 / Vivado (EDIF) |
| [`XC7S25-1CSGA225C`](xc7s25/gkeys_top.md) | `synth_xilinx -family xc7 -top <top> -noiopad` | LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; speed -1 (multiplier 1.15); Fmax — approximate estimate, not STA | Xilinx ISE 14.7 / Vivado (EDIF) |
| [`XC7A15T-2FGG484C`](xc7a15t/gkeys_top.md) | `synth_xilinx -family xc7 -top <top> -noiopad` | LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; Fmax — approximate estimate, not STA | Xilinx ISE 14.7 / Vivado (EDIF) |
| [`XC7A35T-2FGG484C`](xc7a35t/gkeys_top.md) | `synth_xilinx -family xc7 -top <top> -noiopad` | LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; Fmax — approximate estimate, not STA | Xilinx ISE 14.7 / Vivado (EDIF) |
| [`T8Q144C2`](t8/gkeys_top.md) | `synth_efinix -top <top>` | LE = EFX_LUT4/EFX_ADD + EFX_FF (shared LE); BRAM EFX_RAM_5K (5.12 Kbit); DSP not output by Yosys 0.33; Fmax model preliminary | Efinity (EDIF/JSON) |
| [`T20Q144C3`](t20/gkeys_top.md) | `synth_efinix -top <top>` | LE = EFX_LUT4/EFX_ADD + EFX_FF (shared LE); BRAM EFX_RAM_5K (5.12 Kbit); DSP not output by Yosys 0.33; speed C3, Fmax model preliminary | Efinity (EDIF/JSON) |
| [`GW1N-LV9LQ144C6/I5`](gw1n-9/gkeys_top.md) | `synth_gowin -top <top> -noiopads` | LUT4 = LUT1–LUT4 + ALU; MUX2_LUT* separate; BSRAM = DPX9/SDPX9/SPX9 (18 Kbit); synth_gowin experimental; Fmax model preliminary | Gowin EDA / nextpnr-gowin (Verilog/JSON) |
| [`GW2A-LV18PG256C8/I7`](gw2a-18/gkeys_top.md) | `synth_gowin -top <top> -noiopads` | LUT4 = LUT1–LUT4 + ALU; MUX2_LUT* separate; BSRAM = DPX9/SDPX9/SPX9 (18 Kbit); synth_gowin experimental; Fmax model preliminary | Gowin EDA / nextpnr-gowin (Verilog/JSON) |

Component reports are located in `docs/stat/<chip>/` folders; links to specific reports are in the tables above.
