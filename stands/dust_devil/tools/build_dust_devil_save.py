"""Build Dust Devil.melsave: Lua chip + 6 hidden Synthesizers + two hidden triggers (Living, All) + the panel + one-part sprite
carriers for the stand's pictures and effects. The chip is stored frozen and unbreakable, and wired to itself: so the script can
keep it untouchable and cool. The melon that uses the stand is made by the script itself when the save is spawned.
Usage: python build_dust_devil_save.py <dust_devil.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "Dust Devil"
code = open(src, encoding="utf-8").read()
# the chip's speed comes from the script, so the save and the script always agree
LIMIT, TPS = 1000000, int(re.search(r"\bTICKS\s*=\s*(\d+)", code).group(1)); assert TPS == 30, TPS
png = lambda n: open(os.path.join(tex, n), "rb").read()
def size_of(name):
    m = re.search(r"\b" + name + r"\s*=\s*\{\s*([\d.]+),\s*([\d.]+)\s*(?:,\s*[\d.]+\s*)?\}", code); assert m, name
    return float(m.group(1)), float(m.group(2))
TRIG_LIVING, TRIG_ALL = size_of("TRIG_LIVING"), size_of("TRIG_ALL")

SYNTHS = ("synth", "synth2", "synth3", "synth4", "synth5", "synth6")
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("pad", "self_chip")]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}], outputs=[])
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
trig = s.add_item(252, x=0.0, y=0.0)                       # the game's Living trigger: every living near it
s.connect(trig, "entity array", chip, "living", name="living")
s.connect(trig, "entity", chip, "living_trigger", name="living_trigger")
trig_all = s.add_item(252, x=0.0, y=0.0)                   # a plain trigger: every thing near it (what flies at its user, what the whirlwind lifts)
s.connect(trig_all, "entity array", chip, "inside", name="inside")
s.connect(trig_all, "entity", chip, "all_trigger", name="all_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * i, y=-1.0) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS):
    s.connect(dev, "entity", chip, inp, name=inp)
# your panel: a joystick and the buttons (names from the script), read by the chip through one wire
names = dict(re.findall(r'(\w+) = "([A-Z]+)"', re.search(r"BUTTON_NAMES\s*=\s*\{([^}]*)\}", code).group(1)))
order = re.findall(r'"(\w+)"', re.search(r"BUTTONS\s*=\s*\{([^}]*)\}", code).group(1))
BUTTONS = [(g, names[g]) for g in order]
assert len(BUTTONS) == 9, BUTTONS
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
assert len(pieces) == 19, len(pieces)
for kind, t, o in pieces:
    sprites.append(png(t + ".png")); orders.append(int(o))
fx = re.findall(r'\{ k = "(\w+)",\s*tex = "(\w+)",\s*o = (\d+), n = (\d+) \}', code)
assert len(fx) == 23, len(fx)
for k, t, o, n in fx:
    for i in range(int(n)):
        sprites.append(png(t + ".png")); orders.append(int(o) + i * 10)
assert len(sprites) == 19 + sum(int(f[3]) for f in fx) == 102, len(sprites)      # (many more would bring the game's MEMORY OVERLOAD warning back)
assert len(set(orders)) == len(orders), "two carriers share a sorting order"
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)
# the panel's look: three columns of three buttons on the right, the stick bottom left
COLS, ROWS, SIZE = (660, 810, 960), (300, 150, 0), 140
layout = {}
for i, (g, text) in enumerate(BUTTONS):
    layout[text] = {"x": COLS[i % 3], "y": ROWS[i // 3], "size": SIZE,
                    "icon": open(os.path.join(tex, "buttons", g + ".png"), "rb").read(), "text": ""}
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
nt = ns = nc = np_ = 0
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
    if so.get("objectId") == 507707712:      # the chip: frozen and unbreakable; the script makes it untouchable
        so.update({"collisionState": "None", "freezed": True, "notBreakable": True, "prohibitBrokeByWater": True}); nc += 1
        assert sum(1 for c2 in so["constraints"] if c2["mechCon"]["inputID"] == "self_chip" and c2["startObjectId"] == c2["endObjectId"]) == 1
    if so.get("objectId") == 2046689600:     # the panel: unbreakable too
        so.update({"collisionState": "None", "notBreakable": True}); np_ += 1
    if so.get("objectId") == 262:            # the synthesizers: stored silent
        so.update(HIDDEN)
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md
        ns += 1
assert nt == 2 and sorted(modes) == ["All", "Living"] and ns == len(SYNTHS) and nc == np_ == 1, (nt, modes, ns, nc, np_)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2)
print("saved", out, "|", len(sprites), "sprite carriers")
