#!/bin/bash
# every older test suite, one after the other (each of them uses 4 processes): all.sh <chip> <out folder>
cd /tmp/claude-0/s/411227670288/scratchpad; C=$1; O=$2; mkdir -p $O; rm -f $O/*.txt
yoru/v18/pool.sh $C > $O/1_pool.txt 2>&1
yoru/v21/bleed.sh $C > $O/2_bleed.txt 2>&1
yoru/v26/guns.sh $C a27 > $O/3_guns.txt 2>&1
yoru/v25/ban.sh $C a27 > $O/4_ban.txt 2>&1
yoru/v23/pieces.sh $C a27 > $O/5_pieces.txt 2>&1
(for f in yoru/v25/t_wipe.py yoru/v16/t_things.py yoru/v16/t_last.py yoru/v22/t_sound.py; do echo "$f"; done | xargs -P 4 -I{} bash -c 'cd /tmp/claude-0/s/411227670288/scratchpad; CHIP='$C' timeout 170 ./venv/bin/python -I {} > '$O'/6_$(basename {} .py).txt 2>&1')
yoru/v18/pool_old.sh $C > $O/7_old.txt 2>&1
echo finished > $O/9_done.txt
