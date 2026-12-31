"""Build Outis.melsave: Lua chip + 20 hidden Synthesizers + two hidden triggers (Living, All) + a hidden walker block + two hidden hit blocks, each watched
by a Damage Sensor + a spare walker block (metal, far above) + a hidden lamp (the glow of his golden aura) + the panel, made of five (tools/layout.py: joystick, five skills in two sets of pictures, all of them also in gray,
RUN, SWITCH, PRESCRIPT, JUMP, AUTO, DEBUG, the card of his prescript and the red one of a secret prescript, the debug window)
+ one-part picture holders for his body, his nine weapons, his motorcycle, his clone and the effects.
The chip gets the short version of the script (tools/slim.py: the same program, without the indentation and the small comments).
Everything (speed, buttons, blocks, pictures, drawing orders) is read from the script, so the save always matches it.
Usage: python build_outis_save.py <outis.lua> <textures dir> <out.melsave>   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save, own_numbers
from ui_v2 import convert as ui_to_v2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from damage_sensor import sensor, STORED as SENSOR_STORED
import layout as SCREEN
from slim import slim

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]; NAME = "Outis"
code = open(src, encoding="utf-8").read()
def section(n): return re.search(r"\n    %s\s*= \{(.*?)\n    \}," % n, code, re.S).group(1)
def one(pat): m = re.search(pat, code); assert m, pat; return m.group(1)
png = lambda n: open(os.path.join(tex, n), "rb").read()
LIMIT, TPS = 1000000, int(one(r"\bTICKS\s*=\s*(\d+)"))
NHB = len(re.findall(r'\{ k = "\w+", w = [\d.]+ \}', one(r"\n    HITBOX\s*= \{(.*?) \},\n"))); assert NHB == 2, NHB
HB = tuple("hb%d" % (i + 1) for i in range(NHB))
SYNTHS = tuple(re.findall(r'"(\w+)"', one(r"\bSYNTH_INPUTS\s*= \{([^}]*)\}"))); assert 8 <= len(SYNTHS) <= 20, SYNTHS      # (20 of them make 38 pins on the chip: as many as the biggest save that is known to work has)
SOUND_LIMIT = float(one(r"\bSOUND_LIMIT\s*= (\d+)"))
def size_of(name): return tuple(float(v) for v in one(r"\b" + name + r"\s*= \{([^}]*)\}").split(",")[:2])
TRIG_LIVING, TRIG_ALL = size_of("TRIG_LIVING"), size_of("TRIG_ALL")
# his pictures: { drawing order, picture }, the same lists the script reads (a last number, if there is one, is the place a picture takes when it lies behind something: only the script needs it)
pics = [(int(o), t) for k, t, o in re.findall(r'\{ "(\w+)", "(\w+)", (\d+)(?:, \d+)* \}', section("PIECES"))]; assert len(pics) == 34, len(pics)
body = len(pics)
kinds = [re.findall(r'\{ "(\w+)", "(\w+)", \d+(?:, \d+)* \}', section("PIECES")), re.findall(r'\{ "(\w+)",\s*"(\w+)",\s*\d+, \d+(?:, \d+)? \}', section("FX"))]          # (a light once had the name of his shoe: it took the shoe's picture and its place)
assert len({q[0] for q in kinds[0] + kinds[1]}) == len(kinds[0] + kinds[1]) and not {q[1] for q in kinds[0]} & {q[1] for q in kinds[1]}, "two things have the same name"
for k, t, o, n in re.findall(r'\{ "(\w+)",\s*"(\w+)",\s*(\d+), (\d+)(?:, \d+)? \}', section("FX")): pics += [(int(o) + i * 10, t) for i in range(int(n))]
others = [int(v) for m in re.findall(r'\{ "\w+",\s*"\w+",\s*\d+((?:, \d{4})+) \}', section("PIECES")) for v in m[2:].split(", ")] + [int(v) for v in re.findall(r'\{ "\w+",\s*"\w+",\s*\d+, \d+, (\d{4}) \}', section("FX"))]
assert not set(others) & {o for o, t in pics} and len(others) == len(set(others)) > 20, "a second place is already taken"
assert len({o for o, t in pics}) == len(pics), "two holders share a drawing order"
from lupa.lua52 import LuaRuntime as _L; _e = _L().eval('function(s) local f, e = load(s); return e or "" end')(code); assert _e == "", "the script does not compile: " + _e
# HOW MANY PICTURE HOLDERS THE REAL GAME TAKES (seen in the user's videos, at about 60 ticks a second): with 123 to 127 of them (Yoru, Outis 6 and 7) the game's sign MEMORY OVERLOAD never came; with 183 and more
# it always did, even with a chip that did nothing at all (an empty test save), and with Outis 9 (184). From then on the game lets a script run only a fraction of every second. So: never more than 127
assert len(pics) <= 127 and TPS <= 61, ("more than the real game takes", len(pics), TPS)
for o, t in pics:
    w, h = Image.open(os.path.join(tex, t + ".png")).size; assert w <= 512 and h <= 512, (t, w, h)

# what the chip switches on the screen (1 = you see it, 0 = you don't), and what of it is there when he is placed
OUTPUTS = ["red_on", "red_off", "red2_on", "red2_off", "first_on", "gold_on", "yellow_on", "yellow_off", "ride1_on", "ride2_on", "card_on", "lines_on", "clear_on", "scard_on", "slines_on", "sclear_on", "debug_on"]; assert {a[5] for a in SCREEN.A.values() if a[5]} == set(OUTPUTS); assert all("o.%s" % o in code for o in OUTPUTS)
def setting(n): return one(r"\b" + n + r"\s*= (true|false)") == "true"
READY, GOLDEN = setting("START_READY") or not setting("RED_LOCKED"), setting("START_GOLDEN")
FIRST = {"red_on": READY and not GOLDEN, "red_off": not READY and not GOLDEN, "red2_on": READY and GOLDEN, "red2_off": not READY and GOLDEN, "first_on": not GOLDEN, "gold_on": GOLDEN, "yellow_on": True, "card_on": True, "debug_on": setting("START_DEBUG"), None: True, "": False}
FIRST.update({o: False for o in OUTPUTS if o not in FIRST})
PADS = tuple(re.findall(r'"(\w+)"', one(r"\bPAD_INPUTS\s*= \{([^}]*)\}"))); assert len(PADS) == len(SCREEN.PANELS) == 5, PADS
s = MelsaveSession()
chip = s.add_lua_chip(slim(code), x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("walker", "spare", "lamp") + PADS + ("self_chip",) + HB]
         + [{"name": w + str(i + 1), "type": t} for i in range(NHB) for w, t in (("dmg", "number"), ("hits", "number"), ("cnt", "entity"))]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}],
    outputs=[{"name": o, "type": "number"} for o in OUTPUTS])
walker = s.add_item(202, x=-3.0, y=-1.0)                   # the hidden block he stands on
s.connect(walker, "entity", chip, "walker", name="walker")
spare = s.add_item(140, x=-3.0, y=34.0)                    # its spare: a metal plate, far above with the parked pictures
s.connect(spare, "entity", chip, "spare", name="spare")
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
# the glow of his golden aura: one of the game's own lamps (Edison Lamp), hidden; its brightness and colour come from the script and are stored in the save; it waits far above until he needs it
GLOW_RGB = [round(float(v) * float(one(r"\bGLOW_LIGHT\s*= ([\d.]+)")), 4) for v in one(r"\bGLOW_COLOR\s*= \{([^}]*)\}").split(",")]; assert len(GLOW_RGB) == 3 and 0 < max(GLOW_RGB) <= 1, GLOW_RGB
lamp = s.add_item(178, x=-4.0, y=34.0)
s.connect(lamp, "entity", chip, one(r'LAMP_INPUT\s*= "(\w+)"'), name="lamp")
for i, n in enumerate(HB):                                  # the hidden hit blocks over his body and his legs
    b = s.add_item(202, x=-3.0 + 0.6 * i, y=1.0)
    s.connect(b, "entity", chip, n, name=n)
    q = sensor(s, -3.0 + 0.6 * i, 2.0)                      # its Damage Sensor: watches this block, tells the chip
    s.connect(b, "entity", q, "entity", name="watch%d" % (i + 1))
    s.connect(q, "damage", chip, "dmg%d" % (i + 1), name="dmg%d" % (i + 1))
    s.connect(q, "hits", chip, "hits%d" % (i + 1), name="hits%d" % (i + 1))
    s.connect(q, "entity", chip, "cnt%d" % (i + 1), name="cnt%d" % (i + 1))
trig = s.add_item(252, x=0.0, y=0.0)                       # the game's Living trigger: every living near him
s.connect(trig, "entity array", chip, "living", name="living")
s.connect(trig, "entity", chip, "living_trigger", name="living_trigger")
trig_all = s.add_item(252, x=0.0, y=0.0)                   # a plain trigger: every thing near him (to cut, to run into)
s.connect(trig_all, "entity array", chip, "inside", name="inside")
s.connect(trig_all, "entity", chip, "all_trigger", name="all_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * (i % 10), y=-1.0 - 0.6 * (i // 10)) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS): s.connect(dev, "entity", chip, inp, name=inp)
# the panel: a joystick and the buttons (names from the script), on five UI controllers, each read by the chip through one wire
names = dict(re.findall(r'(\w+) = "([A-Z0-9 ]+)"', one(r"BUTTON_NAMES\s*= \{([^}]*)\}")))
BUTTONS = [(g, names[g]) for g in re.findall(r'"(\w+)"', one(r"BUTTONS\s*= \{([^}]*)\}"))]
AT = SCREEN.A; assert {g for g, _ in BUTTONS} == set(AT) and len({t for _, t in BUTTONS}) == len(BUTTONS), {g for g, _ in BUTTONS} ^ set(AT)
def button_picture(g): return os.path.join("buttons", AT[g][4] + ".png")
JOY = one(r'JOY_NAME\s*= "(\w+)"')
HANDLE, ON = {}, {}
for i, (pin, things) in enumerate(zip(PADS, SCREEN.PANELS)):
    ui = UIControllerBuilder(); HANDLE.update({g: ui.add_button(names[g], x=0, y=0, text=names[g]) for g in things})
    if i == 0: ui.add_joystick(JOY, x=0, y=0)
    pad = s.add_ui_controller(ui, x=3.0 + 0.6 * i, y=-1.0); ON.update({g: pad for g in things})
    s.connect(pad, "entity", chip, pin, name=pin)
assert set(HANDLE) == {g for g, _ in BUTTONS}
# the skills are there twice, in the same places: for his first and for his golden form, and the red one also in gray for as long as it is locked. The chip's outputs say what is on the screen ("Element shown")
for g, _ in BUTTONS:
    if AT[g][5]: s.connect(chip, AT[g][5], ON[g], "Element shown", name="%s %s" % (AT[g][5], names[g]), input_group=HANDLE[g].group_id)
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=[png(t + ".png") for o, t in pics], orders=[o for o, t in pics], one_part=True, hide_devices=True)
os.remove(tmp)
# the words that are on the mission card from the start (they are seen only if the game should not let the script write its own ones): MISSION_PLAIN, with the least of each
def of(name, *more): return re.findall(r'"([^"]*)"', one(r"\b" + name + r"\s*= \{([^}]*)\}"))
MANY = {k: int(v) for k, v in re.findall(r"(\w+) = \{ (\d+),", one(r"\bMISSION_MANY\s*= \{((?:[^{}]|\{[^}]*\})*)\}"))}; KIND = {k: (w, u) for k, w, u in re.findall(r'(\w+) = \{ "([^"]+)"(?:, "([^"]*)")?', one(r"\blocal KIND = \{\n([\s\S]*?)\n    \}"))}
WORDS = {"line%d" % i: "- %s 0/%d%s" % (KIND[k][0], MANY[k], KIND[k][1]) for i, k in enumerate(of("MISSION_PLAIN")[:3], 1)}; assert not any("%" in v for v in WORDS.values())
# (the red card: the script writes on it before it is seen for the first time; without the right to write he gets no secret prescripts at all)
WORDS.update({"scard": "SECRET", "sline1": "- 1", "sline2": "- 2", "sline3": "- 3"}); assert set(WORDS) | {"switch"} == set(SCREEN.WORDS), WORDS
INK = {k: tuple(float(v) for v in one(r"\b" + n + r"\s*= \{([^}]*)\}").split(",")) + (1.0,) for k, n in (("l", "LINE_OPEN"), ("s", "SECRET_OPEN"))}
panel = {}
for g, text in BUTTONS:
    x, y, w, h, pic, by, _ = AT[g]; k = Image.open(os.path.join(tex, button_picture(g))).width / 256 if pic.startswith("skill_") else 1       # (a skill drawn past its round is shown that much bigger: the round itself keeps its size)
    panel[text] = {"x": x, "y": y, "w": round(w * k, 1), "h": round(h * k, 1), "icon": png(button_picture(g)), "text": WORDS.get(g, ""), "show": FIRST[by], "touch": g not in SCREEN.UNTOUCHED}
    if g in SCREEN.WORDS: panel[text].update(words=True, font=SCREEN.WORDS[g], ink=INK["s" if g[:5] in ("sline", "scard") else "l"], written=g in WORDS)       # (SWITCH has no word yet: the script switches its letters on)
x, y, w = SCREEN.JOYSTICK; panel[JOY] = {"kind": "joystick", "x": x, "y": y, "size": w}
ui_to_v2(tmp2, tmp2 + ".v2", panel, slim=True)
os.remove(tmp2); tmp2 += ".v2"

zin = zipfile.ZipFile(tmp2); files = {k: zin.read(k) for k in zin.namelist()}; zin.close()
data = json.loads(files["Data"])
def gate_inputs(so, values, most={}):
    md = json.loads(so["mechanicData"]) if isinstance(so.get("mechanicData"), str) else so.get("mechanicData")
    m = md[0]; gates = json.loads(m["mechanicSerializedInputs"])
    for g in gates:
        if g["Key"] in values: gd = json.loads(g["GateData"]); gd["Value"] = float(values[g["Key"]]); gd["Max"] = max(gd.get("Max", 0), most.get(g["Key"], 0)); g["GateData"] = json.dumps(gd)
    m["mechanicSerializedInputs"] = json.dumps(gates); fp = []
    for g in gates:
        v = values.get(g["Key"], json.loads(g["GateData"]).get("Value", 0.0))
        try: fp.append(float(v))
        except (TypeError, ValueError): pass
    m["floatParameters"] = fp; m["activationInput"] = 1.0
    so["mechanicData"] = json.dumps(md) if isinstance(so.get("mechanicData"), str) else md
HIDDEN = {"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True, "isVisible": False, "hasInvisible": True, "layer": 31,
          "prohibitDrag": True, "prohibitBrokeByWater": True}
def lamp_light(so, rgb):                      # the lamp's colour (a darker one shines less), switched on: the script switches it off until his golden form
    r, g, b = rgb; m2 = r * r + g * g + b * b + 1.0; m = m2 ** 0.5
    vec = {"x": r, "y": g, "z": b, "w": 1.0, "normalized": {"x": r / m, "y": g / m, "z": b / m, "w": 1.0 / m, "magnitude": 1.0, "sqrMagnitude": 1.0}, "magnitude": m, "sqrMagnitude": m2}
    md = json.loads(so["mechanicData"]) if isinstance(so["mechanicData"], str) else so["mechanicData"]
    for side in ("mechanicSerializedInputs", "mechanicSerializedOutputs"):
        gates = json.loads(md[0][side])
        for q in gates:
            if q["Key"] == "color": gd = json.loads(q["GateData"]); gd["Value"] = vec; q["GateData"] = json.dumps(gd)
            if q["Key"] == "activation": gd = json.loads(q["GateData"]); gd["Value"] = 1.0; q["GateData"] = json.dumps(gd)
        md[0][side] = json.dumps(gates)
    md[0]["activationInput"] = 1.0; md[0]["floatParameters"] = [1.0]
    so["mechanicData"] = json.dumps(md) if isinstance(so["mechanicData"], str) else md
    col = {"r": r, "g": g, "b": b, "a": 1.0}; L = so["LightSaveData"]; L = json.loads(L) if isinstance(L, str) else L
    for k in list(L):
        if k in ("Color", "<Color>k__BackingField"): L[k] = dict(col)
        if k in ("IsActive", "<IsActive>k__BackingField", "ColorIsChanged", "<ColorIsChanged>k__BackingField"): L[k] = True
    so["LightSaveData"] = json.dumps(L) if isinstance(so["LightSaveData"], str) else L
nt = ns = nb = nq = nm = nc = np_ = nl = 0; modes = []
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]; oid = so.get("objectId")
    if oid == 252:                            # the two triggers (Living, and All): hidden and switched on
        wires = json.dumps(so.get("constraints", ""))
        living = 'living_trigger' in wires or '\\"inputID\\": \\"living\\"' in wires or '"inputID": "living"' in wires
        mode, size = ("Living", TRIG_LIVING) if living else ("All", TRIG_ALL)
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update(HIDDEN); gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]}); nt += 1; modes.append(mode)
    if oid == 202:                            # walker and hit blocks: hidden and frozen until the chip wakes them
        wires = json.dumps(so.get("constraints", "")); is_walker = '"walker"' in wires or '\\"walker\\"' in wires
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": is_walker, "isVisible": False, "hasInvisible": False,
                   "notBreakable": is_walker, "prohibitDrag": True}); nb += 1
    if oid == 140:                            # the spare: solid, frozen where it is, hidden (stored the way working saves store hidden metal)
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": True, "isVisible": False, "hasInvisible": True,
                   "notBreakable": True, "prohibitDrag": True}); nm += 1
    if oid == 507707712:                      # the chip: frozen and unbreakable; the script makes it untouchable
        so.update({"collisionState": "None", "freezed": True, "notBreakable": True, "prohibitBrokeByWater": True}); nc += 1
        assert sum(1 for c2 in so["constraints"] if c2["mechCon"]["inputID"] == "self_chip" and c2["startObjectId"] == c2["endObjectId"]) == 1
    if oid == 2046689600: so.update({"collisionState": "None", "notBreakable": True}); np_ += 1                    # the panel: unbreakable too
    if oid == 276:                            # the Damage Sensors: hidden, switched on (stored as the working saves store them)
        so.update(SENSOR_STORED)
        md = json.loads(so["mechanicData"]) if isinstance(so["mechanicData"], str) else so["mechanicData"]
        assert md[0]["activationInput"] == 1.0 and '"damage"' in md[0]["mechanicSerializedOutputs"], md
        nq += 1
    if oid == 178:                            # the lamp: hidden (stored the way working saves store theirs, and like Yoru's)
        so.update(HIDDEN); so.update({"layer": 0, "collisionState": "Disabled", "sortingLayer": "Default", "orderLayer": 0}); lamp_light(so, GLOW_RGB); nl += 1
    if oid == 262:                            # the synthesizers: stored silent
        so.update(HIDDEN); gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1}, {"volume": SOUND_LIMIT})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0; so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md; ns += 1
assert nt == 2 and sorted(modes) == ["All", "Living"] and ns == len(SYNTHS) and nb == 1 + NHB and nq == NHB and nm == nc == nl == 1 and np_ == len(PADS), (nt, modes, ns, nb, nq, nm, nc, np_, nl)
assert own_numbers(data) == 0, "two objects had the same number"                  # (the game would leave the second one empty: that is how version 6 lost two of its panels)
ALL_ = [o["instanceId"] for c in data["saveObjectContainers"] for o in [c["saveObjects"]] + (c.get("saveObjectChildren") or [])]; assert len(set(ALL_)) == len(ALL_) and all(-2 ** 31 <= n < 0 for n in ALL_), "numbers"
files["Data"] = json.dumps(data, separators=(",", ":")).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2)
print("saved %s | %d KB | %d ticks a second | %d of him + %d effects = %d picture holders, %d x %d = %d" % (out, os.path.getsize(out) // 1024, TPS, body, len(pics) - body, len(pics), len(pics), TPS, len(pics) * TPS))
