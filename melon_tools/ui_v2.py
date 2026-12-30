"""Rewrite a save's UI Controller buttons into the game's current "Custom Button" format (Version 2).

The old builder writes type-1 "Button" elements with no $type, no Version and no icons; the game then
draws them all as one blank circle. This keeps each element's Id (so the wires to "Button is down"
still work) and gives every button its own position, size, icon and name.

    convert(save_in, save_out, layout)
    layout: {element name: {"x": px, "y": px, "size": px, "icon": png bytes or None, "text": str}}
            add "show": False for a button that is not on the screen at first
            add "w" and "h" instead of "size" for one that is not square, "touch": False for one that cannot be pressed,
            "tint": (r, g, b, a) for its colour, "ink": (r, g, b, a) for the colour of its text, "words": True if a script
            writes on it later ("written": False then: its letters are still switched off, the script does that with "Use text")
            add "kind": "joystick" for a joystick (the game's Type 22 element; outputs "Joystick Direction",
            "Joystick Angle", "Joystick Activation")
    x, y are canvas pixels from the screen centre (right and up are positive), like the game's editor.
"""
import copy, json, os, uuid, zipfile

SCHEMA = json.load(open(os.path.join(os.path.dirname(__file__), "ui_custom_button_schema.json")))
JOY_SCHEMA = json.load(open(os.path.join(os.path.dirname(__file__), "ui_joystick_schema.json")))
UI_ID = 2046689600
CANVAS_CENTRE = (1205.0, 540.0)     # "Position" = anchored position + this (as the game stores it)


def _v2(x, y):
    import math
    m = math.hypot(x, y)
    n = {"x": x / m, "y": y / m} if m else {"x": 0.0, "y": 0.0}
    n.update({"magnitude": 1.0 if m else 0.0, "sqrMagnitude": 1.0 if m else 0.0})
    return {"x": x, "y": y, "normalized": n, "magnitude": m, "sqrMagnitude": m * m}


def _set(gates, key, value):
    for g in gates:
        if g["Key"] == key:
            sv = json.loads(g["SerializedValue"])
            if isinstance(sv.get("Value"), dict) and isinstance(value, (tuple, list)):
                v = sv["Value"]
                for k, a in zip(("x", "y", "z", "w"), value):
                    v[k] = float(a)
                v.pop("normalized", None)
                import math
                v["magnitude"] = math.sqrt(sum(v[k] ** 2 for k in ("x", "y", "z", "w") if k in v))
                v["sqrMagnitude"] = v["magnitude"] ** 2
            else:
                sv["Value"] = value
            g["SerializedValue"] = json.dumps(sv, separators=(",", ":"))
            return
    raise KeyError(key)


def _element(eid, name, L):
    e = copy.deepcopy(SCHEMA["element"])
    e = {"$type": e.pop("$type"), "Id": eid, "Name": name, **e}
    e["IsUserChangedName"] = True
    e["MainIconId"] = str(uuid.uuid4()) if L.get("icon") else None
    ins, outs = copy.deepcopy(SCHEMA["Inputs"]), copy.deepcopy(SCHEMA["Outputs"])
    x, y, s = float(L["x"]), float(L["y"]), float(L.get("size", 150))
    w, h = float(L.get("w", s)), float(L.get("h", s))
    for gates in (ins, outs):
        for key in ("Anchored position", "Anchored position out"):
            try: _set(gates, key, (x, y, 0, 0))
            except KeyError: pass
        for key in ("Size delta", "Size delta out"):
            try: _set(gates, key, (w, h, 0, 0))
            except KeyError: pass
    text = L.get("text") or ""
    _set(ins, "Use text", 1.0 if text or (L.get("words") and L.get("written", True)) else 0.0)
    if L.get("words"): _set(ins, "Auto size", 0.0)       # (the size of the letters is the one given in "font")
    if L.get("ink"): _set(ins, "Text color", L["ink"])
    if L.get("tint"): _set(ins, "Color", L["tint"])
    if not L.get("touch", True):
        e["Interactible"] = False
        _set(ins, "Button is interactable", 0.0)
    _set(ins, "Button text", text)
    _set(ins, "Font size", float(L.get("font", 22)))
    _set(ins, "Element Title shown", 0.0)
    if not L.get("show", True):         # not on the screen at first (a wire to "Element shown" brings it back later)
        e["Show"] = False
        _set(ins, "Element shown", 0.0)
    e["Inputs"], e["Outputs"] = ins, outs
    R = e["RectTransformData"]
    R["AnchoredPosition"] = _v2(x, y)
    R["SizeDelta"] = _v2(w, h)
    R["Position"] = _v2(x + CANVAS_CENTRE[0], y + CANVAS_CENTRE[1])
    return e


def _joystick(eid, name, L):
    e = copy.deepcopy(JOY_SCHEMA["element"])
    e = {"Id": eid, "Name": name, **e}
    e["IsUserChangedName"] = True
    ins, outs = copy.deepcopy(JOY_SCHEMA["Inputs"]), copy.deepcopy(JOY_SCHEMA["Outputs"])
    x, y, s = float(L["x"]), float(L["y"]), float(L.get("size", 300))
    for gates in (ins, outs):
        for key in ("Anchored position", "Anchored position out"):
            try: _set(gates, key, (x, y, 0, 0))
            except KeyError: pass
        for key in ("Size delta", "Size delta out"):
            try: _set(gates, key, (s, s, 0, 0))
            except KeyError: pass
    _set(ins, "Element Title shown", 0.0)
    e["Inputs"], e["Outputs"] = ins, outs
    R = e["RectTransformData"]
    R["AnchoredPosition"] = _v2(x, y)
    R["SizeDelta"] = _v2(s, s)
    R["Position"] = _v2(x + CANVAS_CENTRE[0], y + CANVAS_CENTRE[1])
    return e


def _mech_gate(g, eid, name, group=101):
    return {"Key": g["Key"], "DataType": g["GateDataType"], "DataName": g["DataName"],
            "CanBeEdit": g["CanBeEdited"], "GateData": g["SerializedValue"],
            "GroupId": eid, "Group": group, "GroupName": name}


def _slim(gates):
    """Leaves "normalized", "magnitude" and "sqrMagnitude" out of the stored vectors: the game works them out from x, y, z and w by itself (they cannot even be written; positions have always been stored
    without "normalized" here, and that runs). A panel with many buttons takes only about half as much of the save then."""
    drop = ("normalized", "magnitude", "sqrMagnitude")
    def cut(v): return {k: cut(w) for k, w in v.items() if not (k in drop and "x" in v)} if isinstance(v, dict) else v
    for g in gates:
        if "agnitude" in (g["SerializedValue"] or ""): g["SerializedValue"] = json.dumps(cut(json.loads(g["SerializedValue"])), separators=(",", ":"))


def convert(save_in, save_out, layout, slim=False):
    zin = zipfile.ZipFile(save_in)
    files = {n: zin.read(n) for n in zin.namelist()}
    data = json.loads(files["Data"])
    done = 0
    for c in data["saveObjectContainers"]:
        so = c["saveObjects"]
        if so.get("objectId") != UI_ID:
            continue
        metas = so["saveMetaDatas"]
        em = next(m for m in metas if m["key"] == "uicontrol_elements")
        old = json.loads(em["stringValue"])
        old_list = old["Elements"] if isinstance(old, dict) else old
        new_list, mins, mouts = [], [], []
        for oe in old_list:
            name = oe["Name"]
            if name not in layout:
                raise KeyError("no layout for button " + name)
            L = layout[name]
            joy = L.get("kind") == "joystick"
            e = _joystick(oe["Id"], name, L) if joy else _element(oe["Id"], name, L)
            grp = JOY_SCHEMA["Group"] if joy else 101
            if slim: _slim(e["Inputs"]); _slim(e["Outputs"])
            new_list.append(e)
            mins += [_mech_gate(g, e["Id"], name, grp) for g in e["Inputs"]]
            mouts += [_mech_gate(g, e["Id"], name, grp) for g in e["Outputs"]]
            if L.get("icon") and not joy:
                key = "custom_icon_" + e["Id"]
                files[key] = L["icon"]
                metas[:] = [m for m in metas if m["key"] != key]
                tm = copy.deepcopy(next(m for m in metas if m["key"] == "uicontrol_elements"))
                tm.update({"key": key, "stringValue": None,
                           "texture2DValue": {"AssetId": key, "CanBeNull": True}})
                metas.append(tm)
            done += 1
        em["stringValue"] = json.dumps({"Version": 2, "Elements": new_list, "IsSafeAreaLayout": True}, **({"separators": (",", ":")} if slim else {"indent": 2}))
        md = so["mechanicData"]
        md = md[0] if isinstance(md, list) else md
        base_in = [g for g in json.loads(md["mechanicSerializedInputs"]) if not g.get("GroupId")]
        base_out = [g for g in json.loads(md["mechanicSerializedOutputs"]) if not g.get("GroupId")]
        md["mechanicSerializedInputs"] = json.dumps(base_in + mins)
        md["mechanicSerializedOutputs"] = json.dumps(base_out + mouts)
        if not any(a.get("fieldName") == "UIControlMechanicData" for a in (so.get("addData") or [])):
            so.setdefault("addData", []).append({"type": "Game.SaveSystem.UIControlMechanicData",
                                                 "fieldName": "UIControlMechanicData",
                                                 "fieldData": "{\"useUnscaleCanvas\":true}"})
    if not done:
        raise RuntimeError("no UI Controller buttons found")
    files["Data"] = json.dumps(data).encode()
    with zipfile.ZipFile(save_out, "w", zipfile.ZIP_DEFLATED) as z:
        for n, b in files.items():
            z.writestr(n, b)
    return done
