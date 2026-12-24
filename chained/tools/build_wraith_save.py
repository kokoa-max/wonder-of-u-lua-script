"""Build Chained Wraith.melsave: Lua chip + 4 hidden Synthesizers + a hidden Living trigger + a hidden
floor-finder block + one-part sprite carriers for your textures (body, chain links, hands).
The wraith's body is a melon the chip spawns when the save is loaded.
Usage: python build_wraith_save.py <wraith.lua> <textures dir> <out.melsave> [--name NAME]   (needs melon-lua, Pillow)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession
from sprite_carriers import finish_save

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
NAME = sys.argv[sys.argv.index("--name") + 1] if "--name" in sys.argv else "Chained Wraith"
LIMIT, TPS = 1000000, 30
code = open(src, encoding="utf-8").read()
png = lambda n: open(os.path.join(tex, n), "rb").read()

SYNTHS = ("synth", "synth2", "synth3", "synth4")
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=LIMIT,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + ("probe",)]
         + [{"name": "living", "type": "array_entity"}, {"name": "living_trigger", "type": "entity"}], outputs=[])
probe = s.add_item(202, x=-3.0, y=-1.0)                    # finds the floor under the wraith
s.connect(probe, "entity", chip, "probe", name="probe")
trig = s.add_item(252, x=0.0, y=0.0)
s.connect(trig, "entity array", chip, "living", name="living")
s.connect(trig, "entity", chip, "living_trigger", name="living_trigger")
synths = [s.add_item(262, x=0.8 + 0.6 * i, y=-1.0) for i in range(len(SYNTHS))]
for dev, inp in zip(synths, SYNTHS):
    s.connect(dev, "entity", chip, inp, name=inp)
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)

# sprite carriers: kinds, orders and counts come from the script, so the save always matches it
def cfg(name):
    m = re.search(r"\b" + name + r"\s*=\s*(\d+)", code); assert m, name; return int(m.group(1))
sprites, orders = [], []
for kind, t in re.findall(r'\{ kind = "(\w+)",\s*tex = (\d+),', code):
    sprites.append(png("c%02d.png" % int(t))); orders.append(cfg("ORD_" + kind.upper()))
N = cfg("N_LINK")
for kind, t in (("LINKAB", 8), ("LINKBB", 9), ("LINKAF", 8), ("LINKBF", 9)):
    for i in range(N):
        sprites.append(png("c%02d.png" % t)); orders.append(cfg("ORD_" + kind) + i * 10)
for kind in ("HANDB", "HANDF"):
    sprites.append(png("c10.png")); orders.append(cfg("ORD_" + kind))
assert len(set(orders)) == len(orders), "two carriers share a sorting order"
tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True)
os.remove(tmp)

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
        gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": 26, "sizeY": 14})
        nt += 1
    if so.get("objectId") == 202:            # the floor finder: hidden and frozen until the chip wakes it
        so.update({"layer": 31, "collisionState": "None", "freezed": True, "gravity": True, "isVisible": False,
                   "hasInvisible": True, "notBreakable": True, "prohibitDrag": True}); nb += 1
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
