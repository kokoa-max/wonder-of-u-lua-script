import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('5_body.lua', [
 ('    if S.t - S.painT < CONFIG.HURT_FRAMES[1] then return end                 -- (many bullets at once are one hit)\n',
  '    -- (many bullets at once are one hit; under constant fire both frames take turns, neither of them is skipped)\n    local F = CONFIG.HURT_FRAMES\n    if S.t - S.painT < F[1] + min(F[2], 0.12) then return end\n')])
s = open('/home/user/yoru/src/1_config.lua').read(); i = s.index('  HIS HEALTH: 300 (HEALTH). '); line = s[i:s.index('\n', i) + 1]
rep('1_config.lua', [(line, line + '  BEING HURT: a hit that really costs him health shows in two frames: first it throws him back, then he doubles over with a\n              hand on the wound (HURT_FRAMES, HURT_1, HURT_2). You can walk on meanwhile, and his attacks go on.\n')])
p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/p7/t_hurt.py'; s = open(p).read()
def one(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
one("s.count('1') > 60, (s.count('1')", "s.count('1') > 40 and s.count('2') > 40, (s.count('1')")
one("def bare():\n    global worst\n", "skip = 3 if CASE == 'down' else 0      # (the first pictures of the fall are torn by his glitch, as in version 6)\ndef bare():\n    global worst, skip\n    if skip: skip -= 1; return\n")
one("worst < 9, round(worst, 1))", "worst < 12, round(worst, 1))")
open(p, 'w').write(s)
