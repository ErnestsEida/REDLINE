"""SENTRY: tripod laser turret on a telescoping column, glowing weak-point core
-> assets/models/mobs/sentry.glb (Inferno Sentry inherits it).   python3 tools/blender/mobs/build_sentry.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "warn": ((0.9, 0.6, 0.1), 0.3, 0.45, 0.0),
    "gunmetal": ((0.3, 0.31, 0.34), 0.7, 0.4, 0.0),
    "hazard": ((0.08, 0.08, 0.08), 0.2, 0.6, 0.0),
    "coil": ((1.0, 0.65, 0.15), 0.6, 0.3, 0.8),
})


def build():
    reset()
    m = Mob("sentry")
    P = m.P
    # base: heavy disc with hazard ring and bolts
    m.local_cyl("base", 0.75, 0.22, (0, 0.11, 0), "iron_dark", axis="y", seg=28)
    m.local_cyl("base", 0.8, 0.05, (0, 0.24, 0), "warn", axis="y", seg=28)
    for k in range(12):
        a = k * math.tau / 12
        m.local_box("base", (0.12, 0.052, 0.06), (math.cos(a) * 0.78, 0.245, math.sin(a) * 0.78), "hazard",
                    rot=(0, -math.degrees(a), 0), bevel=0.005)
        m.local_cyl("base", 0.03, 0.03, (math.cos(a + 0.26) * 0.62, 0.23, math.sin(a + 0.26) * 0.62), "steel", axis="y", seg=8)
    # legs: hydraulic struts out along local -Z with clawed feet
    for i in range(3):
        g = "leg%d" % i
        m.spindle(g, P(g, (0, 0, 0)), P(g, (0, -0.22, -0.62)), [(0, 0.09), (0.5, 0.08), (1, 0.06)], "body", seg=10, flat=1.4)
        m.tube(g, P(g, (0, 0.06, -0.05)), P(g, (0, -0.12, -0.45)), 0.03, 0.03, "steel", seg=8)              # piston
        m.local_box(g, (0.24, 0.08, 0.26), (0, -0.25, -0.64), "iron_dark", bevel=0.02)
        for x in (-0.08, 0.08):
            m.spike(g, P(g, (x, -0.27, -0.75)), P(g, (x * 1.4, -0.3, -0.9)), 0.03, "steel")
    # telescoping column: three nested sleeves
    C = "column"
    for i, (r, y0, h) in enumerate(((0.3, 0.0, 0.4), (0.25, 0.35, 0.45), (0.2, 0.75, 0.42))):
        m.local_cyl(C, r, h, (0, y0 + h / 2, 0), "body" if i != 1 else "gunmetal", axis="y", seg=20)
        m.local_cyl(C, r + 0.03, 0.06, (0, y0 + h - 0.03, 0), "iron_dark", axis="y", seg=20)
    m.local_cyl(C, 0.3, 0.08, (0, 0.92, 0), "warn", axis="y", seg=20)
    for k in range(3):                                                                    # cable bundles
        a = k * math.tau / 3 + 0.5
        m.tube(C, P(C, (math.cos(a) * 0.3, 0.05, math.sin(a) * 0.3)), P(C, (math.cos(a) * 0.22, 1.15, math.sin(a) * 0.22)),
               0.025, 0.025, "hazard", seg=6)
    # turret head: angular armoured housing
    T = "turret"
    m.loft_y(T, [(-0.12, 0.42, 0.36, 0.0), (0.05, 0.47, 0.4, -0.02), (0.3, 0.4, 0.34, 0.02), (0.38, 0.28, 0.24, 0.04)],
             "body", seg=8)
    m.local_box(T, (0.92, 0.08, 0.78), (0, -0.1, 0), "iron_dark", bevel=0.02)
    for x in (-1, 1):
        m.local_box(T, (0.12, 0.34, 0.56), (x * 0.5, 0.13, 0), "iron_dark", bevel=0.03)          # cheek armour
        for k in range(3):
            m.local_box(T, (0.13, 0.03, 0.4), (x * 0.5, 0.05 + k * 0.08, 0.02), "gunmetal", bevel=0.005)
        m.local_box(T, (0.08, 0.1, 0.2), (x * 0.3, 0.2, 0.38), "gunmetal", bevel=0.01)           # heat sinks
    m.local_box(T, (0.2, 0.06, 0.06), (0, 0.33, -0.36), "warn", bevel=0.01)
    # barrel: long emitter with shroud
    B = "barrel"
    m.local_cyl(B, 0.13, 0.95, (0, 0, -0.45), "iron_dark", axis="z", seg=18, r_front=0.1)
    m.local_cyl(B, 0.17, 0.25, (0, 0, -0.05), "gunmetal", axis="z", seg=18)
    for k in range(4):
        a = k * math.tau / 4 + math.pi / 4
        m.local_box(B, (0.04, 0.04, 0.6), (math.cos(a) * 0.13, math.sin(a) * 0.13, -0.55), "gunmetal", bevel=0.01)
    m.local_cyl("lens", 0.16, 0.06, (0, 0, 0), "iron_dark", axis="z", seg=18)
    m.local_cyl("lens", 0.13, 0.04, (0, 0, -0.04), "head", axis="z", seg=18)                     # glowing lens
    for i in range(3):                                                                          # coils (spin)
        m.torus("coils", 0.17, 0.03, P("coils", (0, 0, -0.25 - i * 0.2)), "coil", axis="z", seg=20, seg_minor=6)
    # weak core: glowing orb in a cage
    K = "core"
    m.local_blob(K, (0.25, 0.25, 0.25), (0, 0, 0), "head", rough=0.03, seg=20)
    m.local_cyl(K, 0.3, 0.06, (0, -0.2, 0), "iron_dark", axis="y", seg=20)
    for k in range(4):
        a = k * math.tau / 4
        pts = [P(K, (math.cos(a) * 0.29 * math.sin(t), -0.18 + 0.47 * (1 - math.cos(t)) / 2, math.sin(a) * 0.29 * math.sin(t)))
               for t in [x * math.pi / 6 for x in range(1, 6)]]
        for p0, p1 in zip(pts, pts[1:]):
            m.tube(K, p0, p1, 0.02, 0.02, "gunmetal", seg=6)
    m.export()


if __name__ == "__main__":
    build()
