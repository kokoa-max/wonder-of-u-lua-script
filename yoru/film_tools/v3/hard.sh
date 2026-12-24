#!/bin/bash
# all moves under different conditions, four at a time
cd /tmp/claude-0/s/411227670288/scratchpad
one() { env $2 TAG=$1 timeout 170 ./venv/bin/python -I yoru/t_hard.py > yoru/new1/hard_$1.txt 2>&1; echo "$1 done" >> yoru/new1/hard_done.txt; }
rm -f yoru/new1/hard_*.txt
one normal "FPS=60" & one left "SIDE=-1 CROWD=4" & one slow "FPS=30" & one health0 "HP0=0" & wait
one raw "RAW=off" & one mid "FPS=45 SIDE=-1" & one crowd "CROWD=8" & one nobody "CROWD=0" & wait
echo ALL >> yoru/new1/hard_done.txt
