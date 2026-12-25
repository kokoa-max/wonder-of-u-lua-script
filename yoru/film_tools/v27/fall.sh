#!/bin/bash
# all cases of t_fall.py, four at a time: fall.sh [chip]
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=${1:-/home/user/yoru/yoru.lua}; O=yoru/v27/out; mkdir -p $O; rm -f $O/*.txt
printf '%s\n' ${CASES:-stand left walk run jump hurt slash dash rampage sit white0 white1 white2 white3 white4 last0 last1 last2 last3 veil twice hits early noblood nosoak byhimself slow fast} | xargs -P 4 -I{} bash -c 'cd /tmp/claude-0/s/411227670288/scratchpad; CASE={} timeout 110 ./venv/bin/python -I yoru/v27/t_fall.py > "yoru/v27/out/{}.txt" 2>&1'
for f in $O/*.txt; do n=$(grep -c "ok  " $f); b=$(grep -c "FAIL" $f); echo "== $(basename $f .txt): $n ok, $b failed | $(tail -1 $f | cut -c1-150)"; grep -E "FAIL|Traceback|Error" $f | cut -c1-300; done
