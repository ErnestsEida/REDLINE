"""THE MIRROR (boss): a chrome duelist android - your reflection - with blade wings, a revolver / shotgun
and a coin -> assets/models/mobs/mirror.glb.  Slots: body (chrome), head (visor weak point), wingglow.
    python3 tools/blender/mobs/build_mirror.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "dark": ((0.12, 0.12, 0.15), 0.6, 0.4, 0.0),
    "core_red": ((0.9, 0.12, 0.1), 0.0, 0.3, 2.2),
    "wingglow": ((1.0, 0.25, 0.15), 0.0, 0.3, 1.5),
    "wood": ((0.45, 0.22, 0.1), 0.0, 0.6, 0.0),
})


def build():
    reset()
    m = Mob("mirror")
    P = m.P
    m.local_blob("pelvis", (0.17, 0.09, 0.12), (0, 0, 0), "dark", rough=0.0)
    m.local_box("pelvis", (0.3, 0.12, 0.05), (0, -0.02, -0.11), "body", rot=(6, 0, 0), bevel=0.02)
    m.spindle("spine", P("spine", (0, -0.03, 0)), P("spine", (0, 0.24, 0)), [(0, 0.13), (1, 0.15)], "dark", seg=14, flat=1.3)
    for i in range(3):
        m.local_box("spine", (0.3 - i * 0.02, 0.05, 0.24), (0, 0.03 + i * 0.07, 0), "body", bevel=0.015)
    C = "chest"
    m.loft_y(C, [(0.0, 0.19, 0.13, 0), (0.15, 0.27, 0.16, -0.01), (0.36, 0.28, 0.17, -0.01), (0.48, 0.2, 0.13, 0.0)], "body",
             seg=18)
    m.local_cyl(C, 0.08, 0.04, (0, 0.3, -0.16), "core_red", axis="z", seg=18)                     # chest core
    m.ring(C, 0.08, 0.11, 0.04, P(C, (0, 0.3, -0.16)), "dark", axis="z", seg=18)
    for x in (-1, 1):
        m.local_box(C, (0.02, 0.26, 0.02), (x * 0.14, 0.24, -0.16), "core_red", bevel=0.005)
    m.local_box(C, (0.4, 0.1, 0.1), (0, 0.52, -0.04), "body", bevel=0.03)                        # collar
    m.local_box(C, (0.3, 0.26, 0.08), (0, 0.3, 0.15), "dark", bevel=0.02)                        # back mount
    m.limb("neck", "head", 0.06, 0.055, "dark", b_off=(0, 0.03, 0), seg=10)
    H = "head"
    m.local_blob(H, (0.15, 0.15, 0.16), (0, 0.2, 0.02), "body", rough=0.0, seg=20)
    m.local_blob(H, (0.13, 0.05, 0.04), (0, 0.22, -0.13), "head", rough=0.0, seg=16)            # visor (weak point)
    m.local_box(H, (0.04, 0.2, 0.32), (0, 0.38, 0.03), "body", bevel=0.015)                      # fin
    m.local_box(H, (0.045, 0.05, 0.2), (0, 0.42, 0.0), "core_red", bevel=0.01)
    m.local_blob(H, (0.1, 0.04, 0.05), (0, 0.08, -0.1), "dark", rough=0.0)

    def limbs(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        m.local_blob(sh, (0.1, 0.08, 0.1), (side * 0.02, 0.02, 0), "body", rough=0.0)
        m.limb(sh, el, 0.055, 0.05, "dark", seg=10)
        m.local_box(sh, (0.09, 0.22, 0.09), (0, -0.16, 0), "body", bevel=0.02)
        m.local_blob(el, (0.065, 0.06, 0.07), (0, 0, 0), "body", rough=0.0)
        m.limb(el, ha, 0.05, 0.045, "dark", seg=10)
        m.local_cyl(el, 0.06, 0.2, (0, -0.17, 0), "body", axis="y", seg=12)
        m.local_blob(ha, (0.05, 0.055, 0.045), (0, -0.04, 0), "dark", rough=0.0)
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.075, 0.06, "dark", seg=10)
        m.local_box(hp, (0.13, 0.3, 0.13), (0, -0.2, 0), "body", bevel=0.03)
        m.local_blob(kn, (0.08, 0.07, 0.07), (0, 0, -0.06), "body", rough=0.0)
        m.limb(kn, ft, 0.06, 0.05, "dark", seg=10)
        m.local_cyl(kn, 0.07, 0.3, (0, -0.22, 0), "body", axis="y", seg=12)
        m.local_box(ft, (0.12, 0.07, 0.24), (0, 0.04, -0.07), "body", bevel=0.02)
        m.local_box(ft, (0.11, 0.02, 0.2), (0, 0.0, -0.08), "core_red", bevel=0.005)          # glowing soles
        # wings: three blades each (wingglow), with a hinge
        w = "wing" + s
        m.local_blob(w, (0.07, 0.07, 0.05), (0, 0, 0), "dark", rough=0.0)
        for i in range(3):
            a = math.radians(55 + i * 15)
            L = 0.65 - i * 0.12
            base = P(w, (side * (0.06 + i * 0.06), -0.02 - i * 0.02, 0.02))
            tip = P(w, (side * (0.06 + i * 0.06 + math.sin(a) * L), -0.02 - i * 0.02 - math.cos(a) * L, 0.08))
            m.blade(w, base, tip, 0.07, 0.015, "wingglow", hint=(0, 0, 1), taper=0.1)
    m.mirror(limbs)
    # revolver + shotgun (toggled by the game) and the gun pivot
    R = "revolver_g"
    m.local_box(R, (0.05, 0.065, 0.3), (0, 0.0, -0.12), "body", bevel=0.01)
    m.local_cyl(R, 0.045, 0.08, (0, 0.0, 0.03), "dark", axis="z", seg=10)
    m.local_box(R, (0.045, 0.14, 0.06), (0, -0.08, 0.09), "dark", rot=(-12, 0, 0), bevel=0.01)
    m.local_box(R, (0.02, 0.02, 0.06), (0, 0.045, -0.24), "core_red")
    G = "shotgun_g"
    m.local_cyl(G, 0.035, 0.55, (0, 0.01, -0.22), "body", axis="z", seg=10)
    m.local_cyl(G, 0.03, 0.4, (0, -0.045, -0.2), "dark", axis="z", seg=10)
    m.local_box(G, (0.08, 0.08, 0.16), (0, -0.04, -0.22), "wood", bevel=0.01)
    m.local_box(G, (0.07, 0.14, 0.22), (0, -0.05, 0.13), "dark", bevel=0.015)
    m.export()


if __name__ == "__main__":
    build()
