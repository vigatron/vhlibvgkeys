#!/usr/bin/env python3
"""Общее ядро генерации статистики синтеза компонентов для FPGA (`yosys`).

Используется общим runner `scripts/stat/run_stat.py` и тонкими скриптами-
обёртками `scripts/stat/stat_gkeys_*.py`. Нативный Yosys с `yosys-abc`
обязателен (YoWASP/wasm не подходит: встроенный ABC падает на technology
mapping). Отчёты — `docs/stat/<chip>/<component>.md` и сводный
`docs/stat/final_stat.md`; правила — `ai/rules/statistic.md`.

Поток для каждого семейства:
  * read_verilog для одного или нескольких исходников;
  * hierarchy + flatten, затем synth_xilinx / synth_gowin / synth_efinix;
  * stat -json — число LUT/FF/CARRY/BRAM/DSP и разбивка по ячейкам;
  * приближённая оценка таймингов по JSON-netlist (не STA; BRAM и глобальные
    буферы исключены из графа таймингов).
"""
import argparse
import collections
from dataclasses import dataclass
import datetime
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

LUT_TYPES_XILINX = ("LUT1", "LUT2", "LUT3", "LUT4", "LUT5", "LUT6")
LUT_TYPES_GOWIN = ("LUT1", "LUT2", "LUT3", "LUT4")
GOWIN_BRAM_TYPES = ("SP", "SPX9", "SDP", "SDPX9", "DP", "DPX9")


@dataclass(frozen=True)
class StatProfile:
    component: str
    script: str
    src: object  # str или tuple/list строк с Verilog-исходниками
    top: str
    description: str
    note: str = ""


def profile_srcs(profile):
    if isinstance(profile.src, str):
        return (profile.src,)
    return tuple(profile.src)


def is_ff_type(ctype, arch):
    if arch in ("xc6s", "xc7"):
        return ctype.startswith("FD")
    if arch == "gowin":
        return ctype.startswith("DFF")
    if arch == "efinix":
        return ctype == "EFX_FF"
    return False


def is_lut_type(ctype, arch):
    if arch in ("xc6s", "xc7"):
        return ctype in LUT_TYPES_XILINX
    if arch == "gowin":
        return ctype in LUT_TYPES_GOWIN
    if arch == "efinix":
        return ctype == "EFX_LUT4"
    return False


def is_bram_type(ctype, arch):
    if arch in ("xc6s", "xc7"):
        return ctype.startswith("RAMB")
    if arch == "gowin":
        return ctype in GOWIN_BRAM_TYPES
    if arch == "efinix":
        return ctype == "EFX_RAM_5K"
    return False


def is_global_buf_type(ctype, arch):
    if arch in ("xc6s", "xc7"):
        return ctype.startswith("BUFG") or ctype.startswith("BUFH")
    if arch == "gowin":
        return ctype.startswith("BUFG")
    if arch == "efinix":
        return ctype == "EFX_GBUFCE"
    return False


def run_yosys(yosys, script, log_path):
    proc = subprocess.run(
        [yosys, "-p", script],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    with open(log_path, "w", encoding="utf-8") as f:
        f.write(proc.stdout)
    if proc.returncode != 0:
        tail = "\n".join(proc.stdout.splitlines()[-30:])
        raise RuntimeError(f"yosys завершился с кодом {proc.returncode}:\n{tail}")
    # Wasm-версия при падении ABC молча обрывает лог и возвращает 0.
    if "End of script." not in proc.stdout:
        tail = "\n".join(proc.stdout.splitlines()[-30:])
        raise RuntimeError(
            "yosys завершился без 'End of script.' — вероятно, ABC недоступен "
            f"или оборван (нужен нативный yosys + yosys-abc):\n{tail}"
        )


def prepare_yosys(yosys_arg):
    yosys = shutil.which(yosys_arg) or (
        yosys_arg if os.path.exists(yosys_arg) else None
    )
    if not yosys:
        sys.exit(
            f"Ошибка: yosys не найден ({yosys_arg}). "
            "Установите нативный yosys + yosys-abc."
        )
    if "wasm" in yosys.lower() or "yowasp" in yosys.lower():
        sys.exit(
            "Ошибка: найден YoWASP wasm yosys, в нём не работает ABC. "
            "Нужен нативный yosys + yosys-abc."
        )
    abc_sibling = os.path.join(os.path.dirname(os.path.realpath(yosys)), "yosys-abc")
    if not (os.path.exists(abc_sibling) or shutil.which("yosys-abc")):
        sys.exit("Ошибка: yosys-abc не найден. Установите пакет yosys-abc.")
    version = subprocess.run(
        [yosys, "-V"],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        cwd=ROOT,
    ).stdout.strip()
    return yosys, version


def synthesize(profile, device, yosys, version, keep_temp=False):
    """Синтез профиля под семейство device.arch (netlist + stat)."""
    srcs = profile_srcs(profile)
    stat_cmd = "stat -json -tech xilinx" if device.arch in ("xc6s", "xc7") else "stat -json"
    tmp_root = os.path.join(ROOT, "tmp")
    os.makedirs(tmp_root, exist_ok=True)
    tmpdir = tempfile.mkdtemp(
        prefix=f"stat_{device.slug}_{profile.top}_", dir=tmp_root
    )
    log_path = os.path.join(tmpdir, "yosys.log")
    stat_path = os.path.join(tmpdir, "stat.json")
    net_path = os.path.join(tmpdir, "net.json")
    try:
        script = (
            f"read_verilog -noautowire -icells {' '.join(srcs)}\n"
            f"hierarchy -check -top {profile.top}\n"
            f"flatten\n"
            f"{device.flow_command(profile.top)}\n"
            f"tee -o {stat_path} {stat_cmd}\n"
            f"write_json {net_path}\n"
        )
        run_yosys(yosys, script, log_path)

        with open(stat_path, encoding="utf-8") as f:
            stat_data = json.load(f)
        module_stat = None
        for key, value in stat_data["modules"].items():
            if key.lstrip("\\") == profile.top:
                module_stat = value
                break
        if module_stat is None:
            sys.exit(f"Ошибка: модуль {profile.top} не найден в stat.json")

        counts = module_stat.get("num_cells_by_type", {})
        with open(net_path, encoding="utf-8") as f:
            net = json.load(f)
        return {
            "version": version,
            "counts": counts,
            "module_stat": module_stat,
            "net": net,
            "temp_dir": tmpdir if keep_temp else None,
        }
    finally:
        if not keep_temp:
            shutil.rmtree(tmpdir, ignore_errors=True)


def reverse_netnames(net, top):
    """bit -> человекочитаемое имя публичной сети."""
    names = {}
    # write_json пишет и библиотечные blackbox-модули; нужен только top.
    module = net["modules"].get(top)
    if module is None:
        for key, value in net["modules"].items():
            if key.lstrip("\\") == top:
                module = value
                break
    if module is None:
        raise RuntimeError(f"модуль {top} не найден в netlist JSON")
    for name, item in module.get("netnames", {}).items():
        if item.get("hide_name"):
            continue
        bits = item.get("bits", [])
        for i, bit in enumerate(bits):
            if not isinstance(bit, int):
                continue
            disp = f"{name}[{i}]" if len(bits) > 1 else name
            if bit not in names or len(disp) < len(names[bit]):
                names[bit] = disp
    return module, names


def analyze_timing(net, top, device):
    """Приближённая оценка максимальной частоты по netlist (не STA)."""
    module, bit_names = reverse_netnames(net, top)
    cells = module["cells"]
    ports = module["ports"]
    arch = device.arch
    tm = device.timing
    speed_factor = tm.get("speed_factor", 1.0)
    route_delay = tm["route_delay"] * speed_factor
    clk_to_q = tm["clk_to_q"] * speed_factor
    setup_ns = tm["setup"] * speed_factor

    driver = {}
    comb_cells = {}
    ff_cells = {}

    for pname, port in ports.items():
        if port["direction"] == "input":
            for bit in port["bits"]:
                if isinstance(bit, int):
                    driver[bit] = ("in", pname)

    for cname, cell in cells.items():
        ctype = cell["type"]
        directions = cell.get("port_directions") or {}
        excluded = is_bram_type(ctype, arch) or is_global_buf_type(ctype, arch)
        if is_ff_type(ctype, arch):
            ff_cells[cname] = cell
        elif excluded:
            # RAMB/BSRAM/EFX_RAM_5K и глобальные буферы исключаются из
            # графа оценки таймингов: их задержки не моделируются.
            pass
        else:
            comb_cells[cname] = cell
        if directions and not excluded:
            for pname, direction in directions.items():
                if direction != "output":
                    continue
                for bit in cell["connections"].get(pname, []):
                    if isinstance(bit, int):
                        if is_ff_type(ctype, arch):
                            driver[bit] = ("ff", cname)
                        else:
                            driver[bit] = ("cell", cname)

    # Комбинационный граф: ячейка -> зависимые ячейки.
    cell_inputs = {}
    dependents = collections.defaultdict(list)
    indeg = {}
    for cname, cell in comb_cells.items():
        directions = cell.get("port_directions") or {}
        ins = []
        deps = set()
        for pname, direction in directions.items():
            if direction != "input":
                continue
            for bit in cell["connections"].get(pname, []):
                if not isinstance(bit, int):
                    continue
                ins.append(bit)
                drv = driver.get(bit)
                if drv and drv[0] == "cell":
                    deps.add(drv[1])
        cell_inputs[cname] = ins
        indeg[cname] = len(deps)
        for dep in deps:
            dependents[dep].append(cname)

    def source_name(bit, fallback):
        return bit_names.get(bit, fallback)

    # state = (arrival_ns, cells_count, lut_count, source_kind, source_name,
    #          source_bit, path_types)
    cell_state = {}
    queue = collections.deque(n for n, v in indeg.items() if v == 0)
    while queue:
        cname = queue.popleft()
        cell = comb_cells[cname]
        ctype = cell["type"]
        best = None
        for bit in cell_inputs[cname]:
            drv = driver.get(bit)
            if not drv:
                continue
            if drv[0] == "ff":
                cand = (clk_to_q, 0, 0, "reg",
                        source_name(bit, f"FF {drv[1]}.Q"), bit, ())
            elif drv[0] == "in":
                cand = (0.0, 0, 0, "in",
                        source_name(bit, f"in {drv[1]}"), bit, ())
            elif drv[0] == "cell":
                cand = cell_state.get(drv[1])
                if cand is None:
                    continue
            else:
                continue
            if best is None or cand[0] > best[0]:
                best = cand
        if best is None:
            cell_state[cname] = None
        else:
            delay = tm["cell_delays"].get(ctype, 0.25) * speed_factor + route_delay
            cell_state[cname] = (
                best[0] + delay,
                best[1] + 1,
                best[2] + (1 if is_lut_type(ctype, arch) else 0),
                best[3],
                best[4],
                best[5],
                best[6] + (ctype,),
            )
        for dep in dependents[cname]:
            indeg[dep] -= 1
            if indeg[dep] == 0:
                queue.append(dep)

    def arrival_for_bit(bit):
        drv = driver.get(bit)
        if not drv:
            return None
        if drv[0] == "ff":
            return (clk_to_q, 0, 0, "reg",
                    source_name(bit, f"FF {drv[1]}.Q"), bit, ())
        if drv[0] == "in":
            return (0.0, 0, 0, "in",
                    source_name(bit, f"in {drv[1]}"), bit, ())
        if drv[0] == "cell":
            return cell_state.get(drv[1])
        return None

    endpoints = []

    def add_endpoint(state, dest_name, dest_pin, is_ff):
        arr, cells_n, lut_n, kind, src_name, src_bit, path = state
        total = arr + (setup_ns if is_ff else 0.0)
        endpoints.append({
            "total_ns": total,
            "comb_arrival_ns": arr,
            "cells": cells_n,
            "luts": lut_n,
            "source_kind": kind,
            "source": src_name,
            "source_bit": src_bit,
            "dest": dest_name,
            "dest_pin": dest_pin,
            "is_ff_dest": is_ff,
            "path": list(path),
        })

    # Имя триггера-приёмника по публичному имени его выхода Q.
    ff_names = {}
    for cname, cell in ff_cells.items():
        qbits = cell["connections"].get("Q", [])
        ff_names[cname] = next(
            (bit_names[b] for b in qbits if isinstance(b, int) and b in bit_names),
            f"FF {cname}",
        )

    for cname, cell in ff_cells.items():
        directions = cell.get("port_directions") or {}
        for pname, direction in directions.items():
            if direction != "input" or pname in ("C", "CLK"):
                continue
            for bit in cell["connections"].get(pname, []):
                if not isinstance(bit, int):
                    continue
                state = arrival_for_bit(bit)
                if state is None:
                    continue
                add_endpoint(state, ff_names[cname], pname, True)

    for pname, port in ports.items():
        if port["direction"] != "output":
            continue
        bits = port["bits"]
        for i, bit in enumerate(bits):
            if not isinstance(bit, int):
                continue
            state = arrival_for_bit(bit)
            if state is None:
                continue
            dest = f"{pname}[{i}]" if len(bits) > 1 else pname
            add_endpoint(state, dest, "out", False)

    def best(predicate):
        candidates = [e for e in endpoints if predicate(e)]
        if not candidates:
            return None
        return max(candidates, key=lambda e: e["total_ns"])

    def is_reg_dest(e):
        return e["is_ff_dest"] and e["source_kind"] == "reg"

    reg2reg_all = sorted(
        [e for e in endpoints if is_reg_dest(e)],
        key=lambda e: -e["total_ns"],
    )

    return {
        "comb_cells": len(comb_cells),
        "processed_comb_cells": sum(
            1 for n in comb_cells if cell_state.get(n) is not None
        ),
        "best_reg2reg": reg2reg_all[0] if reg2reg_all else None,
        "top_reg2reg": reg2reg_all[:5],
        "best_in2reg": best(
            lambda e: e["is_ff_dest"] and e["source_kind"] == "in"
        ),
        "best_reg2out": best(
            lambda e: not e["is_ff_dest"] and e["source_kind"] == "reg"
        ),
    }


def summarize_resources(device, counts, module_stat=None):
    arch = device.arch
    res = device.resources
    counts = counts or {}
    extra = {}

    if arch in ("xc6s", "xc7"):
        luts = sum(counts.get(t, 0) for t in LUT_TYPES_XILINX)
        ff = sum(v for k, v in counts.items() if is_ff_type(k, arch))
        carry = counts.get("CARRY4", 0)
        muxf = sum(v for k, v in counts.items() if k.startswith("MUXF"))
        bram_weights = {
            "RAMB8BWER": 9.0,
            "RAMB16BWER": 18.0,
            "RAMB18E1": 18.0,
            "RAMB36E1": 36.0,
            "RAMB18E2": 18.0,
            "RAMB36E2": 36.0,
        }
        bram_prim = 0
        bram_kbit = 0.0
        for k, v in counts.items():
            if is_bram_type(k, arch):
                bram_prim += v
                bram_kbit += v * bram_weights.get(k, 18.0)
        dsp = sum(v for k, v in counts.items() if k.startswith("DSP"))
        extra.update({"carry": carry, "muxf": muxf})
    elif arch == "gowin":
        lut_basic = sum(counts.get(t, 0) for t in LUT_TYPES_GOWIN)
        alu = counts.get("ALU", 0)
        luts = lut_basic + alu
        muxwide = sum(v for k, v in counts.items() if k.startswith("MUX2_LUT"))
        ff = sum(v for k, v in counts.items() if is_ff_type(k, arch))
        bram_prim = sum(counts.get(t, 0) for t in GOWIN_BRAM_TYPES)
        bram_kbit = bram_prim * res.get("bram_block_kbit", 18.0)
        dsp = sum(
            v for k, v in counts.items()
            if k.startswith("MULT") or k.startswith("DSP")
        )
        extra.update({
            "lut_basic": lut_basic,
            "alu": alu,
            "muxwide": muxwide,
        })
    elif arch == "efinix":
        lut4 = counts.get("EFX_LUT4", 0)
        add = counts.get("EFX_ADD", 0)
        ff = counts.get("EFX_FF", 0)
        le_logic = lut4 + add
        luts = max(le_logic, ff)
        bram_prim = counts.get("EFX_RAM_5K", 0)
        bram_kbit = bram_prim * res.get("bram_block_kbit", 5.12)
        dsp = sum(
            v for k, v in counts.items()
            if k.startswith("MULT") or k.startswith("DSP")
            or k.startswith("EFX_MULT")
        )
        extra.update({
            "efx_lut4": lut4,
            "efx_add": add,
            "le_logic": le_logic,
            "le_est": luts,
        })
    else:
        raise RuntimeError(f"неизвестная архитектура: {arch}")

    def pct(used, cap):
        return (used / cap * 100.0) if cap else None

    return {
        "arch": arch,
        "lut_used": luts,
        "lut_cap": res["lut"],
        "lut_pct": pct(luts, res["lut"]),
        "ff_used": ff,
        "ff_cap": res["ff"],
        "ff_pct": pct(ff, res["ff"]),
        "bram_used_prim": bram_prim,
        "bram_used_kbit": bram_kbit,
        "bram_cap_kbit": res["bram_kbit"],
        "bram_pct": pct(bram_kbit, res["bram_kbit"]),
        "dsp_used": dsp,
        "dsp_cap": res["dsp"],
        "dsp_pct": pct(dsp, res["dsp"]),
        "extra": extra,
    }


def fmt_pct(used, cap):
    if not cap:
        return "—"
    return f"{used / cap * 100:.1f}%"


def fmt_simple(x):
    if isinstance(x, float):
        s = f"{x:.2f}".rstrip("0").rstrip(".")
        return s if s else "0"
    return str(x)


def resource_rows(device, summary):
    arch = device.arch
    res = device.resources
    ex = summary.get("extra", {})
    rows = []
    if arch in ("xc6s", "xc7"):
        rows.append((
            "LUT (LUT1–LUT6)", str(summary["lut_used"]), str(res["lut"]),
            fmt_pct(summary["lut_used"], res["lut"]),
        ))
        rows.append((
            "Flip-flops (FD*)", str(summary["ff_used"]), str(res["ff"]),
            fmt_pct(summary["ff_used"], res["ff"]),
        ))
        rows.append(("CARRY4", str(ex.get("carry", 0)), "—", "—"))
        rows.append(("MUXF7/MUXF8", str(ex.get("muxf", 0)), "—", "—"))
        rows.append((
            "BRAM, Kbit (primitives)",
            f"{fmt_simple(summary['bram_used_kbit'])} "
            f"({summary['bram_used_prim']} prim.)",
            res["bram_desc"],
            fmt_pct(summary["bram_used_kbit"], res["bram_kbit"]),
        ))
        rows.append((
            res.get("dsp_name", "DSP"),
            str(summary["dsp_used"]), str(res["dsp"]),
            fmt_pct(summary["dsp_used"], res["dsp"]),
        ))
    elif arch == "gowin":
        rows.append((
            "LUT4 (LUT1–LUT4 + ALU)", str(summary["lut_used"]),
            str(res["lut"]), fmt_pct(summary["lut_used"], res["lut"]),
        ))
        rows.append((
            "Flip-flops (DFF*)", str(summary["ff_used"]), str(res["ff"]),
            fmt_pct(summary["ff_used"], res["ff"]),
        ))
        rows.append(("MUX2_LUT5–8", str(ex.get("muxwide", 0)), "—", "—"))
        rows.append((
            "BRAM, Kbit (BSRAM)",
            f"{fmt_simple(summary['bram_used_kbit'])} "
            f"({summary['bram_used_prim']} prim.)",
            res["bram_desc"],
            fmt_pct(summary["bram_used_kbit"], res["bram_kbit"]),
        ))
        rows.append((
            res.get("dsp_name", "18×18 MULT"),
            str(summary["dsp_used"]), str(res["dsp"]),
            fmt_pct(summary["dsp_used"], res["dsp"]),
        ))
    elif arch == "efinix":
        cap = res["lut"]
        rows.append((
            "LUT4 (EFX_LUT4)", str(ex.get("efx_lut4", 0)), str(cap),
            fmt_pct(ex.get("efx_lut4", 0), cap),
        ))
        rows.append(("ADD (EFX_ADD)", str(ex.get("efx_add", 0)), "—", "—"))
        rows.append((
            "LE (estimate max(LUT+ADD, FF))", str(summary["lut_used"]),
            str(cap), fmt_pct(summary["lut_used"], cap),
        ))
        rows.append((
            "Flip-flops (EFX_FF, shared LE)", str(summary["ff_used"]),
            str(res["ff"]), fmt_pct(summary["ff_used"], res["ff"]),
        ))
        rows.append((
            "BRAM (EFX_RAM_5K, 5.12 Kbit)",
            f"{summary['bram_used_prim']} bl. "
            f"({fmt_simple(summary['bram_used_kbit'])} Kbit)",
            res["bram_desc"],
            fmt_pct(summary["bram_used_kbit"], res["bram_kbit"]),
        ))
        rows.append((
            "DSP/MULT (not output by Yosys 0.33)",
            str(summary["dsp_used"]), str(res["dsp"]),
            fmt_pct(summary["dsp_used"], res["dsp"]),
        ))
    return rows


def describe_path(rec):
    if rec is None:
        return "н/д"
    return f"`{rec['source']}` → `{rec['dest']}` ({rec['dest_pin']})"


def timing_note_info(device):
    arch = device.arch
    if arch in ("xc6s", "xc7"):
        return "approximate estimate", "Xilinx ISE 14.7 / Vivado"
    if arch == "gowin":
        return "preliminary/uncalibrated estimate", "Gowin EDA"
    return "preliminary/uncalibrated estimate", "Efinity"


def export_command(device, srcs, top):
    base = f"read_verilog -noautowire -icells {' '.join(srcs)}; "
    flow = device.flow_command(top)
    if device.arch in ("xc6s", "xc7"):
        synth = f"{flow} -edif tmp/{top}_{device.arch}.edif"
    elif device.arch == "gowin":
        synth = f"{flow} -vout tmp/{top}_gowin.v"
    else:
        synth = f"{flow} -edif tmp/{top}_efinix.edif"
    return f'yosys -p "{base}{synth}"'


def render_markdown(ctx):
    device = ctx["device"]
    arch = device.arch
    res = device.resources
    summary = ctx["summary"]
    ex = summary.get("extra", {})
    counts = ctx["counts"]
    timing = ctx["timing"]
    r2r = timing["best_reg2reg"]
    fmax = 1000.0 / r2r["total_ns"] if r2r else None
    quality, vendor_tool = timing_note_info(device)

    lines = []
    lines.append(
        f"# {ctx['component']} — synthesis statistics for `{device.part}`"
    )
    lines.append("")
    lines.append(f"Generated: `{ctx['script']}`, {ctx['date']}")
    lines.append("")
    lines.append("| Parameter | Value |")
    lines.append("|---|---|")
    srcs_text = ", ".join(f"`{s}`" for s in ctx["srcs"])
    lines.append(f"| Source | {srcs_text} |")
    lines.append(f"| Top module | `{ctx['top']}` |")
    lines.append(
        f"| Chip | `{device.part}` ({device.vendor} {device.family}, "
        f"`{device.slug}`) |"
    )
    lines.append(f"| Package / speed | {device.package} / {device.speed} |")
    lines.append(f"| Tool | {ctx['version']} |")
    lines.append(f"| Synthesis | `{device.flow_command(ctx['top'])}` |")
    lines.append("")
    if arch in ("xc6s", "xc7"):
        lines.append(
            "Option `-noiopad` disables IBUF/OBUF insertion: only internal "
            "logic is considered (no I/O buffers and PLL/DCM)."
        )
    elif arch == "gowin":
        lines.append(
            "Option `-noiopads` disables IOB insertion: only internal "
            "logic is considered (no I/O buffers and PLL/DCM)."
        )
    else:
        lines.append(
            "Flow `synth_efinix` does not insert I/O buffers: only internal "
            "logic is considered (no I/O buffers and PLL/DCM)."
        )
    if ctx.get("note"):
        lines.append("")
        lines.append(ctx["note"])
    lines.append("")
    lines.append("## Resources")
    lines.append("")
    lines.append("| Resource | Count | Capacity | Utilization |")
    lines.append("|---|---:|---:|---:|")
    for name, used, cap, util in resource_rows(device, summary):
        lines.append(f"| {name} | {used} | {cap} | {util} |")
    if arch == "gowin":
        lines.append("")
        lines.append(
            f"Note: LUT4 = LUT1–LUT4 ({ex.get('lut_basic', 0)}) + "
            f"ALU ({ex.get('alu', 0)}); MUX2_LUT5–8 = {ex.get('muxwide', 0)}."
        )
    elif arch == "efinix":
        lines.append("")
        lines.append(
            f"Note: EFX_LUT4 = {ex.get('efx_lut4', 0)}, "
            f"EFX_ADD = {ex.get('efx_add', 0)}, EFX_FF = {summary['ff_used']}; "
            f"LE estimate = max(LUT+ADD, FF) = {ex.get('le_est', 0)}. "
            "DSP/multipliers not output by Yosys 0.33."
        )
    if arch == "xc6s" and summary["bram_used_prim"]:
        lines.append("")
        lines.append(
            "Note: `RAMB8BWER` is half of an 18 Kbit block (9 Kbit), "
            "so BRAM is normalized by Kbit."
        )
    lines.append("")
    lines.append("### Cell type breakdown")
    lines.append("")
    lines.append("| Cell type | Count |")
    lines.append("|---|---:|")
    for ctype, n in sorted(counts.items(), key=lambda kv: (-kv[1], kv[0])):
        lines.append(f"| `{ctype}` | {n} |")
    lines.append("")
    lines.append("## Timing and Fmax estimate")
    lines.append("")
    lines.append(
        f"> **Note:** Yosys does not perform static timing analysis (STA) "
        f"and does not contain a vendor timing model for {device.family}. "
        f"Values below are {quality} based on netlist logical structure "
        f"(model `synth_stat_lib.py`, speed grade `{device.speed}`). "
        f"Real timings and Fmax for `{device.part}` should be obtained in "
        f"{vendor_tool} after Place & Route."
    )
    lines.append("")
    lines.append(
        f"Estimation model: {device.timing['description']}; "
        f"speed grade multiplier {device.timing.get('speed_factor', 1.0):g}. "
        f"Estimation tool: {ctx['version']} + `synth_stat_lib.py` "
        "(approximate estimate, not STA)."
    )
    if arch in ("gowin", "efinix"):
        lines.append("")
        lines.append(
            "For this family the delay model is preliminary (uncalibrated): "
            "use Fmax only for relative estimation."
        )
    if summary["bram_used_prim"]:
        lines.append("")
        lines.append(
            "Note: BRAM primitives are excluded from the timing estimation "
            "graph — their internal delays and synchronous output are not "
            "modeled, paths through BRAM are not included in the estimate."
        )
    lines.append("")
    if r2r:
        path_types = " → ".join(r2r["path"]) if r2r["path"] else "—"
        lines.append("| Indicator | Value |")
        lines.append("|---|---|")
        lines.append(
            f"| Longest reg → reg path | {describe_path(r2r)} |"
        )
        lines.append(
            f"| Cells on path / of which LUT | {r2r['cells']} / {r2r['luts']} |"
        )
        lines.append(f"| Cell types on path | `{path_types}` |")
        lines.append(f"| Estimated period | {r2r['total_ns']:.2f} ns |")
        lines.append(f"| Fmax estimate | **{fmax:.1f} MHz** |")
        lines.append("")
        if timing["top_reg2reg"]:
            lines.append("### Top reg → reg paths")
            lines.append("")
            lines.append(
                "| Path | Cells | LUT | Estimate, ns | Estimate Fmax, MHz |"
            )
            lines.append("|---|---:|---:|---:|---:|")
            for rec in timing["top_reg2reg"]:
                lines.append(
                    f"| {describe_path(rec)} | {rec['cells']} | {rec['luts']} | "
                    f"{rec['total_ns']:.2f} | {1000.0 / rec['total_ns']:.1f} |"
                )
            lines.append("")
    else:
        lines.append("No reg → reg paths found.")
        lines.append("")

    lines.append("| Other worst path | Estimate, ns | Cells / LUT |")
    lines.append("|---|---:|---:|")
    in2reg = timing["best_in2reg"]
    reg2out = timing["best_reg2out"]
    if in2reg:
        lines.append(
            f"| in → reg: {describe_path(in2reg)} | "
            f"{in2reg['total_ns']:.2f} | {in2reg['cells']} / {in2reg['luts']} |"
        )
    if reg2out:
        lines.append(
            f"| reg → out: {describe_path(reg2out)} | "
            f"{reg2out['total_ns']:.2f} | {reg2out['cells']} / {reg2out['luts']} |"
        )
    lines.append("")
    lines.append(
        f"Combinational cells in graph analysis: {timing['comb_cells']}; "
        f"processed: {timing['processed_comb_cells']}."
    )
    lines.append("")
    lines.append(
        "The estimate does not account for real placement, routing, fanout, "
        "clock skew, and I/O delays; actual Fmax in the vendor tool may "
        "differ significantly."
    )
    lines.append("")
    lines.append(f"### Export for {device.export_tool}")
    lines.append("")
    lines.append("```bash")
    lines.append(export_command(device, ctx["srcs"], ctx["top"]))
    lines.append("```")
    if arch == "gowin":
        lines.append("")
        lines.append(
            "For `nextpnr-gowin` you can use "
            f"`-json tmp/{ctx['top']}_gowin.json` instead of `-vout`."
        )
    elif arch == "efinix":
        lines.append("")
        lines.append(
            "For the JSON flow you can use "
            f"`-json tmp/{ctx['top']}_efinix.json`."
        )
    lines.append("")
    return "\n".join(lines)


def _fmt_pct_value(value):
    if value is None:
        return "—"
    return f"{value:.1f}%"


def _result_cell(rec, field):
    if not rec:
        return "—"
    r = rec["resources"]
    pct = r.get(f"{field}_pct")
    if field == "bram":
        used = fmt_simple(r.get("bram_used_kbit", 0))
        cap = fmt_simple(r.get("bram_cap_kbit", 0))
        raw = f"{used}/{cap} Kbit"
    else:
        raw = f"{r.get(field + '_used')}/{r.get(field + '_cap')}"
    return f"{_fmt_pct_value(pct)} ({raw})"


def _json_record(rec):
    if rec is None:
        return None
    out = dict(rec)
    out["path"] = list(rec.get("path", []))
    return out


def make_result_record(device, profile, date, version, summary, timing):
    return {
        "chip": device.slug,
        "component": profile.component,
        "part": device.part,
        "family": device.family,
        "date": date,
        "yosys_version": version,
        "resources": summary,
        "timing": {
            "best_reg2reg": _json_record(timing["best_reg2reg"]),
            "best_in2reg": _json_record(timing["best_in2reg"]),
            "best_reg2out": _json_record(timing["best_reg2out"]),
        },
    }


def render_final_stat(results, devices, profiles, date, yosys_version):
    total = len(devices) * len(profiles)
    available = sum(
        1 for d in devices for p in profiles if (d.slug, p.component) in results
    )
    lines = []
    lines.append("# FPGA Synthesis Statistics (`yosys`)")
    lines.append("")
    lines.append(f"Generated: `scripts/stat/run_stat.py`, {date}")
    lines.append("")
    lines.append("| Parameter | Value |")
    lines.append("|---|---|")
    lines.append(f"| Tool | {yosys_version} |")
    lines.append("| Fmax estimate | `synth_stat_lib.py`, approximate (not STA) |")
    lines.append("| Reports | `docs/stat/<chip>/<component>.md` |")
    lines.append(f"| Coverage | {available} of {total} reports |")
    lines.append("")
    lines.append(
        "> **Note:** Fmax values are approximate estimates based on netlist "
        "logical structure (model `synth_stat_lib.py`), not STA. For Gowin and "
        "Efinix the model is preliminary/uncalibrated. Real timings should be "
        "obtained in the vendor tool after Place & Route."
    )
    lines.append("")

    # Split profiles: TOP separately, the rest below.
    top_profile = None
    other_profiles = []
    for profile in profiles:
        if profile.component == "gkeys_top":
            top_profile = profile
        else:
            other_profiles.append(profile)

    # --- Section 1: TOP module (gkeys_top) ---
    lines.append("## 1. TOP Module (gkeys_top) — Resources and Performance")
    lines.append("")
    lines.append(
        "Summary table for the top-level module: estimated Fmax, LUT count, "
        "and flip-flop count for all supported chips."
    )
    lines.append("")
    lines.append("| Chip | LUT | LUT Total | LUT % | FF | FF Total | FF % | Fmax, MHz |")
    lines.append("|---|---:|---:|---:|---:|---:|---:|---:|")
    for device in devices:
        rec = results.get((device.slug, "gkeys_top"))
        link = f"[`{device.part}`]({device.slug}/gkeys_top.md)"
        if rec:
            r = rec["resources"]
            t = rec["timing"]
            r2r = t.get("best_reg2reg")
            if r2r and device.fmax_supported:
                fmax = f"{1000.0 / r2r['total_ns']:.1f}"
            else:
                fmax = "—"
            lut_used = r.get("lut_used", "—")
            lut_cap = r.get("lut_cap", "—")
            lut_pct = r.get("lut_pct")
            lut_pct_s = f"{lut_pct:.1f}%" if lut_pct is not None else "—"
            ff_used = r.get("ff_used", "—")
            ff_cap = r.get("ff_cap", "—")
            ff_pct = r.get("ff_pct")
            ff_pct_s = f"{ff_pct:.1f}%" if ff_pct is not None else "—"
        else:
            fmax = lut_used = lut_cap = lut_pct_s = ff_used = ff_cap = ff_pct_s = "—"
        lines.append(
            f"| {link} | {lut_used} | {lut_cap} | {lut_pct_s} | "
            f"{ff_used} | {ff_cap} | {ff_pct_s} | {fmax} |"
        )
    lines.append("")
    lines.append(
        "> Fmax cannot be measured reliably with yosys for non-Xilinx chips "
        "(Gowin, Efinix). The delay model is preliminary/uncalibrated. "
        "Real timings should be obtained in the vendor tool after P&R."
    )
    lines.append("")

    # --- Section 2: other components — resources ---
    lines.append("## 2. Other Components")
    lines.append("")
    lines.append(
        "Resource format: `% (used / capacity)`; BRAM in Kbit. "
        "For Efinix LUT — LE estimate = max(EFX_LUT4 + EFX_ADD, EFX_FF); "
        "DSP/multipliers not output by Yosys 0.33."
    )
    lines.append("")
    for profile in other_profiles:
        lines.append(f"### {profile.component}")
        lines.append("")
        lines.append("| Chip | LUT % | FF % | BRAM % | DSP % |")
        lines.append("|---|---:|---:|---:|---:|")
        for device in devices:
            rec = results.get((device.slug, profile.component))
            link = f"[`{device.part}`]({device.slug}/{profile.component}.md)"
            lines.append(
                f"| {link} | {_result_cell(rec, 'lut')} | "
                f"{_result_cell(rec, 'ff')} | {_result_cell(rec, 'bram')} | "
                f"{_result_cell(rec, 'dsp')} |"
            )
        lines.append("")

    # --- Section 3: Features ---
    lines.append("## 3. Features")
    lines.append("")
    lines.append(
        "| Chip | Family | LUT | Registers (FF) | BRAM | DSP / MULT | "
        "Package / speed |"
    )
    lines.append("|---|---|---|---|---|---|---|")
    for device in devices:
        r = device.resources
        chip_link = f"[`{device.part}`]({device.slug}/gkeys_top.md)"
        lines.append(
            f"| {chip_link} | {device.vendor} {device.family} | "
            f"{r['lut_desc']} | {r['ff_desc']} | {r['bram_desc']} | "
            f"{r['dsp_desc']} | {device.package} / {device.speed} |"
        )
    lines.append("")
    lines.append(
        "| Chip | Yosys flow | Features / limitations | P&R / STA |"
    )
    lines.append("|---|---|---|---|")
    for device in devices:
        chip_link = f"[`{device.part}`]({device.slug}/gkeys_top.md)"
        lines.append(
            f"| {chip_link} | `{device.flow_command('<top>')}` | "
            f"{device.mapping_note} | {device.export_tool} |"
        )
    lines.append("")
    lines.append(
        "Component reports are located in `docs/stat/<chip>/` folders; "
        "links to specific reports are in the tables above."
    )
    lines.append("")
    return "\n".join(lines)


def main(profile):
    """Запуск обёртки компонента: один компонент по всем чипам."""
    parser = argparse.ArgumentParser(description=profile.description)
    parser.add_argument(
        "--chip", action="append", default=None,
        help="slug чипа (можно повторять); по умолчанию все чипы",
    )
    parser.add_argument(
        "--yosys", default=os.environ.get("YOSYS", "yosys"),
        help="Путь к нативному yosys (по умолчанию: yosys)",
    )
    parser.add_argument(
        "--keep-temp", action="store_true",
        help="Не удалять временные файлы в tmp/",
    )
    args = parser.parse_args()
    import run_stat
    run_stat.run(
        chips=args.chip,
        components=[profile.component],
        yosys_arg=args.yosys,
        keep_temp=args.keep_temp,
    )
