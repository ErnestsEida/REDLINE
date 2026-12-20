"""THE BRUTE KING (boss): crowned ogre warlord in furnace plate, royal cape, giant rune hammer
-> assets/models/mobs/brute_king.glb.  Slots: body, head, crown (gold, glows).
    python3 tools/blender/mobs/build_brute_king.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "plate": ((0.2, 0.2, 0.23), 0.75, 0.42, 0.0),
    "rust": ((0.45, 0.24, 0.13), 0.5, 0.6, 0.0),
    "royal": ((0.45, 0.05, 0.06), 0.0, 0.75, 0.0),
    "fur": ((0.35, 0.3, 0.25), 0.0, 0.95, 0.0),
    "furnace": ((1.0, 0.45, 0.1), 0.0, 0.3, 3.0),
    "crown": ((1.0, 0.78, 0.2), 0.9, 0.3, 0.6),
    "tusk": ((0.85, 0.8, 0.65), 0.0, 0.5, 0.0),
})


def build():
    reset()
    m = Mob("brute_king")
    P = m.P
    m.local_blob("pelvis", (0.7, 0.32, 0.55), (0, 0.02, 0), "body", seed=1)
    m.local_box("pelvis", (1.55, 0.26, 1.08), (0, 0.18, 0), "leather", bevel=0.06)
    for i in range(9):                                                          # plated war-skirt
        a = math.radians(-160 + i * 40)
        m.blade("pelvis", P("pelvis", (math.sin(a) * 0.72, 0.08, -math.cos(a) * 0.55)),
                P("pelvis", (math.sin(a) * 0.82, -0.62, -math.cos(a) * 0.66)), 0.34, 0.05, "plate" if i % 2 else "royal",
                hint=m.D("pelvis", (math.sin(a), 0, -math.cos(a))), taper=0.9)
    m.spindle("spine", P("spine", (0, -0.05, 0)), P("spine", (0, 0.5, 0)), [(0, 0.66), (0.6, 0.72), (1, 0.7)], "body",
              seg=18, flat=1.25, rough=0.04)
    m.local_box("spine", (0.36, 0.3, 0.1), (0, 0.12, -0.58), "crown", bevel=0.03)
    C = "chest"
    m.spindle(C, P(C, (0, -0.05, 0)), P(C, (0, 1.3, 0.03)), [(0, 0.7), (0.45, 0.86), (0.8, 0.86), (1, 0.6)], "body",
              seg=20, flat=1.25, rough=0.05)
    m.local_blob(C, (0.75, 0.45, 0.42), (0, 1.15, 0.48), "body", seed=3)
    m.local_box(C, (1.6, 0.9, 0.18), (0, 0.62, -0.66), "plate", rot=(-8, 0, 0), bevel=0.07)    # breastplate
    m.local_cyl(C, 0.24, 0.12, (0, 0.64, -0.76), "furnace", axis="z", seg=20)                 # furnace core
    m.ring(C, 0.24, 0.32, 0.14, P(C, (0, 0.64, -0.76)), "rust", axis="z", seg=20)
    for k in range(6):
        a = k * math.tau / 6
        m.local_box(C, (0.05, 0.16, 0.06), (math.cos(a) * 0.4, 0.64 + math.sin(a) * 0.4, -0.78), "furnace", bevel=0.01,
                    rot=(0, 0, math.degrees(a) + 90))
    for i in range(3):
        m.local_box(C, (1.4 - i * 0.1, 0.06, 0.16), (0, 0.15 + i * 0.12, -0.68), "rust", bevel=0.02)
    for x in (-1, 1):                                                          # fur mantle
        m.local_blob(C, (0.5, 0.2, 0.55), (x * 0.45, 1.25, 0.05), "fur", seed=5 + x, rough=0.15)
    # head: iron helm, glowing slit, chain beard, tusks, crown
    H = "head"
    m.local_blob(H, (0.34, 0.32, 0.34), (0, 0.32, 0), "head", seed=4)
    m.local_box(H, (0.74, 0.62, 0.74), (0, 0.38, 0.02), "plate", bevel=0.08)
    m.local_box(H, (0.52, 0.07, 0.05), (0, 0.42, -0.36), "furnace", bevel=0.015)
    for i in range(7):
        x = (i - 3) * 0.1
        m.tube(H, P(H, (x, 0.12, -0.36)), P(H, (x * 1.1, -0.28 + abs(x) * 0.5, -0.4)), 0.025, 0.02, "rust", seg=5)
    for x in (-1, 1):
        m.horn(H, P(H, (x * 0.22, 0.12, -0.34)), (x * 0.3, 0.7, -0.5), (0, 1, 0.1), 0.38, 0.06, "tusk", steps=5, seg=8)
    m.local_cyl(H, 0.42, 0.14, (0, 0.75, 0), "crown", axis="y", seg=24)
    for k in range(8):
        a = k * math.tau / 8
        m.spike(H, P(H, (math.cos(a) * 0.38, 0.8, math.sin(a) * 0.38)), P(H, (math.cos(a) * 0.42, 1.12, math.sin(a) * 0.42)),
                0.06, "crown", seg=6)
        m.ball(H, 0.035, P(H, (math.cos(a) * 0.43, 0.75, math.sin(a) * 0.43)), "furnace" if k % 2 else "royal", seg=8)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.48, 0.2, 0.48), (0, 0.2, 0), "plate", seed=6, rough=0.02)
        m.local_box(sh, (1.0, 0.08, 1.0), (0, 0.08, 0), "crown", bevel=0.03)
        for i in range(4):
            m.spike(sh, P(sh, ((i - 1.5) * 0.22, 0.3, 0)), P(sh, ((i - 1.5) * 0.26 + side * 0.08, 0.85, 0)), 0.07, "rust")
        m.limb(sh, el, 0.32, 0.26, "body", seg=16, bulge=0.08, rough=0.03)
        m.limb(el, ha, 0.27, 0.24, "body", seg=16, bulge=0.04, rough=0.03)
        m.local_cyl(el, 0.3, 0.22, (0, -0.06, 0), "plate", axis="y", seg=18)
        m.local_cyl(el, 0.29, 0.4, (0, -0.5, 0), "leather", axis="y", seg=18)
        m.local_blob(ha, (0.28, 0.16, 0.25), (0, -0.04, 0), "plate", seed=7)
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.36, 0.28, "body", a_off=(0, 0.06, 0), seg=16, bulge=0.07)
        m.limb(kn, ft, 0.27, 0.23, "body", seg=14, b_off=(0, 0.14, 0))
        m.local_box(kn, (0.56, 0.34, 0.3), (0, -0.02, -0.27), "plate", bevel=0.06)
        m.local_cyl(kn, 0.28, 0.5, (0, -0.55, 0), "plate", axis="y", seg=16)
        m.local_box(ft, (0.52, 0.16, 0.74), (0, 0.08, -0.12), "plate", bevel=0.05)
    m.mirror(leg)
    # royal cape (sways) with gold hem
    K = "cape"
    m.blade(K, P(K, (0, 0.0, 0)), P(K, (0, -2.3, 0.1)), 1.8, 0.06, "royal", hint=m.D(K, (0, 0, 1)), taper=1.2)
    m.blade(K, P(K, (0, -2.2, 0.1)), P(K, (0, -2.35, 0.11)), 2.15, 0.08, "crown", hint=m.D(K, (0, 0, 1)), taper=1.0)
    # the hammer
    Hm = "hammer"
    m.local_cyl(Hm, 0.08, 2.6, (0, -0.9, 0), "leather", axis="y", seg=12)
    for k in range(5):
        m.local_cyl(Hm, 0.095, 0.06, (0, 0.2 - k * 0.15, 0), "crown", axis="y", seg=12)
    m.local_box(Hm, (0.24, 0.24, 0.24), (0, 0.38, 0), "crown", bevel=0.04)
    m.local_box(Hm, (1.05, 0.75, 0.75), (0, -2.3, 0), "plate", bevel=0.08)
    for y in (-2.0, -2.6):
        m.local_box(Hm, (1.1, 0.12, 0.8), (0, y, 0), "rust", bevel=0.03)
    for x in (-1, 1):
        m.local_box(Hm, (0.05, 0.5, 0.55), (x * 0.53, -2.3, 0), "furnace", bevel=0.02)
        m.local_box(Hm, (0.06, 0.62, 0.06), (x * 0.54, -2.3, 0), "crown", bevel=0.01)
    m.spike(Hm, P(Hm, (0, -2.65, 0)), P(Hm, (0, -3.05, 0)), 0.16, "plate")
    m.export()


if __name__ == "__main__":
    build()
