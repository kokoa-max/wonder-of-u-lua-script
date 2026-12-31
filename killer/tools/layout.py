"""Where everything is on the player's screen, after the user's own sketch. x and y count from the middle of the screen (right and up are positive), in the units of the game's panel; w and h are the size there.
Nothing that can be pressed lies under or over anything else: the game does not say which of two buttons would be on top.
name in the script: (x, y, w, h, picture, what brings it onto the screen: an output of the chip, or None = always there, or "" = the script itself, on the screen when he is placed)"""
SKILL = {"yellow": (742, -296, 158), "green": (590, -412, 158), "darkblue": (880, -412, 158), "lightblue": (590, -182, 158), "red": (886, -166, 196)}                  # the yellow one in the middle, the others round it, red the biggest
ICON = {"yellow": "skill_yellow", "green": "skill_green", "darkblue": "skill_blue", "lightblue": "skill_light_blue", "red": "skill_red"}
SMALL = {"run": (440, -176, 114), "switch": (440, -300, 114), "mission": (440, -424, 114), "jump": (314, -424, 114), "auto": (925, 330, 114), "debug": (575, 470, 114)}
CARD = (-840, 420, 470)                                                              # the card of his prescript (cyan; the red one of a secret prescript lies in the same place): its middle, its upper edge is at y + 125
WIN = (222, 200, 112)                                                                # the debug window: its middle from left to right, its lower edge, the size of one tile. 3 x 3 weapons, on their right prescript and mode, below them the two secret weapons
A = {}
for g, (x, y, s) in SKILL.items():
    A[g] = (x, y, s, s, ICON[g], "yellow_on" if g == "yellow" else "red_on" if g == "red" else "first_on", True)
    if g == "red": A["gray"] = (x, y, s, s, "skill_red_gray", "red_off", False)
    else: A[g + "_g"] = (x, y, s, s, ICON[g] + "_gray", "yellow_off" if g == "yellow" else "ride1_on", False)                       # (in gray while he sits on his motorcycle)
for g, (x, y, s) in SKILL.items():
    if g == "yellow": continue
    A[g + "2"] = (x, y, s, s, ICON[g] + "2", "red2_on" if g == "red" else "gold_on", False)
    if g == "red": A["gray2"] = (x, y, s, s, "skill_red2_gray", "red2_off", False)
    else: A[g + "2_g"] = (x, y, s, s, ICON[g] + "2_gray", "ride2_on", False)
for g, (x, y, s) in SMALL.items(): A[g] = (x, y, s, s, g, None, True)
RED = SKILL["red"]; PX = RED[2] / 256.0                                              # (the pictures of the skills are drawn 256 to the size of a button; the fire's lower edge is 6 of those pixels above the middle of the red one)
for i in (1, 2, 3): A["fire%d" % i] = (RED[0], RED[1] + (6 + 186) * PX, 344 * PX, 372 * PX, "fire%d" % i, "", False)
x, y, w = CARD; TOP, ROW = 78, 57                                                      # (its strips are one unit higher than they need to be, so that no gap can show between them)
for pre in ("", "s"):
    A[pre + "card"] = (x, y + 125 - TOP / 2, w, TOP + 1, pre + "card", pre + "card_on", pre == "")
    for i in (1, 2, 3): A["%sline%d" % (pre, i)] = (x, y + 125 - TOP - ROW * (i - .5), w, ROW + 1, "%sline%d" % (pre, i), pre + "lines_on", False)
    A[pre + "cleared"] = (x, y + 125 - TOP - ROW * 1.5, w, ROW * 3 + 1, pre + "cleared", pre + "clear_on", False)
x, y, t = WIN
for n in range(9): A["use%d" % (n + 1)] = (x + (n % 3 - 2) * t, y + (2.5 - n // 3) * t, t, t, "dbg_w%d" % (n + 1), "debug_on", False)
for i, (g, pic) in enumerate((("todo", "dbg_todo"), ("done", "dbg_done"), ("form1", "dbg_form1"), ("form2", "dbg_form2"))): A[g] = (x + (1 + i % 2) * t, y + (2.25 - 1.5 * (i // 2)) * t, t, 1.5 * t, pic, "debug_on", False)
for i, g in enumerate(("clone", "bike")): A[g] = (x - 2.5 * t + 5 * t * (i + .5) / 2, y - .5 * t, 5 * t / 2, t, "dbg_" + g, "debug_on", False)
# he counts his weapons (Un ... Neuf), and PRESCRIPT_: at the top in the middle, one at a time. The debug window reaches into the same place: the script never shows both
SAY = (0, 440)
for i in range(1, 10): A["word%d" % i] = (*SAY, 400, 96, "word%d" % i, "", False)
A["news"] = (*SAY, 416, 80, "news", "", False); SPOKEN = {"word%d" % i for i in range(1, 10)} | {"news"}
JOYSTICK = (-880, -250, 320)
UNTOUCHED = {p + g for p in ("", "s") for g in ("card", "line1", "line2", "line3", "cleared")} | SPOKEN  # only to look at. (The flames are a part of the red button: whichever of the two is on top, a tap there means RED)
WORDS = {"line1": 30, "line2": 30, "line3": 30, "sline1": 30, "sline2": 30, "sline3": 30, "scard": 34, "switch": 17}                       # the script writes on these: the size of the letters
# five panels, so that none is bigger than the biggest one that is known to run (16 things on one): the joystick and all skills on the first, the small buttons and the words on the second, the debug window on the
# third, the two cards on the fourth (it is the only one that comes with words of its own: whatever the game should think of them, all buttons are there), the flames and the gray skills on the fifth
def panel_of(g): return 1 if g.rstrip("2") in SKILL or g in ("gray", "gray2") else 2 if g in SMALL or g in SPOKEN else 4 if g in UNTOUCHED else 5 if g.endswith("_g") or g[:4] == "fire" else 3
PANELS = [[g for g in A if panel_of(g) == p] for p in (1, 2, 3, 4, 5)]
def boxes(shown=None):
    """name -> (left, bottom, right, top) of everything (or of what is on the screen)"""
    return {g: (a[0] - a[2] / 2, a[1] - a[3] / 2, a[0] + a[2] / 2, a[1] + a[3] / 2) for g, a in A.items() if shown is None or g in shown}
if __name__ == "__main__":
    # nothing that can be pressed may touch anything else that is there at the same time
    every = [(None, "debug_on", *skills, *card) for skills in (("red_on", "first_on", "yellow_on"), ("red2_on", "gold_on", "yellow_on"), ("red_off", "ride1_on", "yellow_off"), ("red2_off", "ride2_on", "yellow_off"))
             for card in (("card_on", "lines_on"), ("card_on", "clear_on"), ("scard_on", "slines_on"), ("scard_on", "sclear_on"))]; bad = 0
    assert {a[5] for a in A.values()} - {""} == {o for e in every for o in e}
    for S in ({g for g, a in A.items() if a[5] in e} for e in every):
        B = boxes(S); L = sorted(B)
        for i, p in enumerate(L):
            for q in L[i + 1:]:
                a, b = B[p], B[q]; o = min(a[2], b[2]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[1], b[1])
                if min(o) <= 1.01: continue
                ra, rb = A[p], A[q]; d = ((ra[0] - rb[0]) ** 2 + (ra[1] - rb[1]) ** 2) ** .5; round_ = min(ra[2], ra[3], rb[2], rb[3]) > 100 and not (p[:3] in ("use", "for", "tod", "don") or q[:3] in ("use", "for", "tod", "don"))         # (tiles are square)
                if round_ and d > (ra[2] + rb[2]) / 2 * .985: continue                # (round buttons: only their corners, which are empty)
                print("over each other:", p, q, [round(v) for v in o]); bad += 1
        out = [g for g, b in B.items() if b[0] < -1137 or b[2] > 1137 or b[1] < -556 or b[3] > 556]; print(len(S), "things at once" + (", off the screen: %s" % out if out else ""), end="; ")
    B = boxes(); w = B["word1"]; n_ = B["news"]; w = (min(w[0], n_[0]), min(w[1], n_[1]), max(w[2], n_[2]), max(w[3], n_[3])); hits = [g for g, b in B.items() if g not in SPOKEN and min(min(w[2], b[2]) - max(w[0], b[0]), min(w[3], b[3]) - max(w[1], b[1])) > 0]
    print(); print("where he counts there is also:", hits); bad += sum(A[g][5] != "debug_on" for g in hits)
    print(len(A), "things and a joystick,", bad, "overlaps | on the five panels:", [len(p) + (i == 0) for i, p in enumerate(PANELS)])
