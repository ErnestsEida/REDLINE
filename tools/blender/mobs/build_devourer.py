"""THE DEVOURER (boss): a colossal armoured sandworm bursting from the ground, four-jawed lamprey maw
-> assets/models/mobs/devourer.glb.  Slots: body (flesh), head, maw (throat + eyes glow).
Each segment is its own pivot (the game sways them).   python3 tools/blender/mobs/build_devourer.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "carapace": ((0.38, 0.28, 0.2), 0.2, 0.5, 0.0),
    "carapace_dk": ((0.2, 0.15, 0.11), 0.2, 0.55, 0.0),
    "tooth": ((0.95, 0.9, 0.8), 0.0, 0.4, 0.0),
    "maw": ((1.0, 0.45, 0.25), 0.0, 0.3, 2.5),
    "gums": ((0.45, 0.08, 0.1), 0.0, 0.35, 0.0),
})


def build():
    reset()
    m = Mob("devourer")
    P = m.P
    for k in range(8):
        g = "seg%d" % k
        r = 1.25 - k * 0.04
        m.local_blob(g, (r, 0.42, r), (0, 0.05, 0), "body", seed=k, rough=0.05, seg=22)     # fleshy ring
        # overlapping armour plates (dorsal half, toward +Z = back)
        for j in range(7):
            a = math.radians(-100 + j * 33)
            m.local_blob(g, (0.38, 0.22, 0.1), (math.sin(a) * r * 0.98, 0.18, math.cos(a) * r * 0.98), "carapace",
                         rot=(0, math.degrees(a), 0), rough=0.04, seed=k * 7 + j)
        m.local_cyl(g, r * 1.02, 0.1, (0, 0.28, 0), "carapace_dk", axis="y", seg=22)
        if k % 2 == 0:
            for s in (-1, 1):
                m.horn(g, P(g, (s * r * 0.9, 0.1, 0.35)), (s, 0.5, 0.5), (s * 0.2, 1, 0.6), 0.6, 0.09, "carapace_dk", steps=5, seg=7)
        for j in range(4):                                                               # ventral feelers
            a = math.radians(150 + j * 20)
            m.spike(g, P(g, (math.sin(a) * r * 0.9, -0.05, math.cos(a) * r * 0.9)),
                    P(g, (math.sin(a) * r * 1.2, -0.2, math.cos(a) * r * 1.2)), 0.04, "gums", seg=5)
    H = "head"
    m.local_blob(H, (1.1, 1.05, 1.1), (0, 0, 0.05), "head", rough=0.05, seg=24)
    for j in range(8):                                                                  # crown plates
        a = j * math.tau / 8
        m.local_blob(H, (0.42, 0.42, 0.12), (math.cos(a) * 0.92, math.sin(a) * 0.92, 0.25), "carapace",
                     rot=(math.degrees(math.sin(a)) * 0.6, 0, math.degrees(a)), rough=0.03)
    m.local_cyl(H, 0.7, 0.3, (0, 0, -0.75), "gums", axis="z", seg=22)                   # lip ring
    m.local_blob(H, (0.6, 0.6, 0.3), (0, 0, -0.75), "maw", rough=0.0, seg=20)           # glowing throat
    for ring, (rr, z, n) in enumerate(((0.62, -0.92, 14), (0.45, -0.85, 10), (0.28, -0.8, 7))):
        for j in range(n):
            a = j * math.tau / n + ring * 0.2
            m.spike(H, P(H, (math.cos(a) * rr, math.sin(a) * rr, z)), P(H, (math.cos(a) * rr * 0.55, math.sin(a) * rr * 0.55, z - 0.3)),
                    0.05 - ring * 0.01, "tooth", seg=5)
    for k in range(4):                                                                  # four jaws
        a = math.tau * k / 4 + math.pi * 0.25
        base = P(H, (math.cos(a) * 0.65, math.sin(a) * 0.65, -0.6))
        tip = P(H, (math.cos(a) * 1.05, math.sin(a) * 1.05, -1.75))
        n = (math.cos(a), math.sin(a), 0)
        m.blade(H, base, tip, 0.62, 0.16, "carapace", hint=n, taper=0.35)
        for j in range(4):
            t = 0.2 + j * 0.2
            p = base.lerp(tip, t)
            m.spike(H, p, p - __import__("mathutils").Vector(n) * 0.28, 0.05, "tooth", seg=5)
    for s in (-1, 1):
        m.ball(H, 0.12, P(H, (s * 0.6, 0.55, -0.6)), "maw", seg=10)
        m.ball(H, 0.09, P(H, (s * 0.75, 0.25, -0.5)), "maw", seg=8)
    m.export()


if __name__ == "__main__":
    build()
