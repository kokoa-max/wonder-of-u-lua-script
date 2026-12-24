"""Build SCP-3008.melsave: Lua chip + UI Controller (3 buttons) + 8 hidden Synthesizers + a hidden Living trigger,
one hidden trigger and one hidden walking block per staff member, a floor-finder block, and one-part sprite
carriers for the store, the staff, the darkness, speech bubbles and effects.
Usage: python build_save.py <scp3008.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "SCP-3008"
LIMIT, TPS = 1000000, 30                       # the same as the saves that work in the game
code = open(src, encoding="utf-8").read()
png = lambda n: open(os.path.join(tex, n), "rb").read()
BUTTONS = [("lights", "LIGHTS"), ("daystaff", "DAY STAFF"), ("reset", "RESET")]
def cfg(name):
    m = re.search(name + r"\s*=\s*(-?\d+)", code); assert m, name; return int(m.group(1))
NSTAFF = cfg("STAFF_COUNT")

SYNTHS = ("synth",) + tuple("synth%d" % i for i in range(2, 9))
s = MelsaveSession()
inputs = [{"name": n, "type": "entity"} for n in SYNTHS + ("pad", "probe")]
inputs += [{"name": "walker%d" % i, "type": "entity"} for i in range(1, NSTAFF + 1)]
inputs += [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"}]
for i in range(1, NSTAFF + 1):
    inputs += [{"name": "hit%d" % i, "type": "array_entity"}, {"name": "hitT%d" % i, "type": "entity"}]
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT, inputs=inputs, outputs=[])
trig_living = s.add_item(252, x=0.0, y=0.0)
s.connect(trig_living, "entity array", chip, "living", name="living")
s.connect(trig_living, "entity", chip, "living_trigger", name="living_trigger")
for i in range(1, NSTAFF + 1):
    t = s.add_item(252, x=0.0, y=0.0)
    s.connect(t, "entity array", chip, "hit%d" % i, name="hit%d" % i)
    s.connect(t, "entity", chip, "hitT%d" % i, name="hitT%d" % i)
    w = s.add_item(202, x=-2.0 - 0.6 * i, y=-1.0)                  # the block this staff member walks on
    s.connect(w, "entity", chip, "walker%d" % i, name="walker%d" % i)
probe = s.add_item(202, x=-6.5, y=-1.0)                              # finds the floor under the camera
s.connect(probe, "entity", chip, "probe", name="probe")
synths = [s.add_item(262, x=0.8 + 0.6 * (i % 4), y=-1.0 - 0.6 * (i // 4)) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS):
    s.connect(dev, "entity", chip, inp, name=inp)
ui = UIControllerBuilder()
for gate, text in BUTTONS: ui.add_button(text, x=0, y=0, text=text)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
s.connect(pad, "entity", chip, "pad", name="pad")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# sprite carriers: kinds, ranges and counts come from the script, so the save always matches it
kinds = re.search(r'for _, k in ipairs\(\{([^}]*)\}\) do\s*\n\s*local K = string.upper', code).group(1)
kinds = re.findall(r'"(\w+)"', kinds)
FILE = {"farmB": "st_farm", "farmF": "st_farm", "uarmB": "st_uarm", "uarmF": "st_uarm", "thighB": "st_thigh",
        "thighF": "st_thigh", "shinB": "st_shin", "shinF": "st_shin", "footB": "st_foot", "footF": "st_foot",
        "hips": "st_hips", "torso": "st_torso", "head": "st_head", "corpse": "st_corpse"}
sprites, orders = [], []
for kind in kinds:
    K = kind.upper()
    for i in range(cfg("N_" + K)):
        sprites.append(png(FILE.get(kind, kind) + ".png")); orders.append(cfg("ORD_" + K) + i * 10)
assert len(set(orders)) == len(orders), "two carriers share an order"
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)

# the panel: three big buttons on the right, each with its own icon
layout = {}
for i, (gate, text) in enumerate(BUTTONS):
    layout[text] = {"x": 960, "y": 300 - 190 * i, "size": 160, "icon": png(os.path.join("buttons", gate + ".png")), "text": ""}
n = ui_to_v2(tmp2, tmp2 + ".v2", layout)
os.remove(tmp2)

zin = zipfile.ZipFile(tmp2 + ".v2"); files = {k: zin.read(k) for k in zin.namelist()}; zin.close()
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
modes = []
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 252:            # the triggers: Living (around the camera) or All (one per staff member)
        wires = json.dumps(so.get("constraints", ""))
        living = 'living_trigger' in wires or '"inputID": "living"' in wires or '\\"inputID\\": \\"living\\"' in wires
        mode, size = ("Living", (80, 30)) if living else ("All", (1.1, 2.3))
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update(HIDDEN)
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]})
        nt += 1; modes.append(mode)
    if so.get("objectId") == 262:            # the synthesizers: stored like the SCP-096 save's
        so.update(HIDDEN)
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        raw = so["mechanicData"]; md = json.loads(raw) if isinstance(raw, str) else raw
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(raw, str) else md
        ns += 1
    if so.get("objectId") == 202:            # the walking blocks: hidden and frozen until the chip wakes them
        so.update({"layer": 31, "collisionState": "None", "freezed": True, "gravity": True, "isVisible": False,
                   "hasInvisible": True, "notBreakable": True, "prohibitDrag": True}); nb += 1
assert nt == NSTAFF + 1 and modes.count("Living") == 1 and ns == len(SYNTHS) and nb == NSTAFF + 1, (nt, modes, ns, nb)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2 + ".v2")
print("saved %s | %d buttons | %d sprites | triggers %s" % (out, n, len(sprites), modes))
