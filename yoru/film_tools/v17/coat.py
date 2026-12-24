# the same pose at other moments of his coat: coat.py <out.png> <form> 'AIR:MOMENT' ...
import os, subprocess, sys
from PIL import Image, ImageDraw
SP = '/tmp/claude-0/s/411227670288/scratchpad/'; D = SP + 'yoru/v17/co/'; F = sys.argv[2]; V = [v.split(':') for v in sys.argv[3:]]; out = {}
for i in range(0, len(V), 4):
    q = []
    for n in range(i, min(i + 4, len(V))):
        os.makedirs(D + str(n), exist_ok=True)
        q.append((n, subprocess.Popen([SP + 'venv/bin/python', '-I', '/home/user/yoru/tools/bake_run.py', D + str(n), F], cwd=SP, env=dict(os.environ, CHIP='/home/user/yoru/yoru.lua', AIR=V[n][0], MOMENT=V[n][1]), stdout=subprocess.PIPE, stderr=subprocess.STDOUT)))
    for n, p in q: t = p.communicate(timeout=100)[0].decode().strip().split('\n')[-1]; print(n, V[n], t[:60] if n else t[:400])
I = [Image.open(D + '%d/run%s.png' % (n, F)) for n in range(len(V))]; w, h = max(i.width for i in I) + 12, max(i.height for i in I) + 12
C = 4 if len(I) > 4 else 2; o = Image.new('RGBA', (w * C, h * -(-len(I) // C)), (125, 123, 118, 255)); g = ImageDraw.Draw(o)
for k, i in enumerate(I): o.alpha_composite(i, ((k % C) * w + w - i.width - 6, (k // C) * h + h - i.height - 6)); g.text(((k % C) * w + 6, (k // C) * h + 6), '%s:%s' % tuple(V[k]), fill=(255, 255, 0))
if C == 2: o = o.resize((o.width * 2, o.height * 2), Image.NEAREST)
o.save(sys.argv[1]); print(o.size)
