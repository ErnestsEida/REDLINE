"""SPITTER: tall hooded cultist with a long neck and a glowing throat sac -> assets/models/mobs/spitter.glb
(Acid Spitter inherits it). The throat sac stays the game's own mesh (it swells on wind-up).
    python3 tools/blender/mobs/build_spitter.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "robe": ((0.16, 0.07, 0.2), 0.0, 0.85, 0.0),
    "robe_dark": ((0.07, 0.03, 0.09), 0.0, 0.9, 0.0),
    "trim": ((0.78, 0.56, 0.2), 0.8, 0.35, 0.3),
    "eye_pink": ((1.0, 0.35, 0.9), 0.0, 0.3, 3.0),
})


def build():
    reset()
    m = Mob("spitter")
    P = m.P
    m.local_blob("pelvis", (0.18, 0.1, 0.14), (0, 0, 0), "robe_dark", seed=1)
    m.local_box("pelvis", (0.4, 0.06, 0.3), (0, 0.06, 0), "trim", bevel=0.02)        # belt
    m.local_box("pelvis", (0.08, 0.09, 0.03), (0, 0.06, -0.16), "trim", bevel=0.01)  # buckle
    m.spindle("spine", P("spine", (0, -0.03, 0)), P("spine", (0, 0.26, 0)), [(0, 0.15), (1, 0.16)], "robe", seg=12, flat=1.3)
    # chest: robe torso, mantle, trim stripe (the sac sits at the front of the chest)
    m.spindle("chest", P("chest", (0, -0.02, 0.02)), P("chest", (0, 0.5, 0.02)),
              [(0, 0.16), (0.5, 0.2), (0.85, 0.2), (1, 0.13)], "robe", seg=16, flat=1.3)
    m.local_blob("chest", (0.38, 0.09, 0.2), (0, 0.48, 0.02), "robe_dark", seed=3, rough=0.03)   # mantle
    m.local_box("chest", (0.06, 0.42, 0.02), (0.0, 0.22, -0.2), "trim", bevel=0.008)
    for x in (-0.26, 0.26):
        m.local_blob("chest", (0.06, 0.03, 0.06), (x, 0.55, 0.0), "trim", rough=0.0)            # mantle studs
    # long neck (pale skin, body slot) + hood
    m.limb("neck", "head", 0.055, 0.05, "body", a_off=(0, 0.0, 0), b_off=(0, 0.04, 0.0), seg=10)
    m.local_blob("head", (0.13, 0.17, 0.15), (0, 0.2, -0.02), "head", seed=4, rough=0.03)        # gaunt face
    for x in (-1, 1):
        m.ball("head", 0.028, P("head", (x * 0.06, 0.24, -0.155)), "eye_pink", seg=8)
        m.local_blob("head", (0.045, 0.02, 0.02), (x * 0.06, 0.27, -0.15), "robe_dark", rough=0.0)   # brow shadow
    m.local_box("head", (0.1, 0.012, 0.02), (0, 0.13, -0.15), "robe_dark", bevel=0.004)          # mouth slit
    # hood: a shell around the head, open at the front
    for i in range(9):
        a = math.radians(-120 + i * 30)
        p0 = P("head", (math.sin(a) * 0.2, 0.05, math.cos(a) * 0.2 + 0.03))
        p1 = P("head", (math.sin(a) * 0.19, 0.44, math.cos(a) * 0.17 + 0.06))
        m.blade("head", p0, p1, 0.16, 0.025, "robe", hint=m.D("head", (math.sin(a), 0, math.cos(a))), taper=0.7)
    m.local_blob("head", (0.17, 0.08, 0.17), (0, 0.42, 0.07), "robe", seed=5, rough=0.02)
    m.local_box("head", (0.36, 0.035, 0.05), (0, 0.42, -0.13), "trim", rot=(-12, 0, 0), bevel=0.01)
    m.spike("head", P("head", (0, 0.45, 0.12)), P("head", (0, 0.6, 0.3)), 0.06, "robe_dark")     # hood tip

    # robe panels (sway with their pivots)
    for i in range(4):
        g = "robe%d" % i
        out = m.D(g, (0, 0, 1))
        m.blade(g, P(g, (0, 0.02, 0.0)), P(g, (0, -0.78, 0.07)), 0.24, 0.025, "robe", hint=out, taper=1.35)
        m.blade(g, P(g, (0, -0.74, 0.075)), P(g, (0, -0.8, 0.08)), 0.33, 0.035, "trim", hint=out, taper=1.0)

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.1, 0.08, 0.1), (0, 0.02, 0), "robe_dark", seed=6)
        m.limb(sh, el, 0.07, 0.065, "robe", seg=10)                                  # sleeve
        m.limb(el, ha, 0.065, 0.09, "robe", seg=10, b_off=(0, 0.03, 0))              # flared cuff
        m.limb(el, ha, 0.03, 0.026, "body", seg=8)
        m.local_blob(ha, (0.04, 0.05, 0.025), (0, -0.04, 0), "head", seed=7)
        for i in range(4):
            x = (i - 1.5) * 0.022
            m.horn(ha, P(ha, (x, -0.08, 0)), m.D(ha, (x, -1, -0.05)), m.D(ha, (0, -0.5, -1)), 0.2, 0.009, "head",
                   steps=4, seg=5)
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.07, 0.055, "robe_dark", seg=8)
        m.limb(kn, ft, 0.05, 0.045, "leather", seg=8, b_off=(0, 0.05, 0))
        m.local_blob(ft, (0.055, 0.04, 0.1), (0, 0.04, -0.04), "leather", seed=8)
    m.mirror(leg)
    m.export()


if __name__ == "__main__":
    build()
