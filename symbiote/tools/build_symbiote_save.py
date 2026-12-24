"""Build Nightgraft.melsave: Lua chip + 4 hidden Synthesizers + a hidden Living trigger + a hidden walker block
+ your controller panel + one-part sprite carriers for your strings and the effects.
Usage: python build_symbiote_save.py <nightgraft.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "Nightgraft"
LIMIT, TPS = 1000000, 30
code = open(src, encoding="utf-8").read()
png = lambda n: open(os.path.join(tex, n), "rb").read()

SYNTHS = ("synth", "synth2", "synth3", "synth4")
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("walker", "pad")]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"}], outputs=[])
walker = s.add_item(202, x=-3.0, y=-1.0)                   # the hidden block it walks on
s.connect(walker, "entity", chip, "walker", name="walker")
trig = s.add_item(252, x=0.0, y=0.0)
s.connect(trig, "entity array", chip, "living", name="living")
s.connect(trig, "entity", chip, "living_trigger", name="living_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * i, y=-1.0) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS):
    s.connect(dev, "entity", chip, inp, name=inp)
# your panel: a joystick and the buttons (names from the script), read by the chip through one wire
names = dict(re.findall(r'(\w+) = "([A-Z]+)"', re.search(r"BUTTON_NAMES\s*=\s*\{([^}]*)\}", code).group(1)))
order = re.findall(r'"(\w+)"', re.search(r"BUTTONS\s*=\s*\{([^}]*)\}", code).group(1))
BUTTONS = [(g, names[g]) for g in order]
ui = UIControllerBuilder()
for g, text in BUTTONS: ui.add_button(text, x=0, y=0, text=text)
ui.add_joystick("MOVE", x=0, y=0)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
s.connect(pad, "entity", chip, "pad", name="pad")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# sprite carriers: kinds, orders and counts come from the script, so the save always matches it
def cfg(name):
    m = re.search(r"\b" + name + r"\s*=\s*(\d+)", code); assert m, name; return int(m.group(1))
sprites, orders = [], []
fx = re.findall(r'\{ k = "(\w+)",\s*tex = "(\w+)",\s*o = (\d+), n = (\d+) \}', code)
assert len(fx) == 18, fx
for k, t, o, n in fx:
    for i in range(int(n)):
        sprites.append(png(t + ".png")); orders.append(int(o) + i * 10)
assert len(sprites) == sum(int(f[3]) for f in fx), len(sprites)
assert len(set(orders)) == len(orders), "two carriers share a sorting order"
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)
# the panel's look: two columns of buttons on the right, JUMP big under the thumb, the stick bottom left
COLS, ROWS, SIZE = (930, 780), (300, 150, 0, -150), 140
layout = {}
others = [b for b in BUTTONS if b[0] != "jump"]
for i, (g, text) in enumerate(others):
    layout[text] = {"x": COLS[i // 4], "y": ROWS[i % 4], "size": SIZE,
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
nt = ns = nb = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 252:            # the Living trigger: hidden and switched on
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": "Living"}]
        so.update(HIDDEN)
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": 70, "sizeY": 30})
        nt += 1
    if so.get("objectId") == 202:            # the walker: hidden and frozen until the chip wakes it
        # stored like the touch block of a symbiote save that works in the game: a normal solid layer with
        # collisions on, so livings really bump into it (and the game reports those bumps to the chip)
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": True, "isVisible": False,
                   "hasInvisible": False, "notBreakable": True, "prohibitDrag": True}); nb += 1
    if so.get("objectId") == 262:            # the synthesizers: stored like the SCP-096 save's
        so.update(HIDDEN)
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md
        ns += 1
assert nt == 1 and ns == len(SYNTHS) and nb == 1, (nt, ns, nb)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2)
print("saved", out, "|", len(sprites), "sprite carriers")
