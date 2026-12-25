#!/bin/bash
# several strips under each other: sheets.sh <out.jpg> <cell width> <columns> <scene:n,n,n> ...
cd /tmp/claude-0/s/411227670288/scratchpad; O=$1; W=$2; C=$3; shift 3; L=""; i=0
for q in "$@"; do i=$((i+1)); s=${q%%:*}; f=yoru/show/_$i.jpg; L="$L $f"; ./venv/bin/python -I yoru/show/fast.py sheet $s ${q#*:} $f $C $W > /dev/null & if [ $((i % 4)) = 0 ]; then wait; fi; done; wait
./venv/bin/python -I -c "
import sys
from PIL import Image
I=[Image.open(p) for p in sys.argv[2:]]; o=Image.new('RGB',(max(i.width for i in I),sum(i.height+6 for i in I))); y=0
for i in I: o.paste(i,(0,y)); y+=i.height+6
o.save(sys.argv[1],quality=90); print(o.size)" $O $L; rm -f $L
