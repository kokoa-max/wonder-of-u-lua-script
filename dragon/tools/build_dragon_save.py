"""Build Storm Dragon.melsave: Lua chip + UI Controller (5 buttons + joystick) + 12 hidden Synthesizers + 2 hidden
Triggers + one-part sprite carriers for the dragon's body and its lightning, flashes, shards, dust and blood.
Usage: python build_dragon_save.py <dragon.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "Storm Dragon"
LIMIT, TPS = 1000000, 30                       # the same as the saves that work in the game
code = open(src, encoding="utf-8").read()
png = lambda n: open(os.path.join(tex, n), "rb").read()
BUTTONS = [("lightning", "LIGHTNING"), ("storm", "STORM"), ("bite", "BITE"), ("auto", "AUTO"), ("reset", "RESET")]

SYNTHS = ("synth",) + tuple("synth%d" % i for i in range(2, 13))     # 12 synthesizers: more of them = louder
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("pad",)]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}], outputs=[])
trig_living = s.add_item(252, x=0.0, y=0.0)
trig_all = s.add_item(252, x=0.0, y=0.0)
s.connect(trig_living, "entity array", chip, "living", name="living")
s.connect(trig_living, "entity", chip, "living_trigger", name="living_trigger")
s.connect(trig_all, "entity array", chip, "inside", name="inside")
s.connect(trig_all, "entity", chip, "all_trigger", name="all_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * (i % 6), y=-1.0 - 0.6 * (i // 6)) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS):
    s.connect(dev, "entity", chip, inp, name=inp)
ui = UIControllerBuilder()
for gate, text in BUTTONS: ui.add_button(text, x=0, y=0, text=text)
ui.add_joystick("MOVE", x=0, y=0)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
s.connect(pad, "entity", chip, "pad", name="pad")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# sprite carriers: ranges and counts come from the script, so the save always matches it
def cfg(name):
    m = re.search(name + r"\s*=\s*(\d+)", code); assert m, name; return int(m.group(1))
sprites, orders = [], []
KINDS = {"scorch": "scorch", "clawB": "d_claw", "tail": "d_tail", "head": "d_head", "clawF": "d_claw", "bolt": "bolt",
         "glow": "glow", "ring": "ring", "dust": "dust", "spark": "spark", "shard": "shard", "blood1": "blood1",
         "blood2": "blood2", "blood3": "blood3", "blood4": "blood4", "orb": "orb"}
for kind, f in KINDS.items():
    K = kind.upper()
    for i in range(cfg("N_" + K)):
        sprites.append(png(f + ".png")); orders.append(cfg("ORD_" + K) + i * 10)
for i in range(cfg("N_SEG")):                  # the body pieces, one carrier each
    sprites.append(png("d_body.png")); orders.append(cfg("ORD_SEG") + i * 10)
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)

# the panel: two columns on the right, each button with its own icon
COLS, ROWS, SIZE = (960, 810, 660), (220, 60), 150
layout = {}
for i, (gate, text) in enumerate(BUTTONS):
    layout[text] = {"x": COLS[i % 3], "y": ROWS[i // 3], "size": SIZE, "icon": png(os.path.join("buttons", gate + ".png")), "text": ""}
layout["MOVE"] = {"kind": "joystick", "x": -880, "y": -250, "size": 320}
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
    fp = []                       # numbers only: text gates (the synth's "music note") are left out, like SCP-096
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
    if so.get("objectId") == 252:            # the triggers: Living / All mode (by their wires), hidden, switched on
        wires = json.dumps(so.get("constraints", ""))
        living = 'living_trigger' in wires or '"inputID": "living"' in wires or '\\"inputID\\": \\"living\\"' in wires
        mode, size = ("Living", (70, 30)) if living else ("All", (34, 18))
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update(HIDDEN)
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]})
        nt += 1; print("trigger:", mode, size)
    if so.get("objectId") == 262:            # the synthesizers: stored like the SCP-096 save's
        so.update(HIDDEN)
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md
        ns += 1
assert nt == 2 and ns == len(SYNTHS), (nt, ns)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2 + ".v2")
print("buttons:", n, "| saved", out, len(sprites), "carriers")
