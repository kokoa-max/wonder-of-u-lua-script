# the same moment close up with different settings of draw_fire: close.py <out> <scene:picture> '<variant>|<variant>...' [lower edge] [ppm]
import sys
OUT, WHAT, V = sys.argv[1:4]; LOW = sys.argv[4] if len(sys.argv) > 4 else '-.85'; PP = sys.argv[5] if len(sys.argv) > 5 else '420'
sys.argv = ['x', OUT, WHAT, V, PP]
src = open('yoru/p10/vary.py').read().replace("w=430", "w=460").replace("434", "464").replace("im = picture(f, PPM, f['cx'], .20)", "im = picture(f, PPM, f['cx'], %s)" % LOW)
src = src.replace("[part('before', i, 'before') if s == 'aura2' else part(s, i, s, 0)] * (s == 'aura2') + ", "")
exec(compile(src, 'vary', 'exec'))
