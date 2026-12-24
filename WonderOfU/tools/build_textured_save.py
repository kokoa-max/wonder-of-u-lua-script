"""Build WonderOfU_Textured.melsave: the Wonder of U chip + a real living melon whose 14 body parts use
YOUR 9 textures (stored inside the save, like the game's own textured-creature saves).
The body's parts are drawn at their normal sorting order + BODY_TAG so the chip finds it without a wire.
Usage: python build_textured_save.py <wonder_of_u.lua> <textures/body dir> <out.melsave> [detail]
detail = texture resolution as a multiple of the stock melon's pixels (1 = stock size; see README)."""
import copy, io, json, os, sys, uuid, zipfile
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "melon_tools"))
from melon_lua import MelsaveSession
import sprite_carriers as sc

src, texdir, out = sys.argv[1], sys.argv[2], sys.argv[3]
DETAIL = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
BODY_TAG = 3000
STOCK = {"Head": (12, 12), "UpperBody": (10, 12), "MiddleBody": (10, 12), "LowerBody": (10, 11),
         "LegF": (6, 15), "LowerLegF": (6, 15), "FootF": (9, 5), "LegB": (6, 15), "LowerLegB": (6, 15),
         "FootB": (9, 5), "ArmF": (6, 15), "HandF": (7, 15), "ArmB": (6, 15), "HandB": (7, 15)}
FILE = {"Head": "01_head.png", "UpperBody": "02_upper_torso.png", "MiddleBody": "03_middle_torso.png",
        "LowerBody": "04_lower_torso.png", "LegF": "05_upper_leg.png", "LegB": "05_upper_leg.png",
        "LowerLegF": "06_lower_leg.png", "LowerLegB": "06_lower_leg.png", "FootF": "07_foot.png",
        "FootB": "07_foot.png", "ArmF": "08_upper_arm.png", "ArmB": "08_upper_arm.png",
        "HandF": "09_forearm.png", "HandB": "09_forearm.png"}

def fit(name):
    im = Image.open(os.path.join(texdir, FILE[name])).convert("RGBA")
    im = im.crop(im.getbbox())
    sw, sh = STOCK[name]
    W, H = max(1, round(sw * DETAIL)), max(1, round(sh * DETAIL))
    k = min(W / im.width, H / im.height)            # keep the art's proportions inside the stock box
    nw, nh = max(1, round(im.width * k)), max(1, round(im.height * k))
    small = im.resize((nw, nh), Image.LANCZOS)
    a = small.getchannel("A").point(lambda v: 255 if v >= 110 else 0)   # crisp pixel edges
    small.putalpha(a)
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    canvas.paste(small, ((W - nw) // 2, 0 if name not in ("FootF", "FootB") else H - nh), small)
    b = io.BytesIO(); canvas.save(b, "PNG"); return b.getvalue(), canvas

s = MelsaveSession()
s.add_lua_chip(open(src, encoding="utf-8").read(), x=1.5, y=-1.0, title="Wonder of U",
    inputs=[{"name": "stand", "type": "entity"}, {"name": "power", "type": "number"},
            {"name": "extra_targets", "type": "array_entity"}, {"name": "ignore", "type": "array_entity"}],
    outputs=[{"name": "status", "type": "string"}, {"name": "threat", "type": "number"},
             {"name": "target", "type": "entity"}])
s.set_meta(metadata={"ManifestId": "", "Name": "Wonder of U"})
icon = Image.open(os.path.join(texdir, FILE["Head"])).convert("RGBA")
icon = icon.crop(icon.getbbox()).resize((256, 256), Image.NEAREST)
b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = out + ".tmp"; s.save(tmp)

z = zipfile.ZipFile(tmp); data = json.loads(z.read("Data")); files = {n: z.read(n) for n in z.namelist() if n != "Data"}; z.close()
tpl = json.load(open(sc.TEMPLATE))
body = copy.deepcopy(tpl)
used = [c["saveObjects"]["instanceId"] for c in data["saveObjectContainers"]]
base = min([0] + used) - 1000
body["saveObjects"]["instanceId"] = base
body["saveObjects"]["position"] = {"x": -1.0, "y": 1.2, "z": 0.0}
preview = []
for k, ch in enumerate(body["saveObjectChildren"]):
    name = ch["childName"]
    png, img = fit(name); preview.append((name, img))
    tex = "Human_Texture_" + str(uuid.uuid4()); files[tex] = png
    ch["instanceId"] = base - 2 - 2 * k
    for h in ch["humanData"]:
        h["texture"]["AssetId"] = tex
    ch["orderLayer"] = ch["orderLayer"] + BODY_TAG
    ch["isVisible"] = True
data["saveObjectContainers"].append(body)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as zo:
    zo.writestr("Data", json.dumps(data, separators=(",", ":")))
    for n, bb in files.items(): zo.writestr(n, bb)
os.remove(tmp)
# preview sheet of the fitted textures (x8)
sheet = Image.new("RGBA", (14 * 80, 140), (40, 40, 48, 255))
for i, (n, im) in enumerate(preview):
    big = im.resize((im.width * 8, im.height * 8), Image.NEAREST); sheet.alpha_composite(big, (i * 80 + 4, 4))
sheet.save(os.path.splitext(out)[0] + "_parts.png")
print("saved", out, "detail", DETAIL)
