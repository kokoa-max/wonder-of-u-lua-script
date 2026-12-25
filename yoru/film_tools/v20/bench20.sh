#!/bin/bash
# yoru/bench.sh <chip.lua> <ticks> <pictures> [raw|sys]: time, memory and game calls of each movement on the game's real Lua engine (run it alone)
cd /tmp/claude-0/s/411227670288/scratchpad
python3 -I - "$1" "${SHAPES:-/home/user/yoru/textures/shapes.json}" > yoru/bench.cfg <<'PY'
import re, sys, json
c = open(sys.argv[1]).read(); SH = json.load(open(sys.argv[2]))
sec = lambda n: re.search(r"\n    %s\s*= \{(.*?)\n    \}," % n, c, re.S).group(1)
o = [int(v) for v in re.findall(r'\{ "\w+", "\w+", (\d+) \}', sec("PIECES"))]
for k, v in re.findall(r'\{ "(\w+)", \d, (\d+) \}', sec("WORN")): o += [int(v) + i * 10 for i in range(SH[k]["strips"] * SH[k]["links"])]
for v, n in re.findall(r'\{ "\w+",\s*"\w+",\s*(\d+), (\d+) \}', sec("FX")): o += [int(v) + i * 10 for i in range(int(n))]
print(*o); print("lamp walker spare pad self_chip hb1 hb2 cnt1 cnt2 living_trigger all_trigger synth " + " ".join("synth%d" % i for i in range(2, 21))); print("living inside")
print("SLASH|20|b1;DASH|20|b2;DRAW|20|b3;STORM|20|b4;JUMP|20|b5;AUTO|20|b6;RUN|20|b7;WHITE CUT|20|b8;RAMPAGE|20|b9;AIR CUTS|20|b10;MOVE|22|joy1")
PY
DOTNET_TieredCompilation=0 timeout 110 dotnet luacs/bench_yoru/out/bench_yoru.dll venv/lib/python3.13/site-packages/melon_lua/preamble.lua "$1" yoru/bench.cfg $2 $3 $4
