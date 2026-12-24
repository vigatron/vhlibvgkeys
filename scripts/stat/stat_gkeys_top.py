#!/usr/bin/env python3
"""Генерация статистики синтеза gkeys_top по всем поддерживаемым чипам."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from synth_stat_lib import StatProfile, main

PROFILE = StatProfile(
    component="gkeys_top",
    script="scripts/stat/stat_gkeys_top.py",
    src=("src/gkeys/gkeys_top.v", "src/gkeys/gkeys_dbuff.v",
         "src/gkeys/gkeys_fsm.v", "src/gkeys/gkeys_assembly.v",
         "src/bram/dport_ram_512x16.v",
         "src/bram/dport_ram_256x36.v"),
    top="gkeys_top",
    description=__doc__,
    note=(
        "Note: `gkeys_top` logic is accounted for together with `gkeys_dbuff`, "
        "`gkeys_fsm`, `gkeys_assembly`, `DPORT_RAM_512x16` (stream) and "
        "`DPORT_RAM_256x36` (key table)."
    ),
)


if __name__ == "__main__":
    main(PROFILE)
