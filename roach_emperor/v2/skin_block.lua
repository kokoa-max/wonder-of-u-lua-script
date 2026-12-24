local SKIN = {
    -- your textures in the order you sent them: 1 head, 2 chest, 3 middle body, 4 lower body,
    -- 5 legs, 6 lower legs, 7 feet, 8 upper arm front, 9 arm front, 10 upper arm back, 11 arm back.
    -- pin = the pixel (x, y from the top-left) that sits on the joint; at = where on the part:
    -- 0.5 = top joint (shoulder, hip, elbow, knee), 0 = middle, -0.5 = bottom (sole).
    -- rank = drawing order, low = behind. Back limbs are drawn behind the body, front limbs in front.
    { file = "r10.png",  part = "ArmB",       w = 56,  h = 55,  pin = {28, 30},  at = 0.45, rank = 1 },
    { file = "r11.png",  part = "HandB",      w = 115, h = 153, pin = {60, 4},   at = 0.5,  rank = 2 },
    { file = "r07.png",  part = "FootB",      w = 55,  h = 92,  pin = {25, 77},  at = -0.5, rank = 3 },
    { file = "r06.png",  part = "LowerLegB",  w = 33,  h = 44,  pin = {15, 3},   at = 0.5,  rank = 4 },
    { file = "r05.png",  part = "LegB",       w = 51,  h = 42,  pin = {14, 3},   at = 0.5,  rank = 5 },
    { file = "r02.png",  part = "UpperBody",  w = 167, h = 250, pin = {105, 46}, at = 0.5,  rank = 6, sway = CONFIG.ROBE_SWAY },
    { file = "r04.png",  part = "LowerBody",  w = 41,  h = 25,  pin = {13, 12},  at = 0,    rank = 7 },
    { file = "r03.png",  part = "MiddleBody", w = 44,  h = 32,  pin = {14, 15},  at = 0,    rank = 8 },
    { file = "r07.png",  part = "FootF",      w = 55,  h = 92,  pin = {25, 77},  at = -0.5, rank = 9 },
    { file = "r06.png",  part = "LowerLegF",  w = 33,  h = 44,  pin = {15, 3},   at = 0.5,  rank = 10 },
    { file = "r05.png",  part = "LegF",       w = 51,  h = 42,  pin = {14, 3},   at = 0.5,  rank = 11 },
    { file = "r01.png",  part = "Head",       w = 44,  h = 82,  pin = {17, 68},  at = 0,    rank = 12 },
    { file = "r08.png",  part = "ArmF",       w = 83,  h = 70,  pin = {40, 40},  at = 0.45, rank = 13 },
    { file = "r09.png",  part = "HandF",      w = 94,  h = 146, pin = {32, 4},   at = 0.5,  rank = 14 },
}
-- other names the game may use for the same part
local PART_ALIASES = { HandF = { "LowerArmF", "ForearmF" }, HandB = { "LowerArmB", "ForearmB" } }

