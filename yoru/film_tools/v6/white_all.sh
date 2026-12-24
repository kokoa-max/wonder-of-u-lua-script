#!/bin/bash
# the white cut in all situations, four at a time (about 40 s): white_all.sh <chip>
export CHIP=${1:-/home/user/yoru/yoru.lua}; cd /tmp/claude-0/s/411227670288/scratchpad
for g in "plain hurt near follow" "nocam noapi first shot" "falls falls2 falls3 falls4" "falls5 stops others left"; do for c in $g; do (CASE=$c timeout 100 ./venv/bin/python -I yoru/p6/t_white.py > yoru/p6/tw_$c.txt 2>&1) & done; wait; done 2>/dev/null
for c in plain hurt near follow nocam noapi first shot falls falls2 falls3 falls4 falls5 stops others left; do echo "== $c"; grep -E "phases|FAIL|checks|Error|\[error" yoru/p6/tw_$c.txt | cut -c1-260; done
