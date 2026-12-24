#!/bin/bash
# all moves of both phases under different conditions, four at a time: hard2.sh <a|b|c>
cd /tmp/claude-0/s/411227670288/scratchpad
one() { env $2 TAG=$1 timeout 170 ./venv/bin/python -I yoru/t_hard.py > yoru/p2/hard_$1.txt 2>&1; echo "$1 done" >> yoru/p2/hard_done.txt; }
case $1 in
a) one normal "FPS=60" & one left "SIDE=-1 CROWD=4" & one slow "FPS=30" & one health0 "HP0=0" & wait;;
b) one two "SET=START_PHASE2=true;STRINGS_DELETE=false" & one two_left "SIDE=-1 CROWD=4 SET=START_PHASE2=true;STRINGS_DELETE=false" & one two_slow "FPS=30 SET=START_PHASE2=true;STRINGS_DELETE=false" & one two_crowd "CROWD=8 HP0=0 SET=START_PHASE2=true;STRINGS_DELETE=false" & wait;;
c) one raw "RAW=off" & one mid "FPS=45 SIDE=-1" & one two_raw "RAW=off SET=START_PHASE2=true;STRINGS_DELETE=false" & one two_nobody "CROWD=0 SET=START_PHASE2=true;STRINGS_DELETE=false" & wait;;
esac
echo "ALL $1" >> yoru/p2/hard_done.txt
