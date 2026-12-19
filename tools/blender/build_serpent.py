"""Megaboss 3: XAL'THUUN, THE SERPENT GOD -> assets/models/bosses/xalthuun.glb

    python3 tools/blender/build_serpent.py [--preview]

Godot coordinates (metres, +Y up). Separate root groups (the game builds the body as a chain):
    Head (pivot = back of the skull, faces -Z) -> Jaw, Gem
    Segment (pivot = front of the segment, the segment runs toward +Z, ~4.4 m)
    Tail    (pivot = front, runs toward +Z)
Emissive slots: "gem" (crown gem), "glow" (scale cores / markings), "eye".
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
    "scales": ((0.12, 0.32, 0.22), 0.15, 0.5, 0.0),
    "scales_dark": ((0.06, 0.16, 0.12), 0.15, 0.55, 0.0),
    "belly": ((0.75, 0.62, 0.32), 0.1, 0.55, 0.0),
    "feather_red": ((0.75, 0.12, 0.08), 0.0, 0.6, 0.0),
    "feather_gold": ((0.9, 0.7, 0.2), 0.3, 0.45, 0.0),
    "jade": ((0.2, 0.7, 0.45), 0.2, 0.35, 0.0),
    "gold": ((0.85, 0.65, 0.25), 0.9, 0.25, 0.0),
    "fang": ((0.92, 0.9, 0.82), 0.0, 0.5, 0.0),
    "gem": ((0.3, 1.0, 0.6), 0.0, 0.2, 6.0),
    "glow": ((0.4, 1.0, 0.6), 0.0, 0.3, 4.0),
    "eye": ((1.0, 0.85, 0.2), 0.0, 0.3, 6.0),
})
SEG = 4.4
R = 2.8


def build():
    w = wl.Weapon("xalthuun")
    H = w.group("Head", pivot=(0, 0, 3.0))
    w.group("Jaw", pivot=(0, -0.8, 1.6), parent=H)
    w.group("Gem", pivot=(0, 2.6, -1.2), parent=H)
    S = w.group("Segment", pivot=(0, 0, 0))
    T = w.group("Tail", pivot=(0, 0, 0))
    # ---------------- head: long serpent skull with a feather crest
    loft_z = [(3.0, 2.6, 2.2), (1.0, 2.9, 2.4), (-1.5, 2.6, 2.0), (-4.0, 1.9, 1.3), (-6.0, 1.2, 0.8)]
    for k in range(len(loft_z) - 1):
        za, rxa, rya = loft_z[k]
        zb, rxb, ryb = loft_z[k + 1]
        tube(w, H, (0, 0.2, za), (0, 0.1, zb), (rxa + rya) * 0.5, (rxb + ryb) * 0.5, "scales", seg=16, rough=0.06, seed=k)
    blob(w, H, (2.6, 1.6, 3.0), (0, 1.0, 0.0), "scales_dark", rough=0.06, seed=2, seg=18)     # brow mass
    blob(w, H, (1.6, 0.8, 3.6), (0, -0.3, -3.2), "belly", rough=0.04, seed=3, seg=14)          # upper palate
    for s in (-1, 1):
        blob(w, H, (0.7, 0.5, 0.55), (s * 1.9, 1.3, -1.6), "eye", rough=0.0, seed=4, seg=12)
        w.box(H, (1.6, 0.4, 2.2), (s * 1.7, 1.9, -1.3), "scales_dark", rot=(-10, s * 10, s * -20), bevel=0.15)   # brow ridge
        for k in range(5):   # cheek feathers
            a = math.radians(-30 + k * 22)
            base = Vector((s * 2.2, 0.6, 1.2 + k * 0.3))
            tip = base + Vector((s * math.cos(a) * 3.5, math.sin(a) * 3.5 + 1.0, 2.0))
            blade(w, H, base, tip, 0.9, 0.15, "feather_red" if k % 2 else "feather_gold", hint=(0, 0, 1))
        spike(w, H, (s * 0.8, -0.6, -5.4), (s * 0.8, -2.2, -5.6), 0.32, "fang")          # upper fangs
        for k in range(4):
            spike(w, H, (s * 1.3, -0.5, -4.4 + k * 1.1), (s * 1.3, -1.3, -4.4 + k * 1.1), 0.18, "fang")
    for k in range(9):   # feather crest crown
        a = math.radians(-60 + k * 15)
        base = Vector((math.sin(a) * 1.8, 2.2, 1.6 + math.cos(a) * 0.4))
        tip = base + Vector((math.sin(a) * 4.0, 4.5 + math.cos(a) * 2.0, 3.0))
        blade(w, H, base, tip, 1.2, 0.18, "feather_gold" if k % 2 == 0 else "feather_red", hint=(0, 0, 1))
    w.torus(H, 1.6, 0.25, (0, 2.3, 0.2), "gold", axis="y", seg=20, seg_minor=6)
    # crown gem (separate group: glows, its weak point sits here)
    blob(w, "Gem", (0.9, 0.9, 0.6), (0, 2.6, -1.2), "gem", rough=0.0, seed=5, seg=14)
    w.torus("Gem", 1.0, 0.2, (0, 2.6, -1.0), "gold", axis="z", seg=18, seg_minor=6)
    # jaw
    J = "Jaw"
    blob(w, J, (1.8, 0.6, 3.6), (0, -1.3, -2.4), "scales", rough=0.04, seed=6, seg=14)
    blob(w, J, (1.4, 0.3, 3.0), (0, -0.9, -2.6), "belly", rough=0.02, seed=7, seg=12)
    for s in (-1, 1):
        spike(w, J, (s * 0.8, -0.8, -5.2), (s * 0.8, 0.6, -5.4), 0.28, "fang")
        for k in range(4):
            spike(w, J, (s * 1.2, -0.9, -4.2 + k * 1.1), (s * 1.2, -0.2, -4.2 + k * 1.1), 0.16, "fang")
    # the head is much bigger than the body: scale the head groups about the head pivot
    hp, hs = Vector((0, 0, 3.0)), 1.9
    for g in ("Head", "Jaw", "Gem"):
        gd = w.groups[g]
        for v in gd["bm"].verts:
            v.co = hp + (v.co - hp) * hs
        gd["pivot"] = hp + (gd["pivot"] - hp) * hs
    # ---------------- body segment
    tube(w, S, (0, 0, 0), (0, 0, SEG), R, R * 0.97, "scales", seg=18, rough=0.05, seed=8, rings=3)
    w.box(S, (R * 1.3, 0.6, SEG * 0.95), (0, -R * 0.82, SEG * 0.5), "belly", bevel=0.25)      # belly plate
    for k in range(3):   # dorsal ridge spikes
        spike(w, S, (0, R * 0.9, 0.7 + k * 1.4), (0, R + 1.6, 1.3 + k * 1.4), 0.4, "scales_dark", seg=6)
    for s in (-1, 1):
        for k in range(2):   # side feathers
            base = Vector((s * R * 0.9, 0.6, 1.2 + k * 2.0))
            blade(w, S, base, base + Vector((s * 2.6, 1.8, 2.2)), 0.9, 0.12, "feather_red" if k else "feather_gold", hint=(0, 1, 0))
        w.box(S, (0.15, 0.6, SEG * 0.7), (s * R * 0.98, 0.2, SEG * 0.5), "glow", bevel=0.05)    # glowing side line
    w.torus(S, R * 1.02, 0.2, (0, 0, 0.3), "jade", axis="z", seg=18, seg_minor=6)
    blob(w, S, (0.9, 0.5, 0.9), (0, R * 0.95, SEG * 0.5), "glow", rough=0.0, seed=9, seg=10)    # dorsal scale core spot
    # ---------------- tail
    n = 5
    for k in range(n):
        za, zb = k * 3.0, (k + 1) * 3.0
        tube(w, T, (0, 0, za), (0, 0, zb), R * (1.0 - k / n * 0.85), R * (1.0 - (k + 1) / n * 0.85), "scales", seg=14, rough=0.04, seed=10 + k)
    for k in range(7):   # tail feather fan
        a = math.radians(-60 + k * 20)
        base = Vector((0, 0, n * 3.0 - 0.5))
        blade(w, T, base, base + Vector((math.sin(a) * 4.5, math.cos(a) * 4.5, 3.5)), 1.1, 0.15,
              "feather_gold" if k % 2 == 0 else "feather_red", hint=(0, 0, 1))
    return w


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wl.reset()
    m = build()
    m.export(os.path.abspath(os.path.join(OUT, "xalthuun.glb")))
    if "--preview" in sys.argv:
        import bpy
        # lay a few segments + tail behind the head for the preview
        seg = m._objs["Segment"]
        for k in range(1, 4):
            c = seg.copy()
            bpy.context.scene.collection.objects.link(c)
            c.location = (0, k * SEG, 0)
        m._objs["Tail"].location = (0, 4 * SEG, 0)
        m._objs["Head"].location = (0, -3.0, 0)
        m._objs["Segment"].location = (0, 0, 0)
        m._objs["Jaw"].rotation_euler = (math.radians(25), 0, 0)
        for rot, energy in (((50, 0, 30), 4.0), ((60, 0, 200), 1.5)):
            ld = bpy.data.lights.new("sun", "SUN")
            ld.energy = energy
            lo = bpy.data.objects.new("sun", ld)
            lo.rotation_euler = tuple(math.radians(a) for a in rot)
            bpy.context.scene.collection.objects.link(lo)
        wl.render_preview("/tmp/prev_serpent.png", objs_center=(0, 1, 3), size=(800, 600), dist=36, angle=(72, 0, 230))
