# THE SOUND in the test world: every list plays, never more synthesizers than there are, the raised volume (the game takes it / does not take it), silence before a big cut,
# everything off when the chip stops, the synthesizers ride with the camera. CHIP=... CASE=plain|loud|clamp|few|none t_sound.py
import os, sys
CASE = os.environ.get('CASE', 'plain')
src = open(os.environ['CHIP']).read()
if CASE == 'few': i = src.index('SYNTH_INPUTS    = {'); j = src.index('}', i); src = src[:i] + 'SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5" ' + src[j:]
if CASE == 'none': i = src.index('SYNTH_INPUTS    = {'); j = src.index('}', i); src = src[:i] + 'SYNTH_INPUTS    = { ' + src[j:]
q = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22/t_%s.lua' % CASE; open(q, 'w').write(src); os.environ['CHIP'] = q
exec(open('yoru/world.py').read())
SRC = SRC.replace("    function K.hushSound(time)", "    __yoru_play = playCues\n    function K.hushSound(time)"); assert SRC.count("__yoru_play") == 1
LIM = {'loud': 400.0, 'clamp': 100.0}.get(CASE)
if LIM: DPRE += '''
__LASTV = {}; mechanic.getValue = function(id, k) return __LASTV[tostring(id) .. k] end
do local old = mechanic.setValue; mechanic.setValue = function(id, k, v) if k == "volume" then v = math.min(v, %f) end; __LASTV[tostring(id) .. k] = v; return old(id, k, v) end end
''' % LIM
Living(3.2, own=1); start(); secs(1.5)
K = G["__yoru_k"]; S = St(); CF = G["__yoru_config"]
def voi():
    sv = G["__SV"]
    while sv[voi.n + 1] is not None:
        voi.n += 1; i, a = str(sv[voi.n]).split(":", 1); k, v = a.split("=", 1)
        try: i = int(float(i))
        except ValueError: continue
        voi.v.setdefault(i, {})[k] = float(v)
    return [voi.v.get(i, {}).get("volume", 0) if G["__SWITCH"][i] in (1, True) else 0 for i in range(1000, 1020)]
voi.n = 0; voi.v = {}
tell = [l for l in logs() if 'sound:' in l]; print('   ', tell)
want = {'few': 5, 'none': 0}.get(CASE, 20)
check("the chip finds its synthesizers", any('%d/%d synth' % (want, want) in l for l in tell), tell)
if LIM: check("it asks the game once and hears the answer", any('says %d' % LIM in l for l in tell), tell)
import re
names = sorted(set(re.findall(r'\b(CUE_[A-Z0-9]+)\s*= \{', src))); play = r._lua.eval('function(n) return __yoru_play and __yoru_play(__yoru_config[n]) end')
top, mute, much = 0, [], []
if G["__yoru_play"] is None: print('    (the lists cannot be played one by one: __yoru_play is missing)')
else:
    for n in names:
        for _ in range(40): frame()
        play(n); h = 0; c = 0
        for _ in range(30): frame(); v = voi(); h = max(h, max(v)); c = max(c, sum(x > 0 for x in v))
        top = max(top, h)
        if h < 5 and want: mute.append(n)
        if c > want: much.append((n, c))
    check("every list can be heard (%d of them)" % len(names), not mute, mute); check("never more synthesizers than there are", not much, much)
    lim = {'loud': 400}.get(CASE, 100); check("the loudest volume is %d" % (lim if want else 0), abs(top - (lim if want else 0)) < 1, top)
# silence at once before a big cut
play('CUE_HUGE'); frames(3); a = sum(x > 0 for x in voi()); K["hushSound"](.3); frames(2); b = sum(x > 0 for x in voi()); play('CUE_HUGE'); frames(3); c = sum(x > 0 for x in voi()); frames(20); play('CUE_HUGE'); frames(3); d = sum(x > 0 for x in voi())
check("silence before a big cut: all off, nothing new for that time, then sound again", (b, c) == (0, 0) and (a > 0) == (want > 0) and (d > 0) == (want > 0), (a, b, c, d))
check("no errors", not errors(), errors()[:3])
r._lua.execute("if OnDestroy then OnDestroy() end"); finish("SOUND " + CASE)
