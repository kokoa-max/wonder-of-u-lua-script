#!/bin/bash
# all cases of t_ban.py, four at a time: ban.sh <chip> <tag>
cd /tmp/claude-0/s/411227670288/scratchpad; mkdir -p yoru/v25/out; export CHIP=$1 TAG=$2; rm -f yoru/v25/out/$TAG.*.txt
one() { f=$(echo "$1" | tr ' =' '._'); env $1 timeout 100 ./venv/bin/python -I yoru/v25/t_ban.py > yoru/v25/out/$TAG.$f.txt 2>&1; echo "exit $?" >> yoru/v25/out/$TAG.$f.txt; }
export -f one
printf '%s\0' "CASE=basic" "CASE=basic NAMES=root" "CASE=basic NAMES=same" "CASE=basic SORTS=all" "CASE=basic SORTS=empty" "CASE=basic SORTS=none" "CASE=basic COUNT=0" "CASE=basic RAWLIST=1" \
  "CASE=basic NAMES=root SORTS=all" "CASE=basic NAMES=root SORTS=none" "CASE=basic NAMES=same SORTS=all" "CASE=basic COUNT=0 SORTS=none" "CASE=last" "CASE=during" "CASE=half" "CASE=half NAMES=root" "CASE=house" "CASE=house RAWLIST=1" "CASE=other" "CASE=other SORTS=all" \
  "CASE=blade" "CASE=blade LATE=0.3" "CASE=off" "CASE=hurt" "CASE=clean" "CASE=falls" "CASE=falls ENDS=1" "CASE=basic FPS=30" "CASE=basic RAW=proxy" \
  "CASE=late_parts" "CASE=late_names" "CASE=odd_names" "CASE=ids" "CASE=hidden" "CASE=high" "CASE=basic OWN=1" "CASE=basic OWN=1 NAMES=root" "CASE=basic OWN=1 RAWLIST=1" "CASE=half OWN=1" "CASE=other OWN=1" "CASE=house OWN=1" "CASE=last OWN=1" "CASE=odd_names OWN=1" "CASE=blade OWN=1" "CASE=blade LATE=0.55" "CASE=ids RAWLIST=1" "CASE=ids REST=0" "CASE=ids REST=0 RAWLIST=1" "CASE=ids REST=6" "CASE=late_parts OWN=1 COUNT=0" | xargs -0 -P 4 -I{} bash -c 'one "{}"'
[ -n "$3" ] && exit 0; for f in yoru/v25/out/$TAG.*.txt; do echo "$(grep -h '^BAN' $f || echo "?? $f: $(tail -3 $f | tr '\n' ' ')")" | cut -c1-230; grep -h "FAIL\|Traceback\|Error" $f | cut -c1-260; done
