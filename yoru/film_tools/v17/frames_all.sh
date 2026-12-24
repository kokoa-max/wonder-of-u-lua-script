#!/bin/bash
# frames_all.sh <chip>: both still frames in six situations, and his hit plates against the block he walks on
export CHIP=${1:-/home/user/yoru/yoru.lua}; cd /tmp/claude-0/s/411227670288/scratchpad; O=yoru/v17/out; mkdir -p $O; rm -f $O/*.txt
for g in "first second turn jump" "slow off"; do for c in $g; do (CASE=$c timeout 100 ./venv/bin/python -I yoru/v17/t_frames.py > $O/fr_$c.txt 2>&1) & done; [ "$g" = "slow off" ] && { (timeout 100 ./venv/bin/python -I yoru/v17/plates.py > $O/plates1.txt 2>&1) & (SET="DODGE_ON=false" timeout 100 ./venv/bin/python -I yoru/v17/plates.py > $O/plates2.txt 2>&1) & }; wait; done 2>/dev/null
grep -hE "FAIL|checks,|Error|PLATES" $O/*.txt | cut -c1-330
