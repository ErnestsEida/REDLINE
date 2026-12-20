"""THE HIGH PRIEST (boss): floating four-armed hierophant with a mitre, halo and sun staff
-> assets/models/mobs/high_priest.glb; also priest_totem.glb (its rune obelisk with a floating crystal).
    python3 tools/blender/mobs/build_high_priest.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "gold": ((1.0, 0.8, 0.3), 0.85, 0.3, 0.6),
    "vestment": ((0.18, 0.05, 0.22), 0.0, 0.8, 0.0),
    "eye_pink": ((1.0, 0.3, 0.9), 0.0, 0.3, 3.0),
    "stone": ((0.25, 0.22, 0.28), 0.0, 0.85, 0.0),
    "rune_purple": ((0.6, 0.35, 0.9), 0.0, 0.3, 1.5),
})


def priest():
    reset()
    m = Mob("high_priest")
    P = m.P
    # floating robe, gold hem bands, tatters
    m.loft_y("pelvis", [(0.5, 0.45, 0.38, 0), (0.0, 0.6, 0.52, 0), (-0.6, 0.82, 0.74, 0.02), (-1.1, 0.95, 0.88, 0.03)],
             "body", seg=24, rough=0.03)
    for y, r in ((-1.0, 0.94), (-0.75, 0.87)):
        m.loft_y("pelvis", [(y - 0.04, r + 0.01, r * 0.93 + 0.01, 0.03), (y + 0.04, r, r * 0.93, 0.03)], "gold", seg=24)
    m.blade("pelvis", P("pelvis", (0, 0.45, -0.4)), P("pelvis", (0, -1.05, -0.92)), 0.35, 0.03, "vestment",
            hint=(0, 0, -1), taper=1.2)
    for i in range(6):
        g = "tatter_%d" % i
        a = math.tau * i / 6
        m.blade(g, P(g, (0, 0.02, 0)), P(g, (math.cos(a) * 0.08, -0.62, math.sin(a) * 0.08)), 0.3, 0.025, "vestment",
                hint=(math.cos(a), 0, math.sin(a)), taper=0.25)
    m.spindle("spine", P("spine", (0, -0.02, 0)), P("spine", (0, 0.72, 0)), [(0, 0.36), (1, 0.4)], "body", seg=16, flat=1.3)
    m.local_box("spine", (0.82, 0.12, 0.58), (0, 0.1, 0), "gold", bevel=0.03)
    C = "chest"
    m.spindle(C, P(C, (0, -0.02, 0)), P(C, (0, 0.55, 0)), [(0, 0.4), (0.6, 0.5), (1, 0.36)], "body", seg=18, flat=1.4)
    m.local_box(C, (0.3, 0.3, 0.06), (0, 0.25, -0.33), "eye_pink", rot=(0, 0, 45), bevel=0.02)    # sigil
    m.local_box(C, (0.42, 0.42, 0.04), (0, 0.25, -0.31), "gold", rot=(0, 0, 45), bevel=0.01)
    m.loft_y(C, [(0.38, 0.65, 0.42, 0), (0.5, 0.6, 0.4, 0), (0.58, 0.3, 0.25, 0)], "gold", seg=20)   # mantle
    # head: veiled face (head slot) with eye slit, tall mitre
    H = "head"
    m.local_blob(H, (0.3, 0.32, 0.3), (0, 0.32, 0), "head", rough=0.02)
    m.local_box(H, (0.26, 0.05, 0.05), (0, 0.37, -0.29), "eye_pink", bevel=0.015)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        m.blade(H, P(H, (math.cos(a) * 0.28, 0.6, math.sin(a) * 0.28)), P(H, (math.cos(a) * 0.05, 1.45, math.sin(a) * 0.05)),
                0.38, 0.04, "gold", hint=(math.cos(a), 0.2, math.sin(a)), taper=0.15)
    m.local_cyl(H, 0.31, 0.1, (0, 0.62, 0), "gold", axis="y", seg=18)
    m.local_box(H, (0.05, 0.5, 0.04), (0, 0.95, -0.17), "eye_pink", rot=(-12, 0, 0), bevel=0.01)
    # halo (spins): ring + rays
    A = "halo"
    m.torus(A, 0.7, 0.04, P(A), "gold", axis="z", seg=36, seg_minor=6)
    for k in range(12):
        a = math.tau * k / 12
        m.local_box(A, (0.09, 0.09, 0.09), (math.cos(a) * 0.7, math.sin(a) * 0.7, 0), "eye_pink", rot=(0, 0, math.degrees(a) + 45),
                    bevel=0.015)
        m.spike(A, P(A, (math.cos(a) * 0.76, math.sin(a) * 0.76, 0)), P(A, (math.cos(a) * 0.98, math.sin(a) * 0.98, 0)),
                0.03, "gold", seg=5)
    # four arms (upper + forearm pivots)
    for nm in ("ua_l", "ua_r", "la_l", "la_r"):
        side = -1 if nm.endswith("_l") else 1
        m.local_blob(nm, (0.13, 0.1, 0.13), (0, 0, 0), "gold", rough=0.0)
        m.spindle(nm, P(nm, (0, 0, 0)), P(nm, (0, -0.6, 0)), [(0, 0.1), (1, 0.13)], "body", seg=12)
        f = nm + "_f"
        m.spindle(f, P(f, (0, 0, 0)), P(f, (0, -0.48, 0)), [(0, 0.13), (0.4, 0.15), (1, 0.18)], "body", seg=12)   # sleeve
        m.local_cyl(f, 0.18, 0.04, (0, -0.47, 0), "gold", axis="y", seg=14)
        m.limb(f, f, 0.04, 0.035, "bone", a_off=(0, -0.42, 0), b_off=(0, -0.55, 0), seg=8)
        m.local_blob(f, (0.1, 0.1, 0.1), (0, -0.58, 0), "eye_pink", rough=0.0, seg=12)
    # sun staff
    S = "staff"
    m.local_cyl(S, 0.04, 2.6, (0, 0.3, 0), "gold", axis="y", seg=10)
    for y in (-0.6, 0.2, 1.0):
        m.local_cyl(S, 0.06, 0.08, (0, y, 0), "vestment", axis="y", seg=10)
    m.local_blob(S, (0.2, 0.2, 0.2), (0, 1.65, 0), "eye_pink", rough=0.0, seg=16)
    m.torus(S, 0.28, 0.04, P(S, (0, 1.65, 0)), "gold", axis="z", seg=24, seg_minor=6) if False else None
    for k in range(16):
        a0, a1 = math.tau * k / 16, math.tau * (k + 1) / 16
        m.tube(S, P(S, (math.cos(a0) * 0.28, 1.65 + math.sin(a0) * 0.28, 0)),
               P(S, (math.cos(a1) * 0.28, 1.65 + math.sin(a1) * 0.28, 0)), 0.035, 0.035, "gold", seg=6)
        if k % 2 == 0:
            m.spike(S, P(S, (math.cos(a0) * 0.3, 1.65 + math.sin(a0) * 0.3, 0)),
                    P(S, (math.cos(a0) * 0.48, 1.65 + math.sin(a0) * 0.48, 0)), 0.03, "gold", seg=5)
    m.export()


def totem():
    reset()
    m = Mob("priest_totem")
    P = m.P
    V = "VISUAL"
    m.local_cyl(V, 0.62, 0.3, (0, 0.15, 0), "stone", axis="y", seg=8)
    m.loft_y(V, [(0.3, 0.38, 0.38, 0), (1.4, 0.32, 0.32, 0), (2.45, 0.24, 0.24, 0), (2.55, 0.3, 0.3, 0)], "body", seg=6)
    for i in range(4):
        y = 0.6 + i * 0.5
        r = 0.4 - i * 0.03
        for k in range(6):
            a0, a1 = math.tau * k / 6 + i * 0.4, math.tau * (k + 1) / 6 + i * 0.4
            m.tube(V, P(V, (math.cos(a0) * r, y, math.sin(a0) * r)), P(V, (math.cos(a1) * r, y, math.sin(a1) * r)), 0.035, 0.035,
                   "rune_purple", seg=5)
    for k in range(3):
        a = math.tau * k / 3
        m.spike(V, P(V, (math.cos(a) * 0.25, 2.5, math.sin(a) * 0.25)), P(V, (math.cos(a) * 0.45, 2.95, math.sin(a) * 0.45)),
                0.06, "stone")
    # floating crystal (head slot) at the weak point
    m.spindle(V, P(V, (0, 2.0, 0)), P(V, (0, 3.1, 0)), [(0, 0.02), (0.45, 0.34), (1, 0.02)], "head", seg=6)
    m.export()


if __name__ == "__main__":
    priest()
    totem()
