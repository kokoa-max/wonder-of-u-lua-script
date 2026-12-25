# THE EDIT: which piece of which film comes when, with what words. Used by show_draw.py (pictures) and show_sound.py (sound).
#   a, b = from which to which picture of the film; slow = [(from, to, how many times slower)]; cap = [(from picture, button, name, words)]
import json
TR = 16                                                     # pictures a cut from one shot to the next takes
SHOTS = [
 dict(s="title2", a=0, b=197, kind="title"),
 dict(s="walk", a=4, b=231, cap=[(0, "stick", "JOYSTICK", "He walks calmly, one hand on the scabbard.")]),
 dict(s="run", a=6, b=233, cap=[(0, "run", "RUN", "On or off. He shoots along, and his eye leaves a red line.")]),
 dict(s="jump", a=4, b=141, cap=[(0, "jump", "JUMP", "Right over their heads.")]),
 dict(s="slash", a=6, b=301, slow=[(212, 266, 2.5)], cap=[(0, "slash", "SLASH", "Three cuts. His afterimages repeat every one of them.")]),
 dict(s="dash", a=8, b=112, slow=[(29, 45, 3)], cap=[(0, "dash", "DASH", "Right through everyone in his way.")]),
 dict(s="draw", a=8, b=235, cap=[(0, "draw", "DRAW", "They are only cut when the sword clicks shut.")]),
 dict(s="storm", a=8, b=295, cap=[(0, "storm", "STORM", "Everyone around him floats and gets cut from all sides.")]),
 dict(s="dodge", a=8, b=192, slow=[(29, 42, 4), (113, 136, 2.5)], cap=[(0, None, "DODGE", "By himself. The bullet only finds an afterimage."), (88, None, "HURT", "It takes 2.5 seconds until he can dodge again.")]),
 dict(s="auto", a=8, b=295, cap=[(0, "auto", "AUTO", "On or off. He fights on his own.")]),
 dict(s="wake", a=4, b=351, cap=[(0, None, "0 HEALTH", "He goes down, but he is not done yet."), (196, None, "SECOND FORM", "The veil is gone, and he has 1000 new health.")]),
 dict(s="aura2", a=0, b=257, cap=[(0, None, "GOLDEN FIRE", "And a whirl like water around his feet."), (126, None, "BLEEDING OUT", "Every 3 seconds he loses 20 health.")]),
 dict(s="move2", a=4, b=231, cap=[(0, "run", "RUN", "The fire and the red line stream behind him.")]),
 dict(s="slash2", a=8, b=175, cap=[(0, "slash", "SLASH", "Now five cuts, and two more that fly off.")]),
 dict(s="dash2", a=8, b=145, cap=[(0, "dash", "DASH", "Through everyone, and back through them again.")]),
 dict(s="rampage2", a=8, b=205, cap=[(0, "rampage", "RAMPAGE", "Back and forth, then one cut across the whole screen.")]),
 dict(s="air2", a=8, b=385, cap=[(0, "aircuts", "AIR CUTS", "He sits still. His afterimages do the cutting.")]),
 dict(s="white2", a=8, b=265, cap=[(0, "white", "WHITE CUT", "Everything in its way is gone for good.")]),
 dict(s="last2", a=232, b=459, cap=[(0, None, "LAST ATTACK", "Comes by itself after every third WHITE CUT.")]),
 dict(s="dodge2", a=8, b=170, slow=[(29, 46, 3)], cap=[(0, None, "DODGE", "Every 0.6 seconds now, and he cuts right back.")]),
 dict(s="down2", a=4, b=321, cap=[(0, None, "0 HEALTH AGAIN", "He breaks up into afterimages."), (222, None, "ANY BUTTON", "Brings him back in his first form.")]),
 dict(s="title2", a=0, b=234, kind="end"),
]
def places(q):
    """the places in the film for every picture of the shot (with a soft change into slow motion and out of it)"""
    out, p, sl = [], float(q["a"]), 1.0
    while p < q["b"] - 1:
        out.append((p, 1 / sl)); want = 1.0
        for x, y, k in q.get("slow", []):
            if x <= p < y: want = k
        sl += max(-.5, min(.5, want - sl)); p += 1 / sl
    return out
PLACES = [places(q) for q in SHOTS]
def timeline():
    """for every picture of the video: [(shot, picture of the shot)], or two of them and how far the cut between them is (0..TR-1)"""
    T = []
    for k, P in enumerate(PLACES):
        head = TR if k else 0; tail = TR if k + 1 < len(PLACES) else 0
        for j in range(head, len(P) - tail): T.append(((k, j), None, 0))
        if tail:
            for t in range(TR): T.append(((k, len(P) - TR + t), (k + 1, t), t))
    return T
LINE = timeline()
if __name__ == "__main__":
    n = 0
    for k, q in enumerate(SHOTS): print("%5.1f s  %4.1f s  %s" % (n / 60, len(PLACES[k]) / 60, q["s"] + " " + q.get("kind", ""))); n += len(PLACES[k]) - TR
    print(len(LINE), "pictures =", round(len(LINE) / 60, 1), "s")
