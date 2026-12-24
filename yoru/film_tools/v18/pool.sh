#!/bin/bash
# every test of versions 16 to 18 in one queue, four at a time without waiting for each other: pool.sh <chip> [only names that match this]
export CHIP=${1:-/home/user/yoru/yoru.lua}; export O=/tmp/claude-0/s/411227670288/scratchpad/yoru/v18/out; mkdir -p $O; cd /tmp/claude-0/s/411227670288/scratchpad
{ for c in plain hurt near follow nocam noapi first shot falls falls2 falls3 falls4 falls5 stops others left; do echo "white_$c|CASE=$c|yoru/p6/t_white.py"; done
  for c in done last twice near face flash black white back; do echo "lent_$c|CASE=$c|yoru/v18/t_lent.py"; done
  for c in plain count hurt nocam noapi alone crowd hits newman stops follow left zero; do echo "last_$c|CASE=$c|yoru/v16/t_last.py"; done
  for c in corners middle none; do echo "things_$c|BOUNDS=$c|yoru/v16/t_things.py"; done
  for c in act fingers none; do echo "letgo_$c|CASE=$c|yoru/v16/t_letgo.py"; done; echo "stick|X=1|yoru/y2/t_stick.py"
  for c in walk run push fire moves; do echo "stop_$c|CASE=$c|yoru/v16/t_stop.py"; done
  for c in "far b4" "far b10" "zooms b9" "moves b3" "moves b8" "zooms b8" "far b8" "still b8" "follow b8"; do set -- $c; echo "dark_$1_$2|CASE=$1 EL=$2|yoru/v18/t_dark.py"; done
  for c in first second turn jump slow off; do echo "frames_$c|CASE=$c|yoru/v17/t_frames.py"; done
  echo "plates1|X=1|yoru/v17/plates.py"; echo "plates2|SET=DODGE_ON=false|yoru/v17/plates.py"; } | grep -E "${2:-.}" > $O/jobs.list
one() { IFS='|' read -r n e p <<< "$1"; rm -f $O/$n.txt; env $e timeout 110 ./venv/bin/python -I $p > $O/$n.txt 2>&1; }
export -f one; t0=$(date +%s); tr '\n' '\0' < $O/jobs.list | xargs -0 -P 4 -I{} bash -c 'one "$1"' _ {}
n=0; bad=0; while IFS='|' read -r j _ _; do n=$((n+1)); if ! grep -qE "checks, 0 failed|PLATES" $O/$j.txt || grep -qE "FAIL|Traceback|Error" $O/$j.txt; then bad=$((bad+1)); echo "LOOK AT $j: $(grep -hE 'FAIL|Traceback|Error|checks,' $O/$j.txt | head -4 | cut -c1-330)"; fi; done < $O/jobs.list
echo "$n tests, $bad to look at, $(( $(date +%s) - t0 )) s"
