PHILIP - E.G.O. (Wedge Office Reception) - Melon Sandbox Lua package
=====================================================================

FOLDER STRUCTURE
philip_ego/
  README.txt
  philip_ego.lua                 the chip script (also built into the save)
  saves/PhilipEGO.melsave        Lua chip + UI Controller with 5 wired buttons
  tools/build_philip_save.py     rebuilds the save after editing the script (PC)
  textures/
    normal/   philip_head.png, philip_upper_torso.png, philip_middle_torso.png,
              philip_lower_torso.png, philip_upper_leg.png, philip_lower_leg.png,
              philip_foot.png, philip_upper_arm.png, philip_forearm.png
    ego/      ego_head.png, ego_upper_torso.png, ego_middle_torso.png,
              ego_lower_torso.png, ego_upper_leg.png, ego_lower_leg.png,
              ego_foot.png, ego_upper_arm.png, ego_forearm.png
    weapon/   ego_weapon.png
    effects/fire/   fire.png
    effects/slash/  slash.png
    frames/   not supported (see README inside)

TEXTURES YOU PROVIDE (PNG, transparent background, pixel art)
  9 normal Philip body parts  -> creature mod  "Philip"
  9 E.G.O. Philip body parts  -> creature mod  "Philip EGO"
  1 weapon                    -> item mod      "Philip EGO Weapon"
  1 fire flame                -> item mod      "Philip Fire"
  1 slash crescent piece      -> item mod      "Philip Slash"
Any mod that is missing falls back to a stock item (living melon, spiked
staff, wooden stick, wooden plank); a missing E.G.O. body falls back to an
orange colour change of the normal body. Nothing breaks.

IMPORTING THE TEXTURES (in game, mod editor)
 1. New creature mod "Philip": put each textures/normal file in its body-part
    slot (leg and arm files in both left and right slots). Save.
 2. New creature mod "Philip EGO": same with textures/ego. Save.
 3. New item mods "Philip EGO Weapon", "Philip Fire", "Philip Slash" with the
    weapon / fire / slash PNG. Keep them light (small mass).
 The names must match CONFIG at the top of philip_ego.lua exactly.

IMPORTING THE SCRIPT
 - Import saves/PhilipEGO.melsave and spawn it, OR
 - spawn a Lua Chip, paste philip_ego.lua, compile, then add a UI Controller
   with buttons wired ("Button is down") to the chip inputs
   activate / deactivate / slash / walk / turn.
 On start the chip spawns Philip from your "Philip" mod near the screen
 centre. To use a Philip already in the world, wire him to input "philip"
 (and optionally the E.G.O. body to "philip_ego", a weapon to "weapon",
 the forearm to "hand").

TESTING THE BUTTONS (watch the chip console / status output)
 1. FIRE SLASH first      -> status "activate E.G.O. first" (blocked)
 2. ACTIVATE E.G.O.       -> flames circle him, the body crossfades into
                             E.G.O., the weapon fades in burning -> "E.G.O. active"
 3. FIRE SLASH            -> weapon winds up and swings, a burning crescent
                             flies forward; press again at once -> "slash cooldown"
 4. E.G.O. WALK           -> walks forward with embers; press again to stop
    TURN                  -> faces the other way (walk and slash follow)
 5. DEACTIVATE E.G.O.     -> flames collapse, weapon fades out, normal Philip
                             returns -> "normal"

TUNING (CONFIG at the top of philip_ego.lua)
 Animation speed : ANIM_SPEED (global), ACTIVATE_TIME/FRAMES,
                   DEACTIVATE_TIME/FRAMES, SLASH_TIME/FRAMES, WALK_CYCLE_TIME
 Slash size      : SLASH_SIZE, SLASH_RADIUS, SLASH_SEGMENTS, SLASH_ARC_DEG,
                   SLASH_SPEED, SLASH_LIFETIME
 Fire intensity  : FIRE_INTENSITY, AURA_COUNT, AURA_RADIUS, EMBER_INTERVAL,
                   HEAT, WEAPON_ON_FIRE
 Cooldown        : SLASH_COOLDOWN (seconds)
 After editing the script, paste it into the chip again (or rebuild the save
 with tools/build_philip_save.py on a PC with the melon-lua package).

LIMITS OF THE LUA API
 - No image, sprite-sheet or animation-frame loading: textures come from mods.
 - No sound functions: there is no activation sound.
 - No particle system: flames are real burning objects spawned and removed.
 - A body's texture cannot change: the "texture change" is a crossfade
   between the normal and E.G.O. bodies.
