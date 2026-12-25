"""Writes src/2_shapes.lua: how big every picture is, and the three poses of fright (from poses.json), so the script always fits the pictures.
Usage: python shapes.py <textures dir> <out.lua>      (needs Pillow)"""
import json, os, sys
from PIL import Image
D, O = sys.argv[1], sys.argv[2]
ROLES = ["LowerBody", "MiddleBody", "UpperBody", "Head", "LegF", "LowerLegF", "FootF", "LegB", "LowerLegB", "FootB", "ArmF", "HandF", "ArmB", "HandB"]
L = ["---------------------------------------------------------------------", "-- THE PICTURES' SIZES (stored pixels) AND THE POSES OF FRIGHT. Written by tools/shapes.py from the pictures: do not change by hand.",
     "---------------------------------------------------------------------", "local TEX = {"]
row = []
for f in sorted(os.listdir(D)):
    if not f.endswith(".png") or f == "save_icon.png": continue
    w, h = Image.open(os.path.join(D, f)).size; assert w <= 512 and h <= 512, (f, w, h)
    row.append("%s = { %d, %d }" % (f[:-4], w, h))
for i in range(0, len(row), 6): L.append("    " + ", ".join(row[i:i + 6]) + ",")
L += ["}", "-- the order in which the parts of a living are kept everywhere in this script", "local ROLES = { " + ", ".join('"%s"' % r for r in ROLES) + " }",
      "-- top, low = the middle of the two pictures of stone pixels; p = where the middle of each part is and how it is turned (forward, up, degrees), always from the point on the",
      "-- ground under the hips, looking to the right, in metres", "local POSE = {"]
for e in json.load(open(os.path.join(D, "poses.json"))):
    L.append("    {   -- " + e["name"]); L.append("        top = { %.4f, %.4f }, low = { %.4f, %.4f }, p = {" % (*e["top"][:2], *e["low"][:2]))
    q = ["{ %.4f, %.4f, %g }" % tuple(e["parts"][r]) for r in ROLES]
    for i in range(0, len(q), 7): L.append("            " + ", ".join(q[i:i + 7]) + ",")
    L.append("        } },")
L.append("}")
open(O, "w").write("\n".join(L) + "\n"); print("written", len(row), "pictures")
