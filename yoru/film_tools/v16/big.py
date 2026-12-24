# single film pictures in large: big.py <scene> <n,n,...> <pixels a metre> <middle x> <out> [columns]
import sys, json
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
s, N, ppm, cx, out = sys.argv[1], [int(v) for v in sys.argv[2].split(',')], float(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
F = json.load(open('yoru/film/%s.json' % s)); low = VIEW[s][2]; I = [picture(F[i], ppm, cx, low) for i in N]; co = int(sys.argv[6]) if len(sys.argv) > 6 else 1
W, H = I[0].size; o = Image.new('RGB', (W * co, H * -(-len(I) // co)))
for k, i in enumerate(I): o.paste(i, (W * (k % co), H * (k // co)))
o.save(out); print(o.size)
