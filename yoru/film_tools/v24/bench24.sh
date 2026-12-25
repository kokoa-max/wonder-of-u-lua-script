#!/bin/bash
# like bench20.sh, but the game answers findAll (LIST=objects) and counts (COUNT=1): bench24.sh <chip.lua> <ticks> <pictures> [raw|sys]
cd /tmp/claude-0/s/411227670288/scratchpad; sed -n '/^python3 -I/,/^PY$/p' yoru/v20/bench20.sh > yoru/v24/cfg.sh; SHAPES= bash yoru/v24/cfg.sh "$1"
DOTNET_TieredCompilation=0 timeout 110 dotnet luacs/bench_ban/out/bench_ban.dll venv/lib/python3.13/site-packages/melon_lua/preamble.lua "$1" yoru/bench.cfg $2 $3 $4
