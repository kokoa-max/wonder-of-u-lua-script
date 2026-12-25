#!/bin/bash
# films a scene with the joined script and draws the given pictures: look.sh <scene> <film name> <out.png> <n,n,...> [columns] [width]
cd /tmp/claude-0/s/411227670288/scratchpad; cp /home/user/yoru/yoru.lua yoru/v23/now_$2.lua
CHIP=$PWD/yoru/v23/now_$2.lua OUT=$2 timeout 60 ./venv/bin/python -I yoru/v18/film18.py $1 2>&1 | tail -1 | cut -c1-200
./venv/bin/python -I yoru/v18/look18.py $2 $3 $4 ${5:-4} ${6:-480}
