"""Build WonderOfU.melsave: one Lua chip carrying wonder_of_u.lua.

Format follows the device-verified layout documented in melon-lua
(chip_template_1132.json is loaded as plain JSON data; no package code runs).
Usage: python3 -I build_save.py <template.json> <script.lua> <out.melsave> [icon.png]
The optional icon image becomes the save's thumbnail (scaled to 256x256, pixel-art safe).
"""
import copy, io, json, sys, uuid, zipfile
from PIL import Image, ImageDraw

tpl_path, lua_path, out_path = sys.argv[1:4]
FMAX = 3.40282347e38
J = lambda o: json.dumps(o, ensure_ascii=False, separators=(",", ":"))

GATE = {"entity": 1, "number": 2, "string": 4, "array_entity": 1024}
LUAV = {"entity": 6, "number": 1, "string": 3, "array_entity": 7}

def lua_value(t, value=None):
    return {"Type": LUAV[t],
            "NumberValue": float(value) if t == "number" and value is not None else 0.0,
            "IntegerValue": 0,
            "StringValue": (value or "") if t == "string" else None,
            "VectorValue": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0,
                            "magnitude": 0.0, "sqrMagnitude": 0.0},
            "ArrayValue": None}

def gate_data(t, value=None):
    if t == "number":
        return J({"Value": float(value or 0.0), "Default": 0.0, "Min": -FMAX,
                  "Max": FMAX, "IsCheckbox": False})
    if t == "string":
        return J({"IsMultiline": False, "Value": value or "", "Default": None,
                  "MaxLength": 2147483647})
    if t == "array_entity":
        v = {"x": 0.0, "y": 0.0, "z": 0.0, "w": 1.0, "magnitude": 1.0, "sqrMagnitude": 1.0}
        return J({"Value": [dict(v) for _ in range(int(value or 16))], "Default": None})
    return None  # entity: wire-connected

def mech_gate(key, t, gd):
    return {"Key": key, "DataType": GATE[t], "DataName": key, "CanBeEdit": True,
            "GateData": gd, "GroupId": None, "Group": 0, "GroupName": None}

def meta_entry(key, s=None, i=0):
    return {"key": key, "boolValue": False, "stringValue": s, "intValue": i,
            "floatValue": 0.0, "vector2Value": {"x": 0.0, "y": 0.0},
            "vector3Value": {"x": 0.0, "y": 0.0, "z": 0.0},
            "vector4Value": {"x": 0.0, "y": 0.0, "z": 0.0, "w": 0.0,
                             "magnitude": 0.0, "sqrMagnitude": 0.0},
            "texture2DValue": None}

# Chip gates — names match CONFIG in wonder_of_u.lua
INPUTS = [
    {"name": "stand", "type": "entity"},
    {"name": "power", "type": "number", "value": 1.0},
    {"name": "extra_targets", "type": "array_entity", "value": 16},
    {"name": "ignore", "type": "array_entity", "value": 16},
]
OUTPUTS = [
    {"name": "status", "type": "string", "value": ""},
    {"name": "threat", "type": "number", "value": 0.0},
    {"name": "target", "type": "entity"},
]
SYSTEM_OUTPUTS = ("entity", "activation", "tick", "status")

source = open(lua_path, encoding="utf-8").read()
so = copy.deepcopy(json.load(open(tpl_path, encoding="utf-8")))
so["instanceId"] = -abs(uuid.uuid4().int % (2**31 - 1)) - 1
so["position"] = {"x": 0.0, "y": 0.0, "z": 0.0005}
so["rotation"] = {"x": 0.0, "y": 0.0, "z": 0.0}
so["scale"] = {"x": 1.0, "y": 1.0, "z": 1.0}
so.update({"freezed": False, "isActivationForced": False, "isVisible": False,
           "constraints": [], "hingeJoints": [], "distJoints": []})

chip_in = [{"Name": g["name"], "Type": GATE[g["type"]],
            "LuaValue": lua_value(g["type"], g.get("value")),
            "CanBeChanged": g["type"] != "entity"} for g in INPUTS]
chip_out = [{"Name": g["name"], "Type": GATE[g["type"]],
             "LuaValue": lua_value(g["type"], g.get("value")),
             "CanBeChanged": True} for g in OUTPUTS]

mech_in = [mech_gate("activation", "number", gate_data("number", 1.0))]
mech_in += [mech_gate(g["name"], g["type"], gate_data(g["type"], g.get("value"))) for g in INPUTS]
mech_out = [mech_gate("entity", "entity", None),
            mech_gate("activation", "number", gate_data("number", 1.0)),
            mech_gate("tick", "number", gate_data("number", 0.0)),
            mech_gate("status", "string", gate_data("string", ""))]
mech_out += [mech_gate(g["name"], g["type"], gate_data(g["type"], g.get("value")))
             for g in OUTPUTS if g["name"] not in SYSTEM_OUTPUTS]

so["mechanicData"] = [{"activationInput": 1.0, "floatParameters": [1.0],
                       "mechanicSerializedInputs": J(mech_in),
                       "mechanicSerializedOutputs": J(mech_out)}]

visual = J({"Title": "Wonder of U", "TitleVisibilityType": 4,
            "TitleColor": {"x": 1.0, "y": 1.0, "z": 1.0, "w": 1.0,
                           "normalized": {"x": 0.5, "y": 0.5, "z": 0.5, "w": 0.5,
                                          "magnitude": 1.0, "sqrMagnitude": 1.0},
                           "magnitude": 2.0, "sqrMagnitude": 4.0},
            "TitleFontType": 0})
chip_meta = J({"ApiVersion": 1, "PreambleVersion": 1, "BackendType": "LuaCSharp",
               "BackendVersion": "1.0.0", "AppVersion": "36.0",
               "SavedAtUnixSeconds": 0, "Extras": {}})
so["saveMetaDatas"] = [
    meta_entry("lua_chip_id", str(uuid.uuid4())),
    meta_entry("lua_chip_source", source),
    meta_entry("lua_chip_inputs", J(chip_in)),
    meta_entry("lua_chip_outputs", J(chip_out)),
    meta_entry("lua_chip_variables", J([])),
    meta_entry("lua_chip_tps", i=30),
    meta_entry("lua_chip_priority", i=0),
    meta_entry("lua_chip_instruction_cost", i=1000000),
    meta_entry("lua_chip_visual_name", visual),
    meta_entry("lua_chip_metadata", chip_meta),
]
so["localId"] = 0

data = {"saveObjectContainers": [{"saveObjects": so, "saveObjectChildren": []}]}
meta = {"UniqueId": str(uuid.uuid4()), "icon": {"AssetId": "Icon", "CanBeNull": False},
        "metadata": {"ManifestId": "", "Name": "Wonder of U"}, "versionId": 7,
        "appVersion": "36.0", "mapName": "Default", "CustomMapChangesVersion": 0,
        "seed": -1, "timeScale": 1.0, "category": "video", "CategoryValidated": "video"}

if len(sys.argv) > 4:
    # User-supplied icon, centred on a dark tile, nearest-neighbour scaling.
    src = Image.open(sys.argv[4]).convert("RGBA")
    k = max(1, min(224 // src.width, 224 // src.height))
    src = src.resize((src.width * k, src.height * k), Image.NEAREST)
    if max(src.size) > 240:
        src.thumbnail((240, 240))
    img = Image.new("RGBA", (256, 256), (24, 18, 22, 255))
    img.alpha_composite(src, ((256 - src.width) // 2, (256 - src.height) // 2))
else:
    # Generic icon: dark tile with a red warning triangle.
    img = Image.new("RGBA", (256, 256), (24, 18, 22, 255))
    d = ImageDraw.Draw(img)
    d.polygon([(128, 40), (224, 210), (32, 210)], outline=(200, 30, 40, 255), width=14)
    d.rectangle([120, 95, 136, 160], fill=(200, 30, 40, 255))
    d.rectangle([120, 175, 136, 191], fill=(200, 30, 40, 255))
buf = io.BytesIO(); img.save(buf, "PNG")

with zipfile.ZipFile(out_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    zf.writestr("Data", J(data).encode("utf-8"))
    zf.writestr("MetaData", J(meta).encode("utf-8"))
    zf.writestr("Icon", buf.getvalue())
print("wrote", out_path)
