#!/bin/bash
# the older checks (robe, knees, buttons, stand, aura, lamp, hurt, all moves under hard conditions) in one queue, the longest first: pool_old.sh <chip>
export CHIP=${1:-/home/user/yoru/yoru.lua}; export SP=/tmp/claude-0/s/411227670288/scratchpad; export O=$SP/yoru/v18/old; mkdir -p $O; cd $SP; rm -f $O/*.txt; cp $CHIP $O/chip_j.lua; echo '__yoru_j = J' >> $O/chip_j.lua; J=$O/chip_j.lua
two="START_PHASE2=true;WHITE_DELETE=false"
{ echo "hard_two_slow|FPS=30 SET=$two|yoru/t_hard.py"; echo "hard_two_crowd|CROWD=8 HP0=0 SET=$two|yoru/t_hard.py"; echo "hard_two|SET=$two|yoru/t_hard.py"; echo "hard_two_left|SIDE=-1 CROWD=4 SET=$two|yoru/t_hard.py"
  echo "hard_two_raw|RAW=off SET=$two|yoru/t_hard.py"; echo "hard_two_nobody|CROWD=0 SET=$two|yoru/t_hard.py"; echo "hard_mid|FPS=45 SIDE=-1|yoru/t_hard.py"; echo "hard_slow|FPS=30|yoru/t_hard.py"; echo "hard_normal|FPS=60|yoru/t_hard.py"
  echo "hard_left|SIDE=-1 CROWD=4|yoru/t_hard.py"; echo "hard_health0|HP0=0|yoru/t_hard.py"; echo "hard_raw|RAW=off|yoru/t_hard.py"
  echo "flow|X=1|yoru/p9/t_flow.py"; for m in all first zero; do echo "lamp_$m|X=1|yoru/p10/t_lamp.py $m"; done; echo "buttons|X=1|yoru/p3/t_buttons.py"; echo "knee|CHIP=$J|yoru/p3/t_knee.py"; echo "stand|X=1|yoru/t_stand.py"
  for s in 1 -1; do for p in walk run mid jump turn sword; do echo "robe_${p}_$s|SIDE=$s PART=$p|yoru/t_naked.py"; done; done
  for c in single gun walk act small dodge down wake off two; do echo "hurt_$c|CASE=$c|yoru/p7/t_hurt.py"; done; } > $O/jobs.list
one() { IFS='|' read -r n e p <<< "$1"; cd $SP; env $e TAG=$n timeout 170 ./venv/bin/python -I $p > $O/$n.txt 2>&1; }
export -f one; t0=$(date +%s); tr '\n' '\0' < $O/jobs.list | xargs -0 -P 4 -I{} bash -c 'one "$1"' _ {}
echo "robe:    $(for s in 1 -1; do for p in walk run mid jump turn sword; do grep -hoE 'worst [0-9]+' $O/robe_${p}_$s.txt | tail -1 | sed "s/worst/$p/"; done; done | tr '\n' ' ') errors: $(grep -L 'errors \[\]' $O/robe_*.txt | wc -l)"
echo "buttons: $(grep -h 'BUTTONS:' $O/buttons.txt | cut -c1-120)"; echo "knees:   $(grep -h 'knees:' $O/knee.txt | cut -c1-66 | tr '\n' ' ')"; echo "stand:   $(grep -h clearly $O/stand.txt | cut -c1-120)"
echo "aura:    $(grep -hE 'FAIL|FLOW:' $O/flow.txt | cut -c1-120)"; echo "lamp:    $(grep -hcE 'LAMP: .* 0 failed' $O/lamp_*.txt | tr '\n' ' ') $(grep -hE FAIL $O/lamp_*.txt | cut -c1-200)"; echo "hurt:    $(cat $O/hurt_*.txt | grep -cE 'HURT .* 0 failed') of 10 $(grep -hE FAIL $O/hurt_*.txt | cut -c1-200)"
for f in $O/hard_*.txt; do echo "$(basename $f .txt): $(grep -E 'calls a picture' $f | cut -c1-110) | $(grep -ioE 'frozen left[^|]*' $f | tail -1 | cut -c1-40) $(grep -E 'Traceback|Error' $f | head -1)"; done; echo "$(wc -l < $O/jobs.list) checks, $(( $(date +%s) - t0 )) s"
