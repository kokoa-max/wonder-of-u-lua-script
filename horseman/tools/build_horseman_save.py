"""Build Headless Horsemen.melsave: Lua chip + 6 hidden Synthesizers + two hidden triggers (Living, All)
+ a hidden walker block + hidden collider blocks (hb1..), each watched by a Damage Sensor (the game's own device: what hits
the block, and how hard) + a spare walker block (metal, hidden far above) + a hidden lamp (the light of his head) + one-part
sprite carriers for the pictures and effects. The chip is stored frozen and unbreakable, and wired to itself: so the script
can keep it untouchable and cool (lying about as a loose thing, it could be burnt, broken or run into).
Usage: python build_horseman_save.py <horseman.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from damage_sensor import sensor, STORED as SENSOR_STORED

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "Headless Horsemen"
code = open(src, encoding="utf-8").read()
# the chip's speed comes from the script, so the save and the script always agree
LIMIT, TPS = 1000000, int(re.search(r"\bTICKS\s*=\s*(\d+)", code).group(1)); assert TPS == 30, TPS
png = lambda n: open(os.path.join(tex, n), "rb").read()
hbs = re.search(r"HITBOX = \{(.*?)\n    \},", code, re.S).group(1)
NHB = len(re.findall(r'\{ k = "\w+",\s*w = [\d.]+ \}', hbs)); assert NHB == 3, NHB
HB = tuple("hb%d" % (i + 1) for i in range(NHB))
def size_of(name):
    m = re.search(r"\b" + name + r"\s*=\s*\{\s*([\d.]+),\s*([\d.]+)\s*(?:,\s*[\d.]+\s*)?\}", code); assert m, name
    return float(m.group(1)), float(m.group(2))
TRIG_LIVING, TRIG_ALL = size_of("TRIG_LIVING"), size_of("TRIG_ALL")

SYNTHS = ("synth", "synth2", "synth3", "synth4", "synth5", "synth6")
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("walker", "spare", "pad", "lamp", "self_chip") + HB]
         + [{"name": w + str(i + 1), "type": t} for i in range(NHB) for w, t in (("dmg", "number"), ("hits", "number"), ("cnt", "entity"))]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}], outputs=[])
walker = s.add_item(202, x=-3.0, y=-1.0)                   # the hidden block the horse stands on
s.connect(walker, "entity", chip, "walker", name="walker")
spare = s.add_item(140, x=-3.0, y=34.0)                    # its spare: a metal plate, far above with the parked pictures
s.connect(spare, "entity", chip, "spare", name="spare")
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
# the light of his head: the game's own lamp (Edison Lamp), hidden; its brightness and colour come from the script
HEAD_LIGHT = float(re.search(r"\bHEAD_LIGHT\s*=\s*([\d.]+)", code).group(1))
LAMP_RGB = [round(float(v) * HEAD_LIGHT, 4) for v in re.search(r"\bHEAD_LIGHT_COLOR\s*=\s*\{([^}]*)\}", code).group(1).split(",")]
assert len(LAMP_RGB) == 3 and 0 < max(LAMP_RGB) <= 1, LAMP_RGB
lamp = s.add_item(178, x=-4.0, y=-1.0)
s.connect(lamp, "entity", chip, "lamp", name="lamp")
for i, n in enumerate(HB):                                  # the hidden colliders over the horse and rider
    b = s.add_item(202, x=-3.0 + 0.6 * i, y=1.0)
    s.connect(b, "entity", chip, n, name=n)
    q = sensor(s, -3.0 + 0.6 * i, 2.0)                      # its Damage Sensor: watches this block, tells the chip
    s.connect(b, "entity", q, "entity", name="watch%d" % (i + 1))
    s.connect(q, "damage", chip, "dmg%d" % (i + 1), name="dmg%d" % (i + 1))
    s.connect(q, "hits", chip, "hits%d" % (i + 1), name="hits%d" % (i + 1))
    s.connect(q, "entity", chip, "cnt%d" % (i + 1), name="cnt%d" % (i + 1))
trig = s.add_item(252, x=0.0, y=0.0)                       # the game's Living trigger: every living near it
s.connect(trig, "entity array", chip, "living", name="living")
s.connect(trig, "entity", chip, "living_trigger", name="living_trigger")
trig_all = s.add_item(252, x=0.0, y=0.0)                   # a plain trigger: every thing near it (to burn, ram, eat)
s.connect(trig_all, "entity array", chip, "inside", name="inside")
s.connect(trig_all, "entity", chip, "all_trigger", name="all_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * i, y=-1.0) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS):
    s.connect(dev, "entity", chip, inp, name=inp)
# your panel: a joystick and the buttons (names from the script), read by the chip through one wire
names = dict(re.findall(r'(\w+) = "([A-Z]+)"', re.search(r"BUTTON_NAMES\s*=\s*\{([^}]*)\}", code).group(1)))
order = re.findall(r'"(\w+)"', re.search(r"BUTTONS\s*=\s*\{([^}]*)\}", code).group(1))
BUTTONS = [(g, names[g]) for g in order]
assert len(BUTTONS) == 10, BUTTONS
ui = UIControllerBuilder()
for g, text in BUTTONS: ui.add_button(text, x=0, y=0, text=text)
ui.add_joystick("MOVE", x=0, y=0)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
s.connect(pad, "entity", chip, "pad", name="pad")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# sprite carriers: kinds, pictures, orders and counts all come from the script, so the save always matches it
sprites, orders = [], []
pieces = re.findall(r'\{ kind = "(\w+)",\s*tex = "(\w+)",\s*o = (\d+) \}', code)
assert len(pieces) == 35, len(pieces)
for kind, t, o in pieces:
    sprites.append(png(t + ".png")); orders.append(int(o))
fx = re.findall(r'\{ k = "(\w+)",\s*tex = "(\w+)",\s*o = (\d+), n = (\d+) \}', code)
assert len(fx) == 60, len(fx)
for k, t, o, n in fx:
    for i in range(int(n)):
        sprites.append(png(t + ".png")); orders.append(int(o) + i * 10)
assert len(sprites) == 35 + sum(int(f[3]) for f in fx) == 130, len(sprites)      # (many more would bring the game's MEMORY OVERLOAD warning back)
assert len(set(orders)) == len(orders), "two carriers share a sorting order"
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)
# the panel's look: three columns of buttons on the right, JUMP big under the thumb, the stick bottom left
COLS, ROWS, SIZE = (930, 790, 650), (300, 160, 20), 140
layout = {}
others = [b for b in BUTTONS if b[0] != "jump"]
assert len(others) == 9
for i, (g, text) in enumerate(others):
    layout[text] = {"x": COLS[i // 3], "y": ROWS[i % 3], "size": SIZE,
                    "icon": open(os.path.join(tex, "buttons", g + ".png"), "rb").read(), "text": ""}
layout["JUMP"] = {"x": 900, "y": -330, "size": 180, "icon": open(os.path.join(tex, "buttons", "jump.png"), "rb").read(), "text": ""}
layout["MOVE"] = {"kind": "joystick", "x": -880, "y": -250, "size": 320}
nb_ui = ui_to_v2(tmp2, tmp2 + ".v2", layout)
os.remove(tmp2); tmp2 = tmp2 + ".v2"

zin = zipfile.ZipFile(tmp2); files = {k: zin.read(k) for k in zin.namelist()}; zin.close()
data = json.loads(files["Data"])
def gate_inputs(so, values):
    md = json.loads(so["mechanicData"]) if isinstance(so.get("mechanicData"), str) else so.get("mechanicData")
    m = md[0]
    gates = json.loads(m["mechanicSerializedInputs"])
    for g in gates:
        if g["Key"] in values:
            gd = json.loads(g["GateData"]); gd["Value"] = float(values[g["Key"]]); g["GateData"] = json.dumps(gd)
    m["mechanicSerializedInputs"] = json.dumps(gates)
    fp = []
    for g in gates:
        v = values.get(g["Key"], json.loads(g["GateData"]).get("Value", 0.0))
        try: fp.append(float(v))
        except (TypeError, ValueError): pass
    m["floatParameters"] = fp
    m["activationInput"] = 1.0
    so["mechanicData"] = json.dumps(md) if isinstance(so.get("mechanicData"), str) else md
HIDDEN = {"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True,
          "isVisible": False, "hasInvisible": True, "layer": 31, "prohibitDrag": True, "prohibitBrokeByWater": True}
nt = ns = nb = nq = nl = nm = nc = np_ = 0
def lamp_light(so, rgb):                      # the lamp's colour (a dark one shines less), switched on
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
modes = []
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 252:            # the two triggers (Living, and All): hidden and switched on
        wires = json.dumps(so.get("constraints", ""))
        living = 'living_trigger' in wires or '\\"inputID\\": \\"living\\"' in wires or '"inputID": "living"' in wires
        mode, size = ("Living", TRIG_LIVING) if living else ("All", TRIG_ALL)
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update(HIDDEN)
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]})
        nt += 1; modes.append(mode); print("trigger:", mode, size)
    if so.get("objectId") == 202:            # walker and colliders: hidden and frozen until the chip wakes them
        wires = json.dumps(so.get("constraints", ""))
        is_walker = '"walker"' in wires or '\\"walker\\"' in wires
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": is_walker, "isVisible": False,
                   "hasInvisible": False, "notBreakable": is_walker, "prohibitDrag": True}); nb += 1
    if so.get("objectId") == 140:            # the spare: solid, frozen where it is, hidden (stored the way working saves store hidden metal)
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": True, "isVisible": False,
                   "hasInvisible": True, "notBreakable": True, "prohibitDrag": True}); nm += 1
    if so.get("objectId") == 507707712:      # the chip: frozen and unbreakable; the script makes it untouchable
        so.update({"collisionState": "None", "freezed": True, "notBreakable": True, "prohibitBrokeByWater": True}); nc += 1
        assert sum(1 for c2 in so["constraints"] if c2["mechCon"]["inputID"] == "self_chip" and c2["startObjectId"] == c2["endObjectId"]) == 1
    if so.get("objectId") == 2046689600:     # the panel: unbreakable too
        so.update({"collisionState": "None", "notBreakable": True}); np_ += 1
    if so.get("objectId") == 276:            # the Damage Sensors: hidden, switched on (stored as the working saves store them)
        so.update(SENSOR_STORED)
        md = json.loads(so["mechanicData"]) if isinstance(so["mechanicData"], str) else so["mechanicData"]
        assert md[0]["activationInput"] == 1.0 and '"damage"' in md[0]["mechanicSerializedOutputs"], md
        nq += 1
    if so.get("objectId") == 178:            # the lamp: hidden (stored the way working saves store theirs), a little warm light
        so.update(HIDDEN); so.update({"layer": 0, "collisionState": "Disabled", "sortingLayer": "Default", "orderLayer": 0}); lamp_light(so, LAMP_RGB); nl += 1
    if so.get("objectId") == 262:            # the synthesizers: stored silent
        so.update(HIDDEN)
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md
        ns += 1
assert nt == 2 and sorted(modes) == ["All", "Living"] and ns == len(SYNTHS) and nb == 1 + NHB and nq == NHB and nl == nm == nc == np_ == 1, (nt, modes, ns, nb, nq, nl, nm, nc, np_)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2)
print("saved", out, "|", len(sprites), "sprite carriers")
