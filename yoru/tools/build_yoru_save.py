"""Build Yoru.melsave: Lua chip + 5 hidden Synthesizers + two hidden triggers (Living, All) + a hidden walker block + two hidden hit blocks, each watched
by a Damage Sensor + a spare walker block (metal, far above) + the panel + one-part picture holders for his body, his cloths and the effects. Everything
(speed, buttons, blocks, pictures, drawing orders) is read from the script, so the save always matches it.
Usage: python build_yoru_save.py <yoru.lua> <textures dir> <out.melsave>   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from damage_sensor import sensor, STORED as SENSOR_STORED

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]; NAME = "Yoru"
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
# his pictures: { drawing order, picture }, the same lists the script reads
SH = json.load(open(os.path.join(tex, "shapes.json")))
pics = [(int(o), t) for k, t, o in re.findall(r'\{ "(\w+)", "(\w+)", (\d+) \}', section("PIECES"))]; assert len(pics) == 16, len(pics)
for k, l, o in re.findall(r'\{ "(\w+)", (\d), (\d+) \}', section("WORN")):
    n, m = SH[k]["strips"], SH[k]["links"]; pics += [(int(o) + (i * m + j) * 10, "%s_%d%d" % (k, i + 1, j + 1)) for i in range(n) for j in range(m)]
body = len(pics)
for k, t, o, n in re.findall(r'\{ "(\w+)",\s*"(\w+)",\s*(\d+), (\d+) \}', section("FX")): pics += [(int(o) + i * 10, t) for i in range(int(n))]
assert len({o for o, t in pics}) == len(pics), "two holders share a drawing order"
from lupa.lua52 import LuaRuntime as _L; _e = _L().eval('function(s) local f, e = load(s); return e or "" end')(code); assert _e == "", "the script does not compile: " + _e
assert len(pics) * TPS <= 7750, ("more than the real game takes", len(pics), TPS)      # (126 x 61 = 7686 ran on the user's phone, 183 x 60 = 10980 was too much; 127 x 61 is one picture more: the blood all over him, only seen at his end)
for o, t in pics:
    w, h = Image.open(os.path.join(tex, t + ".png")).size; assert w <= 512 and h <= 512, (t, w, h)

s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("walker", "spare", "pad", "self_chip", "lamp") + HB]
         + [{"name": w + str(i + 1), "type": t} for i in range(NHB) for w, t in (("dmg", "number"), ("hits", "number"), ("cnt", "entity"))]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}],
    outputs=[{"name": "form1", "type": "number"}, {"name": "form2", "type": "number"}])
walker = s.add_item(202, x=-3.0, y=-1.0)                   # the hidden block he stands on
s.connect(walker, "entity", chip, "walker", name="walker")
spare = s.add_item(140, x=-3.0, y=34.0)                    # its spare: a metal plate, far above with the parked pictures
s.connect(spare, "entity", chip, "spare", name="spare")
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
# the glow of his aura: one of the game's own lamps (Edison Lamp), hidden; its brightness and colour come from the script and are stored in the save; it waits far above until he needs it
GLOW_RGB = [round(float(v) * float(one(r"\bGLOW_LIGHT\s*= ([\d.]+)")), 4) for v in one(r"\bGLOW_COLOR\s*= \{([^}]*)\}").split(",")]; assert len(GLOW_RGB) == 3 and 0 < max(GLOW_RGB) <= 1, GLOW_RGB
lamp = s.add_item(178, x=-4.0, y=34.0)
s.connect(lamp, "entity", chip, "lamp", name="lamp")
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
# the panel: a joystick and the buttons (names from the script), read by the chip through one wire
names = dict(re.findall(r'(\w+) = "([A-Z ]+)"', one(r"BUTTON_NAMES\s*= \{([^}]*)\}")))
BUTTONS = [(g, names[g]) for g in re.findall(r'"(\w+)"', one(r"BUTTONS\s*= \{([^}]*)\}"))]
AT = {"slash": (860, -300, 200), "jump": (645, -378, 150), "dash": (656, -206, 150), "draw": (742, -35, 150), "storm": (898, -66, 150), "run": (596, -52, 130), "auto": (925, 330, 120), "rampage": (742, -35, 150), "aircuts": (898, -66, 150), "white": (862, 106, 150)}
assert {g for g, _ in BUTTONS} == set(AT), BUTTONS
JOY = one(r'JOY_NAME\s*= "(\w+)"')
ui = UIControllerBuilder()
HANDLE = {g: ui.add_button(text, x=0, y=0, text=text) for g, text in BUTTONS}
ui.add_joystick(JOY, x=0, y=0)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
s.connect(pad, "entity", chip, "pad", name="pad")
# the buttons that exist in only one of his forms: the chip's outputs form1 / form2 are wired to their "Element shown" (1 = on the screen)
FORM = {k: int(v) for k, v in re.findall(r"(\w+) = (\d)", one(r"BUTTON_FORM\s*= \{([^}]*)\}"))}; assert set(FORM) <= set(AT) and set(FORM.values()) == {1, 2}, FORM
for g, f in FORM.items(): s.connect(chip, "form%d" % f, pad, "Element shown", name="form%d %s" % (f, names[g]), input_group=HANDLE[g].group_id)
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=[png(t + ".png") for o, t in pics], orders=[o for o, t in pics], one_part=True, hide_devices=True)
os.remove(tmp)
wide = {g: Image.open(os.path.join(tex, "buttons", g + ".png")).width / 256 for g, _ in BUTTONS}       # (a button drawn past its round is shown that much bigger: the round itself keeps its size)
layout = {text: {"x": AT[g][0], "y": AT[g][1], "size": round(AT[g][2] * wide[g]), "icon": png(os.path.join("buttons", g + ".png")), "text": "", "show": FORM.get(g, 1) == 1} for g, text in BUTTONS}
layout[JOY] = {"kind": "joystick", "x": -880, "y": -250, "size": 320}
ui_to_v2(tmp2, tmp2 + ".v2", layout)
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
def lamp_light(so, rgb):                      # the lamp's colour (a darker one shines less), switched on: the script switches it off in his first form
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
    if oid == 178:                            # the lamp: hidden (stored the way working saves store theirs, and like the Headless Horsemen's)
        so.update(HIDDEN); so.update({"layer": 0, "collisionState": "Disabled", "sortingLayer": "Default", "orderLayer": 0}); lamp_light(so, GLOW_RGB); nl += 1
    if oid == 262:                            # the synthesizers: stored silent
        so.update(HIDDEN); gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1}, {"volume": SOUND_LIMIT})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0; so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md; ns += 1
assert nt == 2 and sorted(modes) == ["All", "Living"] and ns == len(SYNTHS) and nb == 1 + NHB and nq == NHB and nm == nc == np_ == nl == 1, (nt, modes, ns, nb, nq, nm, nc, np_, nl)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2)
print("saved %s | %d KB | %d ticks a second | %d of him + %d effects = %d picture holders, %d x %d = %d" % (out, os.path.getsize(out) // 1024, TPS, body, len(pics) - body, len(pics), len(pics), TPS, len(pics) * TPS))
