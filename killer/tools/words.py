# words.py: HE COUNTS IN FRENCH. Un, Deux, Trois, Quatre, Cinq, Six, Sept, Huit, Neuf: white letters on a black strip, one picture for each word. My own letters, drawn
# pixel by pixel below: ten pixels tall (seven for the small ones), all their strokes two pixels wide, so that they can still be read on a phone. The strip is a stroke of his black ink with torn ends.
# They are things of the panel (buttons/word1.png ... word9.png). And two words on a black pane in a thin golden frame: CLEAR_ on THE LITTLE SCREEN OF HIS GOLDEN HANDLE (clear.png, a picture in the
# world), PRESCRIPT_ at the top of the screen (buttons/news.png)
#   python words.py <textures folder> [sheet.png]
import os, sys
import numpy as np
from PIL import Image

WORDS = ["Un", "Deux", "Trois", "Quatre", "Cinq", "Six", "Sept", "Huit", "Neuf"]
FINE = 4                                                    # one pixel of a letter = so many pixels of the picture
TOP, BOTTOM, SIDE, GAP = 4, 4, 14, 2                        # black above, below and beside the word; between two letters
WHITE, BLACK = (255, 255, 255), (7, 8, 10)
# every letter: its rows from the top of the capitals downwards ("/" = the next row). Ten rows reach the line it stands on, what is below hangs down
L = {
    "U": "##....##/##....##/##....##/##....##/##....##/##....##/##....##/##....##/.######./..####..",
    "N": "##....##/###...##/###...##/####..##/##.##.##/##.##.##/##..####/##...###/##...###/##....##",
    "D": "######../#######./##...###/##....##/##....##/##....##/##....##/##...###/#######./######..",
    "T": "########/########/...##.../...##.../...##.../...##.../...##.../...##.../...##.../...##...",
    "Q": "..####../.######./##....##/##....##/##....##/##....##/##.##.##/##..####/.######./..###.##",
    "C": "..####../.######./##....##/##....../##....../##....../##....../##....##/.######./..####..",
    "S": "..####../.######./##....##/###...../.#####../..#####./.....###/##....##/.######./..####..",
    "H": "##....##/##....##/##....##/##....##/########/########/##....##/##....##/##....##/##....##",
    "n": "......./......./......./##.###./#######/###..##/##...##/##...##/##...##/##...##",
    "e": "......./......./......./.#####./##...##/##...##/#######/##...../##...##/.#####.",
    "u": "......./......./......./##...##/##...##/##...##/##...##/##..###/#######/.###.##",
    "x": "......./......./......./##...##/##...##/.##.##./..###../.##.##./##...##/##...##",
    "r": "...../...../...../##.##/#####/###../##.../##.../##.../##...",
    "o": "......./......./......./.#####./##...##/##...##/##...##/##...##/##...##/.#####.",
    "i": "##/##/../##/##/##/##/##/##/##",
    "s": "....../....../....../.####./##..##/###.../.####./...###/##..##/.####.",
    "a": "......./......./......./.#####./.....##/.######/##...##/##...##/##..###/.###.##",
    "t": "...../.##../.##../#####/.##../.##../.##../.##../.##.#/..###",
    "q": "......./......./......./.###.##/##..###/##...##/##...##/##...##/##..###/.###.##/.....##/.....##/.....##",
    "p": "......./......./......./##.###./###..##/##...##/##...##/##...##/###..##/##.###./##...../##...../##.....",
    "f": "..###/.##../.##../#####/.##../.##../.##../.##../.##../.##..",
    "L": "##..../##..../##..../##..../##..../##..../##..../##..../######/######",
    "E": "######/######/##..../##..../#####./#####./##..../##..../######/######",
    "A": "...##.../..####../.##..##./##....##/##....##/########/########/##....##/##....##/##....##",
    "R": "######../#######./##...###/##....##/##...###/#######./######../##..##../##...##./##....##",
    "M": "##......##/###....###/####..####/##.####.##/##..##..##/##......##/##......##/##......##/##......##/##......##",
    "I": "##/##/##/##/##/##/##/##/##/##",
    "P": "######../#######./##...###/##....##/##...###/#######./######../##....../##....../##......",
    "O": "..####../.######./##....##/##....##/##....##/##....##/##....##/##....##/.######./..####..",
    "_": "....../....../....../....../....../....../....../....../######/######",
}
CAP = 10


def letters(word):
    """the word as a field of pixels (True = white): 13 rows, the last three hang below the line"""
    G = []
    for k, ch in enumerate(word):
        R = L[ch].split("/"); w = len(R[0]); assert all(len(r) == w for r in R), ch; g = np.zeros((CAP + 3, w), bool)
        for y, r in enumerate(R): g[y] = [c == "#" for c in r]
        if k: G.append(np.zeros((CAP + 3, GAP - (1 if ch in "tf" or word[k - 1] == "r" else 0)), bool))        # (open letters move a little closer)
        G.append(g)
    return np.concatenate(G, 1)


def strip(word, wide=None):
    """the picture of one word, small: every pixel is one pixel of a letter. wide: the strip is so wide (all nine have the same one, then it stands still while he counts on)"""
    w = letters(word); W = wide or w.shape[1] + 2 * SIDE; H = TOP + CAP + BOTTOM; A = np.zeros((H, W, 4), np.uint8)
    # its ends: a brush stroke that begins and ends dry: a few hairs reach further than the others, and some of them leave thin gaps
    left, right = [8, 5, 4, 4, 1, 0, 0, 3, 6, 2, 0, 0, 1, 4, 3, 3, 6, 9], [10, 7, 3, 2, 2, 5, 1, 0, 0, 0, 4, 2, 1, 1, 0, 5, 6, 8]
    for y in range(H): A[y, left[y]:W - right[y]] = BLACK + (255,)
    for y, x, n in ((4, 5, 4), (9, 6, 5), (12, 3, 5), (14, 7, 3)): A[y, x:x + n] = 0
    for y, x, n in ((3, 5, 5), (6, 4, 4), (11, 7, 4), (13, 3, 6)): A[y, W - x - n:W - x] = 0
    x0 = (W - w.shape[1]) // 2; ys, xs = np.nonzero(w); A[TOP + ys, x0 + xs] = WHITE + (255,)
    return A


GOLD, GOLD_DARK = (255, 208, 92), (150, 104, 30)


def pane(word):
    """the little screen of the golden handle: a black pane in a thin golden frame, the word on it (its last letter, the _, is golden: there the next one would come)"""
    w = letters(word); W, H = w.shape[1] + 16, 20; A = np.zeros((H, W, 4), np.uint8)
    A[0:H, 0:W] = GOLD_DARK + (255,); A[0:H - 1, 0:W] = GOLD + (255,); A[1:H - 1, 1:W - 1] = BLACK + (255,)
    for y, x in ((0, 0), (0, W - 1), (H - 1, 0), (H - 1, W - 1)): A[y, x] = 0         # (its corners are cut off)
    ys, xs = np.nonzero(w); A[5 + ys, 8 + xs] = WHITE + (255,)
    k = w.shape[1] - 6; on = xs >= k; A[5 + ys[on], 8 + xs[on]] = GOLD + (255,)
    return A


def pictures(save, same=True):
    wide = max(letters(w).shape[1] for w in WORDS) + 2 * SIDE if same else None
    for n, w in enumerate(WORDS, 1): save("buttons/word%d" % n, Image.fromarray(strip(w, wide)).resize(((wide or strip(w).shape[1]) * FINE, (TOP + CAP + BOTTOM) * FINE), Image.NEAREST))
    for n, w in (("clear", "CLEAR_"), ("buttons/news", "PRESCRIPT_")): a = pane(w); save(n, Image.fromarray(a).resize((a.shape[1] * FINE, a.shape[0] * FINE), Image.NEAREST))


if __name__ == "__main__":
    out = sys.argv[1]; P = {}
    def save(name, im): im.save(os.path.join(out, name + ".png")); P[name] = im
    pictures(save); print({k: v.size for k, v in P.items()})
    if len(sys.argv) > 2:
        w, h = P["buttons/word1"].size; o = Image.new("RGB", (3 * (w + 24) + 24, 3 * (h + 24) + 150), (125, 123, 118))
        for i, n in enumerate(("clear", "buttons/news")): im = P[n]; o.paste(im, (24 + i * 420, 3 * (h + 24) + 24), im)
        for i in range(9): im = P["buttons/word%d" % (i + 1)]; o.paste(im, (24 + i % 3 * (w + 24), 24 + i // 3 * (h + 24)), im)
        o.save(sys.argv[2])
