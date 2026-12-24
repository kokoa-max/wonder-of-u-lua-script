"""Build Horse.melsave: Lua chip + UI Controller (6 buttons + joystick) + 6 hidden Synthesizers + 2 hidden Triggers +
2 hidden blocks (its feet and its solid body, watched by a hidden Damage Sensor) + a spare block (metal, far above) + one-part
picture holders for the horse, its dust, rings, sparks and blood. The chip is stored frozen and unbreakable, and wired to
itself: so the script can keep it untouchable and cool (lying about as a loose thing, it could be burnt or broken).
Usage: python build_horse_save.py <horse.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from damage_sensor import sensor, STORED as SENSOR_STORED

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "Horse"
LIMIT, TPS = 1000000, 60                       # the same as the saves that work in the game
code = open(src, encoding="utf-8").read()
png = lambda n: open(os.path.join(tex, n), "rb").read()
BUTTONS = [("mount", "MOUNT"), ("jump", "JUMP"), ("gallop", "GALLOP"), ("kick", "KICK"), ("rear", "REAR"), ("reset", "RESET")]

SYNTHS = tuple(re.findall(r'"(synth\d*)"', re.search(r"SYNTH_INPUTS = \{(.*?)\}", code, re.S).group(1)))   # as many as the script plays on
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("pad", "walker", "hull", "spare", "self_chip")]
         + [{"name": "dmg", "type": "number"}, {"name": "hits", "type": "number"}, {"name": "cnt", "type": "entity"}]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}], outputs=[])
walker = s.add_item(202, x=-3.0, y=-1.0)                   # the invisible block the horse stands on
s.connect(walker, "entity", chip, "walker", name="walker")
hull = s.add_item(202, x=-1.5, y=-1.0)                     # the invisible block that is its solid body
s.connect(hull, "entity", chip, "hull", name="hull")
spare = s.add_item(140, x=-3.0, y=50.0)                    # the walking block's spare: a metal plate, far above with the parked pictures
s.connect(spare, "entity", chip, "spare", name="spare")
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
count = sensor(s, -1.5, 0.5)                               # the Damage Sensor: watches the solid body, tells the chip
s.connect(hull, "entity", count, "entity", name="watch")
s.connect(count, "damage", chip, "dmg", name="dmg")
s.connect(count, "hits", chip, "hits", name="hits")
s.connect(count, "entity", chip, "cnt", name="cnt")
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
FILES = {"hlowB": "h_hlow", "hupB": "h_hup", "flowB": "h_flow", "fupB": "h_fup", "body": "h_body",
         "hlowF": "h_hlow", "hupF": "h_hup", "flowF": "h_flow", "fupF": "h_fup"}
for kind, f in FILES.items():
    sprites.append(png(f + ".png")); orders.append(cfg("ORD_" + kind.upper()))
for kind in ("dust", "ring", "spark", "blood1", "blood2", "blood3", "blood4"):
    for i in range(cfg("N_" + kind.upper())):
        sprites.append(png(kind + ".png")); orders.append(cfg("ORD_" + kind.upper()) + i * 10)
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
nt = ns = nb = nh = nd = nm = nc = np_ = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 252:            # the triggers: Living / All mode (by their wires), hidden, switched on
        wires = json.dumps(so.get("constraints", ""))
        living = 'living_trigger' in wires or '"inputID": "living"' in wires or '\\"inputID\\": \\"living\\"' in wires
        m = re.search(("TRIG_LIVING" if living else "TRIG_ALL") + r"\s*=\s*\{\s*(\d+)\s*,\s*(\d+)", code)
        mode, size = "Living" if living else "All", (int(m.group(1)), int(m.group(2)))     # the sizes the script gives them
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update(HIDDEN)
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]})
        nt += 1; print("trigger:", mode, size)
    if so.get("objectId") == 202:            # the walking block and the body block: hidden and frozen until
        # the chip wakes them. The body block can be damaged (that is how the horse is hurt); the chip
        # tops its health up every tick so it never breaks.
        is_hull = '"hull"' in json.dumps(so.get("constraints", "")) or '\\"hull\\"' in json.dumps(so.get("constraints", ""))
        # stored like the touch block of a symbiote save that works in the game: a normal solid layer with
        # collisions on, so livings really bump into it (and the game reports those bumps to the chip)
        # (the body block must not be "not breakable", or the game does not count what hits it)
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": not is_hull, "isVisible": False,
                   "hasInvisible": False, "notBreakable": not is_hull, "prohibitDrag": True}); nb += 1; nh += is_hull
    if so.get("objectId") == 140:            # the spare: solid, frozen where it is, hidden (stored the way working saves store hidden metal)
        so.update({"layer": 8, "collisionState": "Enabled", "freezed": True, "gravity": True, "isVisible": False,
                   "hasInvisible": True, "notBreakable": True, "prohibitDrag": True}); nm += 1
    if so.get("objectId") == 507707712:      # the chip: frozen and unbreakable; the script makes it untouchable
        so.update({"collisionState": "None", "freezed": True, "notBreakable": True, "prohibitBrokeByWater": True}); nc += 1
        assert sum(1 for c2 in so["constraints"] if c2["mechCon"]["inputID"] == "self_chip" and c2["startObjectId"] == c2["endObjectId"]) == 1
    if so.get("objectId") == 2046689600:     # the panel: unbreakable too
        so.update({"collisionState": "None", "notBreakable": True}); np_ += 1
    if so.get("objectId") == 276:            # the Damage Sensor: hidden, switched on (stored as the working saves store it)
        so.update(SENSOR_STORED)
        md = json.loads(so["mechanicData"]) if isinstance(so["mechanicData"], str) else so["mechanicData"]
        assert md[0]["activationInput"] == 1.0; nd += 1
    if so.get("objectId") == 262:            # the synthesizers: stored like the SCP-096 save's
        so.update(HIDDEN)
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md
        ns += 1
assert nt == 2 and ns == len(SYNTHS) and nb == 2 and nh == nd == nm == nc == np_ == 1, (nt, ns, nb, nh, nd, nm, nc, np_)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2 + ".v2")
print("buttons:", n, "| saved", out, len(sprites), "carriers")
