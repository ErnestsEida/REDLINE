"""THE PESTILENT (boss): 4 m plague doctor in a layered greatcoat, beaked mask, wide hat, toxic censer
-> assets/models/mobs/pestilent.glb.  Slots: body (coat), head (mask), plague_eye, censer_glow.
    python3 tools/blender/mobs/build_pestilent.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "brass": ((0.7, 0.55, 0.25), 0.75, 0.35, 0.0),
    "vial": ((0.4, 1.0, 0.3), 0.0, 0.2, 1.5),
    "plague_eye": ((0.5, 1.0, 0.2), 0.0, 0.3, 3.0),
    "censer_glow": ((0.45, 1.0, 0.25), 0.0, 0.3, 2.5),
    "hat": ((0.15, 0.11, 0.08), 0.0, 0.8, 0.0),
})


def build():
    reset()
    m = Mob("pestilent")
    P = m.P
    C = "coat"
    # greatcoat: flared skirt + torso, layered flaps, belt with vials, buttons, cape shoulders
    m.loft_y(C, [(0.1, 0.98, 0.9, 0.02), (0.6, 0.86, 0.78, 0.01), (1.3, 0.66, 0.58, 0), (1.9, 0.6, 0.5, 0),
                 (2.6, 0.66, 0.46, 0), (3.2, 0.68, 0.45, 0), (3.45, 0.4, 0.32, 0)], "body", seg=24, rough=0.03, seed=2)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        m.blade(C, P(C, (math.cos(a) * 0.7, 1.7, math.sin(a) * 0.6)), P(C, (math.cos(a) * 1.05, 0.15, math.sin(a) * 0.95)),
                0.55, 0.05, "body", hint=(math.cos(a), 0, math.sin(a)), taper=1.1)
    m.local_box(C, (1.35, 0.16, 1.05), (0, 1.9, 0), "leather", bevel=0.04)
    m.local_box(C, (0.2, 0.2, 0.06), (0, 1.9, -0.53), "brass", bevel=0.02)
    for k in range(5):
        x = -0.55 + k * 0.27
        m.local_cyl(C, 0.07, 0.26, (x, 1.75, -0.55), "vial", axis="y", seg=10)
        m.local_cyl(C, 0.04, 0.06, (x, 1.91, -0.55), "brass", axis="y", seg=8)
    for k in range(6):
        m.ball(C, 0.055, P(C, (0.12, 2.25 + k * 0.17, -0.47 + k * 0.005)), "brass", seg=8)
    m.blade(C, P(C, (-0.02, 3.3, -0.46)), P(C, (-0.1, 2.0, -0.6)), 0.4, 0.04, "body", hint=(0, 0, -1), taper=1.2)   # lapel
    m.loft_y(C, [(3.0, 0.95, 0.6, 0), (3.3, 0.88, 0.55, 0), (3.5, 0.5, 0.4, 0)], "leather", seg=20)       # cape shoulders
    for s in (-1, 1):
        m.spindle(C, P(C, (s * 0.72, 3.3, 0)), P(C, (s * 0.95, 2.15, -0.05)), [(0, 0.2), (0.6, 0.22), (1, 0.25)], "body", seg=14)
        m.blob(C, (0.18, 0.2, 0.18), P(C, (s * 0.98, 2.0, -0.05)), "leather", seed=4 + s)                  # gloves
        for f in range(3):
            m.spike(C, P(C, (s * (0.95 + (f - 1) * 0.05), 1.85, -0.12)), P(C, (s * (0.98 + (f - 1) * 0.07), 1.65, -0.18)),
                    0.04, "leather")
    # beaked mask (head slot), lenses, hat
    m.blob(C, (0.36, 0.4, 0.38), P(C, (0, 3.78, 0)), "head", seed=6, rough=0.03)
    m.spindle(C, P(C, (0, 3.68, -0.25)), P(C, (0, 3.42, -1.2)), [(0, 0.2), (0.5, 0.13), (1, 0.02)], "head", seg=14)
    for k in range(4):
        m.local_cyl(C, 0.17 - k * 0.03, 0.03, (0, 3.64 - k * 0.06, -0.38 - k * 0.18), "brass", axis="z", seg=12)
    for s in (-1, 1):
        m.local_cyl(C, 0.14, 0.08, (s * 0.18, 3.86, -0.33), "brass", axis="z", seg=16)
        m.local_cyl(C, 0.1, 0.04, (s * 0.18, 3.86, -0.38), "plague_eye", axis="z", seg=16)
    m.local_cyl(C, 0.9, 0.06, (0, 4.12, 0), "hat", axis="y", seg=28)
    m.local_cyl(C, 0.42, 0.5, (0, 4.4, 0), "hat", axis="y", seg=22, r_front=None)
    m.local_cyl(C, 0.44, 0.09, (0, 4.2, 0), "brass", axis="y", seg=22)
    # censer on a chain (swings)
    Z = "censer"
    for k in range(5):
        m.torus(Z, 0.05, 0.016, P(Z, (0, -0.1 - k * 0.14, 0)), "brass", axis="x" if k % 2 else "z", seg=10, seg_minor=5)
    m.local_cyl(Z, 0.12, 0.2, (0, -0.82, 0), "brass", axis="y", seg=12)
    m.local_blob(Z, (0.22, 0.22, 0.22), (0, -1.1, 0), "censer_glow", rough=0.0, seg=16)
    for k in range(8):                                                                   # cage bars
        a = k * math.tau / 8
        pts = [P(Z, (math.cos(a) * 0.32 * math.sin(t), -1.1 + 0.32 * math.cos(t), math.sin(a) * 0.32 * math.sin(t)))
               for t in [x * math.pi / 6 for x in range(0, 7)]]
        for p0, p1 in zip(pts, pts[1:]):
            m.tube(Z, p0, p1, 0.022, 0.022, "brass", seg=5)
    m.local_cyl(Z, 0.33, 0.05, (0, -1.1, 0), "brass", axis="y", seg=16)
    m.export()


if __name__ == "__main__":
    build()
