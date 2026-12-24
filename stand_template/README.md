# Stand Template (Melon Sandbox)

The base for every stand you make. A new stand only changes **4 things**: its name and colours,
which buttons it has, its powers, and its pictures. Everything else (the body, following its melon,
walking, punches, barrage, AI, effects, sounds, buttons, crash safety) is already done and tested.

## Folder

```
stand_template/
  src/
    1_config.lua     settings: NAME, colours, BUTTON_ORDER, speeds, damage, sounds    <- edit
    2_core.lua       helpers, sprites, sound engine
    3_body.lua       the drawn body (14 parts), walking block, poses
    4_world.lua      finding living things, damage, effects
    5_base_a.lua     punches, jab combo, heavy punch, barrage
    5_base_b.lua     POWER registry, following its melon, AI, animations, STAND/RESET
    6_library.lua    ready-made powers: hop, parallel copy, phase guard, golden veil
    7_powers.lua     YOUR stand's powers                                                <- edit
    8_main.lua       buttons, joystick, main loop
  textures/          body parts s_*.png, effects, buttons/<id>.png, save_icon.png       <- replace
  tools/
    new_stand.py     copies this template into a new stand folder
    build.py         joins src/ into stand.lua, checks it compiles, builds the .melsave
  stand.lua          the whole chip (made by build.py)
```

## Making a new stand

1. `python tools/new_stand.py "Your Stand Name"` makes `/home/user/stands/your_stand_name/`.
2. In `src/1_config.lua`: set the colours (`PURPLE`, `PINK`, `GOLD` are just its 3 effect colours)
   and `BUTTON_ORDER` (up to 9 buttons; `stand`, `auto`, `reset` are built in).
3. In `src/7_powers.lua`: keep or delete the ready-made powers, and add your own (copy the SHOCKWAVE block).
4. Replace the pictures in `textures/` (keep the file names).
5. `python tools/build.py /home/user/stands/your_stand_name` makes `/home/user/Your Stand Name.melsave`.

Or just tell Claude: "new stand from the template: name, powers, look", and send the textures.

## Adding a power

Wrap it in `do ... end` (the game allows only 200 top-level locals; 16 are free) and register it:

```lua
do
    local function startMyPower()
        if S.act then return busy("busy with another move") end
        if S.t < (S.cd.mypower or 0) then return busy("cooling down") end
        S.act = { kind = "mypower", t0 = S.t }
        S.cd.mypower = S.t + 5
        return true
    end
    local function stepMyPower(A)
        -- runs every tick while S.act.kind == "mypower"; pose the stand with S.P.pose, hit with partsIn/hurt/push
        if S.t - A.t0 > 0.5 then S.act = nil end
    end
    POWER{ id = "mypower", label = "MY POWER", start = startMyPower, act = "mypower", step = stepMyPower,
           ai = { extra = true } }
end
```

Then add `"mypower"` to `BUTTON_ORDER` and put an icon at `textures/buttons/mypower.png`
(without one, the builder draws a plain icon with the button's initials).

**POWER fields:** `id`, `label`, `start(role)`, `act` + `step(A)` (a move that lasts), `tick()` (runs every tick),
`stop(hard)` (stand away / RESET / chip off), `anim(P, t)` (return true when it posed the stand),
`shield()` (true while it protects the stand), `spawned(req, e)` (objects it spawned),
`ai` (roles) and `ready()` (may the AI use it now).

**AI roles:** `defend` (something rushes at it), `escape` (defend failed, AUTO on), `chase` (target far or high),
`approach` (now and then while walking in), `surrounded` (3+ enemies close), `extra` (sometimes instead of a jab combo).

## Pictures

| File | What it is |
|---|---|
| `s_head, s_chest, s_mid, s_low` | head and the 3 body sections |
| `s_uarm, s_farm` | upper arm, forearm with fist (used for both arms) |
| `s_thigh, s_shin, s_foot` | leg parts (used for both legs) |
| `fist, ring, dust, spark, shard, orb, rift` | effects |
| `blood1-4, kanji1-5` | your blood mist and hit kanji |
| `buttons/<id>.png` | one icon per button |
| `save_icon.png` | the picture in the saves list |

Sizes in pixels go in `TEX_PX` in `1_config.lua` if you change a picture's size.

## The stand system (built into every stand)

Lives in `src/5_system.lua`. You never need to change it.

- **States:** idle, summoning, dismissing, following, approaching, punch, heavy punch, stab, barrage, guarding, clashing, returning, death. A move is refused when the state doesn't allow it (no barrage while guarding, nothing while dead), and the stand never vanishes mid-move: STAND waits for the move to end.
- **Summon / dismiss:** the stand builds up part by part (feet first) with motes and a flash, and fades out the same way. Times: `SUMMON_TIME`, `DISMISS_TIME`.
- **Flying in:** a move called with `SYS.request(kind, start, reach)` flies the stand to the target first, does the move, then returns behind the user.
- **Link:** the stand's damage is the user's damage. Hits on the stand go to the user (spread over the user's parts). `DURABILITY` is how much of each hit the user is spared (0.6 = 60%). Lethal hits (a part reaching 0) are never softened. User dies -> the stand dies; RESET brings both back.
- **Knockback resistance:** the user's speed is capped at `KNOCK_MAX` (`KNOCK_MAX_GUARD` while guarding).
- **Guard:** a power that sets `S.ward = true` blocks hits from the front; only `GUARD_TAKEN` (15%) gets through.
- **Aura:** a soft glow and wisps around the user while the stand is out (`AURA_*`).
- **Clashes:** stands made from this template see each other through the game's `shared` table. Punch against punch or barrage against barrage clashes; the stronger and quicker blow wins (`CLASH_POWER`, `CLASH_FIRST`, `CLASH_MARGIN`). Two stands never pass through each other (`STAND_ROOM`).
- **TARGET:** picks the nearest living thing, then the next one each press. The stand and AUTO go for the picked target first.

Limits: the game's Lua has no death, knockout or ragdoll functions, so death is decided from health and knockout resistance by capping speed. Clashes only work between stands made from this template, and only if the game shares the `shared` table between chips.

## Tested in the simulator

Every button, the example SHOCKWAVE, the AI roles, following its melon, RESET, and a stand with
most powers removed: 0 errors. Not yet tested in the game itself.
