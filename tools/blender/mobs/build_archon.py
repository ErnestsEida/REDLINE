"""THE ARCHON (boss): floating armoured seraph-knight - gilded plate over a flowing robe, flame-feather
wings, a burning sword, orbiting shards -> assets/models/mobs/archon.glb (the spinning halo stays the game's).
Slots: body (robe), head (helm), halo (glow).   python3 tools/blender/mobs/build_archon.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "gold": ((1.0, 0.78, 0.3), 0.9, 0.28, 0.4),
    "feather": ((1.0, 0.55, 0.2), 0.0, 0.4, 1.6),
    "feather_tip": ((1.0, 0.85, 0.45), 0.0, 0.3, 2.5),
    "visor": ((1.0, 0.95, 0.7), 0.0, 0.2, 5.0),
    "sword": ((1.0, 0.6, 0.2), 0.0, 0.2, 4.0),
    "halo": ((1.0, 0.85, 0.4), 0.0, 0.3, 3.0),
})


def build():
    reset()
    m = Mob("archon")
    P = m.P
    F = "float"
    m.loft_y(F, [(0.15, 1.0, 0.95, 0.02), (0.8, 0.82, 0.78, 0.01), (1.6, 0.55, 0.5, 0), (2.4, 0.42, 0.36, 0),
                 (2.65, 0.4, 0.32, 0)], "body", seg=24, rough=0.03)
    for k in range(4):
        y = 0.25 + k * 0.6
        r = 1.0 - k * 0.15
        m.loft_y(F, [(y - 0.03, r + 0.005, r * 0.95 + 0.005, 0.02), (y + 0.03, r, r * 0.95, 0.02)], "gold", seg=24)
    for k in range(10):                                                              # robe folds
        a = k * math.tau / 10
        m.tube(F, P(F, (math.cos(a) * 0.42, 2.4, math.sin(a) * 0.36)), P(F, (math.cos(a) * 0.98, 0.2, math.sin(a) * 0.93)),
               0.035, 0.05, "body", seg=6)
    # gilded cuirass + pauldrons + tassets
    m.loft_y(F, [(2.3, 0.42, 0.3, 0), (2.7, 0.5, 0.33, -0.02), (3.1, 0.52, 0.32, 0), (3.25, 0.3, 0.24, 0)], "gold", seg=18)
    m.local_box(F, (0.12, 0.6, 0.05), (0, 2.78, -0.33), "halo", bevel=0.02)
    for s in (-1, 1):
        for i in range(3):
            m.local_blob(F, (0.3 - i * 0.04, 0.1, 0.3 - i * 0.03), (s * (0.55 + i * 0.05), 3.15 - i * 0.12, 0), "gold",
                         rough=0.0)
        m.blade(F, P(F, (s * 0.25, 2.3, -0.3)), P(F, (s * 0.32, 1.7, -0.42)), 0.3, 0.04, "gold", hint=(0, 0, -1), taper=0.8)
        # arms: sleeves + gauntlets
        m.spindle(F, P(F, (s * 0.55, 3.05, -0.05)), P(F, (s * 0.75, 1.95, -0.15)), [(0, 0.13), (0.6, 0.16), (1, 0.2)],
                  "body", seg=12)
        m.local_box(F, (0.3, 0.35, 0.3), (s * 0.75, 1.9, -0.15), "gold", bevel=0.05)
    # helm (head slot) with visor slit + crest
    m.local_blob(F, (0.33, 0.37, 0.35), (0, 3.47, 0), "head", rough=0.0, seg=20)
    m.local_box(F, (0.5, 0.08, 0.05), (0, 3.5, -0.33), "visor", bevel=0.015)
    for k in range(5):
        a = math.radians(-50 + k * 25)
        m.blade(F, P(F, (math.sin(a) * 0.2, 3.75, math.cos(a) * 0.05)), P(F, (math.sin(a) * 0.45, 4.2, 0.25 + math.cos(a) * 0.1)),
                0.1, 0.03, "gold", hint=(0, 0, 1), taper=0.2)
    # burning sword (right hand)
    sw_base = P(F, (0.85, 1.6, -0.25))
    sw_tip = P(F, (0.85, 3.4, -0.98))
    m.blade(F, P(F, (0.85, 1.9, -0.36)), sw_tip, 0.14, 0.05, "sword", hint=(1, 0, 0), taper=0.1)
    m.tube(F, sw_base, P(F, (0.85, 1.88, -0.36)), 0.04, 0.04, "gold", seg=8)
    m.local_box(F, (0.45, 0.06, 0.08), (0.85, 1.88, -0.36), "gold", rot=(-22, 0, 0), bevel=0.02)
    # floating shards
    for k in range(4):
        a = k * 1.5708
        c = P(F, (math.cos(a) * 1.6, 2.6 + (k % 2) * 0.6, math.sin(a) * 1.6))
        m.spindle(F, c - m.D(F, (0.3, 1, 0.2)) * 0.25, c + m.D(F, (0.3, 1, 0.2)) * 0.25, [(0, 0.01), (0.5, 0.1), (1, 0.01)],
                  "halo", seg=5)
    # flame-feather wings
    for s, g in ((-1, "wing_l"), (1, "wing_r")):
        m.local_blob(g, (0.15, 0.15, 0.12), (0, 0, 0), "gold", rough=0.0)
        for k in range(3):
            L = 2.3 - k * 0.4
            for f in range(5):
                t = f / 4
                root = P(g, (s * (0.1 + t * L * 0.5), 0.35 - k * 0.45 - t * 0.1, 0.1 * k))
                tip = P(g, (s * (0.3 + t * L), 0.6 - k * 0.5 - t * 0.5 + (0.2 if k == 0 else 0), 0.1 * k + 0.05))
                m.blade(g, root, tip, 0.22, 0.03, "feather" if f < 4 else "feather_tip", hint=(0, 0, 1), taper=0.2)
    m.export()


if __name__ == "__main__":
    build()
