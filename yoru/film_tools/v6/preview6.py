# the preview picture: both forms, each move with its button, and how the buttons change. preview5.py <out.png>
import sys, json
OUTP_ = sys.argv[1]; sys.argv = [sys.argv[0], "none"]
src = open('yoru/film_draw.py').read(); exec(src[:src.index('if __name__ == "__main__":')])
T1, T2, T3 = ImageFont.truetype(BOLD, 60), ImageFont.truetype(BOLD, 30), ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 24)
CW, CH, CAP, G_ = 900, 470, 104, 12; B = '/home/user/yoru/textures/buttons/'
CELLS = [("walk", 87, 232, None, .20, None, "He walks faster", "Twice as quick as before, the white robe still hangs calmly"),
         ("run", 104, 222, -.55, .22, "run", "RUN on / off", "The same walk, only much faster"),
         ("wake", 159, 158, None, .34, None, "Health at 0: his second form", "Veil off, golden fire, 400 health, everything quicker"),
         ("SWITCH", 0, 0, 0, 0, None, "The buttons change with him", "DRAW and STORM go away, three stronger moves appear"),
         ("slash2", 126, 74, 7.2, .7, "slash", "SLASH, second form", "Five cuts, then two that fly 20 m"),
         ("dash2", 34, 92, 6.0, .7, "dash", "DASH, second form", "Through everybody, and back again"),
         ("draw2", 51, 88, .55, .85, "rampage", "RAMPAGE", "Back and forth through everybody, then one huge cut"),
         ("storm2", 155, 88, .6, .75, "aircuts", "AIR CUTS", "He only sits and glitches, his afterimages do all the cutting"),
         ("white", 78, 84, 0, .75, "white", "WHITE CUT 1: his face", "The camera goes close to his face, a light runs through his eye"),
         ("white", 112, 84, 0, .75, "white", "WHITE CUT 2: the slash", "Out again: one huge thin white slash through a black world"),
         ("white", 159, 84, 0, .75, "white", "WHITE CUT 3: gone", "The world turns white, everything in its path is deleted"),
         ("dodge2", 40, 168, None, .32, None, "He dodges by himself", "In his second form again after 0.6 seconds")]
FILMS2 = {s: json.load(open('yoru/film/%s.json' % s)) for s in {c[0] for c in CELLS} if s != "SWITCH"}
def cell(s, i, ppm, cx, low):
    global W, H
    W, H = CW, CH; fr = FILMS2[s][i]; return picture(fr, ppm, fr["cx"] if cx is None else cx, low)
def switch():
    im = Image.new('RGB', (CW, CH), (40, 38, 56)); d = ImageDraw.Draw(im)
    def icon(b, x, y, n): q = Image.open(B + b + '.png').convert('RGBA'); m = round(n * q.width / 256); q = q.resize((m, m), Image.LANCZOS); im.paste(q, (int(x - m / 2), int(y - m / 2)), q)
    d.text((62, 34), "first form", font=T2, fill=(176, 190, 226)); d.text((560, 34), "second form", font=T2, fill=(255, 214, 104))
    icon("draw", 140, 170, 170); icon("storm", 140, 350, 170)
    d.polygon([(292, 246), (372, 246), (372, 216), (428, 262), (372, 308), (372, 278), (292, 278)], fill=(255, 214, 104))
    icon("rampage", 560, 180, 170); icon("aircuts", 760, 180, 170); icon("white", 660, 362, 170)
    return im
w_, rows = CW * 2 + G_ * 3, (len(CELLS) + 1) // 2; head = 118
o = Image.new('RGB', (w_, head + rows * (CH + CAP + G_) + 64), (30, 26, 32)); d = ImageDraw.Draw(o)
d.text((G_ + 14, 24), "YORU", font=T1, fill=(244, 232, 206)); d.text((G_ + 230, 48), "and his second form", font=T2, fill=(255, 214, 104))
for k, (s, i, ppm, cx, low, b, t, u) in enumerate(CELLS):
    x, y = G_ + (k % 2) * (CW + G_), head + (k // 2) * (CH + CAP + G_)
    o.paste(switch() if s == "SWITCH" else cell(s, i, ppm, (FILMS2[s][i]["cx"] + cx) if s == "run" else cx, low), (x, y)); d.rectangle((x, y + CH, x + CW - 1, y + CH + CAP - 1), fill=(62, 46, 40)); tx = x + 24
    if b: q = Image.open(B + b + '.png').convert('RGBA').resize((100, 100), Image.LANCZOS); o.paste(q, (x + 10, y + CH + 1), q); tx = x + 122
    d.text((tx, y + CH + 16), t, font=T2, fill=(246, 234, 208)); d.text((tx, y + CH + 58), u, font=T3, fill=(214, 200, 182))
d.text((G_ + 14, o.height - 48), "Also: JUMP, and AUTO (he fights by himself).   Pictures from my own test world, not from the game.", font=T3, fill=(170, 160, 160))
o.save(OUTP_); print(o.size)
