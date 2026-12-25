# simple weapons and machines of my own for the clip, drawn pixel by pixel (1 pixel = 1/51.1 m, as in the game). art(name) -> picture
from PIL import Image, ImageDraw
def art(name):
    S = {'rifle': (48, 15), 'pistol': (17, 11), 'minigun': (60, 19), 'chip': (20, 20), 'sound': (17, 17), 'knife': (23, 5)}[name]
    im = Image.new('RGBA', S, (0, 0, 0, 0)); d = ImageDraw.Draw(im); R = lambda x0, y0, x1, y1, c: d.rectangle((x0, y0, x1, y1), fill=c + (255,))
    K, G, L, B, W = (38, 40, 46), (66, 70, 78), (104, 110, 120), (112, 74, 42), (146, 100, 58)
    if name == 'rifle': R(0, 4, 11, 9, B); R(0, 4, 11, 5, W); R(12, 3, 30, 8, G); R(12, 3, 30, 4, L); R(31, 4, 40, 7, B); R(41, 5, 47, 6, K); R(17, 9, 20, 14, K); R(24, 9, 27, 14, K); R(25, 12, 28, 14, K); R(18, 1, 25, 2, K); R(45, 3, 46, 4, K)
    if name == 'pistol': R(1, 1, 16, 5, G); R(1, 1, 16, 2, L); R(2, 6, 6, 10, B); R(7, 6, 9, 7, K); R(15, 0, 16, 0, K)
    if name == 'minigun': R(0, 5, 20, 15, G); R(0, 5, 20, 7, L); R(21, 6, 56, 8, K); R(21, 10, 56, 12, K); R(21, 14, 56, 15, K); R(54, 5, 59, 16, G); R(6, 0, 16, 2, K); R(6, 2, 7, 5, K); R(15, 2, 16, 5, K); R(8, 16, 13, 18, B)
    if name == 'chip': [R(x, y, x + 1, y + 1, (190, 160, 70)) for x in (3, 7, 11, 15) for y in (0, 18)]; R(1, 2, 18, 17, (34, 92, 62)); R(1, 2, 18, 3, (58, 128, 88)); R(6, 6, 13, 13, K); R(7, 7, 9, 8, L)
    if name == 'sound': R(0, 0, 16, 16, K); R(1, 1, 15, 2, G); d.ellipse((3, 4, 13, 14), fill=L + (255,)); d.ellipse((6, 7, 10, 11), fill=K + (255,))
    if name == 'knife': R(0, 1, 7, 4, B); R(8, 1, 21, 3, (176, 184, 194)); R(8, 1, 21, 1, (214, 220, 228)); R(22, 2, 22, 3, (176, 184, 194))
    return im
