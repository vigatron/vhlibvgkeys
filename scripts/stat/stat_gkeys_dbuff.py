#!/usr/bin/env python3
"""Генерация статистики синтеза gkeys_dbuff по всем поддерживаемым чипам."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from synth_stat_lib import StatProfile, main

PROFILE = StatProfile(
    component="gkeys_dbuff",
    script="scripts/stat/stat_gkeys_dbuff.py",
    src="src/gkeys/gkeys_dbuff.v",
    top="gkeys_dbuff",
    description=__doc__,
    note=(
        "Note: `gkeys_dbuff` logic is accounted for (bit window, preload, "
        "and cursor control); external `DPORT_RAM_512x16` is not part of the "
        "module."
    ),
)


if __name__ == "__main__":
    main(PROFILE)
