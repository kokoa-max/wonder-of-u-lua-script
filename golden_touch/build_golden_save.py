"""Build GoldenTouch.melsave: just the Lua chip (it spawns everything else itself).
Needs the melon-lua package:  python build_golden_save.py <golden_touch.lua> <out.melsave>
"""
import io, sys
from PIL import Image, ImageDraw
from melon_lua import MelsaveSession

src, out = sys.argv[1], sys.argv[2]
s = MelsaveSession()
chip = s.add_lua_chip(
    open(src, encoding="utf-8").read(), x=0.0, y=-1.0, title="Midas",
    instruction_cost=1000000,
    inputs=[{"name": "melon", "type": "entity"},
            {"name": "hands", "type": "array_entity", "value": 8}],
    outputs=[{"name": "golden", "type": "number"}],
)
# Only the chip: no lamps, synthesizer, label or wires to clutter the scene.
# Sounds come from the music instruments the chip spawns (hidden).

s.set_meta(metadata={"ManifestId": "", "Name": "Midas"})
img = Image.new("RGBA", (256, 256), (30, 24, 14, 255)); d = ImageDraw.Draw(img)
d.ellipse([48, 48, 208, 208], fill=(214, 168, 46, 255), outline=(255, 226, 120, 255), width=10)
d.ellipse([88, 78, 128, 108], fill=(255, 240, 170, 255))
buf = io.BytesIO(); img.save(buf, "PNG"); s.set_icon(buf.getvalue())
print(s.save(out))
