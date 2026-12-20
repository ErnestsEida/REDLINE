"""THE TEMPEST (boss): a living thunderhead - churning cloud masses around a storm eye, two spinning
lightning rings and orbiting ice shards -> assets/models/mobs/tempest.glb.
Slots: body (cloud tint), head (eye shell), storm_core (glow).   python3 tools/blender/mobs/build_tempest.py"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "cloud": ((0.2, 0.24, 0.32), 0.0, 0.95, 0.0),
    "cloud_lit": ((0.32, 0.36, 0.46), 0.0, 0.9, 0.0),
    "bolt": ((0.7, 0.9, 1.0), 0.0, 0.3, 3.0),
    "storm_core": ((0.55, 0.8, 1.0), 0.0, 0.2, 4.0),
    "ice": ((0.75, 0.9, 1.0), 0.1, 0.1, 0.8),
})


def build():
    reset()
    rnd = random.Random(7)
    m = Mob("tempest")
    P = m.P
    V = "VISUAL"
    for k in range(14):                                                          # main cloud mass
        a = math.tau * k / 14
        r = 0.8 + (k % 3) * 0.2
        y = 1.8 + math.sin(a * 2.0) * 0.45
        m.blob(V, (r, r * 0.8, r), P(V, (math.cos(a) * 1.15, y, math.sin(a) * 1.15)), "cloud" if k % 2 else "body",
               seed=k, rough=0.18, seg=16)
    for k in range(6):                                                           # crown billows
        a = math.tau * k / 6 + 0.3
        m.blob(V, (0.7, 0.55, 0.7), P(V, (math.cos(a) * 0.7, 2.75 + (k % 2) * 0.2, math.sin(a) * 0.7 + 0.3)), "cloud_lit",
               seed=20 + k, rough=0.2, seg=14)
    for k in range(5):                                                           # trailing funnel
        a = k * 1.3
        r = 0.75 - k * 0.12
        m.blob(V, (r, r * 0.9, r), P(V, (math.cos(a) * 0.35, 0.95 - k * 0.22, math.sin(a) * 0.35)), "body", seed=30 + k,
               rough=0.2, seg=14)
    # lightning veins crackling through the cloud
    for k in range(6):
        p = P(V, (rnd.uniform(-1.2, 1.2), rnd.uniform(1.2, 2.6), rnd.uniform(-1.2, 1.2)))
        for j in range(4):
            q = p + P(V, (rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.2), rnd.uniform(-0.45, 0.45))) - P(V)
            m.tube(V, p, q, 0.03, 0.02, "bolt", seg=4)
            p = q
    # the storm eye: shell (head slot), iris, pupil slit
    m.local_blob(V, (0.62, 0.62, 0.55), (0, 2.9, -0.35), "head", rough=0.04, seg=20)
    m.local_blob(V, (0.38, 0.38, 0.12), (0, 2.9, -0.85), "storm_core", rough=0.0, seg=18)
    m.local_blob(V, (0.06, 0.26, 0.04), (0, 2.9, -0.96), "cloud", rough=0.0)
    for k in range(8):
        a = math.tau * k / 8
        m.spike(V, P(V, (math.cos(a) * 0.45, 2.9 + math.sin(a) * 0.45, -0.72)), P(V, (math.cos(a) * 0.75, 2.9 + math.sin(a) * 0.75, -0.6)),
                0.04, "bolt", seg=4)
    # lightning rings: jagged zig-zag bolts
    for g in ("ring_a", "ring_b"):
        pts = []
        n = 32
        for k in range(n + 1):
            a = math.tau * k / n
            rr = 2.3 + (0.12 if k % 2 else -0.12)
            pts.append(P(g, (math.cos(a) * rr, (0.1 if k % 3 == 0 else -0.06), math.sin(a) * rr)))
        for p0, p1 in zip(pts, pts[1:]):
            m.tube(g, p0, p1, 0.05, 0.05, "bolt", seg=5)
    # ice shards (crystals)
    S = "shards"
    for k in range(5):
        a = math.tau * k / 5
        c = P(S, (math.cos(a) * 3.0, math.sin(a * 3.0) * 0.4, math.sin(a) * 3.0))
        d = m.D(S, (0.3, 1, 0.2))
        m.spindle(S, c - d * 0.45, c + d * 0.45, [(0, 0.01), (0.35, 0.16), (1, 0.01)], "ice", seg=6)
        m.spindle(S, c, c + m.D(S, (0.8, 0.6, 0.1)) * 0.35, [(0, 0.08), (1, 0.01)], "ice", seg=5)
    m.export()


if __name__ == "__main__":
    build()
