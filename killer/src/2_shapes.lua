-- made by tools/bake_script.py: the size of every picture of his body (in his pixels; the pictures are stored twice as big, or `fine` times) and where its own joint is in it (from the left top corner)
local SHAPE = {
    head = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    head_m = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    head2 = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    head2_m = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    chest = { w = 33, h = 36, at = { 18, 34 } },
    chest_in = { w = 33, h = 36, at = { 18, 34 }, fine = 3 },
    palm = { w = 17, h = 28, at = { 6, 3 } },
    belly = { w = 32, h = 36, at = { 17, 34 } },
    waist = { w = 26, h = 32, at = { 13, 27 } },
    thigh = { w = 22, h = 71, at = { 11, 11 } },
    shin = { w = 19, h = 78, at = { 10, 9 } },
    foot = { w = 33, h = 21, at = { 8, 8 } },
    arm = { w = 20, h = 45, at = { 10, 9 } },
    fore = { w = 18, h = 49, at = { 9, 9 } },
    hand = { w = 18, h = 19, at = { 7, 2 } },
    thigh_far = { w = 22, h = 71, at = { 11, 11 } },
    shin_far = { w = 19, h = 78, at = { 10, 9 } },
    foot_far = { w = 33, h = 21, at = { 8, 8 } },
    arm_far = { w = 20, h = 45, at = { 10, 9 } },
    fore_far = { w = 18, h = 49, at = { 9, 9 } },
    hand_far = { w = 18, h = 19, at = { 7, 2 } },
    knee = { w = 44, h = 28, at = { 22, 2 }, tri = { 40, 24 }, edge = { 9, 7 }, most = 14.5 },
    knee_far = { w = 44, h = 28, at = { 22, 2 }, tri = { 40, 24 }, edge = { 9, 7 }, most = 14.5 },
    elbow = { w = 44, h = 28, at = { 22, 2 }, tri = { 40, 24 }, edge = { 7, 7 }, most = 12 },
    elbow_far = { w = 44, h = 28, at = { 22, 2 }, tri = { 40, 24 }, edge = { 7, 7 }, most = 12 },
    handle = { w = 14, h = 23, at = { 4, 11.5 } },
    run = { w = 159, h = 164, at = { 104, 166 }, fine = 3 },
    back = { w = 89, h = 93, at = { 45, 184 }, fine = 3 },
    back_low = { w = 89, h = 92, at = { 45, 92 }, fine = 3 },
    -- seen from behind: where his hand holds the handle and where his neck is (from the floor under his hips, y up), how far his head bends, where the scythe points, how wide it still looks (it lies on its flat side)
    behind = { grip = { 33.9, 95.9 }, head = { 2.5, 182.5 }, nod = 4, aim = 70, flat = 0.32 },
    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)
    rest = { hip = 121, belly = { 0, 14 }, chest = { 0, 31 }, neck = { 0, 62 }, shoulder = { -5, 47 }, elbow = { -5, 20 }, wrist = { -4, -18 }, grip = { -2, -26 }, leg = { 0, 8 }, knee = { -2, -43 }, ankle = { -4, -110 } },
    toe = { 22, -10 }, heel = { -6, -10 },      -- the lowest points of his shoe, from the ankle
    open = 9.5,                                  -- from his grip along the handle to its opening
    pocket = { 0, 19 },                        -- the top of his breast pocket, from the joint of his chest
}
-- the four moments in which each weapon forms (the last one is the finished weapon): how big the picture is and where its left top corner is, from the opening of the handle (x along the weapon,
-- y to its sharp side). reach = how far the finished weapon goes out of the handle, edge = how far its sharp side lies from the middle at its widest
local WEAPON = {
    { { 156, 23, -34, -13 }, { 255, 44, -79, -22 }, { 253, 41, -77, -20 }, { 253, 40, -77, -20 }, reach = 176, edge = 20 },
    { { 87, 21, -25, -12 }, { 122, 46, -47, -14 }, { 120, 45, -46, -15 }, { 120, 43, -46, -13 }, reach = 74, edge = 30 },
    { { 111, 17, -24, -9 }, { 181, 24, -55, -7 }, { 178, 20, -54, -5 }, { 179, 19, -54, -4 }, reach = 125, edge = 15 },
    { { 98, 22, -5, -13 }, { 173, 30, -39, -15 }, { 171, 28, -38, -15 }, { 171, 28, -38, -14 }, reach = 133, edge = 14 },
    { { 93, 19, -1, -11 }, { 174, 49, -42, -24 }, { 171, 47, -40, -24 }, { 172, 47, -41, -23 }, reach = 131, edge = 24 },
    { { 134, 26, -31, -13 }, { 205, 85, -67, -42 }, { 203, 83, -66, -42 }, { 200, 80, -63, -40 }, reach = 137, edge = 40 },
    { { 166, 27, -6, -13 }, { 283, 68, -50, -33 }, { 282, 67, -49, -33 }, { 282, 67, -49, -32 }, reach = 233, edge = 35 },
    { { 176, 66, -1, -10 }, { 287, 91, -39, -38 }, { 283, 93, -37, -38 }, { 283, 92, -37, -38 }, { 350, 19, -37, -11 }, reach = 313, edge = 8 },
    { { 241, 78, -57, -13 }, { 367, 180, -155, -32 }, { 366, 179, -155, -33 }, { 367, 179, -155, -32 }, reach = 212, edge = 147 },
}
-- his poses (made from tools/poses.py; what is not named is 0). drop = how far his hips sink; lean = how far he bends forward; look = how much his head stays upright; arm, fore, hand = the angles of his near
-- upper arm (0 = it hangs, 90 = straight ahead), of the forearm against it and of the hand; farm, ffore, fhand = the far arm; aim = where the weapon points (0 = down, 90 = ahead, 180 = up, 270 = behind him);
-- f1x, f1y, f1p = his near foot: how far ahead, how high, the angle of the shoe; f2... = the far one. turn = the weapon turned over, over = the far forearm in front of his chest, behind = he looks back over
-- his shoulder, away = he turns his back to his target, low = the weapon behind his head, open = his free hand is open (-1: the thumb on the other side), pocket = his near hand is in his pocket,
-- fshort = his far forearm points towards us and is seen so much shorter, nshort = the same for his near one. take, pull = only his near arm counts: his hand at his breast pocket; the golden handle is out of it
local POSE = {
    stand = { look = 0.85, arm = -0.4, fore = 0.6, farm = -4.7, ffore = 1.6, aim = 45 },
    idle = { drop = 0.4, look = 0.8, arm = -37.3, fore = 70.6, farm = 46, ffore = 219, fhand = 5, aim = 45, f1x = 11.7, f2x = -3.7, fshort = 0.56, over = true, pocket = true, open = -1 },
    run = { drop = 30, lean = 38, look = 0.55, arm = -97.5, fore = 93.3, farm = 26.3, ffore = 144.7, fhand = -6, aim = -52, f1x = -27, f1p = -74, f1y = 45, f2x = -91, f2p = -58, over = true, pocket = true, open = 1 },
    hurt = { drop = 2, lean = -15, look = 1.6, arm = -23, fore = 96.3, farm = 40.7, ffore = 155.3, fhand = -10, aim = 112, f1x = 30, f1p = 14, f2x = 8, f2p = -34, f2y = 34, over = true, open = 1 },
    take = { lean = 2, look = 0.9, arm = 25, fore = 170, hand = 10, aim = 180, nshort = 0.43 },
    pull = { lean = 2, look = 0.9, arm = 25, fore = 162, hand = 10, aim = 168, nshort = 0.41 },
    coil = { drop = 30, lean = 24, look = 0.8, arm = -54.9, fore = 31.9, farm = -74.6, ffore = 89.6, aim = -77, f1x = 56, f2x = -85.8, f2p = -40 },
    high = { drop = 25, lean = -4, look = 0.3, arm = 183.5, fore = 0.6, farm = 143.7, ffore = 47.7, aim = 240, f1x = 76.3, f2x = -73.6, f2p = -12, turn = true, low = true },
    hop = { drop = 8, lean = -6, look = 0.6, arm = -110.5, fore = 46.7, farm = 65.1, ffore = 22.6, aim = 300, f1x = 24, f1p = -26, f1y = 26, f2x = -34, f2p = -46, f2y = 10, open = 1 },
    watch = { drop = 0.9, lean = 3, arm = 14, fore = 118, hand = -20, farm = -39.8, ffore = 66.9, aim = 190, f1x = 16.6, f2x = -18.6, f2p = -4, nshort = 0.3 },
    scorch = { drop = 1.8, lean = -4, look = 0.4, arm = 20, fore = 92, hand = -6, farm = -34.4, ffore = 65.7, aim = 152, f1x = 23.3, f2x = -28.4, f2p = -8, nshort = 0.34 },
    rise = { drop = 11.9, lean = -9, look = 0.1, arm = -41, fore = 0.6, farm = 39, ffore = 0.7, aim = 8, f1x = 55.3, f2x = -55.4, f2p = -12, open = 1 },
    finish = { drop = 4, look = 0.85, arm = -7.3, fore = 49.2, farm = -37.4, ffore = 66.3, aim = 70, f1x = 33.8, f2x = -34.4, f2p = -7, low = true },
    {      -- lance
      carry = { drop = 19, lean = -3, look = 0.9, arm = -75.3, fore = 0.6, farm = 93.5, ffore = 0.7, aim = 84, f1x = 67.9, f2x = -67.1, f2p = -14, open = 1 },
      wind = { drop = 23.8, lean = 5, look = 0.85, arm = -62.8, fore = 154.2, farm = 90.3, ffore = 0.7, aim = 88, f1x = 74.7, f2x = -72.9, f2p = -14, open = 1 },
      hit = { drop = 33, lean = 6, look = 0.85, arm = 82.6, fore = 0.7, farm = -88.8, ffore = 0.6, aim = 88, f1x = 50, f2x = -88.6, f2p = -42, open = 1 },
    },
    {      -- hatchet
      carry = { drop = 22.5, lean = 8, look = 0.75, arm = 23.4, fore = 43.5, farm = -96.2, ffore = 0.6, aim = 65, f1x = 73, f2x = -71.5, f2p = -14, open = 1 },
      wind = { drop = 14.8, lean = -4, look = 0.85, arm = -91, fore = 51.9, farm = 51.1, ffore = 64.3, aim = -72, f1x = 60.8, f2x = -60.1, f2p = -12, turn = true, open = 1 },
      hit = { drop = 5.8, look = 0.85, arm = 191.2, fore = 0.6, farm = -53.2, ffore = 114.7, aim = 207, f1x = 39.8, f2x = -44.8, f2p = -14, away = true },
    },
    {      -- stiletto
      carry = { drop = 25, lean = 9, look = 0.75, arm = 19, fore = 58.2, farm = -96.2, ffore = 0.6, aim = 74, f1x = 76.3, f2x = -74.4, f2p = -14, open = 1 },
      wind = { drop = 19, lean = 4, look = 0.85, arm = -64, fore = 154.9, farm = -111.8, ffore = 16, aim = 92, f1x = 67.9, f2x = -67.1, f2p = -14, open = 1 },
      hit = { drop = 25, lean = 3, look = 0.85, arm = 85.6, fore = 0.7, farm = -58, ffore = 107.9, aim = 89, f1x = 76.3, f2x = -74.4, f2p = -14, over = true },
    },
    {      -- bastard sword
      carry = { drop = 10.2, lean = -2, look = 0.85, arm = 187.8, fore = 21, farm = 217.7, ffore = 0.6, aim = 276, f1x = 51.5, f2x = -52.4, f2p = -12, low = true },
      wind = { drop = 24, lean = 5, look = 0.85, arm = 187.1, fore = 21.9, farm = 218.4, ffore = 0.6, aim = 283, f1x = 48, f2x = -79.6, f2p = -36, low = true },
      hit = { drop = 47, lean = 28, look = 0.7, arm = -25.9, fore = 85.2, farm = 6.8, ffore = 46.3, aim = 63, f1x = 46, f2x = -98.7, f2p = -50 },
    },
    {      -- rapier
      carry = { drop = 8.6, lean = -2, look = 0.85, arm = -39, fore = 84.6, farm = 45.7, ffore = 133.2, aim = 250, f1x = 47.7, f2x = -50.6, f2p = -14, over = true, open = 1 },
      wind = { drop = 34, lean = -5, look = 0.85, arm = -54.2, fore = 154.3, farm = 80.9, ffore = 0.7, aim = 90, f1x = 44, f2x = -88.8, f2p = -38, open = 1 },
      hit = { drop = 41, lean = 5, look = 0.85, arm = 86.8, fore = 0.7, farm = 208.5, ffore = 24, aim = 88, f1x = 52, f2x = -94.6, f2p = -44, open = 1 },
    },
    {      -- hammer
      wind = { drop = -4, lean = -9, look = 0.85, arm = 179.9, fore = 33.8, farm = 190.6, ffore = 0.6, aim = 292, f1x = 26, f1p = -34, f1y = 34, f2x = -30, f2p = -62, f2y = 16, low = true },
      hit = { drop = 45, lean = 31, look = 0.8, arm = 16.7, fore = 41.6, farm = -23.9, ffore = 88.3, aim = 75, f1x = 48, f2x = -97.4, f2p = -48 },
    },
    {      -- greatsword
      carry = { drop = 4, lean = -3, look = 0.85, arm = -22.8, fore = 145.2, farm = -35.1, ffore = 65.9, aim = 274, f1x = 33.8, f2x = -39.1, f2p = -12, low = true },
      wind = { drop = 11.9, lean = 5, look = 0.85, arm = -32.6, fore = 153.4, farm = -41.4, ffore = 67.3, aim = 272, f1x = 55.3, f2x = -57.6, f2p = -16, low = true },
      hit = { drop = 22.5, look = 0.85, arm = 56.9, fore = 0.7, farm = -93.8, ffore = 0.6, aim = 65, f1x = 73, f2x = -70.7, f2p = -12, open = 1 },
    },
    {      -- whip
      wind = { drop = 5.2, lean = -7, look = 0.85, arm = -127, fore = 0.6, farm = -32.2, ffore = 65.3, aim = 262, f1x = 37.8, f2x = -41.9, f2p = -12 },
      hit = { drop = 14.8, lean = 6, look = 0.85, arm = -272.1, fore = 0.7, farm = -69.2, ffore = 99.3, aim = 90, f1x = 60.8, f2x = -61.1, f2p = -14 },
      stay = { drop = 10.2, lean = -12, look = 0.85, arm = -419, fore = 148.5, farm = -54, ffore = 99, aim = 92, f1x = 51.5, f2x = -51.1, f2p = -10 },
    },
    {      -- scythe
      wind = { drop = 27.6, lean = -2, look = 0.7, arm = 186.3, fore = 0.6, farm = -95.4, ffore = 244.6, aim = 236, f1x = 79.5, f2x = -77.2, f2p = -14, turn = true, low = true },
      hit = { drop = 34, lean = 24, look = 1, arm = 266.8, fore = 0.6, farm = -37.2, ffore = 167.4, aim = 257, f1x = 54, f2x = -89.6, f2p = -44, turn = true, over = true, open = 1 },
    },
    {      -- hatchet, the other move
      carry = { drop = 15.8, lean = -6, look = 0.9, arm = -101.3, fore = 0.6, farm = 76.6, ffore = 0.7, aim = 282, f1x = 62.6, f2x = -61.6, f2p = -12, open = 1 },
      wind = { drop = 15.8, lean = -6, look = 0.9, arm = -101.3, fore = 0.6, farm = 76.6, ffore = 0.7, aim = 282, f1x = 62.6, f2x = -61.6, f2p = -12, open = 1 },
      hit = { drop = 23.8, lean = 4, look = 0.85, arm = -289.9, fore = 0.7, farm = -100.2, ffore = 0.6, aim = 76, f1x = 74.7, f2x = -72.9, f2p = -14, open = 1 },
    },
    {      -- bastard sword, the other move
      wind = { drop = 29, lean = 33, look = 0.9, arm = 0.5, fore = 52.7, farm = -120.8, ffore = 38.7, aim = 70, f1x = 12, f1p = -30, f1y = 22, f2x = -89, f2p = -58, turn = true, open = 1 },
      hit = { drop = 43, lean = 27, look = 0.9, arm = 251.5, fore = 0.6, farm = -286.2, ffore = 0.7, aim = 253, f1x = 48, f2x = -96, f2p = -46, turn = true, open = 1 },
    },
}
