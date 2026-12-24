p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film_sim.py'; s = open(p).read()
def one(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
one("S1_ = SC_[:-1] if SC_.endswith('2') else SC_\n", "S1_ = SC_[:-1] if SC_.endswith('2') else SC_\nif S1_.startswith('hurt'): os.environ['SET'] = (os.environ.get('SET', '') + ';DODGE_ON=false').strip(';')\n")
one('SETUP = {"stand": [],', 'SETUP = {"hurt": [2.6], "hurtsword": [6.5], "hurtwalk": [9.0], "hurtgun": [2.6], "stand": [],')
one('if S1_ == "stand": CAM["z"] = 400;', '''def hits(times, d=40):
    todo = list(times)
    def e(t):
        while todo and t >= todo[0]: todo.pop(0); shot(d, len(todo) % 2)
    return e
if S1_ == "hurt": CAM.update(z=330, low=.3); X = St()["A"]["x"]; rec(2.3, "hurt", cx=X + .55, each=hits([.5, 1.4]))
if S1_ == "hurtsword": G["__BTN"]["b1"] = True; frames(2); G["__BTN"]["b1"] = False; secs(1.7); CAM.update(z=330, low=.3); X = St()["A"]["x"]; rec(1.4, "hurt", cx=X + .3 * St()["face"], each=hits([.45]))
if S1_ == "hurtwalk": stick(1.0); secs(.8); CAM.update(z=300, low=.3); CAM["x"] = None; rec(2.4, "hurt", each=hits([.4, 1.1, 1.8], 20))
if S1_ == "hurtgun": CAM.update(z=330, low=.3); X = St()["A"]["x"]; rec(2.1, "hurt", cx=X + .55, each=hits([.3 + i * .09 for i in range(12)], 6))
if S1_ == "stand": CAM["z"] = 400;''')
open(p, 'w').write(s)
s = open('/tmp/claude-0/s/411227670288/scratchpad/yoru/p6/film6.py').read()
a = s.index('#        scene, from, to'); b = s.index('FILMS = {')
s = s[:a] + '''#        scene, from, to, times (slow), pixels a metre, middle, ground, button, caption
SHOTS = [("hurt", 12, 82, 1, 330, None, .30, None, "Hurt: two frames"), ("hurt", 28, 62, 5, 330, None, .30, None, "Hurt: two frames"),
         ("hurtwalk", 6, 140, 1, 300, None, .30, None, "He can walk on while he is hit"), ("hurtsword", 14, 62, 3, 330, None, .30, None, "With the sword in his hand"),
         ("hurt2", 12, 82, 1, 330, None, .30, None, "Second form"), ("hurt2", 28, 62, 4, 330, None, .30, None, "Second form"), ("hurtgun2", 6, 120, 1, 330, None, .30, None, "Under constant fire")]
''' + s[b:]
s = s.replace('# the clip of version 6: film6.py', '# the clip of version 7: film7.py').replace('film6.py', 'film7.py')
open('/tmp/claude-0/s/411227670288/scratchpad/yoru/p7/film7.py', 'w').write(s)
