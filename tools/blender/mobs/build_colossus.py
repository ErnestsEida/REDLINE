"""THE IRON COLOSSUS (boss): 5.6 m bipedal siege mech - reactor core, arm cannons, shoulder mortar pods
-> assets/models/mobs/colossus.glb.  Slots: body (hull paint), head (cockpit), reactor (core glow).
    python3 tools/blender/mobs/build_colossus.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "mech_dark": ((0.15, 0.15, 0.17), 0.7, 0.45, 0.0),
    "hazard": ((0.95, 0.7, 0.1), 0.2, 0.5, 0.0),
    "hazard_blk": ((0.06, 0.06, 0.06), 0.2, 0.6, 0.0),
    "reactor": ((1.0, 0.35, 0.1), 0.0, 0.3, 3.0),
    "gunmetal": ((0.3, 0.31, 0.34), 0.7, 0.4, 0.0),
    "piston": ((0.65, 0.66, 0.7), 0.85, 0.25, 0.0),
})


def hazard_band(m, g, size, pos, n=6):
    m.local_box(g, size, pos, "hazard", bevel=0.01)
    for k in range(n):
        x = -size[0] / 2 + (k + 0.5) * size[0] / n
        m.local_box(g, (size[0] / n * 0.45, size[1] * 1.02, size[2] * 1.05), (pos[0] + x, pos[1], pos[2]), "hazard_blk",
                    rot=(0, 0, 30), bevel=0.0)


def build():
    reset()
    m = Mob("colossus")
    P = m.P
    for s, g in ((-1, "leg_l"), (1, "leg_r")):
        m.local_box(g, (0.8, 1.25, 0.9), (0, -0.58, 0), "body", bevel=0.1)                  # thigh
        m.local_box(g, (0.86, 0.5, 0.96), (0, -0.2, 0), "mech_dark", bevel=0.06)
        m.local_cyl(g, 0.34, 0.95, (0, -1.2, 0), "mech_dark", axis="x", seg=18)            # knee joint
        m.tube(g, P(g, (s * 0.28, -0.5, 0.42)), P(g, (s * 0.28, -1.6, 0.4)), 0.07, 0.07, "piston", seg=8)
        m.local_box(g, (0.7, 1.1, 0.8), (0, -1.78, 0.05), "body", bevel=0.09)              # shin
        hazard_band(m, g, (0.72, 0.12, 0.08), (0, -1.55, -0.38))
        m.local_box(g, (1.05, 0.3, 1.45), (0, -2.26, -0.15), "mech_dark", bevel=0.08)       # foot
        for x in (-0.32, 0.0, 0.32):
            m.local_box(g, (0.26, 0.24, 0.3), (x, -2.28, -0.92), "gunmetal", bevel=0.05)     # toes
    T = "torso"
    m.local_box(T, (2.2, 0.6, 1.3), (0, 0.1, 0), "mech_dark", bevel=0.08)                   # pelvis
    m.loft_y(T, [(0.35, 1.15, 0.78, 0), (0.9, 1.35, 0.88, -0.04), (1.6, 1.4, 0.9, -0.04), (2.05, 1.2, 0.8, 0)], "body", seg=8)
    hazard_band(m, T, (2.0, 0.4, 0.15), (0, 0.55, -0.86), n=10)
    m.local_cyl(T, 0.55, 0.14, (0, 1.3, -0.88), "mech_dark", axis="z", seg=24)
    m.local_blob(T, (0.4, 0.4, 0.2), (0, 1.3, -0.9), "reactor", rough=0.0, seg=20)
    for k in range(8):
        a = k * math.tau / 8
        m.local_box(T, (0.06, 0.2, 0.06), (math.cos(a) * 0.52, 1.3 + math.sin(a) * 0.52, -0.96), "gunmetal",
                    rot=(0, 0, math.degrees(a) + 90), bevel=0.01)
    for k in range(5):
        m.local_box(T, (0.14, 1.0, 0.16), (-1.0 + k * 0.5, 1.25, 0.88), "mech_dark", bevel=0.03)     # back vents
    m.local_box(T, (1.4, 0.8, 0.5), (0, 1.5, 1.05), "gunmetal", bevel=0.06)                  # power pack
    for x in (-0.45, 0.45):
        m.local_cyl(T, 0.16, 0.6, (x, 2.0, 1.1), "mech_dark", axis="y", seg=14)              # exhausts
    for s in (-1, 1):
        # shoulder mortar pods
        m.local_box(T, (0.95, 0.72, 1.15), (s * 1.55, 2.1, 0.1), "mech_dark", bevel=0.08)
        for k in range(3):
            for r in range(2):
                m.local_cyl(T, 0.12, 0.32, (s * 1.55 + (k - 1) * 0.26, 2.5, -0.1 + r * 0.35), "gunmetal", axis="y", seg=12)
                m.local_cyl(T, 0.09, 0.02, (s * 1.55 + (k - 1) * 0.26, 2.66, -0.1 + r * 0.35), "reactor", axis="y", seg=12)
        # arms with gatling cannons
        m.local_blob(T, (0.45, 0.4, 0.45), (s * 1.6, 1.75, 0), "body", rough=0.0, seg=16)
        m.local_box(T, (0.6, 1.4, 0.6), (s * 1.6, 0.95, 0), "body", bevel=0.08)
        hazard_band(m, T, (0.62, 0.16, 0.62), (s * 1.6, 1.62, 0), n=4)
        m.local_cyl(T, 0.36, 0.7, (s * 1.6, 0.1, -0.05), "mech_dark", axis="z", seg=18)
        for k in range(6):
            a = k * math.tau / 6
            m.local_cyl(T, 0.07, 1.3, (s * 1.6 + math.cos(a) * 0.18, 0.1 + math.sin(a) * 0.18, -0.6), "gunmetal", axis="z", seg=10)
        m.local_cyl(T, 0.3, 0.08, (s * 1.6, 0.1, -1.2), "mech_dark", axis="z", seg=18)
    # cockpit head (head slot) with visor strip + antenna
    m.local_box(T, (1.0, 0.7, 0.9), (0, 2.4, -0.1), "head", bevel=0.1)
    m.local_box(T, (1.04, 0.2, 0.94), (0, 2.68, -0.1), "mech_dark", bevel=0.05)
    m.local_box(T, (0.82, 0.13, 0.06), (0, 2.42, -0.57), "reactor", bevel=0.02)
    m.local_cyl(T, 0.04, 0.7, (0.4, 3.0, 0.2), "piston", axis="y", seg=8)
    m.ball(T, 0.06, P(T, (0.4, 3.36, 0.2)), "reactor", seg=8)
    m.export()


if __name__ == "__main__":
    build()
