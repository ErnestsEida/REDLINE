"""Megaboss 4: THE MAW, THAT WHICH SWALLOWS -> assets/models/bosses/maw.glb

    python3 tools/blender/build_maw.py [--preview]

Godot coordinates (metres, +Y up, the eye looks down -Z). Root groups:
    Eye (pivot = eye centre) -> Iris, LidTop, LidBottom (lids rotate about X to open / close)
    Tendril (one tendril segment: pivot at its base, runs up +Y, ~2.4 m) - the game builds tendrils from it
Emissive slots: "eye" (iris + pupil glow), "flesh_glow" (veins), "tooth_glow".
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import weaponlib as wl  # noqa: E402
from bosslib import *  # noqa: E402,F401,F403
from mathutils import Vector  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "bosses")
wl.MATERIALS.update({
    "sclera": ((0.85, 0.78, 0.7), 0.0, 0.35, 0.0),
    "flesh": ((0.42, 0.08, 0.1), 0.0, 0.55, 0.0),
    "flesh_dark": ((0.2, 0.03, 0.06), 0.0, 0.6, 0.0),
    "tooth": ((0.9, 0.86, 0.75), 0.0, 0.45, 0.0),
    "horn": ((0.15, 0.1, 0.12), 0.2, 0.4, 0.0),
    "eye": ((1.0, 0.3, 0.1), 0.0, 0.2, 7.0),
    "pupil": ((0.02, 0.0, 0.0), 0.0, 0.3, 0.0),
    "flesh_glow": ((1.0, 0.25, 0.3), 0.0, 0.4, 3.0),
})
ER = 7.0     # eye radius


def build():
    w = wl.Weapon("maw")
    E = w.group("Eye")
    w.group("Iris", pivot=(0, 0, -ER), parent=E)
    w.group("LidTop", pivot=(0, 0, 0), parent=E)
    w.group("LidBottom", pivot=(0, 0, 0), parent=E)
    Tn = w.group("Tendril")
    # ---------------- the eyeball + veins
    blob(w, E, (ER, ER, ER), (0, 0, 0), "sclera", rough=0.02, seed=1, seg=40)
    for k in range(14):
        a = k * math.tau / 14.0
        p0 = Vector((math.cos(a) * ER * 0.45, math.sin(a) * ER * 0.45, -ER * 0.9))
        p1 = Vector((math.cos(a + 0.3) * ER * 0.95, math.sin(a + 0.3) * ER * 0.95, -ER * 0.25))
        tube(w, E, p0, p1, 0.18, 0.08, "flesh_glow", seg=5)
    # iris + pupil (look down -Z)
    blob(w, "Iris", (3.2, 3.2, 0.7), (0, 0, -ER + 0.2), "eye", rough=0.0, seed=2, seg=28)
    blob(w, "Iris", (1.0, 2.6, 0.5), (0, 0, -ER - 0.35), "pupil", rough=0.0, seed=3, seg=18)   # slit pupil
    # ---------------- lids: half shells of flesh with lashes of teeth
    for g, s in (("LidTop", 1), ("LidBottom", -1)):
        bm_rows = 7
        for j in range(bm_rows):
            a0 = math.radians(5 + j * 12)
            ring_r = (ER + 0.6) * math.cos(a0)
            y = s * (ER + 0.6) * math.sin(a0)
            for i in range(10):
                b = math.radians(-160 + i * 32)
                p = Vector((math.cos(b) * ring_r * 0.9, y, math.sin(b) * ring_r))
                blob(w, g, (2.6, 1.2, 2.2), p, "flesh" if (i + j) % 3 else "flesh_dark", rough=0.15, seed=i + j * 10, seg=10)
        for i in range(9):   # teeth along the lid rim
            b = math.radians(-150 + i * 37.5)
            base = Vector((math.cos(b) * (ER + 0.4) * 0.9, s * 0.8, math.sin(b) * (ER + 0.4)))
            if base.z > 0:
                continue
            spike(w, g, base, base + Vector((0, -s * 2.4, -0.6)), 0.5, "tooth")
    # ---------------- the maw around it: a ring of huge teeth, flesh mantle, horns
    M = E
    for i in range(18):
        a = i * math.tau / 18.0
        base = Vector((math.cos(a) * (ER + 3.0), math.sin(a) * (ER + 3.0), -1.5))
        tip = base + Vector((-math.cos(a) * 3.0, -math.sin(a) * 3.0, -5.5 - (i % 3)))
        spike(w, M, base, tip, 1.0 + (i % 2) * 0.4, "tooth")
    for i in range(16):
        a = i * math.tau / 16.0
        p = Vector((math.cos(a) * (ER + 4.5), math.sin(a) * (ER + 4.5), 1.0))
        blob(w, M, (3.6, 3.6, 4.5), p, "flesh" if i % 2 else "flesh_dark", rough=0.2, seed=20 + i, seg=12)
    blob(w, M, (ER + 4.0, ER + 4.0, 7.0), (0, 0, 6.0), "flesh_dark", rough=0.18, seed=40, seg=28)   # back mass
    for i in range(10):   # glowing veins over the mantle
        a = i * math.tau / 10.0
        p0 = Vector((math.cos(a) * (ER + 5.0), math.sin(a) * (ER + 5.0), 0.0))
        p1 = Vector((math.cos(a + 0.4) * (ER + 7.5), math.sin(a + 0.4) * (ER + 7.5), 6.0))
        tube(w, M, p0, p1, 0.35, 0.2, "flesh_glow", seg=6)
    for s in (-1, 1):   # crown of horns
        for k in range(3):
            horn(w, M, (s * (4.0 + k * 3.0), ER + 3.0 - k, 3.0), (s * 0.4, 1.0, 0.3), (s * 0.8, 0.4, 1.0), 12.0 - k * 2.5,
                 1.6 - k * 0.3, "horn", steps=6, seg=10)
    for k in range(4):
        horn(w, M, (-6.0 + k * 4.0, -ER - 3.0, 3.0), (0.0, -1.0, 0.3), ((k - 1.5) * 0.4, -0.5, 1.0), 9.0, 1.2, "horn", steps=5, seg=10)
    # ---------------- tendril segment (base at 0, up +Y)
    tube(w, Tn, (0, 0, 0), (0, 2.5, 0), 1.0, 0.9, "flesh", seg=12, rough=0.12, seed=50, rings=2)
    for k in range(3):
        a = k * math.tau / 3.0
        spike(w, Tn, (math.cos(a) * 0.9, 1.2, math.sin(a) * 0.9), (math.cos(a) * 1.9, 2.0, math.sin(a) * 1.9), 0.25, "tooth", seg=6)
    w.torus(Tn, 0.95, 0.15, (0, 0.3, 0), "flesh_glow", axis="y", seg=14, seg_minor=5)
    return w


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wl.reset()
    m = build()
    m.export(os.path.abspath(os.path.join(OUT, "maw.glb")))
    if "--preview" in sys.argv:
        import bpy
        m._objs["LidTop"].rotation_euler = (math.radians(35), 0, 0)
        m._objs["LidBottom"].rotation_euler = (math.radians(-30), 0, 0)
        m._objs["Tendril"].location = (16, -8, -10)
        for rot, energy in (((50, 0, 30), 4.0), ((60, 0, 200), 1.5)):
            ld = bpy.data.lights.new("sun", "SUN")
            ld.energy = energy
            lo = bpy.data.objects.new("sun", ld)
            lo.rotation_euler = tuple(math.radians(a) for a in rot)
            bpy.context.scene.collection.objects.link(lo)
        wl.render_preview("/tmp/prev_maw.png", objs_center=(0, 0, 0), size=(800, 800), dist=60, angle=(82, 0, 195))
