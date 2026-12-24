"""Build PhilipEGO.melsave: Lua chip + UI Controller with 5 wired buttons.
Needs the melon-lua package:  python build_philip_save.py <philip_ego.lua> <out.melsave>
"""
import sys
from melon_lua import MelsaveSession, UIControllerBuilder

src, out = sys.argv[1], sys.argv[2]
s = MelsaveSession()
chip = s.add_lua_chip(
    open(src, encoding="utf-8").read(), x=0.0, y=-1.0, title="Philip E.G.O.",
    instruction_cost=1000000,
    inputs=[{"name": n, "type": "entity"} for n in ("philip", "philip_ego", "weapon", "hand")]
         + [{"name": n, "type": "number", "value": 0.0}
            for n in ("activate", "deactivate", "slash", "walk", "turn")],
    outputs=[{"name": "status", "type": "string"},
             {"name": "ego", "type": "number"},
             {"name": "cooldown", "type": "number"}],
)
ui = UIControllerBuilder()
buttons = [("activate", "ACTIVATE E.G.O."), ("deactivate", "DEACTIVATE E.G.O."),
           ("slash", "FIRE SLASH"), ("walk", "E.G.O. WALK"), ("turn", "TURN")]
handles = []
for i, (gate, text) in enumerate(buttons):
    handles.append((ui.add_button(text, x=-420, y=200 - i * 110, text=text), gate))
s.add_ui_controller(ui, x=1.5, y=-1.0)
for h, gate in handles:
    s.connect(h, chip, gate, name=gate)
s.set_meta(metadata={"ManifestId": "", "Name": "Philip E.G.O."})
print(s.save(out))
