"""MORTAR: hunched heavy grenadier with a mortar tube strapped to its back
-> assets/models/mobs/mortar.glb (Siege Mortar inherits it).   python3 tools/blender/mobs/build_mortar.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "gunmetal": ((0.3, 0.31, 0.34), 0.7, 0.4, 0.0),
    "shellbrass": ((0.6, 0.45, 0.15), 0.8, 0.35, 0.0),
    "canvas": ((0.3, 0.27, 0.2), 0.0, 0.85, 0.0),
    "goggle": ((1.0, 0.6, 0.2), 0.0, 0.2, 0.0),
})


def build():
    reset()
    m = Mob("mortar")
    P = m.P
    m.local_blob("pelvis", (0.3, 0.15, 0.24), (0, 0, 0), "canvas", seed=1)
    m.local_box("pelvis", (0.66, 0.08, 0.5), (0, 0.06, 0), "leather", bevel=0.02)
    m.local_cyl("pelvis", 0.16, 0.32, (0.4, 0.0, 0.1), "gunmetal", axis="y", seg=16)       # shell drum
    for y in (-0.12, 0.12):
        m.local_cyl("pelvis", 0.17, 0.03, (0.4, y, 0.1), "iron_dark", axis="y", seg=16)
    m.spindle("spine", P("spine", (0, -0.05, 0)), P("spine", (0, 0.28, 0)), [(0, 0.27), (1, 0.29)], "body", seg=14, flat=1.3)
    m.spindle("chest", P("chest", (0, -0.03, 0)), P("chest", (0, 0.58, 0.02)), [(0, 0.3), (0.5, 0.36), (0.9, 0.33), (1, 0.24)],
              "body", seg=18, flat=1.35, rough=0.03)
    # bandolier of shells across the chest
    for i in range(9):
        t = i / 8
        p = P("chest", (-0.38 + t * 0.76, 0.08 + t * 0.44, -0.3 - math.sin(t * math.pi) * 0.04))
        m.tube("chest", p, p + m.D("chest", (0, 0.1, -0.03)) * 0.12, 0.028, 0.024, "shellbrass", seg=8)
    m.tube("chest", P("chest", (-0.42, 0.04, -0.27)), P("chest", (0.42, 0.56, -0.27)), 0.035, 0.035, "leather", seg=6)
    m.local_box("chest", (0.95, 0.12, 0.6), (0, 0.15, 0), "shellbrass", bevel=0.02)            # ammo belt
    m.local_box("chest", (0.72, 0.52, 0.16), (0, 0.3, 0.33), "gunmetal", bevel=0.03)            # back frame
    for x in (-0.25, 0.25):
        m.tube("chest", P("chest", (x, 0.55, -0.15)), P("chest", (x, 0.55, 0.3)), 0.03, 0.03, "leather", seg=6)
    # gas-mask head: goggles (head slot glow), filter snout, hood
    H = "head"
    m.local_blob(H, (0.17, 0.18, 0.18), (0, 0.18, 0), "iron_dark", seed=2, rough=0.02)
    m.local_blob(H, (0.19, 0.12, 0.19), (0, 0.27, 0.02), "canvas", seed=3, rough=0.03)
    for x in (-1, 1):
        m.local_cyl(H, 0.055, 0.04, (x * 0.07, 0.22, -0.16), "gunmetal", axis="z", seg=14)
        m.local_cyl(H, 0.045, 0.02, (x * 0.07, 0.22, -0.18), "head", axis="z", seg=14)
    m.local_cyl(H, 0.065, 0.14, (0, 0.1, -0.2), "gunmetal", axis="z", seg=14)
    for k in range(3):
        m.local_cyl(H, 0.072, 0.015, (0, 0.1, -0.15 - k * 0.04), "iron_dark", axis="z", seg=14)
    m.tube(H, P(H, (0, 0.06, -0.24)), P("chest", (0.2, 0.4, -0.3)), 0.025, 0.025, "iron_dark", seg=6)   # breathing hose

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.17, 0.12, 0.17), (0, 0.06, 0), "gunmetal", seed=4, rough=0.0)
        m.limb(sh, el, 0.12, 0.1, "body", seg=12, bulge=0.03)
        m.limb(el, ha, 0.1, 0.09, "body", seg=12)
        m.local_cyl(el, 0.11, 0.18, (0, -0.15, 0), "leather", axis="y", seg=12)
        m.local_blob(ha, (0.1, 0.09, 0.09), (0, -0.06, 0), "leather", seed=5)
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.14, 0.11, "canvas", a_off=(0, 0.03, 0), seg=12, bulge=0.02)
        m.limb(kn, ft, 0.11, 0.1, "canvas", seg=12, b_off=(0, 0.1, 0))
        m.local_blob(kn, (0.1, 0.09, 0.08), (0, 0, -0.06), "gunmetal", rough=0.0)
        m.local_box(kn, (0.2, 0.22, 0.22), (0, -0.32, 0), "leather", bevel=0.03)
        m.local_box(ft, (0.2, 0.12, 0.34), (0, 0.06, -0.06), "leather", bevel=0.03)
    m.mirror(leg)
    # mortar tube (local +Y = up the tube), mount, muzzle ring, glowing muzzle (head slot)
    B = "barrel"
    m.local_cyl(B, 0.2, 0.22, (0, 0, 0), "iron_dark", axis="y", seg=18)
    m.local_cyl(B, 0.16, 1.25, (0, 0.62, 0), "gunmetal", axis="y", seg=20)
    for y in (0.3, 0.7):
        m.local_cyl(B, 0.18, 0.06, (0, y, 0), "iron_dark", axis="y", seg=20)
    m.torus(B, 0.2, 0.045, P(B, (0, 1.2, 0)), "iron_dark", axis="y", seg=20, seg_minor=8) if False else \
        m.local_cyl(B, 0.22, 0.1, (0, 1.2, 0), "iron_dark", axis="y", seg=20)
    m.local_blob(B, (0.13, 0.04, 0.13), (0, 1.25, 0), "head", rough=0.0, seg=16)
    for k in range(3):                                                                 # bipod-style braces
        a = k * math.tau / 3
        m.tube(B, P(B, (math.cos(a) * 0.15, 0.4, math.sin(a) * 0.15)), P(B, (math.cos(a) * 0.22, 0.02, math.sin(a) * 0.22)),
               0.02, 0.02, "iron_dark", seg=6)
    m.export()


if __name__ == "__main__":
    build()
