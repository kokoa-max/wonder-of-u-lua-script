#!/bin/bash
# the save again when only the script or the afterimages changed: quick_build.sh <save>   (stops when the script does not compile)
Y=/home/user/yoru; cd /tmp/claude-0/s/411227670288/scratchpad; P="./venv/bin/python -I"
$P $Y/tools/sheets.py put effects | cut -c1-120; $P $Y/tools/sheets.py put buttons | tail -1 | cut -c1-120
$Y/tools/join.sh | tee /tmp/claude-0/s/411227670288/scratchpad/yoru/p3/join.txt; grep -q "Lua 5.2: compiles" /tmp/claude-0/s/411227670288/scratchpad/yoru/p3/join.txt || { echo "STOPPED: the script does not compile"; exit 1; }
./venv/bin/python $Y/tools/build_yoru_save.py $Y/yoru.lua $Y/textures "$1"
