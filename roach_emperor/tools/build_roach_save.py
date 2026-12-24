"""Build Roach Emperor.melsave: Lua chip + UI Controller (5 buttons) + 3 hidden Synthesizers
+ one-part sprite carriers for the user's body textures, roaches, acid drops, miasma puffs,
the walking trail (roaches and dust), the brown haze and the flying roaches.
Usage: python build_roach_save.py <roach_emperor.lua> <textures dir> <out.melsave>   (needs melon-lua, Pillow)"""
import io, os, re, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
SAFE = "--safe" in sys.argv
DIAG = "--diag" in sys.argv          # crash test: systems come on in stages
EMPTY = "--empty" in sys.argv        # crash test: same save, but the chip does nothing
# 0 is the game's own default (what a new chip gets); every working save uses 0 to 24000
LIMIT = int(sys.argv[sys.argv.index("--limit") + 1]) if "--limit" in sys.argv else 1000000   # same as the saves that work
TPS = int(sys.argv[sys.argv.index("--tps") + 1]) if "--tps" in sys.argv else 30
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else ("Roach Emperor SAFE TEST" if SAFE else "Roach Emperor")
code = open(src, encoding="utf-8").read()
if DIAG:
    code, n = re.subn(r"(\n    DIAG_STAGES\s*=\s*)false,", lambda m: m.group(1) + "true, ", code, count=1)
    assert n == 1, "DIAG_STAGES"
if SAFE:
    # crash test: everything that starts the moment the transformation ends is switched off
    for key, val in (("AUTO", "false"), ("AURA_ON", "false"), ("FLY_ON", "false"), ("TRAIL_ON", "false"),
                     ("TAP_ON", "false"), ("WATCH_DIST", "0"), ("TALK_ON", "false"), ("DISSOLVE_PROPS", "false"),
                     ("TF_SHAKE", "0"), ("HITBOX_ON", "false"), ("JUMP_SHAKE", "0")):
        code, n = re.subn(r"(\n    " + key + r"\s*=\s*)[^,]+,", lambda m: m.group(1) + val + ",", code, count=1)
        assert n == 1, key
HITBOX = re.search(r"\n    HITBOX_ON\s*=\s*true", code) is not None
png = lambda n: open(os.path.join(tex, n), "rb").read()
BUTTONS = [("transform", "TRANSFORM"), ("swarm", "ROACH SWARM"), ("stab", "ARM STAB"), ("spit", "ACID SPIT"),
           ("miasma", "MIASMA"), ("auto", "AUTO ON/OFF"), ("turn", "TURN"), ("slam", "GRAB SLAM"), ("jump", "JUMP")]

# the skin carriers must be in the same order as the SKIN table in the script
skin_block = code[code.index("local SKIN = {"):]
skin_block = skin_block[:skin_block.index("\n}") + 2]
skin_files = re.findall(r'file\s*=\s*"([^"]+)"', skin_block)
assert skin_files, "SKIN table not found"

s = MelsaveSession()
# the empty test chip: touches nothing, only says it is alive every 2 seconds
EMPTY_CODE = """local n = 0
function OnInit() print("[Test] empty chip loaded: it does nothing") end
function OnTick()
    n = n + 1
    if n % 120 == 0 then print("[Test] still running, tick " .. n) end
end
"""
# only four wires: the game rebuilds every wired input for the chip on every tick, which costs memory,
# so the buttons and the stick are read straight from the panel (one wire), like the Spider save does
chip = s.add_lua_chip(EMPTY_CODE if EMPTY else code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in ("synth", "synth2", "synth3", "pad")]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}], outputs=[])
# two hidden Triggers (the method the SCP saves use): the game lists what is inside them
trig_living = s.add_item(252, x=0.0, y=0.0)
trig_all = s.add_item(252, x=0.0, y=0.0)
s.connect(trig_living, "entity array", chip, "living", name="living")
s.connect(trig_living, "entity", chip, "living_trigger", name="living_trigger")
s.connect(trig_all, "entity array", chip, "inside", name="inside")
s.connect(trig_all, "entity", chip, "all_trigger", name="all_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * i, y=-1.0) for i in range(3)]
for dev, inp in zip(synths, ("synth", "synth2", "synth3")):
    s.connect(dev, "entity", chip, inp, name=inp)
ui = UIControllerBuilder()
handles = [(ui.add_button(text, x=0, y=0, text=text), gate) for i, (gate, text) in enumerate(BUTTONS)]
joy = ui.add_joystick("MOVE", x=0, y=0)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
# the panel goes to the chip, which reads every button and the stick from it
s.connect(pad, "entity", chip, "pad", name="pad")
# one invisible solid block (resizable plastic) the chip keeps on his chest, above the hidden melon
assert not HITBOX, "the chest block needs its own chip input again"
s.set_meta(metadata={"ManifestId": "", "Name": NAME})

# icon: the emperor's head texture on a dark square
head = Image.open(os.path.join(tex, "r01.png")).convert("RGBA")
head = head.crop(head.getbbox())
k = 220 / max(head.size)
head = head.resize((max(1, int(head.width * k)), max(1, int(head.height * k))), Image.NEAREST)
icon = Image.new("RGBA", (256, 256), (28, 22, 16, 255))
icon.paste(head, ((256 - head.width) // 2, (256 - head.height) // 2), head)
if os.path.exists(os.path.join(tex, "save_icon.png")):      # the finished save icon, if there is one
    icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

sprites, orders = [], []
# carrier ranges come from the script, so the save always matches it
def cfg(name):
    m = re.search(name + r"\s*=\s*(\d+)", code); assert m, name; return int(m.group(1))
for i, f in enumerate(skin_files):
    sprites.append(png(f)); orders.append(cfg("ORD_SKIN") + i * 10)
def add(name, o, n):
    for i in range(n): sprites.append(png(name)); orders.append(o + i * 10)
# your 3 smoke images, taken in turn, so neighbouring puffs look different
def smoke(o, n):
    for i in range(n): sprites.append(png("smoke%d.png" % (i % 3 + 1))); orders.append(o + i * 10)
add("roach.png", cfg("ORD_ROACH"), cfg("N_ROACH")); add("bile.png", cfg("ORD_DROP"), cfg("N_DROP")); smoke(cfg("ORD_PUFF"), cfg("N_PUFF"))
# walking trail (roaches and dust), the brown haze and the flying roaches
add("roach.png", cfg("ORD_TRAIL"), cfg("N_TRAIL")); add("trail_smoke.png", cfg("ORD_DUST"), cfg("N_DUST"))
smoke(cfg("ORD_AURA"), cfg("N_AURA")); add("fly.png", cfg("ORD_FLY"), cfg("N_FLY"))
# blood drops (only in chips that ask for them)
if re.search(r"ORD_BLOOD\s*=", code): add("blood.png", cfg("ORD_BLOOD"), cfg("N_BLOOD"))
# your speech bubbles, one carrier each, in the order of SAY_LINES in the script
lines = re.findall(r'"([a-z]+)"', re.search(r"SAY_LINES\s*=\s*\{([^}]*)\}", code).group(1))
for i, n in enumerate(lines):
    sprites.append(png("say_" + n + ".png")); orders.append(cfg("ORD_SAY") + i * 10)
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)

# the panel: the game's current "custom button" kind, each with its own place, size and icon
# (x, y in screen pixels from the centre; two columns on the right, out of the way of the game's own buttons)
COLS, ROWS, SIZE = (930, 780), (300, 150, 0, -150), 140
layout = {}
for i, (gate, text) in enumerate(b for b in BUTTONS if b[0] != "jump"):
    layout[text] = {"x": COLS[i // 4], "y": ROWS[i % 4], "size": SIZE,
                    "icon": open(os.path.join(tex, "buttons", gate + ".png"), "rb").read(), "text": ""}
# JUMP: big, at the bottom right under your thumb; the stick: bottom left
layout["JUMP"] = {"x": 900, "y": -330, "size": 180, "icon": open(os.path.join(tex, "buttons", "jump.png"), "rb").read(), "text": ""}
layout["MOVE"] = {"kind": "joystick", "x": -880, "y": -250, "size": 320}
n = ui_to_v2(tmp2, tmp2 + ".v2", layout)
os.remove(tmp2)

# the hitbox: hidden exactly the way working saves hide their solid blocks (SCP-096 / SCP-682 walker):
# isVisible false + hasInvisible true + layer 31. Those blocks still collide (their walker stands on the floor).
import json, zipfile
zin = zipfile.ZipFile(tmp2 + ".v2"); files = {k: zin.read(k) for k in zin.namelist()}; zin.close()
data = json.loads(files["Data"]); nb = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 202:
        so.update({"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True,
                   "rotationFrozen": True, "isVisible": False, "hasInvisible": True, "layer": 31,
                   "prohibitDrag": True, "prohibitBrokeByWater": True})
        so["color"] = {"r": 0.0, "g": 0.0, "b": 0.0, "a": 1.0}
        nb += 1
# the triggers: Living / All mode, hidden, switched on, sized, frozen, untouchable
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
nt = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 252:
        wires = json.dumps(so.get("constraints", ""))
        living = '\\"inputID\\": \\"living\\"' in wires or '"inputID": "living"' in wires or 'living_trigger' in wires
        mode, size = ("Living", (50, 20)) if living else ("All", (20, 8))
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update({"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True,
                   "isVisible": False, "hasInvisible": True, "layer": 31, "prohibitDrag": True, "prohibitBrokeByWater": True})
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]})
        nt += 1; print("trigger:", mode, size)
assert nt == 2, nt
# the synthesizers: stored exactly like the working SCP-096 / SCP-682 / cartoon cat saves store theirs
# (hidden, frozen, no gravity, no collision, unbreakable, layer 31), so nothing can knock them away or break them
ns = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 262:
        so.update({"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True,
                   "isVisible": False, "hasInvisible": True, "layer": 31, "prohibitDrag": True, "prohibitBrokeByWater": True})
        gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        so_md = so["mechanicData"]; md = json.loads(so_md) if isinstance(so_md, str) else so_md
        md[0]["activationInput"] = 0.0
        so["mechanicData"] = json.dumps(md) if isinstance(so_md, str) else md
        ns += 1
assert ns == 3, ns
print("synthesizers stored like SCP-096:", ns)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, b in files.items(): z.writestr(k, b)
os.remove(tmp2 + ".v2")
print("buttons:", n, "hitboxes:", nb); print("saved", out, len(sprites), "carriers;", len(skin_files), "skin:", skin_files)
