#!/bin/bash
# test copies of the script as it is now: the normal one, one that begins in the second form, one without the last attack (for the tests of the white cut alone)
cd /tmp/claude-0/s/411227670288/scratchpad/yoru; cp /home/user/yoru/yoru.lua p9/final9.lua; cp p9/final9.lua v16/try1.lua
sed 's/START_PHASE2 *= *false/START_PHASE2 = true/; s/WHITE_COOLDOWN *= *[0-9.]*/WHITE_COOLDOWN = 0.1/' p9/final9.lua > p9/final9_two.lua
sed 's/LAST_AFTER *= *[0-9]*/LAST_AFTER = 0/' p9/final9.lua > p9/final9_white.lua; grep -c "START_PHASE2 = true" p9/final9_two.lua; grep -c "LAST_AFTER = 0" p9/final9_white.lua
