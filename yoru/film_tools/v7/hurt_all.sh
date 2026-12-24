#!/bin/bash
# hurt_all.sh <chip>: the hurt frames in ten situations, four at once
export CHIP=${1:-/home/user/yoru/yoru.lua}; cd /tmp/claude-0/s/411227670288/scratchpad
for g in "single gun walk act" "small dodge down wake" "off two"; do for c in $g; do (CASE=$c timeout 100 ./venv/bin/python -I yoru/p7/t_hurt.py > yoru/p7/th_$c.txt 2>&1) & done; wait; done 2>/dev/null
for c in single gun walk act small dodge down wake off two; do grep -E "FAIL|checks|Error|\[error|^   [.12]" yoru/p7/th_$c.txt | cut -c1-260; done
