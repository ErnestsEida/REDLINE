"""Megaboss 2: SERAPH-9, THE IRON ANGEL -> assets/models/bosses/seraph.glb

    python3 tools/blender/build_seraph.py [--preview]

Godot coordinates (metres, +Y up, faces -Z). Root = pelvis (it flies). Groups (looked up by the game,
scripts/enemies/megaboss/seraph.gd):
    Body -> Head, Halo, Core, Plate1..4 (armour: chest L/R, shoulders L/R),
            ArmL_Upper -> ArmL_Fore (cannon), ArmR_Upper -> ArmR_Fore (lance),
            WingL1..3 / WingR1..3 (blade wings, pivot on the back)
Arms hang down (-Y) in the rest pose.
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
    "plating": ((0.78, 0.8, 0.84), 0.55, 0.32, 0.0),
    "plating_dark": ((0.2, 0.22, 0.26), 0.7, 0.35, 0.0),
    "gold": ((0.85, 0.65, 0.25), 0.9, 0.25, 0.0),
    "glow": ((0.4, 0.85, 1.0), 0.0, 0.3, 5.0),          # game override slot "glow"
    "core": ((0.5, 0.9, 1.0), 0.0, 0.3, 6.0),           # game override slot "core"
    "visor": ((1.0, 0.25, 0.2), 0.0, 0.3, 6.0),         # game override slot "visor"
})
SH = 9.0      # shoulder x
SHY = 10.0    # shoulder y
UP_L = 10.0   # upper arm length
FO_L = 10.0   # forearm length


def build():
    w = wl.Weapon("seraph")
    B = w.group("Body")
    w.group("Head", pivot=(0, 13.5, -0.5), parent=B)
    w.group("Halo", pivot=(0, 19.0, 4.5), parent=B)
    w.group("Core", pivot=(0, 6.5, -4.2), parent=B)
    # ---------------- lower body: a skirt of overlapping blade plates tapering down to a point
    loft(w, B, [(-16, 0.4, 0.4, 0), (-12, 2.0, 1.8, 0), (-6, 4.2, 3.4, 0), (-1, 5.2, 4.0, 0), (2, 5.6, 4.2, 0)],
         "plating_dark", seg=16, rough=0.02, seed=3)
    for k in range(10):
        a = k * math.tau / 10.0
        base = Vector((math.sin(a) * 5.0, 1.0, math.cos(a) * 3.8))
        tip = Vector((math.sin(a) * 2.2, -13.0 + (k % 2) * 2.0, math.cos(a) * 1.7))
        tube(w, B, base, tip, 1.1, 0.15, "plating" if k % 2 == 0 else "gold", seg=4)
    for k in range(4):
        w.torus(B, 5.4 - k * 1.1, 0.25, (0, 0.5 - k * 3.4, 0), "gold", axis="y", seg=24, seg_minor=6)
        fissure(w, B, (-3.0 + k * 0.4, -1.5 - k * 3.0, -3.6 + k * 0.6), (3.0 - k * 0.4, -1.5 - k * 3.0, -3.6 + k * 0.6), 0.25, "glow")
    # ---------------- torso: armoured chest (plates are separate groups), spine, back engine
    loft(w, B, [(1, 5.0, 3.8, 0), (5, 6.2, 4.2, 0), (9, 7.6, 4.6, 0.2), (11.5, 6.0, 4.0, 0.3), (13, 2.2, 2.0, 0.2)],
         "plating_dark", seg=20, rough=0.02, seed=4)
    w.box(B, (5.0, 6.0, 1.0), (0, 6.5, -4.0), "plating_dark", bevel=0.3)      # core housing
    for k in range(5):   # abdominal bands
        w.box(B, (7.0 - k * 0.3, 0.7, 7.6), (0, 1.5 + k * 1.0, 0), "plating", bevel=0.2)
    blob(w, B, (4.0, 3.5, 3.0), (0, 8.0, 4.4), "plating_dark", rough=0.03, seed=5, seg=16)   # back engine
    for s in (-1, 1):
        w.cyl(B, 0.9, 3.0, (s * 2.2, 6.0, 6.6), "plating", axis="z", seg=14, bevel=0.1)        # thrusters
        w.cyl(B, 0.6, 0.4, (s * 2.2, 6.0, 8.2), "glow", axis="z", seg=14)
    # ---------------- armour plates (the weak-point covers)
    plates = [("Plate1", (-2.7, 7.5, -4.8), (-8, 10, 6)), ("Plate2", (2.7, 7.5, -4.8), (-8, -10, -6)),
              ("Plate3", (-SH - 0.5, SHY + 1.8, 0), (0, 0, 20)), ("Plate4", (SH + 0.5, SHY + 1.8, 0), (0, 0, -20))]
    for name, pos, rot in plates:
        g = w.group(name, pivot=pos, parent=B)
        if name in ("Plate1", "Plate2"):
            w.box(g, (3.0, 6.4, 1.2), pos, "plating", rot=rot, bevel=0.35)
            w.box(g, (2.6, 0.3, 1.3), (pos[0], pos[1] + 2.4, pos[2] - 0.1), "gold", rot=rot, bevel=0.1)
            fissure(w, g, (pos[0], pos[1] - 2.0, pos[2] - 0.7), (pos[0], pos[1] + 1.8, pos[2] - 0.7), 0.22, "glow")
        else:
            blob(w, g, (4.2, 1.6, 4.0), pos, "plating", rot=rot, rough=0.0, seed=6, seg=18)
            w.torus(g, 3.9, 0.22, (pos[0], pos[1] - 0.6, pos[2]), "gold", axis="y", seg=20, seg_minor=6, rot=rot)
            for k in range(3):
                spike(w, g, (pos[0] + (k - 1) * 1.4, pos[1] + 1.0, pos[2]), (pos[0] + (k - 1) * 2.2, pos[1] + 4.5, pos[2] + 1.0), 0.45, "gold")
    # core (behind the chest plates)
    blob(w, "Core", (1.9, 1.9, 1.2), (0, 6.5, -4.2), "core", rough=0.0, seed=7, seg=18)
    w.torus("Core", 2.2, 0.3, (0, 6.5, -4.4), "gold", axis="z", seg=24, seg_minor=6)
    # ---------------- head: visored helm with a crest
    H = "Head"
    blob(w, H, (1.9, 2.4, 2.2), (0, 15.5, -0.6), "plating", rough=0.0, seed=8, seg=20)
    w.box(H, (3.2, 0.7, 1.0), (0, 15.6, -2.4), "visor", bevel=0.15)        # visor slit
    w.box(H, (3.8, 1.0, 2.8), (0, 14.4, -1.2), "plating_dark", bevel=0.3)  # jaw guard
    for s in (-1, 1):
        horn(w, H, (s * 1.6, 16.5, 0.2), (s * 0.6, 1.0, 0.5), (s * 0.2, 0.6, 1.0), 5.0, 0.4, "gold", steps=5, seg=8)
    spike(w, H, (0, 17.6, -0.4), (0, 20.5, 1.5), 0.5, "gold")
    # halo: two counter-rings with spikes
    w.torus("Halo", 7.0, 0.35, (0, 19.0, 4.5), "glow", axis="z", seg=48, seg_minor=8)
    w.torus("Halo", 6.2, 0.18, (0, 19.0, 4.5), "gold", axis="z", seg=48, seg_minor=6)
    for k in range(12):
        a = k * math.tau / 12.0
        b = Vector((math.cos(a) * 7.0, 19.0 + math.sin(a) * 7.0, 4.5))
        spike(w, "Halo", b, b + Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 0)), 0.3, "gold", seg=6)
    # ---------------- arms (hanging down)
    for s, side in ((-1, "L"), (1, "R")):
        U = w.group("Arm%s_Upper" % side, pivot=(s * SH, SHY, 0), parent=B)
        F = w.group("Arm%s_Fore" % side, pivot=(s * SH, SHY - UP_L, 0), parent=U)
        x = s * SH
        tube(w, U, (x, SHY, 0), (x, SHY - UP_L, 0), 1.6, 1.3, "plating_dark", seg=12)
        for k in range(2):
            w.cyl(U, 1.8, 1.0, (x, SHY - 3.0 - k * 3.5, 0), "plating", axis="y", seg=16, bevel=0.1)
        blob(w, F, (1.7, 1.7, 1.7), (x, SHY - UP_L, 0), "gold", rough=0.0, seed=9, seg=14)
        tube(w, F, (x, SHY - UP_L, 0), (x, SHY - UP_L - FO_L, 0), 1.4, 1.6, "plating", seg=12)
        w.box(F, (2.6, 5.0, 2.6), (x, SHY - UP_L - 5.5, 0), "plating_dark", rot=(0, 45, 0), bevel=0.3)
        hy = SHY - UP_L - FO_L
        if side == "L":   # torpedo cannon
            w.cyl(F, 1.6, 6.0, (x, hy - 2.0, 0), "plating_dark", axis="y", seg=16, bevel=0.2)
            for k in range(3):
                w.ring(F, 1.6, 1.9, 0.5, (x, hy - 0.5 - k * 1.8, 0), "gold", axis="y", seg=16)
            w.cyl(F, 1.0, 0.3, (x, hy - 5.1, 0), "glow", axis="y", seg=16)
        else:             # the lance
            w.cyl(F, 0.5, 3.0, (x, hy - 1.0, 0), "gold", axis="y", seg=10)
            w.box(F, (3.6, 0.6, 1.0), (x, hy - 2.6, 0), "gold", bevel=0.15)              # guard
            tube(w, F, (x, hy - 2.8, 0), (x, hy - 22.0, 0), 0.9, 0.05, "plating", seg=6)
            fissure(w, F, (x, hy - 3.2, -0.5), (x, hy - 19.0, -0.15), 0.18, "glow")
    # ---------------- wings: 3 blade wings per side
    for s, side in ((-1, "L"), (1, "R")):
        for k in range(3):
            g = w.group("Wing%s%d" % (side, k + 1), pivot=(s * 2.5, 10.5 - k * 2.0, 4.5), parent=B)
            ang = math.radians(35 - k * 30)
            d = Vector((s * math.cos(ang), math.sin(ang), 0.35))
            root = Vector((s * 2.5, 10.5 - k * 2.0, 4.5))
            for j in range(8):   # layered feather blades hanging from the wing arm
                p0 = root + d * (2.2 * j + 1.0)
                p1 = p0 + Vector((s * 0.6, -6.5 - j * 0.9 + k * 1.0, 0.6))
                blade(w, g, p0, p1, 1.8 - j * 0.06, 0.25, "plating" if j % 2 == 0 else "gold", hint=(0, 0, -1))
            tube(w, g, root, root + d * 18.0, 0.5, 0.2, "plating_dark", seg=8)
            fissure(w, g, root + d * 2.0, root + d * 17.0, 0.2, "glow")
    return w


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wl.reset()
    m = build()
    m.export(os.path.abspath(os.path.join(OUT, "seraph.glb")))
    if "--preview" in sys.argv:
        import bpy
        m._objs["ArmR_Upper"].rotation_euler = (math.radians(-50), 0, math.radians(20))
        m._objs["ArmL_Upper"].rotation_euler = (math.radians(-70), 0, math.radians(-10))
        for rot, energy in (((50, 0, 30), 4.0), ((60, 0, 200), 1.5)):
            ld = bpy.data.lights.new("sun", "SUN")
            ld.energy = energy
            lo = bpy.data.objects.new("sun", ld)
            lo.rotation_euler = tuple(math.radians(a) for a in rot)
            bpy.context.scene.collection.objects.link(lo)
        wl.render_preview("/tmp/prev_seraph.png", objs_center=(0, 4, 0), size=(800, 800), dist=75, angle=(84, 0, 200))
