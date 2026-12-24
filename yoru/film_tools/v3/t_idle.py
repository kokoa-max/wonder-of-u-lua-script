# WHAT=idle: the little glitch while he just stands; WHAT=sword: he jumps, walks and turns with the sword in his hand
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); start(); secs(2.0); F = []; W_ = os.environ['WHAT']
def shotit(t): A = St()["A"]; F.append(show(snap(), 300, 330, 150, A["x"], .12 - A["y"], t))
if W_ == 'idle':
    n = 0; seen = 0
    while n < 60 * 26 and len(F) < 20:
        frame(); n += 1; g = St()["gz"]; on = St()["tear"]["on"]
        if on: seen += 1; shotit("%.2f s" % (n / 60))
        elif n % 240 == 0: shotit("%.2f s -" % (n / 60))
    print("idle glitch seen in", seen, "of", n, "pictures")
else:
    def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
    go("b1"); secs(1.35); go("b5")
    for i in range(12): frames(7); shotit("jump %d" % i)
    secs(.4); stick(.6)
    for i in range(4): frames(9); shotit("walks %d" % i)
    stick(-.6)
    for i in range(4): frames(5); shotit("turns %d" % i)
sheet(F[:20], 10, 'yoru/y2/sh/%s.png' % W_); print(W_, len(F), errors()[:2])
