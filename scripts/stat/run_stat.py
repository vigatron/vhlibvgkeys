#!/usr/bin/env python3
"""Общий запуск статистики синтеза по чипам и компонентам.

Генерирует отчёты `docs/stat/<chip>/<component>.md` и сводный
`docs/stat/final_stat.md`. Синтез кэшируется по семейству (`arch`):
чипы одного семейства используют один netlist, различаются ёмкости и
тайминг-модели.
"""
import argparse
import datetime
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS_DIR = os.path.dirname(HERE)
ROOT = os.path.dirname(SCRIPTS_DIR)
for _p in (SCRIPTS_DIR, HERE):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from devices import DEVICES, DEVICE_BY_SLUG  # noqa: E402
from synth_stat_lib import (  # noqa: E402
    analyze_timing,
    make_result_record,
    prepare_yosys,
    render_final_stat,
    render_markdown,
    summarize_resources,
    synthesize,
)
from stat_gkeys_assembly import PROFILE as PROFILE_ASSEMBLY  # noqa: E402
from stat_gkeys_dbuff import PROFILE as PROFILE_DBUFF  # noqa: E402
from stat_gkeys_fsm import PROFILE as PROFILE_FSM  # noqa: E402
from stat_gkeys_top import PROFILE as PROFILE_TOP  # noqa: E402

ALL_PROFILES = [
    PROFILE_TOP,
    PROFILE_ASSEMBLY,
    PROFILE_DBUFF,
    PROFILE_FSM,
]
PROFILE_BY_NAME = {p.component: p for p in ALL_PROFILES}
RESULT_DIR = os.path.join(ROOT, "tmp", "stat_results")


def save_result(record):
    path = os.path.join(RESULT_DIR, record["chip"], f"{record['component']}.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(record, f, ensure_ascii=False, indent=2)


def load_results():
    results = {}
    if not os.path.isdir(RESULT_DIR):
        return results
    for chip in sorted(os.listdir(RESULT_DIR)):
        chip_dir = os.path.join(RESULT_DIR, chip)
        if not os.path.isdir(chip_dir):
            continue
        for name in sorted(os.listdir(chip_dir)):
            if not name.endswith(".json"):
                continue
            path = os.path.join(chip_dir, name)
            with open(path, encoding="utf-8") as f:
                rec = json.load(f)
            results[(rec["chip"], rec["component"])] = rec
    return results


def _dedupe(items):
    seen = set()
    out = []
    for item in items:
        if item not in seen:
            seen.add(item)
            out.append(item)
    return out


def run(chips=None, components=None, yosys_arg=None, keep_temp=False):
    yosys, version = prepare_yosys(
        yosys_arg or os.environ.get("YOSYS", "yosys")
    )

    if chips:
        chips = _dedupe(chips)
        selected_devices = []
        for slug in chips:
            if slug not in DEVICE_BY_SLUG:
                sys.exit(
                    f"Ошибка: неизвестный чип `{slug}`. "
                    f"Доступно: {', '.join(d.slug for d in DEVICES)}"
                )
            selected_devices.append(DEVICE_BY_SLUG[slug])
    else:
        selected_devices = list(DEVICES)

    if components:
        components = _dedupe(components)
        selected_profiles = []
        for name in components:
            if name not in PROFILE_BY_NAME:
                sys.exit(
                    f"Ошибка: неизвестный компонент `{name}`. "
                    f"Доступно: {', '.join(PROFILE_BY_NAME)}"
                )
            selected_profiles.append(PROFILE_BY_NAME[name])
    else:
        selected_profiles = list(ALL_PROFILES)

    date = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    kept_temps = []

    for profile in selected_profiles:
        arch_groups = {}
        for device in selected_devices:
            arch_groups.setdefault(device.arch, []).append(device)

        for arch, group in arch_groups.items():
            representative = group[0]
            synth = synthesize(
                profile, representative, yosys, version, keep_temp=keep_temp
            )
            if synth.get("temp_dir"):
                kept_temps.append(synth["temp_dir"])

            for device in group:
                timing = analyze_timing(synth["net"], profile.top, device)
                summary = summarize_resources(
                    device, synth["counts"], synth["module_stat"]
                )
                ctx = {
                    "component": profile.component,
                    "script": profile.script,
                    "note": profile.note,
                    "device": device,
                    "srcs": (
                        (profile.src,)
                        if isinstance(profile.src, str)
                        else tuple(profile.src)
                    ),
                    "top": profile.top,
                    "version": version,
                    "date": date,
                    "counts": synth["counts"],
                    "summary": summary,
                    "timing": timing,
                }
                doc = render_markdown(ctx)
                rel_out = os.path.join(
                    "docs", "stat", device.slug, f"{profile.component}.md"
                )
                out_path = os.path.join(ROOT, rel_out)
                os.makedirs(os.path.dirname(out_path), exist_ok=True)
                with open(out_path, "w", encoding="utf-8") as f:
                    f.write(doc)

                record = make_result_record(
                    device, profile, date, version, summary, timing
                )
                save_result(record)

                r2r = timing["best_reg2reg"]
                fmax_txt = (
                    f", Fmax≈{1000.0 / r2r['total_ns']:.1f} МГц"
                    if r2r else ""
                )
                print(
                    f"Готово: {rel_out} "
                    f"(LUT {summary['lut_used']}, FF {summary['ff_used']}"
                    f"{fmax_txt})"
                )

    results = load_results()
    final_doc = render_final_stat(
        results, DEVICES, ALL_PROFILES, date, version
    )
    final_rel = os.path.join("docs", "stat", "final_stat.md")
    final_path = os.path.join(ROOT, final_rel)
    os.makedirs(os.path.dirname(final_path), exist_ok=True)
    with open(final_path, "w", encoding="utf-8") as f:
        f.write(final_doc)
    print(f"Готово: {final_rel}")

    if kept_temps:
        print("Временные файлы:")
        for path in kept_temps:
            print(f"  {os.path.relpath(path, ROOT)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--all", action="store_true",
        help="Все чипы × все компоненты + final_stat.md",
    )
    parser.add_argument(
        "--chip", action="append", default=None,
        help="slug чипа (можно повторять)",
    )
    parser.add_argument(
        "--component", action="append", default=None,
        help="имя компонента (можно повторять)",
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
    if args.all and (args.chip or args.component):
        sys.exit("Ошибка: --all нельзя сочетать с --chip/--component")
    run(
        chips=args.chip,
        components=args.component,
        yosys_arg=args.yosys,
        keep_temp=args.keep_temp,
    )


if __name__ == "__main__":
    main()
