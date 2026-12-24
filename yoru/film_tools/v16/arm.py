# how far his hand swings in the walk: arm.py (CHIP=...)  -> the hand against his hip, forwards and back, in pixels of his picture and in cm
exec(open('yoru/world.py').read())
start(); secs(2.5); stick(1.0); secs(1.5)
import math
xs, P = [], []
for _ in range(int(4 * FPS)):
    frame(); s = snap(); d = {q[0]: q for q in s}; h = next((q for q in s if q[0] in ("hand", "handC", "handF")), None); b = next((q for q in s if q[0] == "body"), None)
    if h and b: xs.append((h[1] - b[1]) / .0084); P.append(St()["A"]["x"])
print(os.environ.get("CHIP", "")[-28:], "| hand from %.1f to %.1f px = %.1f px = %.0f cm | speed %.2f m/s | errors" % (min(xs), max(xs), max(xs) - min(xs), (max(xs) - min(xs)) * .84, (P[-1] - P[0]) / 4), errors()[:1])
