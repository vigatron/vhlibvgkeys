#!/usr/bin/env python3
"""Генерация статистики синтеза gkeys_assembly по всем поддерживаемым чипам."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from synth_stat_lib import StatProfile, main

PROFILE = StatProfile(
    component="gkeys_assembly",
    script="scripts/stat/stat_gkeys_assembly.py",
    src="src/gkeys/gkeys_assembly.v",
    top="gkeys_assembly",
    description=__doc__,
    note=(
        "Note: `gkeys_assembly` logic is accounted for (key field assembly, "
        "masking of unused bytes, address counter); external "
        "`DPORT_RAM_256x36` is not part of the module."
    ),
)


if __name__ == "__main__":
    main(PROFILE)
