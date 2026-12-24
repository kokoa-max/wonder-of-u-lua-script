"""Add custom-texture "sprite carriers" to a .melsave, and tidy wires/devices.

The technique (learned from a working community save):
  * A save CAN carry its own PNG textures: every zip entry named
    "Human_Texture_<guid>" is a texture, and a human body part points at it with
    humanData[0].texture.AssetId = "Human_Texture_<guid>".
  * A "carrier" is one Human ragdoll (container objectId 62 + 14 child parts,
    objectId 0, isHuman true). Part 0 (the root, named "Head" in game) gets the
    custom sprite; the other 13 parts get a 4x4 fully transparent texture.
  * Each carrier's part 0 has a UNIQUE sorting order (orderLayer). In Lua,
    e:getSortingLayer() returns (layerName, order), which is how the chip tells
    the carriers apart.
  * Carriers are saved frozen, invisible, collision "None", out of sight (y+34).
    The chip then hides/trims the unused parts and draws a sprite anywhere with
    e:setScale(sx, sy), e:setPosition(x, y), e:setAngle(deg), e:setVisible(1).
  * Wires: "isNameVisible": false hides the wire's text label.
    Devices: "isVisible": false + "hasInvisible": true makes them invisible.
  * Chip calls use 1/0 for flags (e:freeze(1), e:setVisible(0)).

Usage (as a library):
    from sprite_carriers import finish_save
    finish_save("in.melsave", "out.melsave", sprites=[png_bytes, ...], first_order=20000,
                hide_devices=True)
"""
import copy, io, json, os, uuid, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
TEMPLATE = os.path.join(HERE, "carrier_template.json")


def _blank_png():
    from PIL import Image
    buf = io.BytesIO()
    Image.new("RGBA", (4, 4), (0, 0, 0, 0)).save(buf, "PNG")
    return buf.getvalue()


def _tex_name():
    return "Human_Texture_" + str(uuid.uuid4())


def finish_save(src, out, sprites=(), first_order=20000, park=(0.0, 34.0),
                hide_devices=False, hide_wire_names=True, keep_visible_ids=(507707712,),
                orders=None, one_part=False):
    """Copy src -> out, adding one carrier per sprite (PNG bytes).

    Carrier i gets sorting order first_order + i*10 (read it in Lua with
    e:getSortingLayer()). Returns the list of orders used."""
    zin = zipfile.ZipFile(src)
    data = json.loads(zin.read("Data"))
    entries = {n: zin.read(n) for n in zin.namelist() if n != "Data"}
    tpl = json.load(open(TEMPLATE))

    # unique, negative instance ids below anything already in the save
    used = [c["saveObjects"]["instanceId"] for c in data["saveObjectContainers"]]
    base_id = min([0] + used) - 100000

    blank = _tex_name()
    entries[blank] = _blank_png()
    given, orders = orders, []
    texcache = {}
    for i, png in enumerate(sprites):
        if png not in texcache:          # identical PNGs share one texture entry
            texcache[png] = _tex_name()
            entries[texcache[png]] = png
        tex = texcache[png]
        c = copy.deepcopy(tpl)
        if one_part:                     # just the textured part: nothing to trim at runtime
            p0 = c["saveObjectChildren"][0]
            p0["parentId"] = -1
            p0["hingeJoints"] = []
            c["saveObjectChildren"] = [p0]
        root_id = base_id - i * 30
        c["saveObjects"]["instanceId"] = root_id
        c["saveObjects"]["position"] = {"x": park[0] + (i % 16) * 0.5,
                                        "y": park[1] + (i // 16) * 1.4, "z": 0.0}
        for k, ch in enumerate(c["saveObjectChildren"]):
            ch["instanceId"] = root_id - 2 - 2 * k
            for h in ch["humanData"]:
                h["texture"]["AssetId"] = tex if k == 0 else blank
        order = given[i] if given else first_order + i * 10
        c["saveObjectChildren"][0]["orderLayer"] = order
        orders.append(order)
        data["saveObjectContainers"].append(c)

    for c in data["saveObjectContainers"]:
        o = c["saveObjects"]
        if hide_wire_names:
            for con in o.get("constraints", []):
                if isinstance(con, dict) and "isNameVisible" in con:
                    con["isNameVisible"] = False
        if hide_devices and o.get("objectId") not in keep_visible_ids and o.get("objectId") != 62:
            o["isVisible"] = False
            o["hasInvisible"] = True

    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as zo:
        zo.writestr("Data", json.dumps(data, separators=(",", ":")))
        for n, b in entries.items():
            zo.writestr(n, b)
    return orders
