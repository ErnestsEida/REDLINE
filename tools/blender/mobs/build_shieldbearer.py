"""SHIELDBEARER: plate-armoured knight behind a spiked tower shield, with a flanged mace
-> assets/models/mobs/shieldbearer.glb; also warden.glb (adds the glowing war banner on its back).
    python3 tools/blender/mobs/build_shieldbearer.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "knight": ((0.14, 0.14, 0.16), 0.75, 0.4, 0.0),
    "knight_hi": ((0.32, 0.32, 0.36), 0.85, 0.3, 0.0),
    "rust": ((0.45, 0.22, 0.12), 0.5, 0.6, 0.0),
    "banner": ((0.3, 1.0, 0.45), 0.0, 0.5, 2.0),
    "pole": ((0.4, 0.3, 0.2), 0.0, 0.7, 0.0),
})


def build(variant=""):
    reset()
    m = Mob("shieldbearer")
    P = m.P
    # hips: tassets + belt
    m.local_blob("pelvis", (0.3, 0.14, 0.22), (0, 0, 0), "knight", seed=1, rough=0.0)
    m.local_box("pelvis", (0.7, 0.1, 0.5), (0, 0.05, 0), "rust", bevel=0.02)
    for x in (-0.2, 0.2):
        m.local_box("pelvis", (0.26, 0.3, 0.05), (x, -0.16, -0.24), "body", rot=(8, 0, 0), bevel=0.02)
        m.local_box("pelvis", (0.05, 0.3, 0.3), (x * 1.6, -0.16, 0), "body", bevel=0.02)
    m.spindle("spine", P("spine", (0, -0.04, 0)), P("spine", (0, 0.3, 0)), [(0, 0.26), (1, 0.28)], "knight", seg=14, flat=1.3)
    for i in range(3):
        m.local_cyl("spine", 0.3 - i * 0.005, 0.07, (0, 0.04 + i * 0.09, 0), "knight_hi", axis="y", seg=18)   # lames
    # breastplate (body slot, recoloured per variant) with a ridge
    m.spindle("chest", P("chest", (0, -0.02, 0)), P("chest", (0, 0.66, 0.0)), [(0, 0.3), (0.5, 0.36), (0.85, 0.35), (1, 0.24)],
              "body", seg=18, flat=1.3)
    m.local_box("chest", (0.05, 0.5, 0.06), (0, 0.32, -0.33), "knight_hi", bevel=0.015)
    m.local_box("chest", (0.5, 0.06, 0.06), (0, 0.6, -0.27), "rust", bevel=0.015)
    m.local_blob("chest", (0.28, 0.14, 0.12), (0, 0.66, -0.06), "knight", rough=0.0)       # gorget
    # helmet: great helm, visor slit (head slot glows on wind-up), crest
    H = "head"
    m.local_cyl(H, 0.2, 0.36, (0, 0.2, 0.0), "knight", axis="y", seg=20)
    m.local_blob(H, (0.2, 0.12, 0.2), (0, 0.38, 0.0), "knight", rough=0.0, seg=20)
    m.local_box(H, (0.3, 0.06, 0.05), (0, 0.24, -0.2), "head", bevel=0.01)
    m.local_box(H, (0.05, 0.22, 0.06), (0, 0.13, -0.2), "knight_hi", bevel=0.01)          # nasal guard
    for i in range(4):
        m.local_box(H, (0.012, 0.012, 0.02), (-0.06 + i * 0.04, 0.14, -0.205), "iron_dark")  # breaths
    for i in range(7):
        z = -0.15 + i * 0.05
        m.local_box(H, (0.04, 0.14 + 0.04 * math.sin(i / 6 * math.pi), 0.05), (0, 0.5 + 0.02 * math.sin(i / 6 * math.pi), z),
                    "rust", bevel=0.01)                                                      # crest

    def arm(side, s):
        sh, el, ha = "shoulder" + s, "elbow" + s, "hand" + s
        for i in range(3):
            m.local_blob(sh, (0.2 - i * 0.02, 0.08, 0.22 - i * 0.02), (side * 0.02 * i, 0.12 - i * 0.08, 0), "body",
                         rough=0.0, seed=2 + i)                                                # layered pauldron
        m.limb(sh, el, 0.11, 0.1, "iron_dark", seg=12)
        m.limb(el, ha, 0.1, 0.09, "iron_dark", seg=12)
        m.local_blob(el, (0.11, 0.08, 0.11), (0, 0, 0), "knight_hi", rough=0.0)                # couter
        m.local_cyl(el, 0.12, 0.22, (0, -0.2, 0), "knight", axis="y", seg=14, r_front=None)    # vambrace
        m.local_blob(ha, (0.1, 0.09, 0.09), (0, -0.06, 0), "knight", seed=6)                   # gauntlet
    m.mirror(arm)

    def leg(side, s):
        hp, kn, ft = "hip" + s, "knee" + s, "foot" + s
        m.limb(hp, kn, 0.15, 0.12, "iron_dark", a_off=(0, 0.02, 0), seg=12)
        m.local_cyl(hp, 0.15, 0.3, (0, -0.25, 0), "knight", axis="y", seg=14)                  # cuisse
        m.limb(kn, ft, 0.12, 0.1, "iron_dark", seg=12)
        m.local_blob(kn, (0.11, 0.1, 0.09), (0, 0, -0.07), "knight_hi", rough=0.0)             # poleyn
        m.local_cyl(kn, 0.13, 0.36, (0, -0.24, 0), "knight", axis="y", seg=14)                 # greave
        m.local_box(ft, (0.2, 0.1, 0.36), (0, 0.05, -0.08), "knight", bevel=0.03)              # sabaton
        for i in range(3):
            m.local_box(ft, (0.21, 0.02, 0.06), (0, 0.1, -0.16 - i * 0.06), "knight_hi", bevel=0.005)
    m.mirror(leg)
    # tower shield (body slot plate, rusted rim, glowing emblem = head slot, three spikes)
    S = "shield"
    m.local_box(S, (1.05, 1.55, 0.1), (0, 0.25, 0), "knight", bevel=0.03)
    m.local_box(S, (0.9, 1.4, 0.04), (0, 0.25, -0.06), "body", bevel=0.02)
    for (sz, off) in (((1.15, 0.1, 0.16), (0, 1.02, 0)), ((1.15, 0.1, 0.16), (0, -0.52, 0)),
                      ((0.1, 1.6, 0.16), (-0.55, 0.25, 0)), ((0.1, 1.6, 0.16), (0.55, 0.25, 0))):
        m.local_box(S, sz, off, "rust", bevel=0.02)
    for x in (-0.5, 0.5):
        for y in (-0.45, 0.95):
            m.local_blob(S, (0.05, 0.05, 0.04), (x, y, -0.08), "knight_hi", rough=0.0)
    m.local_box(S, (0.36, 0.36, 0.05), (0, 0.45, -0.09), "head", rot=(0, 0, 45), bevel=0.02)     # emblem
    m.local_box(S, (0.48, 0.48, 0.03), (0, 0.45, -0.08), "rust", rot=(0, 0, 45), bevel=0.01)
    for i in range(3):
        m.spike(S, P(S, ((i - 1) * 0.35, -0.1, -0.08)), P(S, ((i - 1) * 0.35, -0.1, -0.38)), 0.05, "knight_hi")
    # flanged mace in the right hand
    R = "hand_r"
    m.local_cyl(R, 0.03, 0.6, (0, -0.3, -0.1), "leather", axis="y", seg=8)
    m.local_blob(R, (0.08, 0.1, 0.08), (0, -0.62, -0.1), "rust", rough=0.0)
    for k in range(6):
        a = k * math.tau / 6
        m.local_box(R, (0.03, 0.2, 0.1), (math.cos(a) * 0.08, -0.62, -0.1 + math.sin(a) * 0.08), "knight_hi",
                    rot=(0, -math.degrees(a), 0), bevel=0.008)
    if variant == "warden":
        V = "VISUAL"
        m.local_cyl(V, 0.03, 2.4, (-0.35, 1.6, 0.3), "pole", axis="y", seg=8)
        m.local_box(V, (0.55, 0.05, 0.05), (-0.12, 2.78, 0.3), "pole", bevel=0.01)
        m.blade(V, P(V, (-0.12, 2.76, 0.3)), P(V, (-0.12, 2.1, 0.3)), 0.5, 0.02, "banner", hint=(0, 0, 1), taper=0.6)
        m.ball(V, 0.05, P(V, (-0.35, 2.82, 0.3)), "rune" if "rune" in wl.MATERIALS else "banner", seg=8)
    m.key = variant or "shieldbearer"
    m.export()


if __name__ == "__main__":
    build()
    build("warden")
