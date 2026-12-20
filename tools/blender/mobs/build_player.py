"""PLAYER avatar (co-op teammates / giants): sleek armoured combat frame -> assets/models/mobs/player.glb
Slots: armor (plates, hit flash), under (bodysuit, hit flash), accent (player colour glow), visor (player colour).
Weapons, the Feedbacker / Knuckleblaster arms and effects stay the game's own nodes.
    python3 tools/blender/mobs/build_player.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "armor": ((0.32, 0.33, 0.37), 0.75, 0.38, 0.0),
    "under": ((0.12, 0.12, 0.14), 0.0, 0.8, 0.0),
    "accent": ((0.9, 0.2, 0.15), 0.5, 0.4, 0.6),
    "visor": ((0.9, 0.2, 0.15), 0.0, 0.2, 3.0),
    "dk": ((0.08, 0.08, 0.09), 0.4, 0.5, 0.0),
    "grapple": ((0.4, 1.0, 0.6), 0.0, 0.3, 2.0),
})


def build():
    reset()
    m = Mob("player")
    P = m.P
    # waist: bodysuit hips, belt (accent), armoured buckle and side plates
    m.local_blob("pelvis", (0.18, 0.09, 0.12), (0, 0, 0), "under", seed=1, rough=0.0)
    m.local_box("pelvis", (0.38, 0.045, 0.25), (0, 0.07, 0), "accent", bevel=0.012)
    m.local_box("pelvis", (0.13, 0.11, 0.05), (0, -0.01, -0.13), "armor", rot=(8, 0, 0), bevel=0.015)
    for x in (-1, 1):
        m.local_box("pelvis", (0.05, 0.14, 0.18), (x * 0.19, -0.03, 0), "armor", bevel=0.015)
    # abdomen: segmented plates over the suit
    m.spindle("spine", P("spine", (0, -0.03, 0)), P("spine", (0, 0.22, 0)), [(0, 0.15), (1, 0.16)], "under", seg=14, flat=1.3)
    for i in range(3):
        m.local_box("spine", (0.2 - i * 0.01, 0.05, 0.04), (0, 0.04 + i * 0.065, -0.11), "armor", bevel=0.012)
    # chest: sculpted breastplate, chest lights, backpack + thrusters
    C = "chest"
    m.loft_y(C, [(0.0, 0.17, 0.12, 0), (0.12, 0.23, 0.14, -0.01), (0.26, 0.25, 0.15, -0.015), (0.34, 0.2, 0.13, 0.0)],
             "armor", seg=16)
    m.local_box(C, (0.3, 0.18, 0.05), (0, 0.2, -0.14), "armor", rot=(-8, 0, 0), bevel=0.02)
    for x in (-1, 1):
        m.local_box(C, (0.035, 0.15, 0.02), (x * 0.1, 0.2, -0.17), "accent", rot=(-8, 0, 0), bevel=0.006)
        m.local_box(C, (0.12, 0.08, 0.04), (x * 0.16, 0.28, -0.12), "armor", rot=(-10, x * 15, 0), bevel=0.012)   # pecs
    m.local_blob(C, (0.12, 0.05, 0.08), (0, 0.34, 0.0), "under", rough=0.0)                 # collar
    m.local_box(C, (0.34, 0.3, 0.14), (0, 0.16, 0.18), "dk", bevel=0.03)                    # backpack
    m.local_box(C, (0.2, 0.035, 0.02), (0, 0.3, 0.255), "accent", bevel=0.006)
    for x in (-1, 1):
        m.local_cyl(C, 0.04, 0.3, (x * 0.1, 0.19, 0.27), "armor", axis="y", seg=12)
        m.local_cyl(C, 0.048, 0.06, (x * 0.1, 0.03, 0.27), "dk", axis="y", seg=12, r_front=None)
        m.local_cyl(C, 0.03, 0.01, (x * 0.1, 0.0, 0.27), "accent", axis="y", seg=12)       # thruster glow
    # neck + helmet with visor band, crest fin, ear pods, jaw guard
    m.limb("neck", "head", 0.055, 0.05, "under", b_off=(0, 0.02, 0), seg=10)
    H = "head"
    m.local_blob(H, (0.12, 0.135, 0.14), (0, 0.13, 0.005), "armor", seed=2, rough=0.0, seg=20)
    m.local_blob(H, (0.105, 0.035, 0.035), (0, 0.15, -0.12), "visor", rough=0.0, seg=16)   # visor band
    m.local_box(H, (0.2, 0.05, 0.03), (0, 0.15, -0.105), "dk", bevel=0.01)
    m.local_blob(H, (0.09, 0.045, 0.05), (0, 0.04, -0.1), "dk", rough=0.0)                 # jaw guard
    for i in range(3):
        m.local_box(H, (0.015, 0.02, 0.01), (-0.025 + i * 0.025, 0.035, -0.148), "accent")
    m.blade(H, P(H, (0, 0.27, -0.06)), P(H, (0, 0.31, 0.15)), 0.06, 0.02, "accent", hint=(1, 0, 0), taper=0.4)  # crest
    for x in (-1, 1):
        m.local_cyl(H, 0.05, 0.035, (x * 0.125, 0.12, 0.0), "dk", axis="x", seg=14)
        m.local_cyl(H, 0.03, 0.01, (x * 0.145, 0.12, 0.0), "accent", axis="x", seg=12)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.1, 0.075, 0.11), (side * 0.02, 0.03, 0), "armor", rough=0.0, seed=3)     # pauldron
        m.local_box(sh, (0.17, 0.02, 0.2), (side * 0.02, 0.09, 0), "accent", bevel=0.006)
        m.limb(sh, el, 0.05, 0.045, "under", seg=10, bulge=0.01)
        m.local_blob(el, (0.055, 0.05, 0.055), (0, 0, 0), "dk", rough=0.0)
        m.local_cyl(el, 0.06, 0.24, (0, -0.15, 0), "armor", axis="y", seg=14, r_front=None)          # vambrace
        m.local_box(el, (0.02, 0.18, 0.03), (side * 0.06, -0.15, 0), "accent", bevel=0.005)
    m.mirror(arm)
    m.local_blob("hand_r", (0.055, 0.055, 0.055), (0, -0.04, 0), "dk", seed=4)                    # fist
    m.local_cyl("elbow_l", 0.035, 0.16, (-0.07, -0.18, -0.02), "armor", axis="z", seg=10)          # grapple launcher
    m.local_box("elbow_l", (0.03, 0.03, 0.05), (-0.07, -0.18, -0.11), "grapple", bevel=0.005)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.075, 0.06, "under", a_off=(0, 0.02, 0), seg=12, bulge=0.015)
        m.local_box(hp, (0.15, 0.24, 0.05), (0, -0.16, -0.08), "armor", bevel=0.02)                 # thigh plate
        m.local_box(hp, (0.05, 0.2, 0.12), (side * 0.07, -0.16, 0), "armor", bevel=0.015)
        m.limb(kn, ft, 0.06, 0.05, "under", seg=10)
        m.local_cyl(kn, 0.068, 0.3, (0, -0.2, 0), "armor", axis="y", seg=14)                         # greave
        m.local_box(kn, (0.12, 0.07, 0.06), (0, -0.01, -0.07), "accent", bevel=0.015)               # knee light
        m.local_box(kn, (0.14, 0.05, 0.05), (0, -0.01, -0.05), "armor", bevel=0.01)
        m.local_box(ft, (0.13, 0.08, 0.27), (0, 0.04, -0.06), "dk", bevel=0.025)                     # boot
        m.local_box(ft, (0.14, 0.025, 0.11), (0, 0.085, 0.03), "accent", bevel=0.006)
        m.local_box(ft, (0.135, 0.03, 0.12), (0, 0.06, -0.14), "armor", rot=(-12, 0, 0), bevel=0.01)  # toe cap
    m.mirror(leg)
    m.export()


if __name__ == "__main__":
    build()
