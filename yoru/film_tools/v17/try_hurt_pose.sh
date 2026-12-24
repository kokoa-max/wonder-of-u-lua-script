#!/bin/bash
# hurt poses side by side: try.sh <out> '<POSE>' ['<POSE>' ...]   (AIR, MOMENT, ELB from outside)
cd /tmp/claude-0/s/411227670288/scratchpad; out=$1; shift; n=0; export CHIP=/home/user/yoru/yoru.lua
for p in "$@"; do n=$((n + 1)); mkdir -p yoru/v17/h/p$n; cp yoru/v17/h/t/shapes.json yoru/v17/h/p$n/ 2>/dev/null; if [ -n "$p" ]; then export POSE="$p"; else unset POSE; fi; (timeout 100 ./venv/bin/python -I /home/user/yoru/tools/bake_frame.py yoru/v17/h/p$n hurt 2>&1 | tail -1 | cut -c1-420) & done; wait
./venv/bin/python -I - $out $n <<'PY'
import sys
from PIL import Image
n = int(sys.argv[2]); I = [Image.open('yoru/v17/h/p%d/hurt_whole.png' % i).convert('RGBA') for i in range(1, n + 1)]
k = min(1.7, 1900 / sum(i.width + 14 for i in I)); I = [i.resize((int(i.width * k), int(i.height * k)), Image.LANCZOS) for i in I]
ref = Image.open('yoru/v17/h/ref.png').convert('RGBA'); H = max(i.height for i in I) + 10; ref = ref.resize((int(ref.width * 460 / ref.height), 460))
o = Image.new('RGB', (sum(i.width + 14 for i in I) + ref.width, H), (125, 123, 118)); o.paste(ref, (0, 0), ref); x = ref.width + 14
for i in I: o.paste(i, (x, H - i.height), i); x += i.width + 14
o.save(sys.argv[1]); print(o.size)
PY
