"""HUSK: hunched, gaunt ghoul with long bone claws -> assets/models/mobs/husk.glb
    python3 tools/blender/mobs/build_husk.py
Ghoul / Ravager inherit it (recoloured through the body / head slots)."""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset  # noqa: E402


def build():
    reset()
    m = Mob("husk")
    P = m.P
    # ---- pelvis + rags
    m.local_blob("pelvis", (0.2, 0.11, 0.14), (0, 0.0, 0), "skin_dark", seed=2)
    for i, x in enumerate((-0.13, -0.04, 0.05, 0.13)):
        m.blade("pelvis", P("pelvis", (x, -0.02, -0.12)), P("pelvis", (x * 1.2, -0.3 - 0.05 * (i % 2), -0.15)),
                0.09, 0.015, "cloth", hint=(0, 0, -1), taper=0.5)
        m.blade("pelvis", P("pelvis", (x, -0.02, 0.12)), P("pelvis", (x * 1.2, -0.26 - 0.06 * (i % 2), 0.15)),
                0.09, 0.015, "cloth", hint=(0, 0, 1), taper=0.5)
    # ---- gaunt waist + vertebrae
    m.spindle("spine", P("spine", (0, -0.02, 0)), P("spine", (0, 0.22, 0)),
              [(0, 0.15), (0.5, 0.12), (1, 0.16)], "body", seg=14, flat=1.25)
    for i in range(3):
        m.local_blob("spine", (0.035, 0.03, 0.04), (0, 0.04 + i * 0.07, 0.12), "bone", seed=i)
    # ---- ribcage chest (body skin stretched over bone ribs)
    m.spindle("chest", P("chest", (0, -0.02, 0.0)), P("chest", (0, 0.44, 0.02)),
              [(0, 0.17), (0.35, 0.22), (0.75, 0.24), (1, 0.17)], "body", seg=16, flat=1.2, rough=0.05)
    for i in range(4):
        y = 0.12 + i * 0.075
        rw, rd = 0.27 - i * 0.008, 0.2
        pts = [P("chest", (math.sin(a) * rw, y - math.cos(a) * 0.02, -math.cos(a) * rd))
               for a in [math.radians(t) for t in range(-115, 116, 23)]]
        for a, b in zip(pts, pts[1:]):
            m.tube("chest", a, b, 0.016, 0.016, "bone", seg=6)
    m.local_blob("chest", (0.07, 0.11, 0.03), (0, 0.24, -0.2), "gore", seed=4)        # torn sternum
    for i in range(4):                                                                   # spine ridge
        m.spike("chest", P("chest", (0, 0.08 + i * 0.1, 0.19)), P("chest", (0, 0.12 + i * 0.1, 0.29)), 0.035, "bone")
    m.local_blob("chest", (0.13, 0.08, 0.13), (0.0, 0.42, 0.03), "body", seed=7)        # hunched shoulders
    # ---- neck
    m.limb("neck", "head", 0.06, 0.055, "sinew", a_off=(0, -0.02, 0), b_off=(0, 0.04, 0.02), seg=8)
    # ---- skull head (head slot so it glows on wind-up)
    m.local_blob("head", (0.17, 0.17, 0.21), (0, 0.2, 0.02), "head", seed=3, rough=0.04)
    m.local_blob("head", (0.18, 0.05, 0.07), (0, 0.27, -0.15), "bone", seed=5, rough=0.02)   # brow ridge
    for x in (-0.07, 0.07):
        m.local_blob("head", (0.05, 0.035, 0.03), (x, 0.235, -0.18), "skin_dark", rough=0.0)  # socket
        m.ball("head", 0.03, P("head", (x, 0.235, -0.19)), "eye", seg=8)
    m.local_blob("head", (0.035, 0.025, 0.02), (0, 0.17, -0.205), "skin_dark", rough=0.0)    # nose hole
    for i in range(6):
        x = -0.1 + i * 0.04
        m.spike("head", P("head", (x, 0.13, -0.18 + abs(x) * 0.35)), P("head", (x, 0.07, -0.19 + abs(x) * 0.35)),
                0.014, "bone", seg=5)
    # ---- jaw (opens on wind-up)
    m.local_blob("jaw", (0.12, 0.04, 0.13), (0, -0.03, -0.08), "head", seed=6, rough=0.03)
    for i in range(5):
        x = -0.08 + i * 0.04
        m.spike("jaw", P("jaw", (x, -0.01, -0.17 + abs(x) * 0.4)), P("jaw", (x, 0.06, -0.18 + abs(x) * 0.4)),
                0.013, "bone", seg=5)

    # ---- long arms + bone claws
    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.075, 0.07, 0.075), (0, 0, 0), "skin_dark", seed=8)
        m.limb(sh, el, 0.055, 0.04, "body", bulge=0.012, seg=10)
        m.limb(el, ha, 0.042, 0.03, "body", bulge=0.006, seg=10)
        m.spike(el, m.P(el, (0, -0.02, 0.03)), m.P(el, (0, 0.02, 0.13)), 0.025, "bone")
        m.local_blob(ha, (0.05, 0.05, 0.035), (0, -0.04, 0), "skin_dark", seed=9)
        for i in range(3):
            x = (i - 1) * 0.035
            base = m.P(ha, (x, -0.07, -0.01))
            m.horn(ha, base, m.D(ha, (x * 0.6, -1, -0.15)), m.D(ha, (0, -0.4, -1)), 0.24, 0.014, "bone", steps=5, seg=6)
    m.mirror(arm)

    # ---- digitigrade legs
    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.075, 0.05, "body", a_off=(0, 0.02, 0), bulge=0.02, seg=10)
        m.local_blob(kn, (0.05, 0.055, 0.05), (0, 0, -0.02), "bone_dark", seed=10)
        m.spindle(kn, m.P(kn, (0, 0, 0)), m.P(kn, (0, -0.2, 0.06)), [(0, 0.045), (1, 0.035)], "body", seg=8)
        m.spindle(kn, m.P(kn, (0, -0.2, 0.06)), m.P(ft, (0, 0.05, 0)), [(0, 0.035), (1, 0.03)], "body", seg=8)
        m.local_blob(ft, (0.06, 0.04, 0.09), (0, 0.04, -0.04), "skin_dark", seed=11)
        for i in range(3):
            x = (i - 1) * 0.04
            m.horn(ft, m.P(ft, (x, 0.03, -0.11)), (x, -0.2, -1), (0, -1, -0.3), 0.08, 0.016, "bone", steps=3, seg=5)
    m.mirror(leg)
    m.export()


if __name__ == "__main__":
    build()
