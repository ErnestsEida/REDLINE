"""LEAPER: crouched raptor-lizard with sickle claws and a whip tail -> assets/models/mobs/leaper.glb
(Stalker inherits it).   python3 tools/blender/mobs/build_leaper.py"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "scale_dark": ((0.12, 0.13, 0.08), 0.1, 0.45, 0.0),
    "claw": ((0.9, 0.88, 0.75), 0.0, 0.4, 0.0),
    "eye_yellow": ((1.0, 0.9, 0.2), 0.0, 0.3, 3.5),
    "mouth": ((0.35, 0.05, 0.06), 0.0, 0.4, 0.0),
    "belly": ((0.45, 0.42, 0.3), 0.0, 0.6, 0.0),
})


def build():
    reset()
    m = Mob("leaper")
    P = m.P
    m.local_blob("pelvis", (0.17, 0.12, 0.16), (0, 0, 0.02), "body", seed=1)
    m.spindle("spine", P("spine", (0, -0.03, 0)), P("spine", (0, 0.2, 0)), [(0, 0.15), (1, 0.17)], "body", seg=12, flat=1.15)
    m.spindle("chest", P("chest", (0, -0.02, 0.0)), P("chest", (0, 0.42, 0.0)),
              [(0, 0.17), (0.4, 0.21), (0.8, 0.19), (1, 0.12)], "body", seg=14, flat=1.15, rough=0.04)
    m.local_blob("chest", (0.12, 0.17, 0.08), (0, 0.18, -0.12), "belly", seed=2, rough=0.02)   # pale belly
    for i in range(6):                                                                         # back plates
        y = 0.04 + i * 0.075
        m.local_blob("chest", (0.09 - i * 0.006, 0.035, 0.06), (0, y, 0.17), "scale_dark", seed=3 + i, rough=0.02)
        m.spike("chest", P("chest", (0, y, 0.19)), P("chest", (0, y - 0.05, 0.31 - i * 0.012)), 0.03, "scale_dark")
    # neck + reptile head with a long snout
    m.limb("neck", "head", 0.09, 0.08, "body", b_off=(0, 0.06, 0.02), seg=10)
    m.spindle("head", P("head", (0, 0.2, 0.08)), P("head", (0, 0.16, -0.3)),
              [(0, 0.13), (0.4, 0.13), (0.8, 0.08), (1, 0.05)], "head", seg=12, flat=1.05)
    for x in (-1, 1):
        m.local_blob("head", (0.04, 0.03, 0.035), (x * 0.085, 0.27, -0.12), "eye_yellow", rough=0.0, seg=10)
        m.local_blob("head", (0.05, 0.02, 0.05), (x * 0.08, 0.3, -0.11), "scale_dark", rough=0.0)   # brow
        m.horn("head", P("head", (x * 0.07, 0.28, 0.05)), m.D("head", (x * 0.3, 0.3, 1)), m.D("head", (x * 0.2, 0.8, 0.6)),
               0.18, 0.03, "scale_dark", steps=4, seg=6)
    for i in range(7):
        z = -0.27 + i * 0.045
        for x in (-1, 1):
            m.spike("head", P("head", (x * (0.04 + i * 0.006), 0.11, z)), P("head", (x * (0.04 + i * 0.006), 0.06, z)),
                    0.01, "claw", seg=4)
    # jaw
    m.spindle("jaw", P("jaw", (0, -0.02, 0.04)), P("jaw", (0, -0.03, -0.22)), [(0, 0.08), (1, 0.035)], "scale_dark",
              seg=10, flat=1.2)
    m.local_blob("jaw", (0.06, 0.01, 0.1), (0, 0.0, -0.08), "mouth", rough=0.0)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.07, 0.07, 0.07), (0, 0, 0), "body", seed=7)
        m.limb(sh, el, 0.06, 0.045, "body", bulge=0.015, seg=10)
        m.limb(el, ha, 0.045, 0.035, "body", seg=10)
        m.local_blob(ha, (0.05, 0.045, 0.045), (0, -0.04, 0), "scale_dark", seed=8)
        for i in range(3):
            x = (i - 1) * 0.04
            m.horn(ha, P(ha, (x, -0.07, -0.03)), m.D(ha, (0, -0.5, -1)), m.D(ha, (0, -1, 0.3)), 0.2 + (0.06 if i == 1 else 0),
                   0.018, "claw", steps=5, seg=6)
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.1, 0.06, "body", a_off=(0, 0.03, 0), bulge=0.035, seg=12)
        m.spindle(kn, P(kn, (0, 0, 0)), P(kn, (0, -0.17, 0.09)), [(0, 0.06), (1, 0.04)], "body", seg=8)
        m.spindle(kn, P(kn, (0, -0.17, 0.09)), P(ft, (0, 0.06, 0.02)), [(0, 0.04), (1, 0.032)], "scale_dark", seg=8)
        m.local_blob(ft, (0.055, 0.04, 0.1), (0, 0.04, -0.05), "scale_dark", seed=9)
        for i in range(3):
            x = (i - 1) * 0.04
            m.horn(ft, P(ft, (x, 0.03, -0.13)), (0, 0, -1), (0, -1, -0.2), 0.08, 0.016, "claw", steps=3, seg=5)
        m.horn(ft, P(ft, (0, 0.07, -0.05)), (0, 1, -0.6), (0, 0.2, -1), 0.14, 0.022, "claw", steps=4, seg=5)  # sickle
    m.mirror(leg)
    # tail (two pivots)
    m.spindle("tail", P("tail", (0, 0.03, 0)), P("tail2", (0, 0.02, 0)), [(0, 0.08), (1, 0.055)], "body", seg=10)
    m.spindle("tail2", P("tail2", (0, 0.02, 0)), P("tail2", (0, -0.42, 0)), [(0, 0.055), (0.7, 0.03), (1, 0.008)],
              "scale_dark", seg=8)
    for i in range(4):
        m.spike("tail", P("tail", (0, -0.08 - i * 0.1, -0.05)), P("tail", (0, -0.1 - i * 0.1, -0.13)), 0.022, "scale_dark")
    m.export()


if __name__ == "__main__":
    build()
