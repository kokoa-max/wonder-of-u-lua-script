"""Build Skirt Test.melsave: one Lua chip (stored frozen and unbreakable, wired to itself) + one hidden one-part picture holder for
every piece of the skirt. The melon is made by the script itself when the save is spawned.
Usage: python build_skirt_save.py <skirt.lua> <textures dir> <out.melsave>      (needs melon-lua, Pillow and my melon_tools)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession
from sprite_carriers import finish_save
src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]; NAME = "Skirt Test"
code = open(src, encoding="utf-8").read(); num = lambda n: int(re.search(r"\b" + n + r"\s*=\s*(\d+)", code).group(1))
TPS, STRIPS, LINKS, OC, OB = num("TICKS"), num("STRIPS"), num("LINKS"), num("ORD_CLOTH"), num("ORD_BAND")
s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=1000000, inputs=[{"name": "self_chip", "type": "entity"}], outputs=[])
s.connect(chip, "entity", chip, "self_chip", name="self_chip")
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS); b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp)
# the pictures: strip by strip from the back edge to the front edge, link by link from the waist down
sprites, orders = [], []
png = lambda n: open(os.path.join(tex, n + ".png"), "rb").read()
for i in range(1, STRIPS + 1):
    c = "b" if i == 1 else "f" if i == STRIPS else "m"
    for j in range(1, LINKS + 1): sprites.append(png("c_%s%d" % (c, j))); orders.append(OC + ((i - 1) * LINKS + j - 1) * 10)
sprites.append(png("band")); orders.append(OB)
want = dict(re.findall(r'(cloth|band) = \{ (\d+, \d+) \}', code))      # the sizes the script believes in are the real ones
assert all("%d, %d" % Image.open(io.BytesIO(p)).size == want["band" if o == OB else "cloth"] for p, o in zip(sprites, orders)), want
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
