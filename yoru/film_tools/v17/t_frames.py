# HIS STILL FRAMES (version 17): what is seen of him while he is one of them, when they begin and end: env CASE = first | second | turn | jump | slow | off
import os
CASE = os.environ.get("CASE", "first"); two = CASE == "second"
os.environ["SET"] = "DODGE_ON=false;GLITCH=0" + (";START_PHASE2=true" if two else "") + (";RUN_FRAME=false;HURT_FRAME=false" if CASE == "off" else "")
exec(open('yoru/world.py').read())
start(); secs(2.5); G["__BTN"]["b7"] = True; frames(2); G["__BTN"]["b7"] = False
PARTS = ('head', 'headB', 'body', 'uarm', 'fore', 'hand', 'shin', 'thigh', 'foot', 'scabbard', 'sword', 'robe', 'skirt', 'sleeve', 'cord', 'veil', 'fist')
def seen(): return sorted({q[0] for q in snap() if q[7] and q[7] > .5 and q[0].startswith(PARTS)})
def roll(sec, each=None):
    o = []
    for k in range(int(sec * 60)):
        if each: each(k)
        frame(); S = St(); Z = G["__yoru_k"]["frame"]; o.append((S["oneFrame"] or '-', seen(), Z["wide"], S["A"]["x"], S["vx"] or 0, any(q[0] == 'trail' for q in snap()), len([q for q in snap() if q[0].startswith('stain')])))
    return o
tag = lambda o: ''.join({'run': 'R', 'hurt': 'H', '-': '.'}[q[0]] for q in o)
only = ['headB'] if two else ['head', 'veil_11', 'veil_12', 'veil_13']
rest = seen()
if CASE in ("first", "second"):
    stick(1); o = roll(2.2); s = tag(o); R = [q for q in o if q[0] == 'run']
    check("he becomes the still frame of his run soon after the stick is pushed and stays it", s.strip('.') == 'R' * s.count('R') and s.index('R') < 22 and s[-1] == 'R', s)
    check("while he is it only his head (and the cloth before it) is seen besides", all(q[1] == only for q in R), [q[1] for q in R if q[1] != only][:1])
    check("it is stretched and squashed", max(q[2] for q in R) > 1.1 and min(q[2] for q in R) < .97, (round(min(q[2] for q in R), 2), round(max(q[2] for q in R), 2)))
    check("the red line runs behind his eye", sum(q[5] for q in R[15:]) > .9 * len(R[15:]), sum(q[5] for q in R))
    stick(0); o = roll(1.6); s = tag(o); check("it ends right after the stick is let go, then he is in one piece again", s.count('R') < 20 and 'R' not in s[20:] and o[-1][1] == rest, (s, sorted(set(rest) ^ set(o[-1][1]))))
    check("the red line is gone when he stands", not o[-1][5]); x = St()["A"]["x"]
    shot(60 if two else 25); o = roll(1.2); s = tag(o); H = [q for q in o if q[0] == 'hurt']; check("a hit: one still frame", s.strip('.') == 'H' * len(H) and 21 <= len(H) <= 25, s)
    check("...with his own head on it", all(q[1] == only for q in H), [q[1] for q in H if q[1] != only][:1]); check("...then he is in one piece again", o[-1][1] == rest, sorted(set(rest) ^ set(o[-1][1])))
    if two: check("the blood on his clothes stays on him in it", all(q[6] >= 3 for q in H), [q[6] for q in H][:3])
if CASE == "turn":
    stick(1); roll(1.2); stick(-1); o = roll(1.4); s = tag(o); check("he turns round in the run and goes on as the frame", s[-20:] == 'R' * 20, s); check("nothing else of him is seen then", all(q[1] == only for q in o if q[0] == 'run'))
    stick(0); roll(1.0); stick(1); n = 0
    for k in range(12): stick((1, -1)[k % 2]); o = roll(.15); n += sum(q[0] == 'run' and q[1] != only for q in o)
    stick(0); o = roll(1.5); check("the stick is thrown from side to side: he is always in one piece", n == 0 and o[-1][1] == rest, (n, sorted(set(rest) ^ set(o[-1][1]))))
if CASE == "jump":
    stick(1); roll(1.2); G["__BTN"]["b5"] = True; o = roll(.05); G["__BTN"]["b5"] = False; o += roll(1.9); s = tag(o); check("he jumps out of the run with his jointed body and lands in the frame again", '.' * 12 in s and s[-10:] == 'R' * 10, s)
    G["__BTN"]["b1"] = True; o = roll(.05); G["__BTN"]["b1"] = False; o += roll(2.0); s = tag(o); check("a slash out of the run, then the frame again", '.' * 20 in s and s[-6:] == 'R' * 6, s); check("in one piece all the time", all((q[1] == only) == (q[0] == 'run') for q in o), [q[:2] for q in o if (q[1] == only) != (q[0] == 'run')][:1])
    k0 = len(CALLS) if 'CALLS' in globals() else 0; shot(25); o = roll(1.2); s = tag(o); check("a hit in the run: first the hurt frame, then the run again", s.lstrip('.R').startswith('H' * 20) and s[-6:] == 'R' * 6, s)
if CASE == "slow":
    secs(.8); G["__BTN"]["b7"] = True; frames(2); G["__BTN"]["b7"] = False; secs(.3); check("RUN is off again", not St()["running"], St()["running"]); stick(1); o = roll(2.0); check("walking he is never a still frame", set(tag(o)) == {'.'}, tag(o)); check("...and has no red line in his first form", not any(q[5] for q in o))
if CASE == "off":
    stick(1); o = roll(1.6); check("RUN_FRAME = false: his jointed body runs", set(tag(o)) == {'.'} and all('body' in q[1] for q in o), tag(o)); stick(0); roll(1.0); shot(25); o = roll(.8); check("HURT_FRAME = false: his jointed body flinches", set(tag(o)) == {'.'} and all('body' in q[1] for q in o), tag(o))
finish("FRAMES " + CASE)
