# running poses with one knee bent forward, baked side by side: knee.py <out.png> '<POSE body>' ...      (AIR, MOMENT, FORM as in bake_run.py)
import os, subprocess, sys
from PIL import Image
SP = '/tmp/claude-0/s/411227670288/scratchpad/'; D = SP + 'yoru/v17/kn/'; q = []; F = os.environ.get('FORM', '1')
for n, pose in enumerate(sys.argv[2:]):
    os.makedirs(D + str(n), exist_ok=True); e = dict(os.environ, CHIP='/home/user/yoru/yoru.lua')
    if pose != '-': e['POSE'] = pose
    q.append(subprocess.Popen([SP + 'venv/bin/python', '-I', '/home/user/yoru/tools/bake_run.py', D + str(n), F], cwd=SP, env=e, stdout=subprocess.PIPE, stderr=subprocess.STDOUT))
for n, p in enumerate(q): print(n, p.communicate(timeout=100)[0].decode().strip().split('\n')[-1][:330])
I = [Image.open(D + '%d/run%s.png' % (n, F)) for n in range(len(q))]; w, h = max(i.width for i in I) + 16, max(i.height for i in I) + 16
o = Image.new('RGBA', (w * min(2, len(I)), h * ((len(I) + 1) // 2)), (125, 123, 118, 255))
for k, i in enumerate(I): o.alpha_composite(i, ((k % 2) * w + w - i.width - 8, (k // 2) * h + h - i.height - 8))
o = o.resize((o.width * 2, o.height * 2), Image.NEAREST); o.save(sys.argv[1]); print(o.size)
