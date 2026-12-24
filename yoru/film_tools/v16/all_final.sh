#!/bin/bash
# every check on the final script, in groups that together keep the four cores busy
cd /tmp/claude-0/s/411227670288/scratchpad; C=$PWD/yoru/p9/final9.lua; export CHIP=$C; rm -f yoru/p2/hard_*.txt
(timeout 110 yoru/p6/checks_a.sh $C > yoru/p9/f_a.txt 2>&1) & (timeout 110 ./venv/bin/python -I yoru/p9/t_flow.py > yoru/p9/f_aura.txt 2>&1) & wait
(timeout 170 yoru/p6/white_all.sh $PWD/yoru/p9/final9_white.lua > yoru/p9/f_white.txt 2>&1) & (timeout 170 yoru/p7/hurt_all.sh $C > yoru/p9/f_hurt.txt 2>&1) & wait
for x in a b c; do yoru/p2/hard2.sh $x; done
for m in all first zero; do (cd /tmp/claude-0/s/411227670288/scratchpad; timeout 110 ./venv/bin/python -I yoru/p10/t_lamp.py $m > yoru/p9/f_lamp_$m.txt 2>&1) & done; wait
echo "== robe"; grep -E "worst" yoru/p6/ca/naked.txt | sed -E 's/^(\S+ +side +-?1).*worst ([0-9]+) \|.*errors (.*)$/\1: worst \2, errors \3/' ; grep -h "BUTTONS:" yoru/p6/ca/buttons.txt; grep -h "knees:" yoru/p6/ca/knee.txt | cut -c1-70; grep -h "clearly" yoru/p6/ca/stand.txt
echo "== aura"; grep -E "FAIL|FLOW:" yoru/p9/f_aura.txt; echo "== white"; grep -cE "WHITE .* 0 failed" yoru/p9/f_white.txt; grep -E "FAIL" yoru/p9/f_white.txt; echo "== hurt"; grep -cE "HURT .* 0 failed" yoru/p9/f_hurt.txt; grep -E "FAIL" yoru/p9/f_hurt.txt
echo "== lamp"; grep -hE "FAIL|LAMP:" yoru/p9/f_lamp_*.txt | cut -c1-120
echo "== hard"; for f in normal left slow health0 two two_left two_slow two_crowd raw mid two_raw two_nobody; do echo "$f $(grep -E 'calls a picture' yoru/p2/hard_$f.txt | cut -c1-120) | frozen: $(grep -ioE 'frozen[^|]*' yoru/p2/hard_$f.txt | tail -1 | cut -c1-60)"; done
