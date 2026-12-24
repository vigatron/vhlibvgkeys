#!/usr/bin/env python3
"""Каталог поддерживаемых FPGA для статистики синтеза (`yosys`).

Описание чипов, потоков синтеза, ёмкостей ресурсов и приближённых моделей
задержек. Используется `synth_stat_lib.py` и `run_stat.py`.
"""
from dataclasses import dataclass


@dataclass(frozen=True)
class Device:
    slug: str
    part: str
    vendor: str
    family: str
    arch: str
    package: str
    speed: str
    resources: dict
    timing: dict
    flow_template: str
    export_tool: str
    mapping_note: str
    fmax_supported: bool = True

    def flow_command(self, top):
        return self.flow_template.format(top=top)


TIMING_MODELS = {
    "xc6s": {
        "cell_delays": {
            "LUT1": 0.20,
            "LUT2": 0.22,
            "LUT3": 0.24,
            "LUT4": 0.25,
            "LUT5": 0.27,
            "LUT6": 0.30,
            "INV": 0.15,
            "MUXF7": 0.35,
            "MUXF8": 0.35,
            "CARRY4": 0.45,
        },
        "route_delay": 0.60,
        "clk_to_q": 0.50,
        "setup": 0.30,
        "description": (
            "Spartan-6: LUT1–LUT6 0.20–0.30, CARRY4 0.45, MUXF7/8 0.35, "
            "INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30"
        ),
    },
    "xc7": {
        "cell_delays": {
            "LUT1": 0.16,
            "LUT2": 0.18,
            "LUT3": 0.20,
            "LUT4": 0.22,
            "LUT5": 0.24,
            "LUT6": 0.26,
            "INV": 0.12,
            "MUXF7": 0.30,
            "MUXF8": 0.30,
            "CARRY4": 0.38,
        },
        "route_delay": 0.50,
        "clk_to_q": 0.42,
        "setup": 0.25,
        "description": (
            "7-series: LUT1–LUT6 0.16–0.26, CARRY4 0.38, MUXF7/8 0.30, "
            "INV 0.12; route 0.50; clk-to-Q 0.42; setup 0.25"
        ),
    },
    "gowin": {
        "cell_delays": {
            "LUT1": 0.25,
            "LUT2": 0.28,
            "LUT3": 0.31,
            "LUT4": 0.34,
            "ALU": 0.50,
            "MUX2_LUT5": 0.25,
            "MUX2_LUT6": 0.25,
            "MUX2_LUT7": 0.25,
            "MUX2_LUT8": 0.25,
            "INV": 0.15,
        },
        "route_delay": 0.60,
        "clk_to_q": 0.50,
        "setup": 0.30,
        "description": (
            "Gowin (preliminary): LUT1–LUT4 0.25–0.34, ALU 0.50, "
            "MUX2_LUT* 0.25, INV 0.15; route 0.60; clk-to-Q 0.50; setup 0.30"
        ),
    },
    "efinix": {
        "cell_delays": {
            "EFX_LUT4": 0.34,
            "EFX_ADD": 0.50,
            "INV": 0.15,
        },
        "route_delay": 0.65,
        "clk_to_q": 0.50,
        "setup": 0.30,
        "description": (
            "Efinix (preliminary): EFX_LUT4 0.34, EFX_ADD 0.50, INV 0.15; "
            "route 0.65; clk-to-Q 0.50; setup 0.30"
        ),
    },
}

FLOW_TEMPLATES = {
    "xc6s": "synth_xilinx -family xc6s -top {top} -noiopad",
    "xc7": "synth_xilinx -family xc7 -top {top} -noiopad",
    "gowin": "synth_gowin -top {top} -noiopads",
    "efinix": "synth_efinix -top {top}",
}


def _timing(arch, speed_factor):
    base = TIMING_MODELS[arch]
    result = dict(base)
    result["cell_delays"] = dict(base["cell_delays"])
    result["speed_factor"] = speed_factor
    return result


def _device(slug, part, vendor, family, arch, package, speed, resources,
            speed_factor, export_tool, mapping_note, fmax_supported=True):
    return Device(
        slug=slug,
        part=part,
        vendor=vendor,
        family=family,
        arch=arch,
        package=package,
        speed=speed,
        resources=resources,
        timing=_timing(arch, speed_factor),
        flow_template=FLOW_TEMPLATES[arch],
        export_tool=export_tool,
        mapping_note=mapping_note,
        fmax_supported=fmax_supported,
    )


DEVICES = [
    _device(
        slug="xc6slx9",
        part="XC6SLX9-2TQG144C",
        vendor="Xilinx",
        family="Spartan-6",
        arch="xc6s",
        package="TQG144",
        speed="-2",
        resources={
            "lut": 5720, "ff": 11440,
            "bram_kbit": 576.0, "bram_blocks": 32,
            "bram_block_kbit": 18.0, "bram_desc": "32×18 Kbit (576 Kbit)",
            "dsp": 16, "dsp_name": "DSP48A1",
            "lut_desc": "5 720 LUT6", "ff_desc": "11 440 FD*",
            "dsp_desc": "16 DSP48A1",
        },
        speed_factor=1.0,
        export_tool="Xilinx ISE 14.7 / Vivado (EDIF)",
        mapping_note=(
            "BRAM in Yosys: RAMB8BWER = 0.5 block of 18 Kbit (9 Kbit); "
            "`-noiopad`; Fmax — approximate estimate, not STA"
        ),
    ),
    _device(
        slug="xc6slx16",
        part="XC6SLX16-2FTG256C",
        vendor="Xilinx",
        family="Spartan-6",
        arch="xc6s",
        package="FTG256",
        speed="-2",
        resources={
            "lut": 9112, "ff": 18224,
            "bram_kbit": 576.0, "bram_blocks": 32,
            "bram_block_kbit": 18.0, "bram_desc": "32×18 Kbit (576 Kbit)",
            "dsp": 32, "dsp_name": "DSP48A1",
            "lut_desc": "9 112 LUT6", "ff_desc": "18 224 FD*",
            "dsp_desc": "32 DSP48A1",
        },
        speed_factor=1.0,
        export_tool="Xilinx ISE 14.7 / Vivado (EDIF)",
        mapping_note=(
            "BRAM in Yosys: RAMB8BWER = 0.5 block of 18 Kbit (9 Kbit); "
            "`-noiopad`; Fmax — approximate estimate, not STA"
        ),
    ),
    _device(
        slug="xc7s15",
        part="XC7S15-1FTGB196C",
        vendor="Xilinx",
        family="Spartan-7",
        arch="xc7",
        package="FTGB196",
        speed="-1",
        resources={
            "lut": 8000, "ff": 16000,
            "bram_kbit": 360.0, "bram_blocks": 10,
            "bram_block_kbit": 36.0, "bram_desc": "10×36 Kbit (360 Kbit)",
            "dsp": 20, "dsp_name": "DSP48E1",
            "lut_desc": "8 000 LUT6", "ff_desc": "16 000 FD*",
            "dsp_desc": "20 DSP48E1",
        },
        speed_factor=1.15,
        export_tool="Xilinx ISE 14.7 / Vivado (EDIF)",
        mapping_note=(
            "LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; "
            "speed -1 (multiplier 1.15); Fmax — approximate estimate, not STA"
        ),
    ),
    _device(
        slug="xc7s25",
        part="XC7S25-1CSGA225C",
        vendor="Xilinx",
        family="Spartan-7",
        arch="xc7",
        package="CSGA225",
        speed="-1",
        resources={
            "lut": 14600, "ff": 29200,
            "bram_kbit": 1620.0, "bram_blocks": 45,
            "bram_block_kbit": 36.0, "bram_desc": "45×36 Kbit (1 620 Kbit)",
            "dsp": 80, "dsp_name": "DSP48E1",
            "lut_desc": "14 600 LUT6", "ff_desc": "29 200 FD*",
            "dsp_desc": "80 DSP48E1",
        },
        speed_factor=1.15,
        export_tool="Xilinx ISE 14.7 / Vivado (EDIF)",
        mapping_note=(
            "LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; "
            "speed -1 (multiplier 1.15); Fmax — approximate estimate, not STA"
        ),
    ),
    _device(
        slug="xc7a15t",
        part="XC7A15T-2FGG484C",
        vendor="Xilinx",
        family="Artix-7",
        arch="xc7",
        package="FGG484",
        speed="-2",
        resources={
            "lut": 10400, "ff": 20800,
            "bram_kbit": 900.0, "bram_blocks": 25,
            "bram_block_kbit": 36.0, "bram_desc": "25×36 Kbit (900 Kbit)",
            "dsp": 45, "dsp_name": "DSP48E1",
            "lut_desc": "10 400 LUT6", "ff_desc": "20 800 FD*",
            "dsp_desc": "45 DSP48E1",
        },
        speed_factor=1.0,
        export_tool="Xilinx ISE 14.7 / Vivado (EDIF)",
        mapping_note=(
            "LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; "
            "Fmax — approximate estimate, not STA"
        ),
    ),
    _device(
        slug="xc7a35t",
        part="XC7A35T-2FGG484C",
        vendor="Xilinx",
        family="Artix-7",
        arch="xc7",
        package="FGG484",
        speed="-2",
        resources={
            "lut": 20800, "ff": 41600,
            "bram_kbit": 1800.0, "bram_blocks": 50,
            "bram_block_kbit": 36.0, "bram_desc": "50×36 Kbit (1 800 Kbit)",
            "dsp": 90, "dsp_name": "DSP48E1",
            "lut_desc": "20 800 LUT6", "ff_desc": "41 600 FD*",
            "dsp_desc": "90 DSP48E1",
        },
        speed_factor=1.0,
        export_tool="Xilinx ISE 14.7 / Vivado (EDIF)",
        mapping_note=(
            "LUT6/CARRY4; BRAM: RAMB18E1/RAMB36E1; `-noiopad`; "
            "Fmax — approximate estimate, not STA"
        ),
    ),
    _device(
        slug="t8",
        part="T8Q144C2",
        vendor="Efinix",
        family="Trion T8",
        arch="efinix",
        package="Q144",
        speed="C2",
        resources={
            "lut": 7384, "ff": 7384,
            "bram_kbit": 122.88, "bram_blocks": 24,
            "bram_block_kbit": 5.12, "bram_desc": "24×5.12 Kbit (122.88 Kbit)",
            "dsp": 8, "dsp_name": "18×18 MULT",
            "lut_desc": "7 384 LE/LUT4", "ff_desc": "7 384 EFX_FF (shared LE)",
            "dsp_desc": "8×18×18",
        },
        speed_factor=1.0,
        export_tool="Efinity (EDIF/JSON)",
        mapping_note=(
            "LE = EFX_LUT4/EFX_ADD + EFX_FF (shared LE); BRAM EFX_RAM_5K "
            "(5.12 Kbit); DSP not output by Yosys 0.33; Fmax model preliminary"
        ),
        fmax_supported=False,
    ),
    _device(
        slug="t20",
        part="T20Q144C3",
        vendor="Efinix",
        family="Trion T20",
        arch="efinix",
        package="Q144",
        speed="C3",
        resources={
            "lut": 19728, "ff": 19728,
            "bram_kbit": 1044.48, "bram_blocks": 204,
            "bram_block_kbit": 5.12, "bram_desc": "204×5.12 Kbit (1 044.48 Kbit)",
            "dsp": 36, "dsp_name": "18×18 MULT",
            "lut_desc": "19 728 LE/LUT4", "ff_desc": "19 728 EFX_FF (shared LE)",
            "dsp_desc": "36×18×18",
        },
        speed_factor=1.1,
        export_tool="Efinity (EDIF/JSON)",
        mapping_note=(
            "LE = EFX_LUT4/EFX_ADD + EFX_FF (shared LE); BRAM EFX_RAM_5K "
            "(5.12 Kbit); DSP not output by Yosys 0.33; speed C3, Fmax model preliminary"
        ),
        fmax_supported=False,
    ),
    _device(
        slug="gw1n-9",
        part="GW1N-LV9LQ144C6/I5",
        vendor="Gowin",
        family="GW1N-9",
        arch="gowin",
        package="LQ144",
        speed="C6/I5",
        resources={
            "lut": 8640, "ff": 6480,
            "bram_kbit": 468.0, "bram_blocks": 26,
            "bram_block_kbit": 18.0, "bram_desc": "26×18 Kbit (468 Kbit)",
            "dsp": 20, "dsp_name": "18×18 MULT",
            "lut_desc": "8 640 LUT4", "ff_desc": "6 480 DFF*",
            "dsp_desc": "20×18×18",
        },
        speed_factor=1.0,
        export_tool="Gowin EDA / nextpnr-gowin (Verilog/JSON)",
        mapping_note=(
            "LUT4 = LUT1–LUT4 + ALU; MUX2_LUT* separate; BSRAM = DPX9/SDPX9/"
            "SPX9 (18 Kbit); synth_gowin experimental; Fmax model preliminary"
        ),
        fmax_supported=False,
    ),
    _device(
        slug="gw2a-18",
        part="GW2A-LV18PG256C8/I7",
        vendor="Gowin",
        family="GW2A-18",
        arch="gowin",
        package="PG256",
        speed="C8/I7",
        resources={
            "lut": 20736, "ff": 15552,
            "bram_kbit": 828.0, "bram_blocks": 46,
            "bram_block_kbit": 18.0, "bram_desc": "46×18 Kbit (828 Kbit)",
            "dsp": 48, "dsp_name": "18×18 MULT",
            "lut_desc": "20 736 LUT4", "ff_desc": "15 552 DFF*",
            "dsp_desc": "48×18×18",
        },
        speed_factor=1.0,
        export_tool="Gowin EDA / nextpnr-gowin (Verilog/JSON)",
        mapping_note=(
            "LUT4 = LUT1–LUT4 + ALU; MUX2_LUT* separate; BSRAM = DPX9/SDPX9/"
            "SPX9 (18 Kbit); synth_gowin experimental; Fmax model preliminary"
        ),
        fmax_supported=False,
    ),
]

DEVICE_BY_SLUG = {d.slug: d for d in DEVICES}
