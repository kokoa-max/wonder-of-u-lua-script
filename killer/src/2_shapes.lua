-- made by tools/bake_script.py: the size of every picture of his body (in his pixels; the pictures are stored twice as big, or `fine` times) and where its own joint is in it (from the left top corner)
local SHAPE = {
    head = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    head_m = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    head2 = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    head2_m = { w = 26, h = 30, at = { 12, 27 }, fine = 3 },
    chest = { w = 33, h = 36, at = { 18, 34 } },
    chest_in = { w = 33, h = 36, at = { 18, 34 }, fine = 3 },
    palm = { w = 21.25, h = 35, at = { 7.5, 3.75 }, fine = 1.6 },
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
    nape = { w = 20, h = 27, at = { 10, 25 }, fine = 3 },
    grip = { w = 18, h = 16, at = { 7, -1 } },
    turned = { w = 36, h = 63, at = { 18, 63 }, fine = 2 },
    half = { w = 36, h = 63, at = { 18, 64 }, fine = 2 },
    rear = { w = 37, h = 63, at = { 18, 64 }, fine = 2 },
    pad = { w = 13, h = 14, at = { 4, 8 }, fine = 2 },
    pad_far = { w = 13, h = 14, at = { 4, 8 }, fine = 2 },
    back = { w = 90, h = 93, at = { 44, 184 }, fine = 3 },
    back_low = { w = 90, h = 92, at = { 44, 92 }, fine = 3 },
    trickle = { w = 3.333, h = 8.333, at = { 2.167, 0.167 }, fine = 3 },
    -- seen from behind: where his hand holds the handle and where his neck is (from the floor under his hips, y up), how far his head bends, where the scythe points, how wide it still looks (it lies on its flat side)
    behind = { grip = { 35.6, 95.6 }, head = { 2.5, 182.5 }, nod = 4, aim = 70, flat = 0.32 },
    -- where the blood runs out of the wound on his face (from the joint of his head, forward and up), and how far from there its lower end is
    wound = { 9, 10.4, -0.667, -8.167 },
    -- THREE MORE VIEWS OF HIM, for his attacks: 2 = half turned to you, -2 = half turned away, -1 = from behind. His trunk is one picture then; near, far = his two shoulders, neck = where his head sits on it (from his
    -- hips, y up). root = where his legs hang from (to the left and to the right, up), slide = so far his shoulders give way (to the side, up), pad = so far (radians) his shoulder pads turn with the arm, hide = from here on
    -- they are not seen: the arm comes straight out of the corner of his jacket
    view = { [2] = { trunk = "turned", neck = { 3, 63 }, near = { -18, 50 }, far = { 16, 50 } }, [-2] = { trunk = "half", neck = { 3, 64 }, near = { 5, 50 }, far = { -16, 50 } }, [-1] = { trunk = "rear", neck = { 1, 64 }, near = { 18, 50 }, far = { -16, 50 } },
        root = { 1.5, 8 }, slide = { 2, 3 }, pad = 0.3, hide = 1.9 },
    -- his motorcycle, from the point on the ground under his hips as he sits on it (y up): its own middle on the ground, its axles, how big a wheel is, the middle of the golden handle in its flank and which way that points
    bike = { mid = { 27, 0 }, rear = { -74, 41 }, front = { 131, 41 }, wheel = 41, plug = { -24.142, 74.128 }, aim = 40, seat = 84 },
    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)
    rest = { hip = 121, belly = { 0, 14 }, chest = { 0, 31 }, neck = { 0, 62 }, shoulder = { -5, 47 }, elbow = { -5, 20 }, wrist = { -4, -18 }, grip = { -2, -26 }, leg = { 0, 8 }, knee = { -2, -43 }, ankle = { -4, -110 } },
    toe = { 22, -10 }, heel = { -6, -10 },      -- the lowest points of his shoe, from the ankle
    open = 9.5,                                  -- from his grip along the handle to its opening
    pocket = { 0, 19 },                        -- the top of his breast pocket, from the joint of his chest
}
-- his weapons (8 has a second picture: the whip stretched out): how big the picture is, where its left top corner is, from the opening of the handle (x along the weapon,
-- y to its sharp side), and how many of its pixels are one of his. reach = how far the finished weapon goes out of the handle, edge = how far its sharp side lies from the middle at its widest,
-- ring = the place of the three rings of light on it: how far along it the middle one is, how far to its sharp side, how high they are there, how much closer together on a short shaft
local WEAPON = {
    { { 508, 116, -50.292, -31.206, 1.85 }, reach = 224.347, edge = 31.507, ring = { 124, 0.15, 58, 1 } },
    { { 226, 105, -39.273, -17.773, 2.2 }, reach = 63.454, edge = 29.954, ring = { 23, -0.046, 36, 0.74 } },
    { { 364, 45, -39.273, -2.773, 2.2 }, reach = 126.182, edge = 17.682, ring = { 62, -0.273, 36, 1 } },
    { { 362, 41, -36.091, -9.136, 2.2 }, reach = 128.454, edge = 9.5, ring = { 66, -0.727, 44, 1 } },
    { { 400, 115, -45.182, -25.955, 2.2 }, reach = 136.636, edge = 26.318, ring = { 64, 0.863, 40, 1 } },
    { { 408, 233, -79.273, -53.227, 2.2 }, reach = 106.182, edge = 52.682, ring = { 33, 0.409, 42, 0.82 } },
    { { 509, 155, -46.362, -39.135, 1.999 }, reach = 208.316, edge = 38.419, ring = { 106, 1.393, 60, 1 } },
    { { 505, 96, -47.951, -11.896, 1.345 }, { 503, 31, -47.743, -12.376, 1.23 }, reach = 361.134, edge = 12.823, ring = { 34, 0.002, 34, 1 } },
    { { 508, 300, -178.141, -40.961, 1.47 }, reach = 167.414, edge = 163.107, ring = { 35, 0.193, 42, 0.82 } },
}
-- his poses (made from tools/poses.py; every one of them names all 19 numbers, so the script has nothing to fill in when it starts). drop = how far his hips sink; lean = how far he bends forward; look = how much his head stays upright; arm, fore, hand = the angles of his near
-- upper arm (0 = it hangs, 90 = straight ahead), of the forearm against it and of the hand; farm, ffore, fhand = the far arm; aim = where the weapon points (0 = down, 90 = ahead, 180 = up, 270 = behind him);
-- f1x, f1y, f1p = his near foot: how far ahead, how high, the angle of the shoe; f2... = the far one. turn = the weapon turned over, over = the far forearm in front of his chest, behind = he looks back over
-- his shoulder, low = the weapon behind his head, open = his free hand is open (-1: the thumb on the other side), pocket = his near hand is in his pocket,
-- view = how much his trunk is turned (see SHAPE.view), round = his chest points away from the target, swap = the weapon is in his other hand, the one behind his trunk (arm, fore, hand are always the arm with the weapon), toe, toes = his near, his far shoe points backwards, nape = he looks away from us: the back of his head is seen,
-- fshort = his far forearm points towards us and is seen so much shorter, nshort = the same for his near one; flat = the weapon lies on its flat side and is seen so much narrower. take, pull = only his near arm counts: his hand at his breast pocket; the golden handle is out of it
local POSE = {
    stand = { drop = 0, lean = 0, look = 0.85, arm = -0.4, fore = 0.6, hand = 0, farm = -4.7, ffore = 1.6, fhand = 0, aim = 45, f1x = 0, f1p = 0, f1y = 0, f2x = 0, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0 },
    idle = { drop = 0.4, lean = 0, look = 0.8, arm = -37.3, fore = 70.6, hand = 0, farm = 46, ffore = 219, fhand = 5, aim = 45, f1x = 11.7, f1p = 0, f1y = 0, f2x = -3.7, f2p = 0, f2y = 0, fshort = 0.56, nshort = 0, flat = 0, over = true, pocket = true, open = -1 },
    run = { drop = 30, lean = 38, look = 0.55, arm = -97.5, fore = 93.3, hand = 0, farm = 26.3, ffore = 144.7, fhand = -6, aim = -52, f1x = -27, f1p = -74, f1y = 45, f2x = -91, f2p = -58, f2y = 0, fshort = 0.08, nshort = 0, flat = 0, over = true, pocket = true, open = 1 },
    long = { drop = 26.4, lean = 42.5, look = 0.55, arm = -96, fore = 79.3, hand = 0, farm = 25.9, ffore = 140.2, fhand = -6, aim = -52, f1x = -18, f1p = -69, f1y = 45, f2x = -106, f2p = -67, f2y = 0, fshort = 0.08, nshort = 0, flat = 0, over = true, pocket = true, open = 1 },
    short = { drop = 33.6, lean = 33.5, look = 0.55, arm = -95, fore = 103.6, hand = 0, farm = 28.1, ffore = 148.6, fhand = -6, aim = -52, f1x = -36, f1p = -79, f1y = 45, f2x = -76, f2p = -49, f2y = 6, fshort = 0.08, nshort = 0, flat = 0, over = true, pocket = true, open = 1 },
    toss = { drop = 13.8, lean = 0, look = 0, arm = 30, fore = -153, hand = 0, farm = -72, ffore = 227, fhand = 0, aim = 120, f1x = 60.5, f1p = 0, f1y = 0, f2x = -52.5, f2p = 0, f2y = 0, fshort = 0, nshort = 0.3, flat = 0, over = true, swap = true, toes = true, open = 1, view = 2 },
    hurt = { drop = 2, lean = -15, look = 1.6, arm = -23, fore = 96.3, hand = 0, farm = 40.7, ffore = 155.3, fhand = -10, aim = 112, f1x = 30, f1p = 14, f1y = 0, f2x = 8, f2p = -34, f2y = 34, fshort = 0.08, nshort = 0, flat = 0, over = true, open = 1 },
    take = { drop = 0, lean = 2, look = 0.9, arm = 25, fore = 170, hand = 10, farm = 0, ffore = 0, fhand = 0, aim = 180, f1x = 0, f1p = 0, f1y = 0, f2x = 0, f2p = 0, f2y = 0, fshort = 0, nshort = 0.43, flat = 0 },
    pull = { drop = 0, lean = 2, look = 0.9, arm = 25, fore = 162, hand = 10, farm = 0, ffore = 0, fhand = 0, aim = 168, f1x = 0, f1p = 0, f1y = 0, f2x = 0, f2p = 0, f2y = 0, fshort = 0, nshort = 0.41, flat = 0 },
    take2 = { drop = 0, lean = 2, look = 0.6, arm = -38.7, fore = 70.7, hand = 0, farm = 46, ffore = 178, fhand = 12, aim = 186, f1x = 0, f1p = 0, f1y = 0, f2x = 0, f2p = 0, f2y = 0, fshort = 0.46, nshort = 0, flat = 0, over = true, pocket = true },
    pull2 = { drop = 0, lean = 2, look = 0.6, arm = -38.7, fore = 70.7, hand = 0, farm = 40, ffore = 166, fhand = 18, aim = 186, f1x = 0, f1p = 0, f1y = 0, f2x = 0, f2p = 0, f2y = 0, fshort = 0.45, nshort = 0, flat = 0, over = true, pocket = true },
    coil = { drop = 30, lean = 24, look = 0.8, arm = -54.9, fore = 31.9, hand = 0, farm = -74.6, ffore = 89.6, fhand = 0, aim = -77, f1x = 56, f1p = 0, f1y = 0, f2x = -85.8, f2p = -40, f2y = 0, fshort = 0, nshort = 0, flat = 0 },
    high = { drop = 25, lean = -4, look = 0.3, arm = 183.5, fore = 0.6, hand = 0, farm = 143.7, ffore = 47.7, fhand = 0, aim = 240, f1x = 76.3, f1p = 0, f1y = 0, f2x = -73.6, f2p = -12, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, low = true },
    watch = { drop = 0.6, lean = 3, look = 0, arm = -39.4, fore = 70.8, hand = 0, farm = 14, ffore = 118, fhand = -20, aim = 190, f1x = 14.2, f1p = 0, f1y = 0, f2x = -17.4, f2p = -4, f2y = 0, fshort = 0.3, nshort = 0, flat = 0, over = true, pocket = true },
    scorch = { drop = 1.5, lean = -4, look = 0.4, arm = -34.5, fore = 70.6, hand = 0, farm = 20, ffore = 92, fhand = -6, aim = 170, f1x = 21.1, f1p = 0, f1y = 0, f2x = -27.2, f2p = -8, f2y = 0, fshort = 0.34, nshort = 0, flat = 0, over = true, pocket = true },
    rise = { drop = 11.9, lean = -9, look = 0.1, arm = -41, fore = 0.6, hand = 0, farm = 39, ffore = 0.7, fhand = 0, aim = 128, f1x = 55.3, f1p = 0, f1y = 0, f2x = -55.4, f2p = -12, f2y = 0, fshort = 0, nshort = 0, flat = 0 },
    finish = { drop = 4, lean = 0, look = 0.85, arm = -7.3, fore = 49.2, hand = 0, farm = -37.4, ffore = 66.3, fhand = 0, aim = 70, f1x = 33.8, f1p = 0, f1y = 0, f2x = -34.4, f2p = -7, f2y = 0, fshort = 0, nshort = 0, flat = 0, low = true },
    ride = { drop = 37, lean = 7, look = 0.9, arm = 34.3, fore = 69.4, hand = 0, farm = 40.4, ffore = 66.1, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    rest = { drop = 37, lean = 3, look = 0.9, arm = 39.9, fore = 61.4, hand = 0, farm = 45.8, ffore = 57.6, fhand = 0, aim = 40, f1x = 11, f1p = 0, f1y = 0, f2x = 16, f2p = 0, f2y = 2, fshort = 0, nshort = 0, flat = 0 },
    grab = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    race = { drop = 37, lean = 21, look = 1, arm = 17.2, fore = 93.5, hand = 0, farm = 25.4, ffore = 90.6, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    {      -- lance
      carry = { drop = 21.3, lean = -12, look = 0.7, arm = -80, fore = 0, hand = 0, farm = 97, ffore = 2, fhand = 0, aim = 87, f1x = -66.2, f1p = 0, f1y = 0, f2x = 71.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, view = -2 },
      wind = { drop = 20, lean = 2, look = 0.9, arm = -70, fore = 152, hand = 0, farm = 90, ffore = 0, fhand = 0, aim = 88, f1x = -62.6, f1p = 0, f1y = 0, f2x = 54, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -2 },
      hit = { drop = 30, lean = 12, look = 0.9, arm = 91, fore = 0, hand = 0, farm = -65, ffore = -92, fhand = 0, aim = 89, f1x = -74.6, f1p = 0, f1y = 0, f2x = 74, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
    },
    {      -- hatchet
      carry = { drop = 16.9, lean = 3, look = -1.5, arm = -60, fore = -2, hand = 0, farm = 69, ffore = 2, fhand = -40, aim = -69, f1x = 66.2, f1p = 0, f1y = 0, f2x = -57.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, round = true, toes = true, open = 1, view = 2 },
      wind = { drop = 19, lean = 7, look = -1.5, arm = -66, fore = 0, hand = 0, farm = 62, ffore = 0, fhand = -20, aim = -78, f1x = 70.2, f1p = 0, f1y = 0, f2x = -60.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, round = true, toes = true, open = 1, view = 2 },
      hit = { drop = 6.4, lean = 9, look = -1.4, arm = 145, fore = -28, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 200, f1x = 44.6, f1p = 0, f1y = 0, f2x = -34.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
    },
    {      -- stiletto
      carry = { drop = 21.3, lean = -12, look = 0.7, arm = -71, fore = 0, hand = 0, farm = 97, ffore = 2, fhand = 0, aim = -84, f1x = -66.2, f1p = 0, f1y = 0, f2x = 71.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, view = -2 },
      wind = { drop = 16.9, lean = 3, look = 0.7, arm = -78, fore = 154, hand = 0, farm = 82, ffore = 4, fhand = 0, aim = 91, f1x = -57.6, f1p = 0, f1y = 0, f2x = 66.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0.15, flat = 0, swap = true, toe = true, view = -2 },
      hit = { drop = 21.3, lean = 13, look = 0.7, arm = 71, fore = 0, hand = 0, farm = -97, ffore = -2, fhand = 0, aim = 84, f1x = -63.5, f1p = 0, f1y = 0, f2x = 74.4, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, round = true, toe = true, view = -2 },
    },
    {      -- bastard sword
      carry = { drop = 11.9, lean = 6, look = -1, arm = 140, fore = 10, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 262, f1x = 57.5, f1p = 0, f1y = 0, f2x = -48.1, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      wind = { drop = 14.8, lean = 9, look = -0.6, arm = 146, fore = 12, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 278, f1x = 63.4, f1p = 0, f1y = 0, f2x = -53.3, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      hit = { drop = 44, lean = 22, look = 0.6, arm = 50, fore = 4, hand = 0, farm = -88, ffore = -60, fhand = 0, aim = 63, f1x = 60, f1p = 0, f1y = 0, f2x = -87.1, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toes = true, view = 2 },
    },
    {      -- rapier
      carry = { drop = 14.8, lean = -6, look = 0.7, arm = -58, fore = -4, hand = 0, farm = 70, ffore = 116, fhand = 10, aim = -74, f1x = -55, f1p = 0, f1y = 0, f2x = 61.6, f2p = 0, f2y = 0, fshort = 0.1, nshort = 0, flat = 0, swap = true, toe = true, open = 1, view = -2 },
      wind = { drop = 19, lean = -9, look = 0.7, arm = -84, fore = 158, hand = 0, farm = 97, ffore = 2, fhand = 0, aim = 90, f1x = -62.5, f1p = 0, f1y = 0, f2x = 68.4, f2p = 0, f2y = 0, fshort = 0, nshort = 0.2, flat = 0, swap = true, toe = true, view = -2 },
      hit = { drop = 40, lean = 10, look = 0.9, arm = 91, fore = 0, hand = 0, farm = 260, ffore = -50, fhand = 0, aim = 89, f1x = -84.8, f1p = 0, f1y = 0, f2x = 78, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
    },
    {      -- hammer
      carry = { drop = 16.9, lean = 3, look = -1.5, arm = 300, fore = -2, hand = 0, farm = 69, ffore = 2, fhand = -40, aim = 291, f1x = 66.2, f1p = 0, f1y = 0, f2x = -57.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, round = true, toes = true, open = 1, view = 2 },
      wind = { drop = -4, lean = 9, look = -0.4, arm = 150, fore = -4, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 262, f1x = 26, f1p = -34, f1y = 34, f2x = -34, f2p = -40, f2y = 16, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, nape = true, view = -2 },
      hit = { drop = 23.8, lean = 12, look = 0.2, arm = 50, fore = 2, hand = 0, farm = -69, ffore = -2, fhand = 40, aim = 57, f1x = 77.6, f1p = 0, f1y = 0, f2x = -67, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toes = true, open = -1, view = 2 },
    },
    {      -- greatsword
      carry = { drop = 4, lean = -3, look = 0.85, arm = -22.8, fore = 145.2, hand = 0, farm = -35.1, ffore = 65.9, fhand = 0, aim = 274, f1x = 33.8, f1p = 0, f1y = 0, f2x = -25.8, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toes = true, low = true },
      wind = { drop = 12.9, lean = 5, look = -1, arm = 150, fore = -8, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 256, f1x = 59.2, f1p = 0, f1y = 0, f2x = -50.1, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      hit = { drop = 23.8, lean = 8, look = 0.2, arm = 58, fore = 2, hand = 0, farm = -69, ffore = -2, fhand = 40, aim = 64, f1x = 77.1, f1p = 0, f1y = 0, f2x = -67.4, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toes = true, open = -1, view = 2 },
    },
    {      -- whip
      wind = { drop = 14.8, lean = -10, look = 0.7, arm = -128, fore = -8, hand = 0, farm = 84, ffore = 4, fhand = 0, aim = -98, f1x = -55.5, f1p = 0, f1y = 0, f2x = 61.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, open = 1, view = -2 },
      hit = { drop = 24, lean = 8, look = 0.9, arm = -270, fore = 0, hand = 0, farm = -72, ffore = -70, fhand = 0, aim = -270, f1x = -67.7, f1p = 0, f1y = 0, f2x = 62, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      stay = { drop = 15.8, lean = -12, look = 0.85, arm = -419, fore = 148.5, hand = 0, farm = -95.5, ffore = 0.6, fhand = 0, aim = -268, f1x = -54.6, f1p = 0, f1y = 0, f2x = 62.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true },
    },
    {      -- scythe
      wind = { drop = 21.3, lean = -2, look = 1, arm = 112, fore = 62, hand = 0, farm = 190, ffore = 0, fhand = 0, aim = 246, f1x = -65.1, f1p = 0, f1y = 0, f2x = 72.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, toe = true, nape = true, view = -1 },
      hit = { drop = 25, lean = -4, look = 0.7, arm = 276, fore = 0, hand = 0, farm = 80, ffore = 4, fhand = -20, aim = 258, f1x = -70.3, f1p = 0, f1y = 0, f2x = 77.4, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toe = true, open = 1, view = -2 },
    },
    {      -- hatchet, the other move
      carry = { drop = 6.4, lean = 9, look = -1.4, arm = 145, fore = -28, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 200, f1x = 44.6, f1p = 0, f1y = 0, f2x = -34.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      wind = { drop = 6.4, lean = 9, look = -1.4, arm = 158, fore = -24, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = 236, f1x = 44.6, f1p = 0, f1y = 0, f2x = -34.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      hit = { drop = 19, lean = 6, look = 0.2, arm = 58, fore = 2, hand = 0, farm = -69, ffore = -2, fhand = 40, aim = 66, f1x = 70.1, f1p = 0, f1y = 0, f2x = -60.8, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toes = true, open = -1, view = 2 },
    },
    {      -- bastard sword, the other move
      carry = { drop = 21.3, lean = -12, look = 0.7, arm = -71, fore = 0, hand = 0, farm = -263, ffore = 2, fhand = 0, aim = -84, f1x = -66.2, f1p = 0, f1y = 0, f2x = 71.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, view = -2 },
      wind = { drop = 29, lean = 33, look = 0.9, arm = 0.5, fore = 52.7, hand = 0, farm = -120.8, ffore = 38.7, fhand = 0, aim = 70, f1x = -89, f1p = -58, f1y = 0, f2x = 12, f2p = -30, f2y = 22, fshort = 0, nshort = 0, flat = 0, turn = true, open = 1 },
      hit = { drop = 23.8, lean = -6, look = 0.9, arm = 248, fore = 0, hand = 0, farm = -286, ffore = 2, fhand = 0, aim = 251, f1x = -68.8, f1p = 0, f1y = 0, f2x = 75.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toe = true, view = -2 },
    },
    {      -- lance, the other move
      carry = { drop = 21.3, lean = 18, look = 0.75, arm = -85, fore = 85, hand = 0, farm = -4, ffore = 80, fhand = 20, aim = 88, f1x = 75, f1p = 0, f1y = 0, f2x = -63.1, f2p = 0, f2y = 0, fshort = 0, nshort = 0.8, flat = 0, toes = true, view = 2 },
      up = { drop = -6, lean = 14, look = 0.6, arm = -58, fore = 128, hand = 0, farm = 64, ffore = 10, fhand = 0, aim = 54, f1x = 34, f1p = -30, f1y = 46, f2x = -36, f2p = -52, f2y = 30, fshort = 0, nshort = 0.1, flat = 0, swap = true, view = -2 },
      hit = { drop = 40, lean = 26, look = 0.7, arm = 76, fore = 0, hand = 0, farm = 242, ffore = -30, fhand = 0, aim = 58, f1x = -83.4, f1p = 0, f1y = 0, f2x = 78, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
    },
    {      -- stiletto, the other move
      carry = { drop = 21.3, lean = -12, look = 0.7, arm = -71, fore = 0, hand = 0, farm = 97, ffore = 2, fhand = 0, aim = -84, f1x = -66.2, f1p = 0, f1y = 0, f2x = 71.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, view = -2 },
      wind = { drop = 21.3, lean = 18, look = 0.75, arm = -85, fore = 85, hand = 0, farm = -4, ffore = 80, fhand = 20, aim = 88, f1x = 75, f1p = 0, f1y = 0, f2x = -63.1, f2p = 0, f2y = 0, fshort = 0, nshort = 0.8, flat = 0, toes = true, view = 2 },
      back = { drop = 36, lean = 8, look = 0.9, arm = -40, fore = 118, hand = 0, farm = -81, ffore = -75, fhand = 0, aim = 88, f1x = -80.7, f1p = 0, f1y = 0, f2x = 70, f2p = 0, f2y = 0, fshort = 0, nshort = 0.25, flat = 0, toe = true, view = -1 },
      mid = { drop = 36, lean = 14, look = 0.9, arm = 92, fore = 0, hand = 0, farm = -81, ffore = -75, fhand = 0, aim = 90, f1x = -80.7, f1p = 0, f1y = 0, f2x = 70, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      top = { drop = 36, lean = 11, look = 0.9, arm = 112, fore = -8, hand = 0, farm = -81, ffore = -75, fhand = 0, aim = 97, f1x = -80.7, f1p = 0, f1y = 0, f2x = 70, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      low = { drop = 36, lean = 18, look = 0.9, arm = 72, fore = 6, hand = 0, farm = -81, ffore = -75, fhand = 0, aim = 81, f1x = -80.7, f1p = 0, f1y = 0, f2x = 70, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      draw = { drop = 23.8, lean = 8, look = 0.75, arm = -100, fore = 100, hand = 0, farm = -4, ffore = 80, fhand = 20, aim = 88, f1x = 77.1, f1p = 0, f1y = 0, f2x = -67.4, f2p = 0, f2y = 0, fshort = 0, nshort = 0.6, flat = 0, toes = true, view = 2 },
      hit = { drop = 42, lean = 16, look = 0.9, arm = -269, fore = 0, hand = 0, farm = -104, ffore = -40, fhand = 0, aim = 89, f1x = -86, f1p = 0, f1y = 0, f2x = 80, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
    },
    {      -- rapier, the other move
      carry = { drop = 0.6, lean = 0, look = 1, arm = 50, fore = 96, hand = 0, farm = -26, ffore = -52, fhand = 0, aim = 176, f1x = 14.2, f1p = 0, f1y = 0, f2x = -6.2, f2p = 0, f2y = 0, fshort = 0.3, nshort = 0.1, flat = 0, toes = true, view = 2 },
      wind = { drop = 21.3, lean = 18, look = 0.75, arm = -85, fore = 85, hand = 0, farm = -4, ffore = 80, fhand = 20, aim = 88, f1x = 75, f1p = 0, f1y = 0, f2x = -63.1, f2p = 0, f2y = 0, fshort = 0, nshort = 0.8, flat = 0, toes = true, view = 2 },
      hit = { drop = 40, lean = 12, look = 0.9, arm = 91, fore = 0, hand = 0, farm = -100, ffore = -50, fhand = 0, aim = 89, f1x = -84.6, f1p = 0, f1y = 0, f2x = 78, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      again = { drop = 44, lean = 24, look = 0.9, arm = 84, fore = 0, hand = 0, farm = -112, ffore = -24, fhand = 0, aim = 84, f1x = -87, f1p = 0, f1y = 0, f2x = 82, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      stay = { drop = 0.6, lean = -2, look = 1, arm = 50, fore = 96, hand = 0, farm = -26, ffore = -52, fhand = 0, aim = 176, f1x = 14.2, f1p = 0, f1y = 0, f2x = -6.2, f2p = 0, f2y = 0, fshort = 0.3, nshort = 0.1, flat = 0, toes = true, view = 2 },
    },
    {      -- hammer, the other move
      carry = { drop = 16.9, lean = 3, look = -1.5, arm = -60, fore = -2, hand = 0, farm = 69, ffore = 2, fhand = -40, aim = -69, f1x = 66.2, f1p = 0, f1y = 0, f2x = -57.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, round = true, toes = true, open = 1, view = 2 },
      wind = { drop = 19, lean = -6, look = 0.9, arm = -124, fore = -8, hand = 0, farm = 74, ffore = 46, fhand = 0, aim = -136, f1x = -62.1, f1p = 0, f1y = 0, f2x = 68.8, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toe = true, view = -2 },
      low = { drop = 23.8, lean = 10, look = 0.6, arm = 14, fore = 58, hand = 0, farm = -60, ffore = -20, fhand = 0, aim = 74, f1x = 77.3, f1p = 0, f1y = 0, f2x = -67.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toes = true, open = -1, view = 2 },
      hit = { drop = 14.8, lean = -14, look = 0.6, arm = 126, fore = 6, hand = 0, farm = -70, ffore = -20, fhand = 0, aim = 142, f1x = -56.1, f1p = 0, f1y = 0, f2x = 60.8, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, view = -2 },
    },
    {      -- greatsword, the other move
      carry = { drop = 26, lean = 16, look = 1, arm = -46, fore = 8, hand = 0, farm = -60.6, ffore = 0.6, fhand = 0, aim = -64, f1x = 60, f1p = 0, f1y = 0, f2x = -69.5, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, over = true, toes = true, view = 2 },
      roll = { drop = 2, lean = 30, look = 0.2, arm = 126, fore = 4, hand = 0, farm = 116.5, ffore = 63.1, fhand = 0, aim = 150, f1x = 20, f1p = -10, f1y = 62, f2x = -6, f2p = -30, f2y = 54, fshort = 0, nshort = 0, flat = 0, over = true, view = 2 },
      hit = { drop = 30, lean = 22, look = 0.8, arm = -9, fore = 2, hand = 0, farm = -45.8, ffore = 8.9, fhand = 0, aim = 67, f1x = 70, f1p = 0, f1y = 0, f2x = -73.7, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, over = true, toes = true, view = 2 },
    },
    {      -- whip, the other move
      carry = { drop = 14.8, lean = -10, look = 0.7, arm = -128, fore = -8, hand = 0, farm = 84, ffore = 4, fhand = 0, aim = -98, f1x = -55.5, f1p = 0, f1y = 0, f2x = 61.2, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, open = 1, view = -2 },
      wind = { drop = 16.9, lean = -14, look = 0.7, arm = -150, fore = -10, hand = 0, farm = 80, ffore = 10, fhand = 0, aim = -120, f1x = -59.6, f1p = 0, f1y = 0, f2x = 64.4, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, open = 1, view = -2 },
      one = { drop = 26, lean = 14, look = 0.9, arm = -282, fore = 4, hand = 0, farm = -88, ffore = -50, fhand = 0, aim = -280, f1x = -69.7, f1p = 0, f1y = 0, f2x = 62, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      under = { drop = 19, lean = 2, look = 0.7, arm = -434, fore = -6, hand = 0, farm = 66, ffore = 30, fhand = 0, aim = -446, f1x = -61.2, f1p = 0, f1y = 0, f2x = 69.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toe = true, open = 1, view = -2 },
      two = { drop = 20, lean = 2, look = 0.9, arm = -248, fore = 2, hand = 0, farm = -64, ffore = -76, fhand = 0, aim = -256, f1x = -62.6, f1p = 0, f1y = 0, f2x = 58, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, toe = true, view = -1 },
      over = { drop = 12.9, lean = -8, look = -0.4, arm = -188, fore = -10, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = -146, f1x = 57.7, f1p = 0, f1y = 0, f2x = -51.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      hit = { drop = 40, lean = 24, look = 0.6, arm = -298, fore = 4, hand = 0, farm = -88, ffore = -60, fhand = 0, aim = -286, f1x = 66, f1p = 0, f1y = 0, f2x = -83.6, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, swap = true, toes = true, view = 2 },
    },
    {      -- scythe, the other move
      carry = { drop = 36, lean = -3, look = 1, arm = -75, fore = -2, hand = 0, farm = 78, ffore = 102, fhand = 0, aim = -75, f1x = 80, f1p = 0, f1y = 0, f2x = -82.4, f2p = 0, f2y = 0, fshort = 0.5, nshort = 0, flat = 0, toes = true, low = true, view = 2 },
      wind = { drop = 40, lean = -10, look = 1, arm = -84, fore = -4, hand = 0, farm = 78, ffore = 102, fhand = 0, aim = -96, f1x = 84, f1p = 0, f1y = 0, f2x = -86.8, f2p = 0, f2y = 0, fshort = 0.5, nshort = 0, flat = 0, toes = true, low = true, view = 2 },
      top = { drop = 15.8, lean = 2, look = -0.2, arm = -202, fore = -6, hand = 0, farm = 11, ffore = 64, fhand = 0, aim = -184, f1x = 64.3, f1p = 0, f1y = 0, f2x = -55.9, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0, turn = true, swap = true, toes = true, nape = true, view = -2 },
      hit = { drop = 26.3, lean = -8, look = 1, arm = -314, fore = 4, hand = 0, farm = -78, ffore = -92, fhand = 0, aim = -281, f1x = 78.6, f1p = 0, f1y = 0, f2x = -72.3, f2p = 0, f2y = 0, fshort = 0.3, nshort = 0.45, flat = 0.54, toes = true, view = -2 },
    },
    {      -- scythe, the third move
      carry = { drop = 26.3, lean = -8, look = 1, arm = 46, fore = 4, hand = 0, farm = -78, ffore = -92, fhand = 0, aim = 79, f1x = 78.6, f1p = 0, f1y = 0, f2x = -72.3, f2p = 0, f2y = 0, fshort = 0.3, nshort = 0.45, flat = 0.54, toes = true, view = -2 },
      wind = { drop = 30.3, lean = 6, look = 1, arm = 36, fore = 16, hand = 0, farm = -78, ffore = -92, fhand = 0, aim = 80, f1x = 84.8, f1p = 0, f1y = 0, f2x = -75.5, f2p = 0, f2y = 0, fshort = 0.3, nshort = 0.4, flat = 0.56, toes = true, view = -2 },
      mid = { drop = 38, lean = 20, look = 0.9, arm = -20, fore = 0, hand = 0, farm = 70, ffore = 20, fhand = 0, aim = -24, f1x = -82.1, f1p = 0, f1y = 0, f2x = 76, f2p = 0, f2y = 0, fshort = 0, nshort = 0, flat = 0.45, toe = true, view = -1 },
      hit = { drop = 36, lean = -3, look = 1, arm = -75, fore = -2, hand = 0, farm = 78, ffore = 102, fhand = 0, aim = -75, f1x = 80, f1p = 0, f1y = 0, f2x = -82.4, f2p = 0, f2y = 0, fshort = 0.5, nshort = 0, flat = 0, toes = true, low = true, view = 2 },
    },
    {      -- whip, on the motorcycle: lasso
      carry = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      wind = { drop = 37, lean = 0, look = 0.9, arm = 176, fore = -4, hand = 0, farm = 50.4, ffore = 50.6, fhand = 0, aim = 268, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      hit = { drop = 37, lean = 15, look = 0.9, arm = 82, fore = 2, hand = 0, farm = 31.2, ffore = 80.8, fhand = 0, aim = 80, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    },
    {      -- whip, on the motorcycle: back
      carry = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      wind = { drop = 37, lean = 12, look = 0.9, arm = 72, fore = 50, hand = 0, farm = 34.4, ffore = 75.6, fhand = 0, aim = 118, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0.2, flat = 0 },
      hit = { drop = 37, lean = -4, look = 0.2, arm = 268, fore = -4, hand = 0, farm = 57.3, ffore = 39.9, fhand = 0, aim = 266, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0, behind = true },
    },
    {      -- whip, on the motorcycle: low
      carry = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      wind = { drop = 37, lean = 13, look = 0.9, arm = -64, fore = -6, hand = 0, farm = 33.3, ffore = 77.3, fhand = 0, aim = -76, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      hit = { drop = 37, lean = -3, look = 0.9, arm = 122, fore = 2, hand = 0, farm = 55.5, ffore = 42.8, fhand = 0, aim = 114, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    },
    {      -- whip, on the motorcycle: cross
      carry = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      wind = { drop = 37, lean = -3, look = 0.9, arm = 156, fore = 8, hand = 0, farm = 55.5, ffore = 42.8, fhand = 0, aim = 214, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      one = { drop = 37, lean = 17, look = 0.9, arm = 64, fore = 2, hand = 0, farm = 29.2, ffore = 84.2, fhand = 0, aim = 75, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      hit = { drop = 37, lean = 2, look = 0.9, arm = 132, fore = 2, hand = 0, farm = 47.3, ffore = 55.4, fhand = 0, aim = 130, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    },
    {      -- whip, on the motorcycle: drag
      carry = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      wind = { drop = 37, lean = 0, look = 0.9, arm = 160, fore = 6, hand = 0, farm = 50.4, ffore = 50.6, fhand = 0, aim = 222, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      catch = { drop = 37, lean = 16, look = 0.9, arm = 78, fore = 2, hand = 0, farm = 30.2, ffore = 82.5, fhand = 0, aim = 80, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      drag = { drop = 37, lean = 15, look = 0.2, arm = -76, fore = -8, hand = 0, farm = 31.2, ffore = 80.8, fhand = 0, aim = -84, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0, behind = true },
      hit = { drop = 37, lean = 20, look = 0.9, arm = -290, fore = 2, hand = 0, farm = 26.3, ffore = 89, fhand = 0, aim = -286, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
    },
    {      -- whip, on the motorcycle: rear
      carry = { drop = 37, lean = 5, look = 0.4, arm = -63.1, fore = 65.4, hand = 0, farm = 43.1, ffore = 62, fhand = 0, aim = 40, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      wind = { drop = 37, lean = 17, look = 0.9, arm = 88, fore = 10, hand = 0, farm = 29.2, ffore = 84.2, fhand = 0, aim = 74, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0 },
      hit = { drop = 37, lean = 4, look = 0.2, arm = -66, fore = -4, hand = 0, farm = 44.4, ffore = 59.8, fhand = 0, aim = -72, f1x = 68, f1p = 0, f1y = 25, f2x = 73, f2p = 0, f2y = 27, fshort = 0, nshort = 0, flat = 0, behind = true },
    },
}
