"""SWARMER: wasp-like flyer -> assets/models/mobs/swarmer.glb (Hornet inherits it)
    python3 tools/blender/mobs/build_swarmer.py"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "chitin": ((0.07, 0.07, 0.05), 0.2, 0.3, 0.0),
    "stripe": ((0.95, 0.78, 0.1), 0.1, 0.4, 0.0),
})


def build():
    reset()
    m = Mob("swarmer")
    P = m.P
    # thorax + armour plates
    m.local_blob("body", (0.15, 0.14, 0.17), (0, 0, 0.02), "body", seed=1, rough=0.04)
    m.local_blob("body", (0.11, 0.05, 0.13), (0, 0.11, 0.02), "chitin", seed=2, rough=0.02)
    m.local_blob("body", (0.09, 0.06, 0.06), (0, -0.05, -0.12), "chitin", seed=3)
    # segmented abdomen with stripes + stinger
    for i, (z, r) in enumerate(((0.1, 0.12), (0.2, 0.135), (0.3, 0.125), (0.39, 0.095), (0.46, 0.06))):
        m.local_blob("abdomen", (r * 0.95, r * 0.85, 0.07), (0, -0.03 - i * 0.012, z), "stripe" if i % 2 else "body",
                     seed=4 + i, rough=0.02)
    m.spike("abdomen", P("abdomen", (0, -0.09, 0.5)), P("abdomen", (0, -0.17, 0.66)), 0.03, "chitin")
    # head: chitin skull, glowing compound eyes (head slot), antennae
    m.local_blob("head", (0.1, 0.09, 0.1), (0, 0, -0.05), "chitin", seed=9)
    for x in (-1, 1):
        m.local_blob("head", (0.055, 0.065, 0.05), (x * 0.065, 0.03, -0.1), "head", rough=0.0, seg=12)
        m.horn("head", P("head", (x * 0.03, 0.07, -0.11)), (x * 0.4, 1, -0.6), (x * 0.3, 0.2, -1), 0.2, 0.008, "chitin",
               steps=4, seg=5)
    # mandible pincers
    for x in (-1, 1):
        m.horn("mandible", P("mandible", (x * 0.04, 0, 0)), (x * 0.2, -0.3, -1), (-x, -0.2, -0.6), 0.11, 0.018, "chitin",
               steps=4, seg=6)
    # two pairs of veined wings per side (flap with the wing pivot)
    def wing(side, s):
        g = "wing" + s
        root = P(g)
        m.blade(g, root, P(g, (side * 0.5, 0.02, 0.0)), 0.17, 0.004, "wing", hint=(0, 1, 0), taper=0.35)
        m.blade(g, P(g, (0, 0, 0.05)), P(g, (side * 0.34, -0.01, 0.15)), 0.11, 0.004, "wing", hint=(0, 1, 0), taper=0.4)
        m.tube(g, root, P(g, (side * 0.46, 0.02, -0.01)), 0.006, 0.002, "chitin", seg=4)
        m.tube(g, P(g, (side * 0.15, 0.01, 0.0)), P(g, (side * 0.4, 0.02, 0.05)), 0.003, 0.002, "chitin", seg=4)
        # three jointed legs
        lg = "leg" + s
        for i, z in enumerate((-0.06, 0.0, 0.06)):
            a = P(lg, (0, 0, z))
            k = P(lg, (side * 0.09, 0.02, z * 1.5))
            f = P(lg, (side * 0.12, -0.16, z * 2.0))
            m.tube(lg, a, k, 0.016, 0.012, "chitin", seg=5)
            m.tube(lg, k, f, 0.012, 0.004, "chitin", seg=5)
    m.mirror(wing)
    m.export()


if __name__ == "__main__":
    build()
