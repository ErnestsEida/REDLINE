"""GUNNER: armoured rifleman with a visor helmet and a respirator -> assets/models/mobs/gunner.glb
(Heavy Gunner / Sniper inherit it).   python3 tools/blender/mobs/build_gunner.py"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "armor": ((0.18, 0.2, 0.22), 0.35, 0.5, 0.0),
    "armor_hi": ((0.3, 0.32, 0.34), 0.45, 0.45, 0.0),
    "visor": ((1.0, 0.25, 0.1), 0.0, 0.2, 3.0),
    "gunmetal": ((0.3, 0.31, 0.34), 0.7, 0.4, 0.0),
    "strap": ((0.1, 0.1, 0.09), 0.0, 0.8, 0.0),
})


def build():
    reset()
    m = Mob("gunner")
    P = m.P
    # hips: belt, pouches, groin plate
    m.local_blob("pelvis", (0.2, 0.11, 0.15), (0, 0, 0), "body", seed=1)
    m.local_box("pelvis", (0.44, 0.06, 0.32), (0, 0.05, 0), "strap", bevel=0.02)
    for x in (-0.22, -0.08, 0.08, 0.22):
        m.local_box("pelvis", (0.1, 0.11, 0.07), (x, 0.0, -0.17), "armor", bevel=0.015)
    m.local_box("pelvis", (0.16, 0.16, 0.04), (0, -0.07, -0.16), "armor_hi", rot=(10, 0, 0), bevel=0.012)
    m.spindle("spine", P("spine", (0, -0.03, 0)), P("spine", (0, 0.24, 0)), [(0, 0.17), (1, 0.18)], "body", seg=12, flat=1.3)
    # torso + plate carrier + backpack
    m.spindle("chest", P("chest", (0, -0.02, 0)), P("chest", (0, 0.52, 0)), [(0, 0.19), (0.6, 0.24), (1, 0.18)], "body",
              seg=14, flat=1.35)
    m.local_box("chest", (0.56, 0.4, 0.09), (0, 0.29, -0.19), "armor", rot=(-4, 0, 0), bevel=0.03)
    m.local_box("chest", (0.5, 0.36, 0.06), (0, 0.29, 0.2), "armor", bevel=0.03)
    for x in (-0.15, 0.0, 0.15):
        m.local_box("chest", (0.12, 0.12, 0.06), (x, 0.16, -0.25), "armor_hi", bevel=0.015)   # mag pouches
    m.local_box("chest", (0.42, 0.46, 0.2), (0, 0.27, 0.32), "armor_hi", bevel=0.04)          # backpack
    m.local_box("chest", (0.36, 0.08, 0.16), (0, 0.06, 0.34), "strap", bevel=0.02)
    m.local_cyl("chest", 0.035, 0.36, (0.15, 0.62, 0.33), "gunmetal", axis="y", seg=8)  # antenna
    m.ball("chest", 0.022, P("chest", (0.15, 0.81, 0.33)), "visor", seg=6)
    for x in (-1, 1):
        m.local_box("chest", (0.06, 0.06, 0.42), (x * 0.18, 0.47, 0.0), "strap", bevel=0.01)    # shoulder straps
    # neck + helmet with visor + respirator
    m.limb("neck", "head", 0.08, 0.08, "body", b_off=(0, 0.04, 0), seg=10)
    m.local_blob("head", (0.17, 0.19, 0.18), (0, 0.19, 0), "head", seed=2, rough=0.0)        # balaclava (head slot)
    m.local_blob("head", (0.22, 0.17, 0.23), (0, 0.29, 0.02), "armor", seed=3, rough=0.0, seg=20)   # helmet dome
    m.local_box("head", (0.46, 0.05, 0.46), (0, 0.22, 0.02), "armor_hi", bevel=0.02)          # brim
    m.local_box("head", (0.34, 0.075, 0.05), (0, 0.24, -0.205), "visor", bevel=0.012)
    m.local_box("head", (0.38, 0.1, 0.04), (0, 0.24, -0.19), "iron_dark", bevel=0.01)
    m.local_blob("head", (0.09, 0.07, 0.08), (0, 0.11, -0.16), "iron_dark", rough=0.0)        # respirator
    for x in (-1, 1):
        m.local_cyl("head", 0.04, 0.06, (x * 0.09, 0.09, -0.19), "gunmetal", axis="z", seg=12)
    m.local_box("head", (0.05, 0.08, 0.05), (0.2, 0.3, 0.05), "gunmetal", bevel=0.01)         # helmet lamp
    m.ball("head", 0.018, P("head", (0.2, 0.3, 0.02)), "visor", seg=6)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.12, 0.09, 0.12), (0, 0.03, 0), "armor", seed=4, rough=0.0)        # pauldron
        m.local_box(sh, (0.16, 0.03, 0.16), (side * 0.02, 0.1, 0), "armor_hi", bevel=0.01)
        m.limb(sh, el, 0.07, 0.06, "body", seg=10, bulge=0.01)
        m.limb(el, ha, 0.06, 0.052, "body", seg=10)
        m.local_box(el, (0.12, 0.18, 0.12), (0, -0.16, 0), "armor", bevel=0.02)               # bracer
        m.local_blob(el, (0.065, 0.05, 0.06), (0, 0, -0.02), "armor_hi", rough=0.0)           # elbow pad
        m.local_blob(ha, (0.065, 0.075, 0.06), (0, -0.06, 0), "strap", seed=5)                # glove
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.1, 0.075, "body", a_off=(0, 0.02, 0), seg=10, bulge=0.015)
        m.local_box(hp, (0.11, 0.12, 0.08), (side * 0.08, -0.18, 0), "armor", bevel=0.015)    # thigh pouch
        m.limb(kn, ft, 0.07, 0.06, "body", seg=10, b_off=(0, 0.08, 0))
        m.local_blob(kn, (0.075, 0.08, 0.06), (0, -0.02, -0.06), "armor_hi", rough=0.0)       # knee pad
        m.local_box(kn, (0.13, 0.2, 0.14), (0, -0.33, 0), "strap", bevel=0.03)                # boot shaft
        m.local_box(ft, (0.14, 0.1, 0.28), (0, 0.05, -0.05), "strap", bevel=0.03)             # boot
        m.local_box(ft, (0.145, 0.03, 0.29), (0, 0.01, -0.05), "iron_dark", bevel=0.01)       # sole
    m.mirror(leg)
    # rifle (local -Z = muzzle)
    R = "rifle"
    m.local_box(R, (0.08, 0.13, 0.42), (0, 0, -0.1), "gunmetal", bevel=0.012)                 # receiver
    m.local_box(R, (0.075, 0.09, 0.3), (0, 0.0, -0.44), "iron_dark", bevel=0.01)              # handguard
    for i in range(4):
        m.local_box(R, (0.082, 0.012, 0.04), (0, 0.04, -0.34 - i * 0.07), "gunmetal", bevel=0.003)
    m.local_cyl(R, 0.018, 0.34, (0, 0.02, -0.7), "iron_dark", axis="z", seg=10)              # barrel
    m.local_cyl(R, 0.03, 0.08, (0, 0.02, -0.84), "gunmetal", axis="z", seg=10)               # muzzle brake
    m.local_box(R, (0.06, 0.2, 0.08), (0, -0.15, -0.08), "iron_dark", rot=(12, 0, 0), bevel=0.01)   # magazine
    m.local_box(R, (0.05, 0.12, 0.06), (0, -0.1, 0.06), "strap", rot=(-15, 0, 0), bevel=0.01)       # grip
    m.local_box(R, (0.06, 0.12, 0.22), (0, -0.02, 0.24), "iron_dark", bevel=0.015)            # stock
    m.local_cyl(R, 0.03, 0.16, (0, 0.11, -0.12), "iron_dark", axis="z", seg=12)              # scope
    m.local_blob(R, (0.025, 0.025, 0.01), (0, 0.11, -0.2), "visor", rough=0.0, seg=10)
    m.export()


if __name__ == "__main__":
    build()
