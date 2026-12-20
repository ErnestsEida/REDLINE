"""PHANTOM: floating hooded spectre in a tattered robe, glowing mask + halo, skeletal claws
-> assets/models/mobs/phantom.glb (Wraith inherits it). The body slot fades (the game animates its alpha),
so almost everything is body; mask / halo / palms are the head slot.   python3 tools/blender/mobs/build_phantom.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({"shade": ((0.12, 0.12, 0.2), 0.0, 0.8, 0.0), "pale_bone": ((0.85, 0.85, 0.9), 0.0, 0.5, 0.0)})


def build():
    reset()
    m = Mob("phantom")
    P = m.P
    # robe: flared bell with a ragged hem
    secs = [(0.08, 0.2, 0.16, 0), (-0.2, 0.28, 0.22, 0), (-0.5, 0.38, 0.32, 0.02), (-0.8, 0.5, 0.44, 0.04),
            (-0.98, 0.56, 0.5, 0.05)]
    m.loft_y("pelvis", secs, "body", seg=22, rough=0.04, seed=2)
    for k in range(11):
        a = k * math.tau / 11
        r0 = 0.52
        m.blade("pelvis", P("pelvis", (math.cos(a) * r0, -0.95, math.sin(a) * r0 * 0.9 + 0.05)),
                P("pelvis", (math.cos(a) * (r0 + 0.08), -1.25 - 0.08 * (k % 3), math.sin(a) * (r0 + 0.08) * 0.9 + 0.05)),
                0.22, 0.02, "body", hint=(math.cos(a), 0, math.sin(a)), taper=0.15)
    for i in range(5):                                                                    # swaying rags
        g = "rag_%d" % i
        out = m.D(g, (0, 0, 1))
        m.blade(g, P(g, (0, 0.02, 0)), P(g, (0, -0.5, 0.06)), 0.18, 0.02, "body", hint=out, taper=0.2)
    m.spindle("spine", P("spine", (0, -0.05, 0)), P("spine", (0, 0.3, 0)), [(0, 0.2), (1, 0.19)], "body", seg=14, flat=1.3)
    m.spindle("chest", P("chest", (0, -0.02, 0)), P("chest", (0, 0.4, 0)), [(0, 0.19), (0.6, 0.25), (1, 0.18)], "body",
              seg=16, flat=1.3)
    m.local_box("chest", (0.08, 0.38, 0.04), (0, 0.2, -0.17), "shade", bevel=0.01)          # sash
    for i in range(3):
        m.local_box("chest", (0.2 - i * 0.04, 0.02, 0.03), (0, 0.32 - i * 0.1, -0.18), "pale_bone", bevel=0.005)
    m.loft_y("collar", [(-0.04, 0.3, 0.26, 0), (0.08, 0.26, 0.22, 0.02), (0.16, 0.2, 0.17, 0.04)], "body", seg=18)
    # hood + glowing mask (head slot) + halo
    H = "head"
    for i in range(9):
        a = math.radians(-125 + i * 31)
        m.blade(H, P(H, (math.sin(a) * 0.19, 0.0, math.cos(a) * 0.19 + 0.04)),
                P(H, (math.sin(a) * 0.17, 0.42, math.cos(a) * 0.15 + 0.08)), 0.17, 0.025, "body",
                hint=m.D(H, (math.sin(a), 0, math.cos(a))), taper=0.6)
    m.local_blob(H, (0.16, 0.09, 0.17), (0, 0.4, 0.08), "body", rough=0.03)
    m.spike(H, P(H, (0, 0.42, 0.16)), P(H, (0, 0.5, 0.42)), 0.07, "body")
    m.local_blob(H, (0.14, 0.16, 0.1), (0, 0.22, 0.02), "shade", rough=0.0)                 # void inside
    m.local_blob(H, (0.12, 0.15, 0.04), (0, 0.21, -0.14), "head", rough=0.0, seg=16)        # mask
    for x in (-1, 1):
        m.local_blob(H, (0.035, 0.018, 0.02), (x * 0.055, 0.25, -0.175), "shade", rough=0.0)    # eye slits
        m.local_blob(H, (0.01, 0.06, 0.01), (x * 0.055, 0.19, -0.175), "shade", rough=0.0)      # tear lines
    m.torus(H, 0.22, 0.022, P(H, (0, 0.52, 0.06)), "head", axis="y", seg=28, seg_minor=6)
    for k in range(8):
        a = k * math.tau / 8
        m.spike(H, P(H, (math.cos(a) * 0.22, 0.52, math.sin(a) * 0.22 + 0.06)),
                P(H, (math.cos(a) * 0.3, 0.55, math.sin(a) * 0.3 + 0.06)), 0.015, "head", seg=5)
    m.local_box("jaw", (0.18, 0.07, 0.04), (0, -0.04, -0.01), "head", bevel=0.015)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.limb(sh, el, 0.09, 0.12, "body", seg=12, b_off=(0, 0.05, 0))                      # sleeve
        m.blade(sh, P(el, (0, 0.04, 0)), P(el, (0, -0.14, 0.05)), 0.2, 0.02, "body", hint=(side, 0, 0), taper=0.2)
        m.limb(el, ha, 0.035, 0.028, "pale_bone", seg=8)                                    # radius / ulna
        m.tube(el, P(el, (0.03, -0.02, 0)), P(ha, (0.025, 0.02, 0)), 0.02, 0.016, "pale_bone", seg=6)
        m.local_blob(ha, (0.065, 0.065, 0.05), (0, -0.04, 0), "head", rough=0.0, seg=12)     # glowing palm
        for f in range(3):
            fx = (f - 1) * 0.045
            m.horn(ha, P(ha, (fx, -0.08, -0.01)), m.D(ha, (fx, -1, -0.1)), m.D(ha, (0, -0.4, -1)), 0.24, 0.012,
                   "pale_bone", steps=4, seg=5)
    m.mirror(arm)
    m.export()


if __name__ == "__main__":
    build()
