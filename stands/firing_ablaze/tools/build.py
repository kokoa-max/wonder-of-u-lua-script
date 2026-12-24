"""Build a stand save from a stand folder (made from the stand template).
Usage:  python tools/build.py <stand folder> [--name "Save Name"] [--out file.melsave]
  - joins src/*.lua in order into <folder>/stand.lua and checks that it compiles
  - reads the buttons (CONFIG.BUTTON_ORDER + POWER{ id, label }) and the sprites (KINDS) from the script,
    so the save always matches the code
  - each button's icon: textures/buttons/<id>.png, or a plain one drawn here if it is missing
Needs: melon-lua, Pillow, and /home/user/melon_tools (sprite_carriers, ui_v2)."""
import glob, io, json, os, re, sys, tempfile, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "melon_tools"))
sys.path.insert(0, "/home/user/melon_tools")
from PIL import Image, ImageDraw, ImageFont
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

root = os.path.abspath(sys.argv[1])
tex = os.path.join(root, "textures")
parts = sorted(glob.glob(os.path.join(root, "src", "*.lua")))
code = "".join(open(p, encoding="utf-8").read() for p in parts)
open(os.path.join(root, "stand.lua"), "w", encoding="utf-8").write(code)
try:
    from lupa import LuaRuntime
    err = LuaRuntime().eval('function(s) local f, e = load(s) return e end')(code)
    if err: sys.exit("the script does not compile: " + str(err))
except ImportError:
    print("(lupa missing: compile check skipped)")
m = re.search(r'NAME\s*=\s*"([^"]*)"', code)
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else (m.group(1) if m else "Stand")
out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else os.path.join("/home/user", NAME + ".melsave")
LIMIT, TPS = 1000000, 30

# the buttons: order from CONFIG.BUTTON_ORDER, labels from the built-in three and every POWER{ id, label }
order = re.findall(r'"(\w+)"', re.search(r'BUTTON_ORDER\s*=\s*\{([^}]*)\}', code).group(1))
labels = {"stand": "STAND", "auto": "AUTO", "reset": "RESET"}
for pid, lab in re.findall(r'POWER\s*\{\s*id\s*=\s*"(\w+)"\s*,\s*label\s*=\s*"([^"]+)"', code):
    labels[pid] = lab
missing = [g for g in order if g not in labels]
if missing: sys.exit("BUTTON_ORDER has buttons with no POWER{ id = ..., label = ... }: " + ", ".join(missing))
if len(order) > 9: sys.exit("the panel fits 9 buttons, BUTTON_ORDER has %d" % len(order))
BUTTONS = [(g, labels[g]) for g in order]

def png(n): return open(os.path.join(tex, n), "rb").read()
def icon_for(gate, label):
    p = os.path.join(tex, "buttons", gate + ".png")
    if os.path.exists(p): return open(p, "rb").read()
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((4, 4, 124, 124), fill=(40, 30, 60, 235), outline=(235, 200, 90, 255), width=6)
    txt = "".join(w[0] for w in label.split()[:2]).upper()
    try: f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 52)
    except OSError: f = ImageFont.load_default()
    w, h = d.textbbox((0, 0), txt, font=f)[2:]
    d.text(((128 - w) / 2, (128 - h) / 2 - 6), txt, font=f, fill=(250, 235, 200, 255))
    b = io.BytesIO(); im.save(b, "PNG"); print("  (no icon for %s: drew a plain one)" % gate); return b.getvalue()

SYNTHS = ("synth",) + tuple("synth%d" % i for i in range(2, 13))
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("pad", "walker", "striker1", "striker2", "striker3", "striker4")]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"},
            {"name": "inside", "type": "array_entity"}, {"name": "all_trigger", "type": "entity"}], outputs=[])
trig_living = s.add_item(252, x=0.0, y=0.0)
trig_all = s.add_item(252, x=0.0, y=0.0)
s.connect(trig_living, "entity array", chip, "living", name="living")
s.connect(trig_living, "entity", chip, "living_trigger", name="living_trigger")
s.connect(trig_all, "entity array", chip, "inside", name="inside")
s.connect(trig_all, "entity", chip, "all_trigger", name="all_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * (i % 6), y=-1.0 - 0.6 * (i // 6)) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS): s.connect(dev, "entity", chip, inp, name=inp)
strikers = [s.add_item(202, x=-1.5 - 0.5 * i, y=-1.0) for i in range(4)]       # real blunt hits
for i, b in enumerate(strikers): s.connect(b, "entity", chip, "striker%d" % (i + 1), name="striker%d" % (i + 1))
walker = s.add_item(202, x=-3.5, y=-1.0)                                      # the block the body walks on
s.connect(walker, "entity", chip, "walker", name="walker")
ui = UIControllerBuilder()
for gate, text in BUTTONS: ui.add_button(text, x=0, y=0, text=text)
ui.add_joystick("MOVE", x=0, y=0)
pad = s.add_ui_controller(ui, x=3.0, y=-1.0)
s.connect(pad, "entity", chip, "pad", name="pad")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
ip = os.path.join(tex, "save_icon.png")
icon = Image.open(ip).convert("RGBA") if os.path.exists(ip) else Image.open(io.BytesIO(icon_for("stand", NAME))).convert("RGBA")
b = io.BytesIO(); icon.resize((256, 256), Image.LANCZOS).save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# sprite carriers, straight from the script's KINDS list
def cfg(name):
    mm = re.search(name + r"\s*=\s*(\d+)", code); assert mm, "CONFIG has no " + name; return int(mm.group(1))
BODY = {"head": "s_head", "chest": "s_chest", "mid": "s_mid", "low": "s_low", "uarm": "s_uarm", "farm": "s_farm",
        "thigh": "s_thigh", "shin": "s_shin", "foot": "s_foot"}
sprites, orders = [], []
for k, ordname, nexpr in re.findall(r'\{\s*k\s*=\s*"(\w+)"\s*,\s*o\s*=\s*CONFIG\.(ORD_\w+)\s*,\s*n\s*=\s*([\w.]+)\s*\}', code):
    n = int(nexpr) if nexpr.isdigit() else cfg(nexpr.split(".")[-1])
    base = re.sub(r"[FB]?2?$", "", k)
    f = (BODY[base] + ".png") if base in BODY else (k + ".png")
    if not os.path.exists(os.path.join(tex, f)): sys.exit("missing texture for sprite '%s': textures/%s" % (k, f))
    for i in range(n):
        sprites.append(png(f)); orders.append(cfg(ordname) + i * 10)
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)

COLS, ROWS, SIZE = (960, 810, 660), (300, 150, 0), 140
layout = {}
for i, (gate, text) in enumerate(BUTTONS):
    layout[text] = {"x": COLS[i % 3], "y": ROWS[i // 3], "size": SIZE, "icon": icon_for(gate, text), "text": ""}
layout["MOVE"] = {"kind": "joystick", "x": -880, "y": -250, "size": 320}
nbtn = ui_to_v2(tmp2, tmp2 + ".v2", layout)
os.remove(tmp2)

zin = zipfile.ZipFile(tmp2 + ".v2"); files = {k: zin.read(k) for k in zin.namelist()}; zin.close()
data = json.loads(files["Data"])
def gate_inputs(so, values):
    raw = so.get("mechanicData"); md = json.loads(raw) if isinstance(raw, str) else raw
    mm = md[0]; gates = json.loads(mm["mechanicSerializedInputs"])
    for g in gates:
        if g["Key"] in values:
            gd = json.loads(g["GateData"]); gd["Value"] = float(values[g["Key"]]); g["GateData"] = json.dumps(gd)
    mm["mechanicSerializedInputs"] = json.dumps(gates)
    fp = []
    for g in gates:
        v = values.get(g["Key"], json.loads(g["GateData"]).get("Value", 0.0))
        try: fp.append(float(v))
        except (TypeError, ValueError): pass
    mm["floatParameters"] = fp; mm["activationInput"] = 1.0
    so["mechanicData"] = json.dumps(md) if isinstance(raw, str) else md
HIDDEN = {"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True,
          "isVisible": False, "hasInvisible": True, "layer": 31, "prohibitDrag": True, "prohibitBrokeByWater": True}
nt = ns = nb = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 252:
        wires = json.dumps(so.get("constraints", ""))
        living = 'living_trigger' in wires or '"inputID": "living"' in wires or '\\"inputID\\": \\"living\\"' in wires
        mode, size = ("Living", (50, 20)) if living else ("All", (24, 10))
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": mode}]
        so.update(HIDDEN); gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": size[0], "sizeY": size[1]}); nt += 1
    if so.get("objectId") == 262:
        so.update(HIDDEN); gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1})
        raw = so["mechanicData"]; md = json.loads(raw) if isinstance(raw, str) else raw
        md[0]["activationInput"] = 0.0; so["mechanicData"] = json.dumps(md) if isinstance(raw, str) else md; ns += 1
    if so.get("objectId") == 202:
        so.update({"layer": 31, "collisionState": "None", "freezed": True, "gravity": True, "isVisible": False,
                   "hasInvisible": True, "notBreakable": True, "prohibitDrag": True}); nb += 1
assert nt == 2 and ns == len(SYNTHS) and nb == 5, (nt, ns, nb)
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
os.remove(tmp2 + ".v2")
print("saved %s | %d buttons: %s | %d sprites" % (out, nbtn, ", ".join(t for _, t in BUTTONS), len(sprites)))
