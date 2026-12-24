"""Build Cape and Sleeves.melsave: one Lua chip (stored frozen and unbreakable, wired to itself) + one hidden one-part picture holder for
every piece of the cape, the sleeves and the collar. The melon is made by the script itself when the save is spawned.
Usage: python build_cape_sleeves.py <cape_sleeves.lua> <textures dir> <out.melsave>      (needs melon-lua, Pillow and my melon_tools)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession
from sprite_carriers import finish_save
src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]; NAME = "Cape and Sleeves"
code = open(src, encoding="utf-8").read(); TPS = int(re.search(r"\bTICKS\s*=\s*(\d+)", code).group(1))
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=1000000, inputs=[{"name": "self_chip", "type": "entity"}], outputs=[])
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "..", "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS); b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)
# the pictures with the drawing orders the script looks for: a cloth strip by strip from the back edge, link by link from the top
png = lambda n: open(os.path.join(tex, n + ".png"), "rb").read()
cloths = re.findall(r'KIND = "(cape|sleeve)",(?: ARM = \d,)?(?: STRIPS = (\d+), LINKS = (\d+),| SAME = \d,) ORDER = (\d+)', code); assert len(cloths) == 3, cloths
sprites, orders, last = [], [], {}
for kind, n, m, o in cloths:
    n, m = last[kind] = (int(n), int(m)) if n else last[kind]
    for i in range(n):
        for j in range(m): sprites.append(png("%s_%d%d" % ("c" if kind == "cape" else "v", i + 1, j + 1))); orders.append(int(o) + (i * m + j) * 10)
u, c = re.search(r"UPPER\s*= \{ SIZE = \{ (\d+), (\d+) \}.*?ORDER = \{ (\d+), (\d+) \}", code), re.search(r"COLLAR\s*= \{ SIZE = \{ (\d+), (\d+) \}.*?ORDER = (\d+)", code)
sprites += [png("upper"), png("upper"), png("collar")]; orders += [int(u.group(3)), int(u.group(4)), int(c.group(3))]
assert len(set(orders)) == len(orders) == 49, len(orders)
size = lambda n: Image.open(os.path.join(tex, n + ".png")).size      # the sizes the script believes in are the real ones (stored 4 times as big)
W = re.findall(r"WINDOW = \{ (\d+), (\d+) \}", code)
for n, w in (("c_11", W[0]), ("v_11", W[1]), ("upper", u.groups()[:2]), ("collar", c.groups()[:2])): assert size(n) == (int(w[0]) * 4, int(w[1]) * 4), (n, size(n), w)
tmp2 = tempfile.mktemp(suffix=".melsave"); finish_save(tmp, tmp2, sprites=sprites, orders=orders, one_part=True, hide_devices=True); os.remove(tmp)
zin = zipfile.ZipFile(tmp2); files = {k: zin.read(k) for k in zin.namelist()}; zin.close(); os.remove(tmp2); data = json.loads(files["Data"]); n = 0
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]
    if so.get("objectId") == 507707712:      # the chip: frozen and unbreakable; the script makes it untouchable
        so.update({"collisionState": "None", "freezed": True, "notBreakable": True, "prohibitBrokeByWater": True}); n += 1
        assert sum(1 for q in so["constraints"] if q["mechCon"]["inputID"] == "self_chip" and q["startObjectId"] == q["endObjectId"]) == 1
assert n == 1; files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
print("saved", out, "|", len(sprites), "picture holders |", TPS, "ticks a second")
