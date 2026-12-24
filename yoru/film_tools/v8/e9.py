import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('/home/user/yoru/tools/draw_fire.py', [
("inn = -6 + (tip + 6) * u ** 1.9          # its outer line, its inner line; they meet in the tip",
 "inn = -26 + (tip + 26) * u ** 1.55          # its outer line, its inner line (deep behind him, so that it grows out of him also when the picture is mirrored); they meet in the tip"),
("live = ss(V, y0 - 2, y0 + 7) * (1 - ss(V, y2 - .10 * (y2 - ym), y2));", "live = ss(V, y0 - 2, y0 + (7 if y0 < 30 else 26)) * (1 - ss(V, y2 - .10 * (y2 - ym), y2));"),
])
