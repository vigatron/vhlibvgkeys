#!/usr/bin/env python3
"""Генерация статистики синтеза gkeys_fsm по всем поддерживаемым чипам."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from synth_stat_lib import StatProfile, main

PROFILE = StatProfile(
    component="gkeys_fsm",
    script="scripts/stat/stat_gkeys_fsm.py",
    src="src/gkeys/gkeys_fsm.v",
    top="gkeys_fsm",
    description=__doc__,
    note=(
        "Note: GKeys parsing FSM logic is accounted for (fields, errors, "
        "statuses, gkeys_assembly commands); external gkeys_dbuff, "
        "gkeys_assembly and RAM are not part of the module."
    ),
)


if __name__ == "__main__":
    main(PROFILE)
