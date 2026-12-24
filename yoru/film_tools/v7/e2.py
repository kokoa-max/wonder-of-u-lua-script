import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('5_body.lua', [
 ('    if not S.act and not S.air and not S.down and (S.walk.q or 0) < 0.05 and (abs(S.vx or 0) < 0.3 or S.phase == 2) then K.ghosts("c_stand"',
  '    -- (not while he is being hurt: a standing copy of him would hide how he is thrown back)\n    if not S.act and not S.air and not S.down and S.t - S.painT > 0.4 and (S.walk.q or 0) < 0.05 and (abs(S.vx or 0) < 0.3 or S.phase == 2) then K.ghosts("c_stand"')])
rep('8_moves.lua', [
 ('            K.gore(x, y, lerp(0.9, 2.0, big), (S.face > 0) and rand(120, 200) or rand(-20, 60))\n',
  '            -- (it flies out on the side the hit came from, away from him: so he himself can be seen)\n            local d = S.face * S.painSide\n            if S.painT == S.t and not S.act then x = x - d * 0.12 end\n            K.gore(x, y, lerp(0.9, 2.0, big), (d > 0) and rand(-15, 45) or rand(135, 195))\n')])
rep('1_config.lua', [('sword = { a1 = 8, r1 = 66, b = 38, a2 = 27, r2 = 34 } },', 'sword = { a1 = 10, r1 = 66, b = 53, a2 = 27, r2 = 34 } },')])
p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/p7/look.py'; s = open(p).read()
s = s.replace("St()['A']['x'] + .1, 0.16, t))", "St()['A']['x'] + .1, 0.16 - (St()['A']['y'] if case == 'air' else 0), t))"); open(p, 'w').write(s)
