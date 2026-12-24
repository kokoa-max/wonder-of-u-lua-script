# Custom sprites in a Melon Sandbox save: how the cat save does it

## 1. The save carries its own PNG files
A `.melsave` is a zip. Apart from `Data`, `MetaData` and `Icon`, it can hold any
number of entries named `Human_Texture_<guid>`. Each one is a plain PNG.
- The cat save has 17 of them: 16 sprites, from 12×34 to 64×64 pixels.
- It also has one 4×4 PNG that is fully transparent.

## 2. Textures attach to human body parts
A human body part (objectId 0, `isHuman: true`) points at a texture through
`humanData[0].texture.AssetId = "Human_Texture_<guid>"`.
Only human body parts can do this; normal items have no texture field.

## 3. A "sprite carrier" is a whole human used as a holder for one sprite
Each carrier is a container with objectId 62 holding 14 child parts:
- **Part 0 (the root, named `Head` in game)** gets the custom sprite.
- **The other 13 parts** all get the transparent 4×4 texture, so you can't see them.
- **Every carrier's part 0 has a unique sorting order** (`orderLayer`, for example 15100, 15110 and so on).
  That number is how the chip tells the carriers apart.
- **They are saved frozen and invisible,** with collision `None`, gravity off and dragging blocked.
  They're parked out of sight about 34 units up.
- **The joint layout is the same in every carrier.** Parent ids are 117–129, and 13 hinge joints have ±50° limits.

## 4. What the Lua chip does with them
1. It runs `entity.findAll()` and looks for parts named `Head`.
2. On each one it calls `e:getSortingLayer()`, which returns `(layerName, order)`, and matches the order against its table.
3. It hides each carrier: `e:freeze(1); e:setCollisionEnabled(0); e:setDraggable(0); e:setVisible(0)`.
4. It deletes the 13 unused parts of every carrier, a few per tick. This cuts the physics cost.
5. It draws a sprite anywhere with `e:setScale(sx, sy)`, `e:setPosition(x, y)`, `e:setAngle(deg)` and `e:setVisible(1)`.
   - The scale is `size_in_world_units / (pixels × 1/51.1)`. At scale 1, one texture pixel is 1/51.1 world units.
   - A negative x scale mirrors the sprite.
   - `e:setSortingLayer(name, order)` changes which sprite is drawn in front.
6. A body part made from several sprites is animated by recomputing each sprite's scale, position and angle every tick.

## 5. Other things the save shows
- **Flags are passed as `1` or `0`,** for example `e:setVisible(0)`, not `true` or `false`.
- **Wire labels:** `"isNameVisible": false` on a wire hides its text label.
- **Hidden devices:** `"isVisible": false` together with `"hasInvisible": true` hides a device (synthesizer, trigger, sensor) completely.
- **Devices can be driven without output wires:**
  - `mechanic.has(id)` tells whether an object is a device.
  - `mechanic.getInputs(id)` lists its inputs.
  - `mechanic.setValue(id, "volume", 80)` and `mechanic.setValue(id, "pitch", 1.5)` set them.
  - `mechanic.setActivation(id, 1)` switches it on.

  So a chip can find a synthesizer by itself and play it.
- **`shared` sets which chip owns which objects,** so several chips can share a world without fighting over the same objects.

## 6. Tools here
- `carrier_template.json`: the layout of one carrier (human structure only, no art).
- `sprite_carriers.py`: `finish_save(in, out, sprites=[png bytes...])` adds a carrier per PNG.
  It also hides wire labels and can hide devices.
- `demo/`: a test save with two original sprites, a coin and a star, that orbit the camera.
