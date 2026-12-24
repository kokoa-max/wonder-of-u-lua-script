#!/bin/bash
# the robe rule, the knees, the buttons, the stand, all of it in about a minute: checks_a.sh <chip>
export CHIP=${1:-/home/user/yoru/yoru.lua}; cd /tmp/claude-0/s/411227670288/scratchpad; O=yoru/p6/ca; mkdir -p $O
(timeout 110 yoru/naked_all.sh $CHIP > $O/naked.txt 2>&1) & (timeout 110 ./venv/bin/python -I yoru/p3/t_buttons.py > $O/buttons.txt 2>&1) & wait
cp $CHIP $O/chip_j.lua; echo '__yoru_j = J' >> $O/chip_j.lua
(CHIP=$PWD/$O/chip_j.lua timeout 110 ./venv/bin/python -I yoru/p3/t_knee.py > $O/knee.txt 2>&1) & (timeout 110 ./venv/bin/python -I yoru/t_stand.py > $O/stand.txt 2>&1) & (CASE=shot timeout 100 ./venv/bin/python -I yoru/p6/t_white.py > $O/shot.txt 2>&1) & wait
for f in naked buttons knee stand shot; do echo "== $f"; tail -14 $O/$f.txt | cut -c1-300; done
