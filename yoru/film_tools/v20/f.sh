#!/bin/bash
# films scenes four at a time with my own film tool: f.sh <script> <scene[:left]> ...   (result: yoru/film/<n_|l_><scene>.json)
cd /tmp/claude-0/s/411227670288/scratchpad; export CHIP=$1; shift
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'n={}; s=${n%%:*}; if [ "$s" != "$n" ]; then export LEFT=1 OUT=l_$s; else export OUT=n_$s; fi; timeout 110 ./venv/bin/python -I yoru/v20/film20.py $s > yoru/v20/f_$OUT.txt 2>&1; echo "{}: $(tail -1 yoru/v20/f_$OUT.txt | cut -c1-230)"'
