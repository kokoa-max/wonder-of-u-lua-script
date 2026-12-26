#!/bin/sh
# puts the parts of the script together: src/*.lua -> gorgon.lua
cd "$(dirname "$0")/.." && cat src/1_config.lua src/2_shapes.lua src/3_core.lua src/4_body.lua src/5_snakes.lua src/6a_rocks.lua src/6_gaze.lua src/7_main.lua > gorgon.lua && wc -lc gorgon.lua
