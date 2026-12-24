#!/bin/bash
# the last attack in all situations, four at a time: last_all.sh <chip>
export CHIP=${1:-/home/user/yoru/yoru.lua}; cd /tmp/claude-0/s/411227670288/scratchpad
for g in "plain count hurt nocam" "noapi alone crowd hits" "newman stops follow left" "zero"; do for c in $g; do (CASE=$c timeout 110 ./venv/bin/python -I yoru/v16/t_last.py > yoru/v16/tl_$c.txt 2>&1) & done; wait; done 2>/dev/null
for c in plain count hurt nocam noapi alone crowd hits newman stops follow left zero; do echo "== $c"; grep -E "phases|FAIL|checks|Error|\[error" yoru/v16/tl_$c.txt | cut -c1-330; done
