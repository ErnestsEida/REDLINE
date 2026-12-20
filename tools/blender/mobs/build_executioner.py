"""THE EXECUTIONER (boss): 4 m hooded headsman, bare scarred chest, leather apron, huge bearded axe
-> assets/models/mobs/executioner.glb.  Slots: body (skin), head (hood), hoodglow (eyes + axe edge).
    python3 tools/blender/mobs/build_executioner.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "rust": ((0.45, 0.2, 0.12), 0.5, 0.6, 0.0),
    "axe_steel": ((0.55, 0.55, 0.6), 0.85, 0.32, 0.0),
    "hoodglow": ((1.0, 0.15, 0.05), 0.0, 0.3, 3.0),
    "scar": ((0.35, 0.1, 0.08), 0.0, 0.5, 0.0),
})


def build():
    reset()
    m = Mob("executioner")
    P = m.P
    V = "VISUAL"
    # torso: barrel chest + gut (body slot), scars, straps, chains
    m.loft_y(V, [(1.5, 0.62, 0.42, 0), (1.85, 0.7, 0.46, -0.04), (2.3, 0.74, 0.44, -0.02), (2.7, 0.78, 0.42, 0.0),
                 (2.95, 0.62, 0.36, 0.02), (3.05, 0.3, 0.25, 0.02)], "body", seg=22, rough=0.04, seed=3)
    for k in range(4):
        y = 1.95 + k * 0.25
        m.tube(V, P(V, (-0.5 + k * 0.1, y, -0.44)), P(V, (-0.15 + k * 0.12, y + 0.18, -0.46)), 0.025, 0.02, "scar", seg=5)
    for s in (-1, 1):                                                                   # crossed straps
        m.tube(V, P(V, (s * 0.7, 2.85, -0.25)), P(V, (-s * 0.6, 1.75, -0.45)), 0.07, 0.07, "leather", seg=8)
        m.tube(V, P(V, (s * 0.7, 2.85, 0.25)), P(V, (-s * 0.6, 1.75, 0.42)), 0.07, 0.07, "leather", seg=8)
    m.local_box(V, (0.22, 0.22, 0.08), (0, 2.3, -0.5), "rust", bevel=0.03)              # strap ring
    for k in range(6):                                                                  # chain on the chest
        m.torus(V, 0.07, 0.022, P(V, (-0.45 + k * 0.17, 2.6 - abs(k - 2.5) * 0.05, -0.47)), "axe_steel", axis="z",
                seg=10, seg_minor=5)
    m.local_box(V, (1.55, 0.2, 0.92), (0, 1.62, 0), "leather", bevel=0.05)              # belt
    m.local_box(V, (0.32, 0.26, 0.1), (0, 1.62, -0.48), "axe_steel", bevel=0.03)
    m.blade(V, P(V, (0, 1.6, -0.46)), P(V, (0, 0.6, -0.55)), 1.15, 0.06, "leather", hint=(0, 0, -1), taper=0.85)   # apron
    m.blade(V, P(V, (0, 1.6, 0.46)), P(V, (0, 0.9, 0.52)), 1.0, 0.06, "leather", hint=(0, 0, 1), taper=0.8)
    # shoulders: leather pads, left arm hanging (static), hood + mantle
    for s in (-1, 1):
        m.blob(V, (0.42, 0.36, 0.42), P(V, (s * 0.85, 2.85, 0)), "leather", seed=4 + s)
    m.spindle(V, P(V, (-0.9, 2.75, 0)), P(V, (-1.08, 1.65, 0.0)), [(0, 0.22), (0.3, 0.26), (1, 0.19)], "body", seg=14, rough=0.04)
    m.spindle(V, P(V, (-1.08, 1.65, 0)), P(V, (-1.12, 1.0, -0.1)), [(0, 0.2), (1, 0.17)], "body", seg=14)
    m.local_cyl(V, 0.22, 0.4, (-1.1, 1.3, -0.05), "leather", axis="y", seg=14)
    m.blob(V, (0.2, 0.2, 0.2), P(V, (-1.13, 0.9, -0.12)), "body", seed=6)               # fist
    # hood (head slot) + pointed tip + glowing eye holes + mantle
    m.loft_y(V, [(2.95, 0.6, 0.5, 0.02), (3.1, 0.48, 0.44, 0.0), (3.45, 0.42, 0.42, 0.0), (3.75, 0.34, 0.34, 0.06),
                 (4.0, 0.18, 0.2, 0.2), (4.18, 0.03, 0.04, 0.36)], "head", seg=18, rough=0.03)
    for s in (-1, 1):
        m.local_box(V, (0.16, 0.08, 0.06), (s * 0.17, 3.48, -0.4), "hoodglow", bevel=0.02)
        m.local_box(V, (0.2, 0.12, 0.05), (s * 0.17, 3.48, -0.38), "iron_dark", bevel=0.02)
    for k in range(8):                                                                  # mantle points
        a = k * math.tau / 8
        m.blade(V, P(V, (math.cos(a) * 0.55, 3.0, math.sin(a) * 0.45)), P(V, (math.cos(a) * 0.82, 2.6, math.sin(a) * 0.62)),
                0.4, 0.04, "head", hint=(math.cos(a), 0.4, math.sin(a)), taper=0.15)
    # legs (one pivot each)
    for s, g in ((-1, "leg_l"), (1, "leg_r")):
        m.spindle(g, P(g, (0, 0.05, 0)), P(g, (0, -0.8, 0)), [(0, 0.27), (0.5, 0.3), (1, 0.22)], "leather", seg=14)
        m.spindle(g, P(g, (0, -0.8, 0)), P(g, (0, -1.35, 0)), [(0, 0.2), (0.4, 0.22), (1, 0.17)], "body", seg=14)
        m.local_box(g, (0.46, 0.24, 0.14), (0, -0.85, -0.24), "axe_steel", bevel=0.04)  # knee guard
        m.local_box(g, (0.46, 0.22, 0.66), (0, -1.42, -0.08), "rust", bevel=0.05)      # boot
        for k in range(3):
            m.local_cyl(g, 0.21, 0.05, (0, -1.05 - k * 0.1, 0), "leather", axis="y", seg=14)
    # right arm (shoulder pivot) + axe
    A = "arm_r"
    m.spindle(A, P(A, (0, 0, 0)), P(A, (0, -0.7, 0)), [(0, 0.24), (0.35, 0.27), (1, 0.2)], "body", seg=14, rough=0.04)
    m.spindle(A, P(A, (0, -0.7, 0)), P(A, (0, -1.25, -0.05)), [(0, 0.2), (1, 0.18)], "body", seg=14)
    m.local_cyl(A, 0.22, 0.4, (0, -1.15, -0.03), "leather", axis="y", seg=14)
    m.blob(A, (0.2, 0.2, 0.2), P(A, (0, -1.35, -0.1)), "body", seed=8)
    X = "axe"
    m.local_cyl(X, 0.06, 3.2, (0, 0, -0.9), "leather", axis="z", seg=10)                  # haft
    for k in range(4):
        m.local_cyl(X, 0.075, 0.05, (0, 0, -0.1 + k * 0.25), "axe_steel", axis="z", seg=10)
    m.local_box(X, (0.2, 0.4, 0.4), (0, 0, -1.8), "rust", bevel=0.04)                      # socket
    # bearded axe head: a lofted crescent blade toward -Z, glowing edge
    pts = []
    for k in range(9):
        t = k / 8
        y = -0.25 + t * 1.45
        z = -2.0 - 0.75 * math.sin(t * math.pi) - 0.05
        pts.append((y, z))
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        m.blade(X, P(X, (0, (y0 + y1) / 2, -1.85)), P(X, (0, (y0 + y1) / 2, (z0 + z1) / 2)), abs(y1 - y0) + 0.05, 0.12,
                "axe_steel", hint=(1, 0, 0), taper=0.7)
        m.tube(X, P(X, (0, y0, z0)), P(X, (0, y1, z1)), 0.04, 0.04, "hoodglow", seg=6)
    m.local_box(X, (0.16, 0.25, 0.3), (0, 0.0, -1.55), "axe_steel", bevel=0.03)          # back spike block
    m.spike(X, P(X, (0, 0.0, -1.6)), P(X, (0, 0.0, -1.2)), 0.1, "axe_steel")
    m.export()


if __name__ == "__main__":
    build()
