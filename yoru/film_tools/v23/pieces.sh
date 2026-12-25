#!/bin/bash
# all cases of t_pieces.py, four at a time: pieces.sh <chip> <tag>
cd /tmp/claude-0/s/411227670288/scratchpad; mkdir -p yoru/v23/out; export CHIP=$1 TAG=$2
one() { l=${1#*,}; c=${1%,*}; env $( [ "$l" = 1 ] && echo LAST=1 || echo X=1 ) CASE=$c timeout 100 ./venv/bin/python -I yoru/v23/t_pieces.py > yoru/v23/out/$TAG.$c.$l.txt 2>&1; }
export -f one
printf '%s\0' many,0 cut,0 dead,0 named,0 flat,0 late,0 small,0 many,1 cut,1 dead,1 named,1 late,1 | xargs -0 -P 4 -I{} bash -c 'one {}'
for f in many.0 cut.0 dead.0 named.0 flat.0 late.0 small.0 many.1 cut.1 dead.1 named.1 late.1; do echo "$(tail -1 yoru/v23/out/$TAG.$f.txt | cut -c1-260)"; grep -h "loose pieces\|Traceback\|Error" yoru/v23/out/$TAG.$f.txt | cut -c1-230; done
