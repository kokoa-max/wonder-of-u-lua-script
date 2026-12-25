"""Build "Gorgon Melon.melsave": one Lua chip (stored frozen and unbreakable, wired to itself), the game's Living trigger, ten silent synthesizers, the panel with
its button (two pictures at the same place, TAKE OFF and PUT ON: the chip shows one of them) and one hidden one-part holder for each picture. The melon itself is made
by the script when the save is spawned. Everything (pictures, drawing orders, names, speed) is read from the script, so the save always matches it.
Usage: python build_gorgon.py <gorgon.lua> <textures dir> <out.melsave>      (needs melon-lua, Pillow and my melon_tools)"""
import io, json, os, re, sys, tempfile, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "melon_tools"))
from PIL import Image
from melon_lua import MelsaveSession, UIControllerBuilder
from sprite_carriers import finish_save
from ui_v2 import convert as ui_to_v2

src, tex, out = sys.argv[1], sys.argv[2], sys.argv[3]
code = open(src, encoding="utf-8").read()
def one(pat): m = re.search(pat, code); assert m, pat; return m.group(1)
NAME, TPS = one(r'\n    NAME\s*= "([^"]+)"'), int(one(r"\bTICKS\s*=\s*(\d+)"))
SYNTHS = re.findall(r'"(\w+)"', one(r"\bSYNTH_INPUTS\s*= \{([^}]*)\}")); assert 1 <= len(SYNTHS) <= 20
SOUND_LIMIT = float(one(r"\bSOUND_LIMIT\s*= (\d+)"))
INP = {k: one(k + r'\s*= "(\w+)"') for k in ("CHIP_INPUT", "PAD_INPUT", "TRIGGER_INPUT", "LIVING_INPUT")}
WORDS = dict(re.findall(r'(\w+) = "([A-Z ]+)"', one(r"BUTTON_NAMES\s*= \{([^}]*)\}"))); assert set(WORDS) == {"off", "on"}, WORDS
png = lambda n: open(os.path.join(tex, n + ".png"), "rb").read()
def picture_of(kind):                         # (pieces that are drawn in two places of the drawing order share one picture: hb_link2 uses hb_link)
    return kind if os.path.exists(os.path.join(tex, kind + ".png")) else kind[:-1]
t = code[code.index("    PICS = {"):]; t = t[:t.index("\n    },")]
pics = [(int(o) + 10 * i, picture_of(k)) for k, o, n in re.findall(r'\{ "(\w+)", (\d+), (\d+) \}', t) for i in range(int(n))]
assert len({o for o, _ in pics}) == len(pics), "two holders share a drawing order"
assert len(pics) * TPS <= 7750, ("more than the real game takes", len(pics), TPS)      # (126 x 61 = 7686 ran on the user's phone, 183 x 60 = 10980 was too much)
for o, k in pics: w, h = Image.open(os.path.join(tex, k + ".png")).size; assert w <= 512 and h <= 512, (k, w, h)
from lupa.lua52 import LuaRuntime as _L; _e = _L().eval('function(s) local f, e = load(s); return e or "" end')(code); assert _e == "", "the script does not compile: " + _e

s = MelsaveSession()
chip = s.add_lua_chip(code, x=0.0, y=-1.0, title=NAME, tps=TPS, instruction_cost=1000000,
    inputs=[{"name": n, "type": "entity"} for n in SYNTHS + [INP["PAD_INPUT"], INP["CHIP_INPUT"], INP["TRIGGER_INPUT"]]] + [{"name": INP["LIVING_INPUT"], "type": "array_entity"}],
    outputs=[{"name": "show_off", "type": "number"}, {"name": "show_on", "type": "number"}])
s.connect(chip, "entity", chip, INP["CHIP_INPUT"], name=INP["CHIP_INPUT"])
trig = s.add_item(252, x=0.0, y=0.0)           # the game's Living trigger: every living near him (the script moves it along with him)
s.connect(trig, "entity array", chip, INP["LIVING_INPUT"], name=INP["LIVING_INPUT"]); s.connect(trig, "entity", chip, INP["TRIGGER_INPUT"], name=INP["TRIGGER_INPUT"])
for i, n in enumerate(SYNTHS): s.connect(s.add_item(262, x=0.8 + 0.6 * i, y=-1.0), "entity", chip, n, name=n)
ui = UIControllerBuilder()
HANDLE = {g: ui.add_button(WORDS[g], x=0, y=0, text=WORDS[g]) for g in ("off", "on")}
pad = s.add_ui_controller(ui, x=3.0, y=-1.0); s.connect(pad, "entity", chip, INP["PAD_INPUT"], name=INP["PAD_INPUT"])
for g in ("off", "on"): s.connect(chip, "show_" + g, pad, "Element shown", name="show " + WORDS[g], input_group=HANDLE[g].group_id)
s.set_meta(metadata={"ManifestId": "", "Name": NAME})
icon = Image.open(os.path.join(tex, "save_icon.png")).convert("RGBA").resize((256, 256), Image.LANCZOS); b = io.BytesIO(); icon.save(b, "PNG"); s.set_icon(b.getvalue())
tmp = tempfile.mktemp(suffix=".melsave"); s.save(tmp); tmp2 = tempfile.mktemp(suffix=".melsave")
finish_save(tmp, tmp2, sprites=[png(k) for _, k in pics], orders=[o for o, _ in pics], one_part=True, hide_devices=True); os.remove(tmp)
layout = {WORDS[g]: {"x": 850, "y": -250, "size": 240, "icon": png(os.path.join("buttons", f)), "text": "", "show": g == ("off" if one(r"START_BANDAGED\s*= (\w+)") == "true" else "on")} for g, f in (("off", "take_off"), ("on", "put_on"))}
ui_to_v2(tmp2, tmp2 + ".v2", layout); os.remove(tmp2); tmp2 += ".v2"

zin = zipfile.ZipFile(tmp2); files = {k: zin.read(k) for k in zin.namelist()}; zin.close(); os.remove(tmp2); data = json.loads(files["Data"])
HIDDEN = {"collisionState": "None", "freezed": True, "gravity": False, "notBreakable": True, "isVisible": False, "hasInvisible": True, "layer": 31, "prohibitDrag": True, "prohibitBrokeByWater": True}
def gate_inputs(so, values, most={}, on=1.0):  # sets what is stored in a device: its values, the highest value a gate takes, and whether it is switched on
    text = isinstance(so.get("mechanicData"), str); md = json.loads(so["mechanicData"]) if text else so["mechanicData"]; m = md[0]; gates = json.loads(m["mechanicSerializedInputs"]); fp = []
    for g in gates:
        gd = json.loads(g["GateData"])
        if g["Key"] in values: gd["Value"] = float(values[g["Key"]]); gd["Max"] = max(gd.get("Max", 0), most.get(g["Key"], 0)); g["GateData"] = json.dumps(gd)
        try: fp.append(float(gd.get("Value", 0.0)))
        except (TypeError, ValueError): pass
    m["mechanicSerializedInputs"] = json.dumps(gates); m["floatParameters"] = fp; m["activationInput"] = on; so["mechanicData"] = json.dumps(md) if text else md
n = {252: 0, 262: 0, 507707712: 0, 2046689600: 0}
for c in data["saveObjectContainers"]:
    so = c["saveObjects"]; oid = so.get("objectId")
    if oid in n: n[oid] += 1
    if oid == 252:                             # the Living trigger: hidden, switched on
        so["addData"] = [{"type": "Mechanics.Tools.RangerMode", "fieldName": "RangerMode", "fieldData": "Living"}]; so.update(HIDDEN); gate_inputs(so, {"activation": 1, "hide": 1, "sizeX": 30, "sizeY": 12})
    if oid == 262: so.update(HIDDEN); gate_inputs(so, {"wave type": 0, "volume": 100, "pitch": 1}, {"volume": SOUND_LIMIT}, 0.0)      # the synthesizers: stored silent
    if oid == 507707712:                       # the chip: frozen and unbreakable; the script makes it untouchable
        so.update({"collisionState": "None", "freezed": True, "notBreakable": True, "prohibitBrokeByWater": True})
        assert sum(1 for k in so["constraints"] if k["mechCon"]["inputID"] == INP["CHIP_INPUT"] and k["startObjectId"] == k["endObjectId"]) == 1
    if oid == 2046689600: so.update({"collisionState": "None", "notBreakable": True})      # the panel
assert n == {252: 1, 262: len(SYNTHS), 507707712: 1, 2046689600: 1}, n
files["Data"] = json.dumps(data).encode()
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for k, v in files.items(): z.writestr(k, v)
print("saved %s | %d KB | %d ticks a second x %d picture holders = %d" % (out, os.path.getsize(out) // 1024, TPS, len(pics), TPS * len(pics)))
