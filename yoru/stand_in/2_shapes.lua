-- made by tools/cut_parts.py: the size of every picture and where its joints are (in picture pixels, from its left top corner)
local SHAPE = {
    head = { w = 26, h = 34, at = { 12.5, 29 } },
    body = { w = 36, h = 64, at = { 17, 56 }, to = { 14, 17 } },
    uarm = { w = 17, h = 42, at = { 8, 7 }, to = { 9, 34 } },
    hand = { w = 23, h = 49, at = { 11, -3 }, to = { 14, 38 } },
    shin = { w = 12, h = 59, at = { 6, 2 }, to = { 5.5, 53 } },
    foot = { w = 26, h = 15, at = { 6.5, 4 }, to = { 23, 13 } },
    sword = { w = 150, h = 16, at = { 21.71, 8 }, to = { 149, 8 }, guard = { 38.06, 8 } },
    hilt = { w = 44, h = 16, at = { 38.06, 8 }, to = { 4, 8 } },
    scabbard = { w = 118, h = 16, at = { 2, 8 }, to = { 113, 8 } },
    coat = { strips = 4, links = 5, w = 24, h = 34, lap = 3, reach = 2.5, wide = { 5.5, 7.18, 8.88, 10.25, 10.96, 10.88 }, joints = {
        { -12.75, 8 }, { -17.7, -11.2 }, { -22.74, -30.4 }, { -27.78, -49.6 }, { -33.13, -68.8 }, { -34.53, -88 },
        { -7.25, 8 }, { -11.01, -12.4 }, { -14.84, -32.8 }, { -18.82, -53.2 }, { -23.45, -73.6 }, { -23.62, -94 },
        { -1.75, 8 }, { -4.14, -13.6 }, { -6.57, -35.2 }, { -9.56, -56.8 }, { -12.58, -78.4 }, { -12.75, -100 },
        { 3.75, 8 }, { 2.91, -14.7 }, { 2.06, -37.4 }, { 0.05, -60.1 }, { -1.65, -82.8 }, { -1.91, -105.5 },
    } },
    pant = { strips = 2, links = 4, w = 26, h = 38, lap = 3, reach = 2.5, wide = { 11.05, 11.77, 13.18, 14.92, 15.96 }, joints = {
        { -1.57, 6 }, { -2.5, -21 }, { -3.81, -48 }, { -5.38, -75 }, { -6.94, -102 },
        { 9.48, 6 }, { 9.27, -21 }, { 9.38, -48 }, { 9.54, -75 }, { 9.02, -102 },
    } },
    sleeve = { strips = 2, links = 3, w = 18, h = 22, lap = 3, reach = 2.5, wide = { 7.38, 8.08, 8.77, 9.47 }, joints = {
        { -6.08, 12 }, { -7.12, 1.17 }, { -8.16, -9.67 }, { -9.2, -20.5 },
        { 1.31, 12 }, { 0.96, 1.17 }, { 0.61, -9.67 }, { 0.27, -20.5 },
    } },
    veil = { strips = 1, links = 3, w = 20, h = 16, lap = 2.5, reach = 2.5, wide = { 11.92, 11.47, 11.03, 10.58 }, joints = {
        { 7.54, 71 }, { 7.76, 65.33 }, { 7.99, 59.67 }, { 8.21, 54 },
    } },
    guard_at = { 16.5, 12.5 },      -- the guard of the sword in the scabbard, from the hip (forward, up)
    handle_up = 49.76, sheath_down = 40.13,      -- how steep the handle and the scabbard are (degrees)
    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)
    rest = { hip = 115, knee = { -2, -54 }, ankle = { -2.5, -105 }, toe = { 14, -114 }, shoulder = { -3, 39 }, elbow = { -2, 12 }, grip = { 1, -29 }, neck = { 0.5, 52 } },
}
