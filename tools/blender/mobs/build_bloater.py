"""BLOATER: a waddling, strapped-up sack of rot -> assets/models/mobs/bloater.glb (Detonator inherits it).
The glowing pustules stay the game's own meshes (they pulse).   python3 tools/blender/mobs/build_bloater.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "rot": ((0.25, 0.22, 0.12), 0.0, 0.7, 0.0),
    "vein": ((0.35, 0.08, 0.12), 0.0, 0.4, 0.0),
    "buckle": ((0.6, 0.55, 0.4), 0.8, 0.35, 0.0),
    "eye_amber": ((1.0, 0.9, 0.3), 0.0, 0.3, 2.5),
})


def build():
    reset()
    m = Mob("bloater")
    P = m.P
    B = "belly"
    m.local_blob(B, (0.72, 0.69, 0.65), (0, 0, 0), "body", seed=3, rough=0.07, seg=28)
    m.local_blob(B, (0.4, 0.22, 0.3), (0, -0.5, -0.1), "body", seed=4, rough=0.05)            # sagging gut
    m.local_blob(B, (0.12, 0.05, 0.03), (0.1, -0.2, -0.64), "sinew", rough=0.0)               # navel scar
    # veins crawling over the skin
    for i in range(7):
        a0 = i * math.tau / 7
        pts = []
        for k in range(6):
            a = a0 + k * 0.12 * (1 if i % 2 else -1)
            y = -0.4 + k * 0.15
            r = math.sqrt(max(0.0, 0.73 * 0.73 - y * y)) * 1.0
            pts.append(P(B, (math.cos(a) * r, y, math.sin(a) * r * 0.9)))
        for a, b in zip(pts, pts[1:]):
            m.tube(B, a, b, 0.018, 0.014, "vein", seg=5)
    # leather straps + buckles holding it together, stitched seam
    for y, s in ((-0.22, 1.0), (0.28, 0.93)):
        r = math.sqrt(0.72 * 0.72 - y * y) + 0.02
        n = 26
        pts = [P(B, (math.cos(i * math.tau / n) * r, y, math.sin(i * math.tau / n) * r * 0.92)) for i in range(n + 1)]
        for a, b in zip(pts, pts[1:]):
            m.tube(B, a, b, 0.035, 0.035, "leather", seg=6)
        m.local_box(B, (0.12, 0.1, 0.04), (0.0, y, -r * 0.92 - 0.02), "buckle", bevel=0.01)
    for i in range(6):
        y = -0.1 + i * 0.07
        m.tube(B, P(B, (-0.05, y, -0.69)), P(B, (0.05, y + 0.02, -0.69)), 0.01, 0.01, "sinew", seg=4)
    m.tube(B, P(B, (0, -0.16, -0.7)), P(B, (0, 0.33, -0.66)), 0.012, 0.012, "sinew", seg=4)
    m.local_blob(B, (0.3, 0.12, 0.26), (0, 0.6, 0.0), "rot", seed=6)                         # hunched upper back
    # small head with a sewn mouth and amber eyes
    H = "head"
    m.local_blob(H, (0.2, 0.2, 0.2), (0, 0.18, 0), "head", seed=7, rough=0.05)
    m.local_blob(H, (0.1, 0.035, 0.04), (0, 0.11, -0.18), "vein", rough=0.0)
    for x in (-0.06, -0.02, 0.02, 0.06):
        m.tube(H, P(H, (x, 0.08, -0.2)), P(H, (x, 0.14, -0.2)), 0.007, 0.007, "sinew", seg=4)
    for x in (-1, 1):
        m.ball(H, 0.032, P(H, (x * 0.07, 0.23, -0.17)), "eye_amber", seg=8)
        m.local_blob(H, (0.06, 0.04, 0.04), (x * 0.18, 0.2, 0.0), "body", rough=0.08)      # swollen cheeks

    def limbs(side, s):
        sh, el = "shoulder" + s, "elbow" + s
        m.local_blob(sh, (0.12, 0.1, 0.12), (0, -0.02, 0), "body", seed=8)
        m.limb(sh, el, 0.09, 0.075, "body", seg=10, bulge=0.025)
        m.spindle(el, P(el, (0, 0, 0)), P(el, (0, -0.28, -0.02)), [(0, 0.07), (1, 0.06)], "rot", seg=10)
        m.local_blob(el, (0.08, 0.07, 0.07), (0, -0.32, -0.02), "rot", seed=9)
        for i in range(3):
            x = (i - 1) * 0.04
            m.spike(el, P(el, (x, -0.36, -0.06)), P(el, (x * 1.3, -0.44, -0.1)), 0.02, "bone_dark")
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.14, 0.11, "body", a_off=(0, 0.04, 0), seg=12, bulge=0.03)
        m.limb(kn, ft, 0.11, 0.1, "rot", seg=10)
        m.local_blob(ft, (0.13, 0.06, 0.18), (0, 0.04, -0.05), "rot", seed=10)
        for i in range(3):
            m.local_blob(ft, (0.035, 0.03, 0.04), ((i - 1) * 0.07, 0.03, -0.22), "bone_dark", rough=0.0)
    m.mirror(limbs)
    m.export()


if __name__ == "__main__":
    build()
