"""THE BROODMOTHER (boss): giant spider queen - armoured cephalothorax, eye cluster, fangs, a glowing egg-sac
abdomen and eight jointed legs -> assets/models/mobs/broodmother.glb.  Slots: body, head, sac (glow).
    python3 tools/blender/mobs/build_broodmother.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "chitin": ((0.1, 0.08, 0.1), 0.3, 0.35, 0.0),
    "chitin_hi": ((0.22, 0.17, 0.2), 0.35, 0.3, 0.0),
    "eye_red": ((1.0, 0.15, 0.1), 0.0, 0.2, 4.0),
    "fang": ((0.85, 0.8, 0.65), 0.0, 0.4, 0.0),
    "sac": ((0.55, 1.0, 0.2), 0.0, 0.4, 1.5),
    "hair": ((0.2, 0.15, 0.15), 0.0, 0.9, 0.0),
})


def build():
    reset()
    m = Mob("broodmother")
    P = m.P
    B = "body"
    m.local_blob(B, (1.4, 0.8, 1.3), (0, 1.7, -0.6), "body", seed=1, rough=0.05, seg=24)
    m.local_blob(B, (1.1, 0.35, 1.0), (0, 2.25, -0.6), "chitin_hi", seed=2, rough=0.03)     # carapace plate
    for k in range(5):
        a = math.radians(-70 + k * 35)
        m.spike(B, P(B, (math.sin(a) * 0.6, 2.5, -0.6 + math.cos(a) * 0.3)), P(B, (math.sin(a) * 0.75, 2.95, -0.3 + math.cos(a) * 0.4)),
                0.09, "chitin")
    m.local_blob(B, (0.66, 0.5, 0.6), (0, 1.9, -1.9), "head", seed=3, rough=0.04)
    eyes = [(-0.22, 2.08, 0.13), (0.22, 2.08, 0.13), (-0.11, 2.2, 0.1), (0.11, 2.2, 0.1),
            (-0.36, 1.98, 0.08), (0.36, 1.98, 0.08), (-0.3, 2.22, 0.06), (0.3, 2.22, 0.06)]
    for (x, y, r) in eyes:
        m.ball(B, r, P(B, (x, y, -2.42 + (0.14 - r))), "eye_red", seg=10)
    for s in (-1, 1):                                                                     # chelicerae + fangs
        m.local_blob(B, (0.17, 0.25, 0.17), (s * 0.24, 1.6, -2.3), "chitin_hi", rough=0.03)
        m.horn(B, P(B, (s * 0.24, 1.42, -2.36)), (s * 0.1, -1, -0.3), (-s * 0.6, -0.4, 0.4), 0.5, 0.07, "fang", steps=5, seg=8)
        m.horn(B, P(B, (s * 0.5, 1.5, -2.1)), (s * 0.3, -0.6, -1), (0, -1, 0), 0.7, 0.06, "chitin", steps=5, seg=7)   # pedipalps
    # abdomen: chitin egg sac with glowing veins + spinneret
    m.local_blob(B, (1.8, 1.5, 2.2), (0, 2.0, 1.4), "chitin", seed=4, rough=0.06, seg=28)
    for i in range(5):
        x = (i - 2) * 0.55
        pts = []
        for k in range(9):
            t = k / 8
            z = 1.4 - 2.0 + t * 4.0
            y = 2.0 + 1.5 * math.sqrt(max(0.0, 1 - ((z - 1.4) / 2.2) ** 2 - (x / 1.8) ** 2)) + 0.02
            pts.append(P(B, (x * (1 - 0.15 * abs(t - 0.5)), y, z)))
        for p0, p1 in zip(pts, pts[1:]):
            m.tube(B, p0, p1, 0.07, 0.07, "sac", seg=6)
    for k in range(7):
        a = k * math.tau / 7
        m.local_blob(B, (0.22, 0.18, 0.22), (math.cos(a) * 1.3, 1.3 + math.sin(a * 2) * 0.3, 1.0 + math.sin(a) * 1.4), "sac",
                     rough=0.05)                                                               # eggs bulging
    m.local_blob(B, (0.5, 0.45, 0.45), (0, 1.3, 3.3), "sac", rough=0.04)
    for k in range(10):
        a = k * math.tau / 10
        m.spike(B, P(B, (math.cos(a) * 1.0, 2.0 + math.sin(a) * 0.8, 1.4 - 1.9)), P(B, (math.cos(a) * 1.3, 2.0 + math.sin(a) * 1.0, 1.4 - 2.0)),
                0.04, "hair", seg=4)
    # eight legs: hip pivot (upper segment up/out along local -Z), knee pivot (lower segment down)
    for k in range(8):
        h, kn = "hip%d" % k, "knee%d" % k
        a, b = P(h, (0, 0, 0)), P(kn, (0, 0, 0))
        m.spindle(h, a, b, [(0, 0.17), (0.3, 0.2), (0.8, 0.15), (1, 0.13)], "chitin", seg=10)
        m.local_blob(h, (0.22, 0.2, 0.22), (0, 0, 0), "chitin_hi", rough=0.0)
        for j in range(3):
            t = 0.25 + j * 0.25
            p = a.lerp(b, t)
            m.spike(h, p, p + (P(h, (0, 1, 0)) - P(h)).normalized() * 0.2, 0.025, "hair", seg=4)
        foot = P(kn, (0, -2.85, -0.7))
        mid = P(kn, (0, -1.35, -0.35))
        m.local_blob(kn, (0.15, 0.15, 0.15), (0, 0, 0), "chitin_hi", rough=0.0)
        m.spindle(kn, b, mid, [(0, 0.13), (1, 0.1)], "body", seg=10)
        m.spindle(kn, mid, foot, [(0, 0.1), (0.8, 0.06), (1, 0.03)], "body", seg=10)
        m.spike(kn, foot, P(kn, (0, -3.1, -0.78)), 0.05, "fang", seg=6)
    m.export()


if __name__ == "__main__":
    build()
