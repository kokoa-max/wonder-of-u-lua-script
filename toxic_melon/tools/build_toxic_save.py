"""Build ToxicMelon.melsave: Lua chip + UI Controller (5 buttons) + 3 hidden Synthesizers + hidden lamp
+ one-part sprite carriers for droplets, puddles, gas puffs and bubbles.
Usage: python build_toxic_save.py <toxic_melon.lua> <textures dir> <out.melsave>   (needs melon-lua, Pillow)"""
import io, json, os, sys, zipfile, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
png = lambda n: open(os.path.join(tex, n), "rb").read()
GREEN = (0.15, 0.6, 0.09, 1.0)
BUTTONS = [("spray", "TOXIC SPRAY"), ("puddle", "TOXIC PUDDLE"), ("cloud", "POISON CLOUD"),
           ("form", "MONSTER FORM"), ("turn", "TURN")]

s = MelsaveSession()
chip = s.add_lua_chip(open(src, encoding="utf-8").read(), x=0.0, y=-1.0, title="Toxic Melon", tps=60,
    instruction_cost=1000000,
    inputs=[{"name": n, "type": "entity"} for n in ("melon", "glow", "synth", "synth2", "synth3")]
         + [{"name": g, "type": "number", "value": 0.0} for g, _ in BUTTONS],
    outputs=[{"name": "status", "type": "string"}, {"name": "poisoned", "type": "number"}])
glow = s.add_item(178, x=0.8, y=-1.0)
synths = [s.add_item(262, x=1.4 + 0.6 * i, y=-1.0) for i in range(3)]
for dev, inp in [(glow, "glow")] + list(zip(synths, ("synth", "synth2", "synth3"))):
    s.connect(dev, "entity", chip, inp, name=inp)
ui = UIControllerBuilder()
handles = [(ui.add_button(text, x=-420, y=220 - i * 110, text=text), gate) for i, (gate, text) in enumerate(BUTTONS)]
s.add_ui_controller(ui, x=3.6, y=-1.0)
for h, gate in handles:
    s.connect(h, chip, gate, name=gate)
s.set_meta(metadata={"ManifestId": "", "Name": "Toxic Melon"})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.NEAREST)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# the lamp shines green without a colour wire, and never falls or breaks
z = zipfile.ZipFile(tmp); data = json.loads(z.read("Data")); rest = {n: z.read(n) for n in z.namelist() if n != "Data"}; z.close()
for c in data["saveObjectContainers"]:
    o = c["saveObjects"]
    if o.get("objectId") != 178: continue
    o["notBreakable"] = True; o["gravity"] = False; o["freezed"] = True
    L = o.get("LightSaveData") or {}
    col = {"r": GREEN[0], "g": GREEN[1], "b": GREEN[2], "a": 1.0}
    for k in ("Color", "<Color>k__BackingField"):
        if k in L: L[k] = dict(col)
    for k in ("ColorIsChanged", "<ColorIsChanged>k__BackingField"):
        if k in L: L[k] = True
    for md in (o.get("mechanicData") if isinstance(o.get("mechanicData"), list) else [o.get("mechanicData")]):
        if not md: continue
        ins = json.loads(md["mechanicSerializedInputs"])
        for g in ins:
            if g["Key"] == "color":
                gd = json.loads(g["GateData"]); v = dict(zip("xyzw", GREEN))
                gd["Value"] = dict(v); gd["Default"] = dict(v); g["GateData"] = json.dumps(gd)
        md["mechanicSerializedInputs"] = json.dumps(ins)
with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zo:
    zo.writestr("Data", json.dumps(data)); [zo.writestr(n, b) for n, b in rest.items()]

sprites, orders = [], []
def add(name, o, n):
    for i in range(n): sprites.append(png(name)); orders.append(o + i * 10)
add("tox_drop.png", 26000, 60); add("tox_puddle.png", 26800, 3); add("tox_puff.png", 26900, 16); add("tox_bubble.png", 27100, 12); add("tox_slab.png", 27300, 13); add("tox_mhead.png", 27500, 1); add("snake_head.png", 27600, 1); add("snake_body.png", 27700, 12); add("snake_tail.png", 27900, 1)
finish_save(tmp, out, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp); print("saved", out, len(sprites), "carriers")
