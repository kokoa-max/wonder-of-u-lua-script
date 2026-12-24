# the test world gets what the real game does: (1) the joystick's "active" signal and the fingers on the screen, (2) a stick that keeps its last direction after letting go,
# (3) a floor with friction (RUB m/s2), (4) things have a size of their own that getBounds / getSize tell
p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/world.py'; s = open(p, encoding='utf-8').read()
def rep(a, b, n=1):
    global s
    assert s.count(a) == n, (s.count(a), a[:100]); s = s.replace(a, b)
if '__JA' not in s:
    rep('exec(open(\'hh_raw.py\').read())', '''DPRE = DPRE.replace('if el == "joy1" and gate == "Joystick Direction" then return __JX, __JY end', 'if el == "joy1" and gate == "Joystick Direction" then return __JX, __JY end\\n    if el == "joy1" and gate == "Joystick Activation" then return __JA end', 1); assert "__JA end" in DPRE
DPRE = "__JA = 0; __TC = 0; __TUI = 0; __PD = 0\\n" + DPRE + "\\nif type(input) ~= 'table' then input = {} end\\ninput.touchCount = function() return __TC end; input.touchStartedOverUI = function(i) return __TUI end; input.pointerDown = function() return __PD end\\n"
exec(open('hh_raw.py').read())''')
    rep('def stick(x, y=0): G["__JX"], G["__JY"] = x, y',
        '''KEEPS = os.environ.get("KEEPS", "0") == "1"; RUB = float(os.environ.get("RUB", "0"))      # (KEEPS=1: the stick keeps its last direction when it is let go, as in the real game)
def stick(x, y=0):
    on = x != 0 or y != 0
    if on or not KEEPS: G["__JX"], G["__JY"] = x, y
    if G["__JA"] is not None: G["__JA"] = 1 if on else 0
    G["__TC"], G["__TUI"] = (1, 1) if on else (0, 0)''')
    rep('        if y < fl and e.position_y >= fl - .3: y, vy = fl, 0.0\n', '''        if y < fl and e.position_y >= fl - .3:
            y, vy = fl, 0.0
            if RUB: vx = 0.0 if abs(vx) <= RUB * dt else vx - math.copysign(RUB * dt, vx)
''')
    open(p, 'w', encoding='utf-8').write(s); print('world changed')
