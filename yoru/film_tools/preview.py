# the preview picture: his moves, each with its button. preview.py <out.png>
import sys
OUTP_ = sys.argv[1]; sys.argv = [sys.argv[0], "none"]
src = open('yoru/film_draw.py').read(); exec(src[:src.index('if __name__ == "__main__":')])
T1, T2, T3 = ImageFont.truetype(BOLD, 60), ImageFont.truetype(BOLD, 30), ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 24)
CW, CH, CAP, G_ = 900, 470, 104, 12
def cell(s, i, ppm, cx, low):
    global W, H
    W, H = CW, CH; fr = FILMS[s][i]; return picture(fr, ppm, fr["cx"] if cx is None else cx, low)
B = '/home/user/yoru/textures/buttons/'
CELLS = [("walk", 80, 232, None, .20, None, "Joystick half way: he walks", "The robe is moved by his legs and by the air"),
         ("run", 118, 222, -.55, .22, None, "Joystick further: he runs", "The same walk with far quicker steps, 10 m a second"),
         ("slash", 48, 212, 2.25, .20, "slash", "SLASH", "Three cuts, his afterimages repeat every one of them"),
         ("dash", 36, 111, 3.85, .42, "dash", "DASH", "Through everyone in his way in an instant"),
         ("draw", 137, 150, 4.75, .34, "draw", "DRAW", "They are only cut when the sword clicks shut"),
         ("storm", 110, 152, 2.55, .30, "storm", "STORM", "It is held still until his own last cut"),
         ("dodge", 45, 168, 2.02, .32, None, "He dodges by himself", "The hit only finds an afterimage, he is behind them"),
         ("down", 14, 176, None, .26, None, "300 health", "At 0 he falls, any button brings him back")]
w_, rows = CW * 2 + G_ * 3, (len(CELLS) + 1) // 2; head = 118
o = Image.new('RGB', (w_, head + rows * (CH + CAP + G_) + 64), (30, 26, 32)); d = ImageDraw.Draw(o)
d.text((G_ + 14, 24), "YORU", font=T1, fill=(244, 232, 206)); d.text((G_ + 230, 48), "a very quick samurai with afterimages", font=T2, fill=(176, 190, 226))
for k, (s, i, ppm, cx, low, b, t, u) in enumerate(CELLS):
    x, y = G_ + (k % 2) * (CW + G_), head + (k // 2) * (CH + CAP + G_)
    o.paste(cell(s, i, ppm, (FILMS[s][i]["cx"] + cx) if s == "run" else cx, low), (x, y)); d.rectangle((x, y + CH, x + CW - 1, y + CH + CAP - 1), fill=(62, 46, 40)); tx = x + 24
    if b: q = Image.open(B + b + '.png').convert('RGBA').resize((100, 100), Image.LANCZOS); o.paste(q, (x + 10, y + CH + 1), q); tx = x + 122
    d.text((tx, y + CH + 16), t, font=T2, fill=(246, 234, 208)); d.text((tx, y + CH + 58), u, font=T3, fill=(214, 200, 182))
d.text((G_ + 14, o.height - 48), "Also: JUMP, and AUTO (he fights by himself).   Pictures from my own test world, not from the game.", font=T3, fill=(170, 160, 160))
o.save(OUTP_); print(o.size)
