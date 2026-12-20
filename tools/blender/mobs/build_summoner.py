"""SUMMONER: tall horned necromancer with a skull-and-crescent staff -> assets/models/mobs/summoner.glb
    python3 tools/blender/mobs/build_summoner.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "shroud": ((0.1, 0.06, 0.08), 0.0, 0.85, 0.0),
    "gold": ((0.8, 0.6, 0.2), 0.85, 0.3, 0.3),
})


def build():
    reset()
    m = Mob("summoner")
    P = m.P
    # robe skirt (body slot) with gold hem and front panel
    m.loft_y("pelvis", [(0.05, 0.22, 0.17, 0), (-0.3, 0.3, 0.25, 0.01), (-0.7, 0.42, 0.37, 0.03), (-0.98, 0.5, 0.45, 0.04)],
             "body", seg=22, rough=0.03)
    m.loft_y("pelvis", [(-0.92, 0.505, 0.455, 0.04), (-0.99, 0.51, 0.46, 0.04)], "gold", seg=22)
    m.blade("pelvis", P("pelvis", (0, 0.02, -0.19)), P("pelvis", (0, -0.9, -0.42)), 0.2, 0.02, "shroud", hint=(0, 0, -1),
            taper=1.4)
    m.local_box("pelvis", (0.5, 0.07, 0.38), (0, 0.05, 0), "gold", bevel=0.02)
    m.spindle("spine", P("spine", (0, -0.03, 0)), P("spine", (0, 0.3, 0)), [(0, 0.18), (1, 0.19)], "body", seg=14, flat=1.3)
    m.spindle("chest", P("chest", (0, -0.02, 0)), P("chest", (0, 0.62, 0)), [(0, 0.19), (0.6, 0.24), (1, 0.17)], "body",
              seg=16, flat=1.35)
    m.local_blob("chest", (0.34, 0.1, 0.22), (0, 0.6, 0.02), "shroud", seed=2)                # mantle
    m.local_box("chest", (0.14, 0.14, 0.03), (0, 0.35, -0.2), "head", rot=(0, 0, 45), bevel=0.01)   # sigil (glows)
    m.local_box("chest", (0.2, 0.2, 0.02), (0, 0.35, -0.19), "gold", rot=(0, 0, 45), bevel=0.005)
    for i in range(5):                                                                         # bone necklace
        a = math.radians(-60 + i * 30)
        m.local_blob("chest", (0.025, 0.04, 0.02), (math.sin(a) * 0.17, 0.52 - math.cos(a) * 0.06, -0.19), "bone",
                     rough=0.0)
    # skull face under a deep hood, curling horns
    H = "head"
    m.local_blob(H, (0.14, 0.17, 0.15), (0, 0.2, -0.02), "bone", seed=3, rough=0.03)
    for x in (-1, 1):
        m.local_blob(H, (0.04, 0.03, 0.02), (x * 0.06, 0.22, -0.155), "shroud", rough=0.0)
        m.ball(H, 0.02, P(H, (x * 0.06, 0.22, -0.16)), "head", seg=8)                          # eyes (glow)
    m.local_blob(H, (0.08, 0.03, 0.03), (0, 0.1, -0.15), "shroud", rough=0.0)                 # mouth
    for i in range(9):
        a = math.radians(-125 + i * 31)
        m.blade(H, P(H, (math.sin(a) * 0.2, 0.02, math.cos(a) * 0.2 + 0.04)),
                P(H, (math.sin(a) * 0.18, 0.46, math.cos(a) * 0.16 + 0.08)), 0.18, 0.025, "body",
                hint=m.D(H, (math.sin(a), 0, math.cos(a))), taper=0.6)
    m.local_blob(H, (0.17, 0.09, 0.18), (0, 0.44, 0.08), "body", rough=0.02)
    for x in (-1, 1):
        m.horn(H, P(H, (x * 0.15, 0.42, 0.04)), (x, 0.8, 0.2), (x * 0.2, -0.3, 1), 0.55, 0.055, "bone", steps=8, seg=8)
        m.local_box("shoulder" + ("_l" if x < 0 else "_r"), (0.28, 0.1, 0.32), (0, 0.1, 0), "gold", bevel=0.02)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.limb(sh, el, 0.08, 0.1, "body", seg=10, b_off=(0, 0.05, 0))
        m.limb(el, ha, 0.1, 0.13, "body", seg=10, b_off=(0, 0.06, 0))                         # flared sleeve
        m.local_cyl(el, 0.13, 0.04, (0, -0.32, 0), "gold", axis="y", seg=12)
        m.local_blob(ha, (0.045, 0.06, 0.035), (0, -0.04, 0), "bone", seed=5)
        for f in range(4):
            m.horn(ha, P(ha, ((f - 1.5) * 0.022, -0.08, 0)), m.D(ha, (0, -1, 0)), m.D(ha, (0, -0.5, -1)), 0.14, 0.009,
                   "bone", steps=3, seg=5)
    m.mirror(arm)
    # staff: gnarled shaft, crescent, skull, glowing orb (head slot)
    S = "staff"
    m.tube(S, P(S, (0, -0.7, 0)), P(S, (0.02, 0.4, 0)), 0.035, 0.032, "shroud", seg=8, rough=0.15, seed=4)
    m.tube(S, P(S, (0.02, 0.4, 0)), P(S, (0, 1.25, 0)), 0.032, 0.03, "shroud", seg=8, rough=0.15, seed=5)
    for y in (-0.2, 0.6):
        m.local_cyl(S, 0.045, 0.06, (0.01, y, 0), "gold", axis="y", seg=10)
    m.local_blob(S, (0.09, 0.1, 0.1), (0, 1.22, 0), "bone", rough=0.04)                       # skull cap
    for k in range(9):                                                                         # crescent
        a0, a1 = math.radians(200 + k * 16), math.radians(200 + (k + 1) * 16)
        r = 0.21
        m.tube(S, P(S, (math.cos(a0) * r, 1.45 + math.sin(a0) * r, 0)), P(S, (math.cos(a1) * r, 1.45 + math.sin(a1) * r, 0)),
               0.025 + 0.015 * math.sin(k / 8 * math.pi), 0.025 + 0.015 * math.sin((k + 1) / 8 * math.pi), "gold", seg=6)
    m.local_blob(S, (0.12, 0.12, 0.12), (0, 1.45, 0), "head", rough=0.0, seg=16)
    m.export()


if __name__ == "__main__":
    build()
