#!/bin/bash
# joins the parts of the script to outis.lua and checks that it compiles.   OUT=/somewhere/else.lua chooses another place, PYTHON=/path/to/python another Python (it needs the package lupa)
cd "$(dirname "$0")/../src" && cat 1_config.lua 2_shapes.lua 2_effects.lua 3_core.lua 4_carrier.lua 5_body.lua 7_world.lua 8_effects.lua 8b_auras.lua 9a_moves.lua 9a_rows.lua 9a_bike.lua 9a_clone.lua 9a_mission.lua 9b_life.lua 9c_main.lua > "${OUT:-../outis.lua}" && "${PYTHON:-python3}" -I ../tools/compile.py "${OUT:-../outis.lua}"
