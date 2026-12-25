#!/bin/bash
# all cases of t_guns.py, four at a time: guns.sh <chip> <tag>
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=$1 TAG=$2; rm -f yoru/v26/out/$TAG.g_*.txt
one() { f=$(echo "$1" | tr ' =' '._'); env $1 timeout 100 ./venv/bin/python -I yoru/v26/t_guns.py > yoru/v26/out/$TAG.g_$f.txt 2>&1; echo "exit $?" >> yoru/v26/out/$TAG.g_$f.txt; }
export -f one
printf '%s\0' "CASE=lying" "CASE=lying LAST=1" "CASE=held HOW=own" "CASE=held HOW=child" "CASE=held HOW=unlisted" "CASE=held HOW=refuse" "CASE=held HOW=never" "CASE=held HOW=unlisted LAST=1" "CASE=held HOW=refuse LAST=1" "CASE=machines" "CASE=machines CHIPLIB=none" "CASE=machines LAST=1" \
  "CASE=crew" "CASE=crew CHIPLIB=none" "CASE=crew LAST=1" "CASE=crewfar" "CASE=crewfar LAST=1" "CASE=two" "CASE=strange" "CASE=twin" "CASE=twin LAST=1" "CASE=ground" "CASE=stale" "CASE=stale LAST=1" "CASE=ground LAST=1" "CASE=held HOW=never LAST=1" "CASE=held HOW=child LAST=1" "CASE=box" "CASE=floor" "CASE=stop" "CASE=hurt" "CASE=spare" "CASE=lying NOPIN=1" "CASE=machines FPS=30" "CASE=lying SIDE=-1" | xargs -0 -P 4 -I{} bash -c 'one "{}"'
for f in yoru/v26/out/$TAG.g_*.txt; do echo "$(grep -h '^GUNS' $f || echo "?? $f: $(tail -4 $f | tr '\n' ' ')")" | cut -c1-200; grep -h "FAIL\|Traceback\|Error" $f | cut -c1-330; done
