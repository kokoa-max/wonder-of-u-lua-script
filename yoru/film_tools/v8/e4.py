import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('/home/user/yoru/tools/draw_fire.py', [
('''COL = [(0.0, (255, 200, 72)), (0.14, (255, 208, 82)), (0.36, (255, 222, 102)), (0.62, (255, 235, 132)), (0.84, (255, 246, 176)), (1.0, (255, 253, 222))]      # pale gold (the user: "make the aura less orange")
''',
'''# pale gold in the light itself (the user: "make the aura less orange"), a slight orange only at its border ("The aura has slight orange colors around the border", as in the video)
COL = [(0.0, (255, 150, 56)), (0.07, (255, 164, 64)), (0.18, (255, 190, 80)), (0.34, (255, 214, 98)), (0.60, (255, 233, 132)), (0.84, (255, 246, 178)), (1.0, (255, 253, 222))]
'''),
("I = np.clip(.94 * c ** 1.12 + .10 * g + .14 * g2, 0, .97); return colour(I, np.clip(.88 * c ** 1.4 + .08 * g, 0, 1))\ndef young", "I = np.clip(.94 * c ** 1.10 + .15 * g + .17 * g2, 0, .97); return colour(I, np.clip(.88 * c ** 1.4 + .05 * g, 0, 1))\ndef young"),
])
