# my cut pictures twice as big on the grey of the map: big.py <out> <folder> <names...>
import sys
from PIL import Image
I = [Image.open((sys.argv[2] if n not in ('arc', 'ring', 'line', 'wcut') else '/home/user/yoru/textures') + '/' + n + '.png') for n in sys.argv[3:]]
o = Image.new('RGB', (sum(i.width for i in I) * 2 + 20 * len(I), 1024), (125, 123, 118)); x = 0
for i in I: i = i.resize((i.width * 2, i.height * 2), Image.LANCZOS); o.paste(i, (x, (1024 - i.height) // 2), i); x += i.width + 20
o.save(sys.argv[1]); print(o.size)
