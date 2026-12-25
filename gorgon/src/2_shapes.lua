---------------------------------------------------------------------
-- THE PICTURES' SIZES (stored pixels) AND THE POSES OF FRIGHT. Written by tools/shapes.py from the pictures: do not change by hand.
---------------------------------------------------------------------
local TEX = {
    a_arm = { 72, 88 }, b_arm = { 72, 52 }, b_arm_b = { 36, 112 }, b_arm_f = { 36, 112 }, b_foot_b = { 60, 24 }, b_foot_f = { 60, 24 },
    b_hand_b = { 40, 112 }, b_hand_f = { 40, 112 }, b_leg_b = { 36, 112 }, b_leg_f = { 36, 112 }, b_lower = { 64, 80 }, b_middle = { 64, 88 },
    b_shin_b = { 32, 112 }, b_shin_f = { 32, 112 }, b_upper = { 64, 88 }, band = { 96, 36 }, dust = { 224, 224 }, eye = { 40, 24 },
    g_bite = { 68, 56 }, g_coil1 = { 112, 72 }, g_coil2 = { 112, 72 }, g_head = { 64, 40 }, g_link = { 48, 32 }, g_neck = { 48, 28 },
    g_tail = { 88, 32 }, g_thigh = { 80, 60 }, glint = { 160, 160 }, glow = { 96, 96 }, grit = { 240, 120 }, ha_bite = { 48, 40 },
    ha_head = { 44, 24 }, ha_link = { 36, 20 }, ha_neck = { 36, 16 }, hb_bite = { 48, 40 }, hb_head = { 44, 24 }, hb_link = { 36, 20 },
    hb_neck = { 36, 16 }, head = { 104, 104 }, head_hiss = { 104, 104 }, knot = { 28, 24 }, mane = { 144, 136 }, rock1 = { 60, 48 },
    rock2 = { 44, 36 }, rock3 = { 32, 32 }, rock4 = { 20, 20 }, stone1_low = { 164, 316 }, stone1_top = { 228, 292 }, stone2_low = { 276, 304 },
    stone2_top = { 276, 244 }, stone3_low = { 260, 236 }, stone3_top = { 180, 316 }, tail1 = { 36, 20 }, tail2 = { 36, 20 }, tail3 = { 36, 20 },
}
-- the order in which the parts of a living are kept everywhere in this script
local ROLES = { "LowerBody", "MiddleBody", "UpperBody", "Head", "LegF", "LowerLegF", "FootF", "LegB", "LowerLegB", "FootB", "ArmF", "HandF", "ArmB", "HandB" }
-- top, low = the middle of the two pictures of stone pixels; p = where the middle of each part is and how it is turned (forward, up, degrees), always from the point on the
-- ground under the hips, looking to the right, in metres
local POSE = {
    {   -- shield
        top = { -0.0049, 1.0323 }, low = { -0.0245, 0.3865 }, p = {
            { -0.0162, 0.6207, 13 }, { -0.0558, 0.7922, 13 }, { -0.0954, 0.9636, 13 }, { -0.1572, 1.1510, 23 }, { 0.0570, 0.4337, 26 }, { 0.0959, 0.1881, -8 }, { 0.1078, 0.0294, 0 },
            { -0.0358, 0.4255, -16 }, { -0.1287, 0.1837, -26 }, { -0.1556, 0.0369, 0 }, { 0.0180, 1.0325, 101 }, { 0.1823, 1.1805, 163 }, { 0.0065, 1.0657, 117 }, { 0.1461, 1.2509, 169 },
        } },
    {   -- keepoff
        top = { 0.1125, 0.9442 }, low = { 0.0147, 0.3718 }, p = {
            { -0.0113, 0.5835, 9 }, { -0.0388, 0.7574, 9 }, { -0.0663, 0.9312, 9 }, { -0.1044, 1.1254, 13 }, { 0.0727, 0.4047, 34 }, { 0.1983, 0.1781, 24 }, { 0.2811, 0.0294, 0 },
            { -0.0487, 0.3919, -22 }, { -0.1877, 0.1778, -44 }, { -0.2480, 0.0543, 0 }, { 0.0523, 0.9832, 93 }, { 0.3085, 1.0102, 99 }, { 0.0482, 0.9440, 75 }, { 0.2105, 1.0340, 163 },
        } },
    {   -- cower
        top = { 0.1712, 0.8757 }, low = { 0.0147, 0.2886 }, p = {
            { 0.0150, 0.4287, -12 }, { 0.0516, 0.6009, -12 }, { 0.0882, 0.7730, -12 }, { 0.1533, 0.9584, -26 }, { 0.1297, 0.3492, 86 }, { 0.2458, 0.2109, -6 }, { 0.2622, 0.0516, 0 },
            { 0.0136, 0.2290, 6 }, { -0.1027, 0.1042, -92 }, { -0.2290, 0.0665, -40 }, { 0.2161, 0.8611, 110 }, { 0.3061, 1.0304, 194 }, { 0.1820, 0.9116, 138 }, { 0.2078, 1.1214, 208 },
        } },
}
