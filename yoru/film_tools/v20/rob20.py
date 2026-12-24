# the robe while he stops and turns, at many different moments: how many picture pixels of the trousers show in the worst picture. rob20.py (env CHIP, SHAPES, SIDE)
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
import numpy as np
from PIL import Image
_open = Image.open
def _o(p, *a, **k):                                   # (the old cord has two links more: their pictures are in the copy of version 19)
    if isinstance(p, str) and not os.path.exists(p) and '/textures/' in p: p = p.replace('/home/user/yoru/textures/', '/home/user/yoru/previous/before20/textures/')
    return _open(p, *a, **k)
Image.open = _o
exec(open('yoru/naked.py').read()); SD = int(os.environ.get('SIDE', 1)); start(); secs(1.2); G["__BTN"]["b7"] = True; frames(2); G["__BTN"]["b7"] = False; secs(.2); W_ = []
for wait in (31, 37, 44, 50):
    stick(SD); frames(wait); stick(-SD); frames(wait // 2 + 9); stick(0); worst = 0
    for i in range(20): frames(1); A = St()['A']; v, _ = naked(snap(), A['x'], A['y']); worst = max(worst, v)
    W_.append(round(worst, 1)); secs(.5)
print('ROBE', os.environ.get('CHIP', '')[-8:], 'side', SD, 'worst picture after each stop:', W_, 'errors', errors()[:1])
