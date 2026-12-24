"""Build SCP-096.melsave: Lua chip + Synthesizer + UI Controller (2 buttons), all wired.
Needs the melon-lua package:  python build_scp096_save.py <scp096.lua> <out.melsave>
"""
import io, sys
from PIL import Image, ImageDraw
from melon_lua import MelsaveSession, UIControllerBuilder

src, out = sys.argv[1], sys.argv[2]
s = MelsaveSession()
chip = s.add_lua_chip(
    open(src, encoding="utf-8").read(), x=0.0, y=-1.0, title="SCP-096",
    instruction_cost=1000000,
    inputs=[{"name": "body", "type": "entity"},
            {"name": "trigger", "type": "number", "value": 0.0},
            {"name": "calm", "type": "number", "value": 0.0}],
    outputs=[{"name": "status", "type": "string", "value": "WAIT"},
             {"name": "rage", "type": "number"},
             {"name": "sfx_on", "type": "number"}, {"name": "sfx_note", "type": "string", "value": "C5"},
             {"name": "sfx_wave", "type": "int", "value": 0}, {"name": "sfx_volume", "type": "number"},
             {"name": "sfx_pitch", "type": "number", "value": 1.0}],
)
synth = s.add_item(262, x=0.8, y=-1.0)          # Synthesizer
for o, i in (("sfx_on", "activation"), ("sfx_note", "music note"), ("sfx_wave", "wave type"),
             ("sfx_volume", "volume"), ("sfx_pitch", "pitch")):
    s.connect(chip, o, synth, i, name=f"{o}->{i}")

ui = UIControllerBuilder()
b1 = ui.add_button("LOOK AT FACE", x=-420, y=200, text="LOOK AT FACE")
b2 = ui.add_button("CALM DOWN", x=-420, y=90, text="CALM DOWN")
s.add_ui_controller(ui, x=-0.8, y=-1.0)
s.connect(b1, chip, "trigger", name="trigger")
s.connect(b2, chip, "calm", name="calm")

s.set_meta(metadata={"ManifestId": "", "Name": "SCP-096"})
img = Image.new("RGBA", (256, 256), (16, 16, 18, 255)); d = ImageDraw.Draw(img)
d.rectangle([20, 20, 236, 236], outline=(200, 30, 30, 255), width=10)
d.text((70, 110), "SCP-096", fill=(235, 235, 230, 255))
buf = io.BytesIO(); img.save(buf, "PNG"); s.set_icon(buf.getvalue())
print(s.save(out))
