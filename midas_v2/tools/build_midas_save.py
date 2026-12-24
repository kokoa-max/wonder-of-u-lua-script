"""Build Midas.melsave: Lua chip + 2 hidden Edison Lamps + hidden Synthesizer, wired by
entity, plus 124 one-part gold sprite carriers (your arm texture, skin, sparkles, chunks).
Usage: python build_midas_save.py <midas.lua> <textures dir> <out.melsave>   (needs melon-lua, Pillow)"""
import io, json, os, sys, zipfile, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image, ImageDraw
from melon_lua import MelsaveSession
from sprite_carriers import finish_save

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
png = lambda n: open(os.path.join(tex, n), "rb").read()
GOLD = (0.45, 0.324, 0.099, 1.0)

s = MelsaveSession()
chip = s.add_lua_chip(open(src, encoding="utf-8").read(), x=0.0, y=-1.0, title="Midas Melon", tps=90,
    instruction_cost=1000000,
    inputs=[{"name": "melon", "type": "entity"}, {"name": "glow", "type": "entity"},
            {"name": "flash", "type": "entity"}, {"name": "synth", "type": "entity"},
            {"name": "synth2", "type": "entity"}, {"name": "synth3", "type": "entity"},
            {"name": "glowblock", "type": "entity"}, {"name": "lit1", "type": "entity"},
            {"name": "lit2", "type": "entity"}, {"name": "lit3", "type": "entity"}],
    outputs=[{"name": "statues", "type": "number"}])
glow = s.add_item(178, x=0.8, y=-1.0); flash = s.add_item(178, x=1.4, y=-1.0); synth = s.add_item(262, x=2.0, y=-1.0); synth2 = s.add_item(262, x=2.6, y=-1.0); synth3 = s.add_item(262, x=3.2, y=-1.0)
lit1 = s.add_item(178, x=0.8, y=-1.6); lit2 = s.add_item(178, x=1.4, y=-1.6); lit3 = s.add_item(178, x=2.0, y=-1.6)
for dev, inp in ((lit1, "lit1"), (lit2, "lit2"), (lit3, "lit3"), (glow, "glow"), (flash, "flash"), (synth, "synth"), (synth2, "synth2"), (synth3, "synth3")):
    s.connect(dev, "entity", chip, inp, name=inp)
s.set_meta(metadata={"ManifestId": "", "Name": "Midas Melon"})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# gold lamp colour (both lamps), so the light is gold without a colour wire
z = zipfile.ZipFile(tmp); data = json.loads(z.read("Data")); rest = {n: z.read(n) for n in z.namelist() if n != "Data"}; z.close()
for c in data["saveObjectContainers"]:
    o = c["saveObjects"]
    if o.get("objectId") == 202:
        o["fluorescentIntensity"] = 0.5
        o["fluorescentColor"] = {"r": 1.0, "g": 1.0, "b": 1.0, "a": 1.0}
        o["color"] = {"r": 1.0, "g": 1.0, "b": 1.0, "a": 1.0}
        o["freezed"] = True; o["gravity"] = False; o["notBreakable"] = True; o["prohibitDrag"] = True
for c in data["saveObjectContainers"]:
    o = c["saveObjects"]
    if o.get("objectId") != 178: continue
    o["notBreakable"] = True; o["gravity"] = False; o["freezed"] = True
    L = o.get("LightSaveData") or {}
    col = {"r": GOLD[0], "g": GOLD[1], "b": GOLD[2], "a": 1.0}
    for k in ("Color", "<Color>k__BackingField"):
        if k in L: L[k] = dict(col)
    for k in ("ColorIsChanged", "<ColorIsChanged>k__BackingField"):
        if k in L: L[k] = True
    for md in (o.get("mechanicData") if isinstance(o.get("mechanicData"), list) else [o.get("mechanicData")]):
        if not md: continue
        ins = json.loads(md["mechanicSerializedInputs"])
        for g in ins:
            if g["Key"] == "color":
                gd = json.loads(g["GateData"]); v = dict(zip("xyzw", GOLD))
                gd["Value"] = dict(v); gd["Default"] = dict(v); g["GateData"] = json.dumps(gd)
        md["mechanicSerializedInputs"] = json.dumps(ins)
with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zo:
    zo.writestr("Data", json.dumps(data)); [zo.writestr(n, b) for n, b in rest.items()]

sprites, orders = [], []
def add(name, o, n):
    for i in range(n): sprites.append(png(name)); orders.append(o + i * 10)
add("gold_arm_upper.png", 22000, 2); add("gold_arm_lower.png", 22050, 2)
add("gold_glint.png", 23000, 12); add("gold_fleck1.png", 24000, 44); add("gold_fleck2.png", 24200, 44); add("gold_fleck3.png", 24400, 44); add("gold_shard1.png", 23500, 12); add("gold_shard2.png", 23700, 12); add("gold_shard3.png", 23900, 12)
finish_save(tmp, out, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp); print("saved", out, len(sprites), "carriers")
