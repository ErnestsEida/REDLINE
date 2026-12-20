"""BRUTE: hulking armoured ogre with a rune sledgehammer -> assets/models/mobs/brute.glb
Also writes juggernaut.glb (heavier plate, glowing chest rune).   python3 tools/blender/mobs/build_brute.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "rust": ((0.45, 0.25, 0.15), 0.5, 0.6, 0.0),
    "plate": ((0.22, 0.22, 0.25), 0.7, 0.45, 0.0),
    "plate_hi": ((0.38, 0.38, 0.42), 0.8, 0.35, 0.0),
    "rune": ((1.0, 0.45, 0.1), 0.0, 0.3, 2.5),
    "tusk": ((0.85, 0.8, 0.65), 0.0, 0.5, 0.0),
})


def build(variant=""):
    reset()
    m = Mob("brute")
    P = m.P
    heavy = variant == "juggernaut"
    pl = "plate_hi" if heavy else "plate"
    # hips: leather war-skirt + belt with skull buckle
    m.local_blob("pelvis", (0.45, 0.22, 0.36), (0, 0.02, 0), "body", seed=1)
    m.local_box("pelvis", (1.0, 0.16, 0.78), (0, 0.1, 0), "leather", bevel=0.04)
    m.local_blob("pelvis", (0.1, 0.11, 0.06), (0, 0.1, -0.4), "tusk", rough=0.05)
    for i in range(7):
        a = math.radians(-150 + i * 50)
        m.blade("pelvis", P("pelvis", (math.sin(a) * 0.45, 0.04, -math.cos(a) * 0.36)),
                P("pelvis", (math.sin(a) * 0.52, -0.42, -math.cos(a) * 0.43)), 0.24, 0.03, "leather",
                hint=m.D("pelvis", (math.sin(a), 0, -math.cos(a))), taper=0.9)
    # belly + huge chest, back hump, chest plate
    m.spindle("spine", P("spine", (0, -0.05, 0)), P("spine", (0, 0.32, 0)), [(0, 0.42), (0.6, 0.46), (1, 0.44)], "body",
              seg=16, flat=1.2, rough=0.04)
    m.spindle("chest", P("chest", (0, -0.05, 0)), P("chest", (0, 0.88, 0.02)),
              [(0, 0.45), (0.45, 0.55), (0.8, 0.55), (1, 0.38)], "body", seg=18, flat=1.25, rough=0.05)
    m.local_blob("chest", (0.5, 0.32, 0.3), (0, 0.78, 0.3), "body", seed=3)                     # hump
    for i in range(3):
        m.spike("chest", P("chest", (0, 0.74 + i * 0.07, 0.52 - i * 0.03)), P("chest", (0, 0.86 + i * 0.07, 0.72)), 0.06,
                "rust")
    m.local_box("chest", (1.0 if not heavy else 1.12, 0.56 if not heavy else 0.7, 0.14), (0, 0.45, -0.45), pl,
                rot=(-8, 0, 0), bevel=0.05)
    m.local_box("chest", (0.7, 0.08, 0.15), (0, 0.66, -0.52), "rust", rot=(-8, 0, 0), bevel=0.02)
    for x in (-0.38, 0.38):
        for y in (0.25, 0.62):
            m.local_blob("chest", (0.035, 0.035, 0.03), (x, y, -0.53), "rust", rough=0.0)        # rivets
    if heavy:
        m.local_box("chest", (0.28, 0.14, 0.05), (0, 0.45, -0.54), "rune", rot=(-8, 0, 0), bevel=0.01)
        m.local_box("chest", (1.0, 0.45, 0.16), (0, 0.6, 0.48), pl, bevel=0.05)                 # back plate
    for x in (-1, 1):                                                                              # chains across chest
        m.tube("chest", P("chest", (x * 0.5, 0.82, -0.3)), P("chest", (-x * 0.3, 0.15, -0.5)), 0.03, 0.03, "iron_dark", seg=6)
    # small sunk head: iron mask with visor slit, tusks
    H = "head"
    m.local_blob(H, (0.25, 0.25, 0.25), (0, 0.24, 0.0), "head", seed=4)
    m.local_box(H, (0.5, 0.36, 0.5) if not heavy else (0.56, 0.42, 0.56), (0, 0.28, 0.02), pl, bevel=0.05)
    m.local_box(H, (0.36, 0.05, 0.04), (0, 0.32, -0.255 if not heavy else -0.285), "rune", bevel=0.01)
    m.local_box(H, (0.06, 0.2, 0.06), (0, 0.54, 0), "rust", bevel=0.01)
    for x in (-1, 1):
        m.horn(H, P(H, (x * 0.14, 0.1, -0.22)), (x * 0.3, 0.6, -0.6), (0, 1, 0), 0.22, 0.035, "tusk", steps=4, seg=7)
        m.horn(H, P(H, (x * 0.26, 0.42, 0.0)), (x, 0.3, 0), (x * 0.3, 1, -0.3), 0.3, 0.05, "rust", steps=5, seg=8)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.3, 0.13, 0.3), (0, 0.13, 0), pl, seed=5, rough=0.02)                  # pauldron dome
        m.local_box(sh, (0.66, 0.06, 0.66), (0, 0.04, 0), "rust", bevel=0.02)
        for i in range(3):
            m.spike(sh, P(sh, ((i - 1) * 0.17, 0.2, 0)), P(sh, ((i - 1) * 0.2 + side * 0.05, 0.48, 0)), 0.05, "rust")
        m.limb(sh, el, 0.21, 0.17, "body", seg=14, bulge=0.06, rough=0.03)
        m.limb(el, ha, 0.18, 0.16, "body", seg=14, bulge=0.03, rough=0.03)
        m.local_cyl(el, 0.2, 0.16, (0, -0.05, 0), pl, axis="y", seg=16)                            # elbow guard
        m.local_cyl(el, 0.19, 0.22, (0, -0.32, 0), "leather", axis="y", seg=16)                     # bracer
        m.local_blob(ha, (0.18, 0.12, 0.16), (0, -0.04, 0), "leather", seed=6)
        for i in range(4):
            m.local_blob(ha, (0.04, 0.06, 0.045), ((i - 1.5) * 0.08, -0.15, -0.08), "body", rough=0.0)
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.24, 0.18, "body", a_off=(0, 0.05, 0), seg=14, bulge=0.05, rough=0.03)
        m.limb(kn, ft, 0.18, 0.15, "body", seg=12, b_off=(0, 0.1, 0))
        m.local_box(kn, (0.36, 0.22, 0.2), (0, -0.02, -0.17), pl, bevel=0.04)                     # knee plate
        m.local_cyl(kn, 0.18, 0.28, (0, -0.42, 0), "leather", axis="y", seg=14)                    # wraps
        m.local_blob(ft, (0.2, 0.1, 0.3), (0, 0.07, -0.08), "leather", seed=7)
        for i in range(3):
            m.local_blob(ft, (0.05, 0.05, 0.06), ((i - 1) * 0.1, 0.05, -0.36), "tusk", rough=0.0)
    m.mirror(leg)
    # sledgehammer: handle down local -Y, head at -1.38
    Hm = "hammer"
    m.local_cyl(Hm, 0.055, 1.62, (0, -0.55, 0), "leather", axis="y", seg=10)
    for i in range(5):
        m.local_cyl(Hm, 0.065, 0.05, (0, 0.05 - i * 0.12, 0), "iron_dark", axis="y", seg=10)
    m.local_box(Hm, (0.16, 0.14, 0.16), (0, 0.24, 0), "rust", bevel=0.02)
    m.local_box(Hm, (0.62, 0.42, 0.42), (0, -1.38, 0), "plate", bevel=0.05)
    for y in (-1.2, -1.56):
        m.local_box(Hm, (0.66, 0.08, 0.46), (0, y, 0), "rust", bevel=0.02)
    for x in (-1, 1):
        m.local_box(Hm, (0.04, 0.26, 0.3), (x * 0.33, -1.38, 0), "rune", bevel=0.01)              # glowing faces
        m.spike(Hm, P(Hm, (x * 0.32, -1.38, 0)), P(Hm, (x * 0.5, -1.38, 0)), 0.09, "iron_dark")
    m.spike(Hm, P(Hm, (0, -1.6, 0)), P(Hm, (0, -1.82, 0)), 0.1, "iron_dark")
    m.key = variant or "brute"
    m.export()


if __name__ == "__main__":
    build()
    build("juggernaut")
