"""DRONE: armoured quadcopter gunship -> assets/models/mobs/drone.glb
    python3 tools/blender/mobs/build_drone.py"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from moblib import Mob, reset, wl  # noqa: E402

wl.MATERIALS.update({
    "warn": ((1.0, 0.55, 0.1), 0.0, 0.4, 0.6),
    "gunmetal": ((0.3, 0.31, 0.34), 0.7, 0.4, 0.0),
})


def build():
    reset()
    m = Mob("drone")
    P = m.P
    H = "hull"
    # armoured shell: lofted body, nose toward -Z
    sec = [(-0.13, 0.2, 0.26, 0.04), (-0.05, 0.3, 0.38, 0.0), (0.06, 0.31, 0.39, 0.0), (0.14, 0.24, 0.32, 0.03),
           (0.18, 0.15, 0.22, 0.05)]
    m.loft_y(H, sec, "body", seg=20)
    m.local_box(H, (0.4, 0.05, 0.42), (0, 0.18, 0.05), "iron_dark", bevel=0.015)            # top deck
    for i in range(4):
        m.local_box(H, (0.3, 0.012, 0.025), (0, 0.21, -0.08 + i * 0.07), "iron", bevel=0.004)  # vents
    m.cyl(H, 0.1, 0.05, P(H, (0, 0.22, 0.2)), "steel", axis="y", seg=16)                  # sensor dome base
    m.local_blob(H, (0.07, 0.05, 0.07), (0, 0.25, 0.2), "glass", rough=0.0)
    m.tube(H, P(H, (0.1, 0.2, 0.25)), P(H, (0.13, 0.5, 0.33)), 0.008, 0.004, "iron_dark", seg=5)  # antenna
    m.ball(H, 0.015, P(H, (0.13, 0.5, 0.33)), "warn", seg=6)
    m.local_box(H, (0.64, 0.035, 0.09), (0, 0.0, -0.33), "warn", rot=(0, 0, 0), bevel=0.01)  # warning band
    m.local_box(H, (0.22, 0.16, 0.12), (0, 0.02, 0.4), "iron_dark", bevel=0.02)             # battery pack
    for x in (-0.06, 0.06):
        m.local_box(H, (0.04, 0.1, 0.01), (x, 0.02, 0.465), "warn", bevel=0.004)
    # the eye: ring housing + lens (head slot, glows on wind-up)
    m.ring(H, 0.12, 0.17, 0.08, P(H, (0, 0.03, -0.37)), "iron_dark", axis="z", seg=24)
    m.local_blob(H, (0.13, 0.13, 0.07), (0, 0.03, -0.39), "head", rough=0.0, seg=18)
    m.local_blob(H, (0.05, 0.05, 0.02), (0, 0.03, -0.455), "iron_dark", rough=0.0)          # pupil
    # landing skids
    for x in (-0.22, 0.22):
        for z in (-0.18, 0.18):
            m.tube(H, P(H, (x * 0.8, -0.1, z)), P(H, (x, -0.27, z * 1.1)), 0.018, 0.015, "iron_dark", seg=6)
        m.tube(H, P(H, (x, -0.28, -0.32)), P(H, (x, -0.28, 0.32)), 0.022, 0.022, "steel", seg=8)
    # arms (each pivot points its local +Z outward) + motor nacelles
    for i in range(4):
        g = "arm%d" % i
        m.spindle(g, P(g, (0, 0, -0.02)), P(g, (0, 0, 0.38)), [(0, 0.05), (1, 0.035)], "iron_dark", seg=8, flat=1.3)
        m.cyl(g, 0.075, 0.16, P(g, (0, 0.03, 0.42)), "gunmetal", axis="y", seg=16)
        m.cyl(g, 0.085, 0.025, P(g, (0, 0.1, 0.42)), "warn", axis="y", seg=16)
        m.local_box(g, (0.02, 0.12, 0.02), (0, -0.08, 0.42), "iron_dark")
        r = "rotor%d" % i
        m.cyl(r, 0.03, 0.04, P(r, (0, 0.0, 0)), "steel", axis="y", seg=10)
        for k in range(3):
            a = k * math.tau / 3
            d = (math.cos(a), 0, math.sin(a))
            m.blade(r, P(r, (d[0] * 0.03, 0.005, d[2] * 0.03)), P(r, (d[0] * 0.25, 0.012, d[2] * 0.25)), 0.055, 0.008,
                    "iron_dark", hint=(0, 1, 0), taper=0.5)
    # gun pod
    m.cyl("pod_yaw", 0.075, 0.08, P("pod_yaw"), "gunmetal", axis="y", seg=14)
    m.local_box("pod_pitch", (0.2, 0.14, 0.24), (0, 0, 0), "body", bevel=0.03)
    m.local_box("pod_pitch", (0.22, 0.03, 0.18), (0, 0.06, 0.02), "iron_dark", bevel=0.01)
    m.ring("pod_pitch", 0.07, 0.09, 0.05, P("pod_pitch", (0, 0, -0.13)), "iron_dark", axis="z", seg=16)
    B = "barrels"
    for k in range(3):
        a = k * math.tau / 3
        m.cyl(B, 0.022, 0.32, P(B, (math.cos(a) * 0.045, math.sin(a) * 0.045, -0.12)), "gunmetal", axis="z", seg=10)
    m.cyl(B, 0.075, 0.03, P(B, (0, 0, -0.05)), "iron_dark", axis="z", seg=14)
    m.cyl(B, 0.075, 0.03, P(B, (0, 0, -0.22)), "iron_dark", axis="z", seg=14)
    m.ball(B, 0.04, P(B, (0, 0, -0.28)), "eye_cyan", seg=10)
    m.export()


if __name__ == "__main__":
    build()
