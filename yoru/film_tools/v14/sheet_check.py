# moments of a clip side by side: sheet_check.py <folder with the pictures> <out>
import sys
from PIL import Image
P = sys.argv[1] + '/%05d.jpg'
a = [Image.open(P % (60 + 3 * i)).crop((400, 20, 880, 680)).resize((240, 330)) for i in range(2)] + [Image.open(P % (150 + 3 * i)).crop((400, 20, 880, 680)).resize((240, 330)) for i in range(6)]
b = [Image.open(P % (545 + 4 * i)).crop((330, 20, 890, 680)).resize((280, 330)) for i in range(7)]
c = [Image.open(P % i).resize((480, 270)) for i in (815, 850, 960, 1010)]
o = Image.new('RGB', (1960, 330 * 2 + 270 + 8))
for i, q in enumerate(a): o.paste(q, (i * 244, 0))
for i, q in enumerate(b): o.paste(q, (i * 280, 334))
for i, q in enumerate(c): o.paste(q, (i * 490, 668))
o.save(sys.argv[2]); print(o.size)
