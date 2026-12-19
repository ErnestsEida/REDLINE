"""Builds the megaboss model ABADDON, THE HOLLOW TITAN -> assets/models/bosses/abaddon.glb

    python3 tools/blender/build_megaboss.py [--preview]

Godot coordinates (metres, +Y up, the titan faces -Z). The root (0, 0, 0) is the arena floor level at the
centre of the abyss; the titan's waist sits there and its horns reach ~55 m. Animated groups (the game
looks them up by name, see scripts/enemies/megaboss/abaddon.gd):

    Torso (waist)  -> Head (neck) -> Jaw
                   -> RibsL / RibsR (open outward around Y) , Heart
                   -> ArmL_Upper (shoulder) -> ArmL_Fore (elbow) -> ArmL_Hand (wrist) -> ArmL_F1..F4, ArmL_Thumb
                   -> ArmR_...
    Arms are modelled hanging straight down (-Y) so the game's IK can aim them; the hand's palm faces -Z,
    the back of the hand (+Z) carries the eye core, the fingers point -Y.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import weaponlib as wl  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "bosses")

wl.MATERIALS.update({
    "obsidian": ((0.085, 0.07, 0.08), 0.25, 0.58, 0.0),
    "obsidian_hi": ((0.2, 0.16, 0.17), 0.5, 0.38, 0.0),
    "bone": ((0.72, 0.66, 0.55), 0.0, 0.7, 0.0),
    "bone_dark": ((0.42, 0.36, 0.3), 0.0, 0.75, 0.0),
    "iron": ((0.22, 0.2, 0.2), 0.75, 0.5, 0.0),
    "gold_dark": ((0.55, 0.38, 0.14), 0.85, 0.35, 0.0),
    "flesh": ((0.33, 0.07, 0.06), 0.0, 0.6, 0.0),
    "magma": ((1.0, 0.32, 0.06), 0.0, 0.4, 4.0),     # game override slot "magma" (pulses)
    "eye": ((1.0, 0.75, 0.25), 0.0, 0.3, 6.0),       # game override slot "eye"
    "heart": ((1.0, 0.12, 0.08), 0.0, 0.3, 5.0),     # game override slot "heart"
    "core": ((1.0, 0.45, 0.1), 0.0, 0.3, 5.0),
})

TAU = math.tau


# ---------------------------------------------------------------------------------------------- helpers
def _noise(v, seed):
    return (math.sin(v.x * 0.9 + seed * 1.7) * math.sin(v.y * 1.1 + seed) * 0.5 +
            math.sin(v.z * 1.3 + v.x * 0.4 + seed * 2.3) * 0.3 + math.sin((v.x + v.y + v.z) * 2.7 + seed) * 0.2)


def _orient(direction):
    """Matrix that turns +Z into `direction` (Godot coords)."""
    d = Vector(direction).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.95 else Vector((1, 0, 0))
    x = up.cross(d).normalized()
    y = d.cross(x).normalized()
    m = Matrix.Identity(4)
    for i in range(3):
        m[i][0], m[i][1], m[i][2] = x[i], y[i], d[i]
    return m


def blob(w, g, radii, pos, mat, rot=(0, 0, 0), rough=0.08, seed=1, seg=20):  # noqa: E302
    """Lumpy ellipsoid (rocky / muscular masses)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(8, seg // 2), radius=1.0)
    for v in bm.verts:
        n = v.co.normalized()
        v.co = Vector((n.x * radii[0], n.y * radii[1], n.z * radii[2])) * (1.0 + rough * _noise(n * 3.0, seed))
    w._commit(g, bm, mat, pos, rot, True)


def tube(w, g, a, b, r_a, r_b, mat, seg=14, rough=0.0, seed=1, rings=1):
    """Tapered cylinder from point a (radius r_a) to point b (radius r_b)."""
    a, b = Vector(a), Vector(b)
    length = (b - a).length
    bm = bmesh.new()
    rows = []
    for k in range(rings + 1):
        t = k / rings
        r = r_a + (r_b - r_a) * t
        row = []
        for i in range(seg):
            ang = i * TAU / seg
            p = Vector((math.cos(ang) * r, math.sin(ang) * r, t * length))
            if rough > 0:
                p.x *= 1.0 + rough * _noise(p * 0.5, seed)
                p.y *= 1.0 + rough * _noise(p * 0.5, seed + 3)
            row.append(bm.verts.new(p))
        rows.append(row)
    for k in range(rings):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(a) @ _orient(b - a), verts=bm.verts)
    w._commit(w_g(g), bm, mat, (0, 0, 0), (0, 0, 0), True)


def loft(w, g, sections, mat, seg=28, rough=0.05, seed=1):
    """Lofted body: sections = [(y, rx, rz, z_off), ...] bottom -> top, capped."""
    bm = bmesh.new()
    rows = []
    for (y, rx, rz, zo) in sections:
        row = []
        for i in range(seg):
            ang = i * TAU / seg
            n = Vector((math.cos(ang), 0, math.sin(ang)))
            p = Vector((n.x * rx, y, n.z * rz + zo))
            p += n * (rough * (rx + rz) * 0.5 * _noise(p * 0.25, seed))
            row.append(bm.verts.new(p))
        rows.append(row)
    for k in range(len(rows) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    w._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)


def w_g(g):
    return g


def spike(w, g, base, tip, r, mat, seg=8):
    tube(w, g, base, tip, r, r * 0.04, mat, seg=seg)


def horn(w, g, base, direction, bend, length, r0, mat, steps=7, seg=12):
    """Curved tapering horn: starts along `direction`, bends toward `bend` (a direction) as it grows."""
    p = Vector(base)
    d = Vector(direction).normalized()
    bnd = Vector(bend).normalized()
    step = length / steps
    for k in range(steps):
        t0, t1 = k / steps, (k + 1) / steps
        nd = (d.lerp(bnd, t1)).normalized()
        q = p + nd * step
        tube(w, g, p, q, r0 * (1.0 - t0 * 0.92), r0 * (1.0 - t1 * 0.92), mat, seg=seg)
        p = q


def chain(w, g, a, b, link, mat):
    a, b = Vector(a), Vector(b)
    n = max(2, int((b - a).length / (link * 1.6)))
    d = (b - a).normalized()
    for k in range(n):
        c = a + (b - a) * (k + 0.5) / n
        bm = bmesh.new()
        seg, segm, rmaj, rmin = 12, 6, link * 0.55, link * 0.16
        grid = []
        for i in range(seg):
            ang = i * TAU / seg
            row = []
            for j in range(segm):
                bb = j * TAU / segm
                rr = rmaj + math.cos(bb) * rmin
                row.append(bm.verts.new((math.cos(ang) * rr * 0.7, math.sin(ang) * rr * 1.25, math.sin(bb) * rmin)))
            grid.append(row)
        for i in range(seg):
            for j in range(segm):
                i2, j2 = (i + 1) % seg, (j + 1) % segm
                bm.faces.new((grid[i][j], grid[i2][j], grid[i2][j2], grid[i][j2]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # link long axis (local Y) along the chain, alternate links turned 90 degrees
        m = Matrix.Translation(c) @ _orient(d) @ Matrix.Rotation(math.radians(90), 4, "X") @ \
            Matrix.Rotation(math.radians(90 * (k % 2)), 4, "Y")
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        w._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)


def fissure(w, g, a, b, width, mat="magma"):
    """Glowing magma crack: a thin flat strip from a to b."""
    a, b = Vector(a), Vector(b)
    length = (b - a).length
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector((width, width * 0.5, length)), verts=bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) * 0.5) @ _orient(b - a), verts=bm.verts)
    w._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), False)


# ---------------------------------------------------------------------------------------------- the titan
SHOULDER = 16.0
SHOULDER_Y = 27.0
UPPER = 22.0
FORE = 20.0
HAND = 4.0   # wrist -> knuckles


def build():
    w = wl.Weapon("abaddon")
    T = w.group("Torso", pivot=(0, 0, 0))
    w.group("Head", pivot=(0, 33.0, -1.0), parent=T)
    w.group("Jaw", pivot=(0, 35.5, -4.0), parent="Head")
    w.group("RibsL", pivot=(-6.5, 18.0, -10.0), parent=T)
    w.group("RibsR", pivot=(6.5, 18.0, -10.0), parent=T)
    w.group("Heart", pivot=(0, 18.0, -9.5), parent=T)

    # ---------------- torso: a V-shaped lofted body rising from the abyss
    loft(w, T, [(-16, 7.0, 6.0, 0.5), (-8, 8.0, 6.5, 0.3), (0, 8.6, 6.8, 0.0), (6, 9.4, 7.2, -0.2), (11, 11.5, 7.8, -0.5),
                (16, 13.8, 8.4, -0.6), (21, 15.4, 8.6, -0.4), (25, 15.6, 8.2, 0.0), (28.5, 13.0, 7.2, 0.4),
                (31, 7.5, 5.5, 0.6)], "obsidian", seg=32, rough=0.06, seed=2)
    blob(w, T, (5.5, 6.5, 2.6), (0, 18.0, -8.4), "flesh", rough=0.25, seed=8, seg=18)   # dark cavity behind the ribs
    for k in range(6):   # abdominal plates
        y = 8.0 - k * 3.0
        w.box(T, (10.0 - k * 0.5, 2.3, 1.8), (0, y, -6.9 + k * 0.1), "obsidian_hi", rot=(-10, 0, 0), bevel=0.4)
        fissure(w, T, (-4.2 + k * 0.3, y - 1.3, -7.6 + k * 0.1), (4.2 - k * 0.3, y - 1.3, -7.6 + k * 0.1), 0.35)
    for s in (-1, 1):   # side plates (oblique armour)
        for k in range(3):
            w.box(T, (2.0, 6.0, 7.0), (s * (9.5 + k * 0.6), 4.0 + k * 5.5, -1.0), "obsidian_hi", rot=(0, 0, s * (12 - k * 6)), bevel=0.4)
    # pectoral armour plates (either side of the ribcage)
    for s in (-1, 1):
        w.box(T, (8.5, 7.5, 2.2), (s * 8.2, 23.0, -6.8), "obsidian_hi", rot=(-12, s * 18, s * -8), bevel=0.5)
        w.box(T, (6.0, 3.0, 1.6), (s * 9.0, 18.0, -7.2), "obsidian", rot=(-5, s * 22, s * 6), bevel=0.4)
        fissure(w, T, (s * 4.8, 26.5, -8.2), (s * 11.5, 19.5, -8.0), 0.4)
        fissure(w, T, (s * 6.0, 21.0, -8.3), (s * 12.0, 23.5, -7.0), 0.3)
    # spine ridge + broken wing spines on the back
    for k in range(9):
        y = -6.0 + k * 4.0
        spike(w, T, (0, y, 6.5 - abs(k - 5) * 0.2), (0, y + 2.0, 11.5 + (k % 3)), 1.3, "bone_dark")
    for s in (-1, 1):   # broken bone wings
        prev = Vector((s * 7.0, 25.0, 6.5))
        for k, (dx, dy, dz) in enumerate(((6, 7, 5), (6, 5, 3), (4, -2, 2), (3, -5, 1))):
            nxt = prev + Vector((s * dx, dy, dz))
            tube(w, T, prev, nxt, 2.2 - k * 0.4, 1.8 - k * 0.4, "bone_dark", seg=12, rough=0.1, seed=50 + k)
            blob(w, T, (2.0 - k * 0.35, 2.0 - k * 0.35, 2.0 - k * 0.35), nxt, "bone_dark", rough=0.1, seed=55 + k, seg=12)
            spike(w, T, nxt, nxt + Vector((s * 1.0, -6.0 + k, 1.0)), 0.8 - k * 0.1, "bone")
            if k < 3:
                w.box(T, (0.4, 9.0 - k * 2, 5.5), (prev + nxt) * 0.5 + Vector((0, -5.0, 0.5)), "flesh", rot=(5, s * 30, s * 10), bevel=0.15)
            prev = nxt
    for k in range(7):   # crest of huge back spines behind the head
        ang = (k - 3) * 0.32
        base = Vector((math.sin(ang) * 6.0, 27.0, 4.0 + math.cos(ang) * 1.5))
        spike(w, T, base, base + Vector((math.sin(ang) * 6.0, 13.0 - abs(k - 3) * 2.2, 6.0)), 1.5, "bone_dark", seg=10)
    # chains wrapped around the chest (shackled titan)
    chain(w, T, (-12.5, 14.0, -6.0), (12.5, 16.0, -6.5), 1.6, "iron")
    chain(w, T, (-13.0, 8.0, -4.5), (12.0, 4.0, -5.5), 1.6, "iron")

    # ---------------- ribcage (opens) + heart
    for s, g in ((-1, "RibsL"), (1, "RibsR")):
        for k in range(5):
            y = 23.5 - k * 2.5
            horn(w, g, (s * 0.8, y, -12.2), (s * 1.0, -0.1, -0.05), (s * 0.3, -0.25, 1.0), 9.0 - abs(k - 2) * 0.6, 0.85, "bone", steps=6, seg=10)
        tube(w, g, (s * 0.9, 25.5, -12.2), (s * 0.9, 11.0, -11.8), 0.7, 0.6, "bone_dark", seg=10)   # sternum half
    blob(w, "Heart", (2.8, 3.2, 2.2), (0, 18.0, -9.8), "heart", rough=0.15, seed=9, seg=18)
    for k in range(6):   # veins
        a = Vector((math.cos(k) * 2.0, 18.0 + math.sin(k * 2) * 2.0, -9.5))
        tube(w, "Heart", a, a + Vector((math.cos(k) * 3.5, math.sin(k * 1.3) * 3.5, 1.5)), 0.45, 0.2, "flesh", seg=8)

    # ---------------- shoulders: spiked pauldrons
    for s in (-1, 1):
        sh = Vector((s * SHOULDER, SHOULDER_Y, 0.5))
        blob(w, T, (5.0, 4.5, 5.0), sh + Vector((s * 0.5, 1.0, 0)), "obsidian", rough=0.08, seed=5 + s, seg=18)
        for k in range(3):   # layered pauldron plates
            c = sh + Vector((s * (1.5 + k * 1.2), 5.0 - k * 2.8, 0))
            blob(w, T, (7.0 - k * 0.6, 1.6, 6.8 - k * 0.5), c, "obsidian_hi", rot=(0, 0, s * -(20 + k * 12)), rough=0.03, seed=40 + k, seg=20)
            w.torus(T, 6.6 - k * 0.6, 0.3, c + Vector((0, -0.6, 0)), "gold_dark", axis="y", seg=24, seg_minor=6, rot=(0, 0, s * -(20 + k * 12)))
        for k in range(4):
            ang = -0.9 + k * 0.6
            base = sh + Vector((s * (2.0 + k * 1.2), 6.0, math.sin(ang) * 4.0))
            spike(w, T, base, base + Vector((s * 3.0, 7.0 - abs(k - 1.5), math.sin(ang) * 2.0)), 1.0, "bone")
        fissure(w, T, sh + Vector((s * -3.0, 4.0, -5.5)), sh + Vector((s * 3.5, 1.0, -5.8)), 0.35)
        chain(w, T, sh + Vector((s * 2.0, -3.0, -4.0)), sh + Vector((s * 4.0, -18.0, -3.0)), 1.5, "iron")   # hanging chain

    # ---------------- head: horned skull with a crown
    H = "Head"
    blob(w, H, (4.3, 4.7, 4.9), (0, 39.2, -1.8), "bone", rough=0.08, seed=11, seg=28)       # cranium
    w.box(H, (4.6, 2.8, 4.2), (0, 35.7, -5.6), "bone", rot=(6, 0, 0), bevel=0.9)          # angular muzzle
    w.box(H, (3.2, 1.2, 1.4), (0, 34.9, -7.6), "bone", rot=(10, 0, 0), bevel=0.4)           # upper lip ridge
    w.box(H, (1.1, 1.1, 0.6), (0, 36.3, -7.75), "black", rot=(0, 0, 45), bevel=0.1)        # nose cavity
    for s in (-1, 1):
        # deep sockets with burning eyes, an angry brow, cheekbones and back-swept tusks
        blob(w, H, (1.45, 1.15, 1.0), (s * 1.75, 37.5, -6.1), "black", rough=0.0, seed=13, seg=16)
        blob(w, H, (0.75, 0.32, 0.4), (s * 1.8, 37.35, -6.85), "eye", rough=0.0, seed=13, seg=12, rot=(0, 0, s * 18))
        w.box(H, (3.0, 0.8, 1.8), (s * 1.9, 38.45, -6.3), "bone_dark", rot=(-14, s * -8, s * 24), bevel=0.3)
        blob(w, H, (0.9, 1.0, 0.8), (s * 2.6, 35.2, -5.6), "bone_dark", rough=0.1, seed=17, seg=10)   # cheek hollow
        blob(w, H, (1.5, 1.1, 1.6), (s * 3.0, 36.4, -4.4), "bone_dark", rough=0.12, seed=14, seg=14)
        spike(w, H, (s * 3.4, 36.0, -4.0), (s * 5.6, 35.2, -0.5), 0.55, "bone")
        blob(w, H, (0.35, 0.45, 0.3), (s * 0.55, 35.9, -8.05), "black", rough=0.0, seed=20, seg=10)   # nostrils
        horn(w, H, (s * 3.2, 41.0, -1.5), (s * 1.0, 0.6, 0.2), (s * 0.2, 1.0, 0.6), 15.0, 1.6, "bone_dark")
        horn(w, H, (s * 3.6, 38.5, 0.5), (s * 1.0, -0.2, 0.6), (s * 0.5, 0.6, 1.0), 9.0, 1.1, "bone")
        spike(w, H, (s * 1.45, 34.5, -7.9), (s * 1.5, 31.6, -8.1), 0.5, "bone")   # upper fangs
    for k in range(6):   # upper teeth
        x = -1.9 + k * 0.76
        spike(w, H, (x, 34.4, -8.0 + abs(x) * 0.3), (x, 32.9, -8.1 + abs(x) * 0.3), 0.3, "bone")
    for k in range(4):   # cracks across the skull
        fissure(w, H, (-2.5 + k * 1.6, 41.5 - k * 0.3, -4.5 + k * 0.2), (-1.8 + k * 1.5, 39.0, -6.3), 0.16)
    for k in range(9):   # crown ring of iron spikes
        ang = math.pi * (0.1 + 0.8 * k / 8.0)
        base = Vector((math.cos(ang) * 4.0, 42.5 + math.sin(ang) * 0.5, -2.0 - math.sin(ang) * 3.0))
        spike(w, H, base, base + Vector((math.cos(ang) * 0.6, 4.0 + (2.0 if k == 4 else 0.0), -math.sin(ang) * 0.6)), 0.5, "gold_dark")
    w.torus(H, 4.1, 0.35, (0, 42.4, -2.0), "gold_dark", axis="y", seg=28, seg_minor=8)
    blob(w, H, (0.8, 0.8, 0.5), (0, 41.8, -6.2), "eye", rough=0.0, seed=15, seg=12)   # third eye in the crown
    fissure(w, H, (-1.0, 43.5, -3.0), (1.5, 39.5, -6.0), 0.25)
    # neck vertebrae
    for k in range(3):
        blob(w, T, (2.6, 1.4, 2.6), (0, 30.0 + k * 1.6, -0.5), "bone_dark", rough=0.1, seed=16 + k, seg=14)

    # jaw
    J = "Jaw"
    blob(w, J, (3.0, 1.0, 3.4), (0, 33.6, -5.6), "bone", rough=0.06, seed=21, seg=18)
    for s in (-1, 1):
        w.box(J, (1.0, 3.4, 3.6), (s * 3.0, 34.6, -3.8), "bone_dark", rot=(8, 0, 0), bevel=0.3)
        spike(w, J, (s * 1.5, 34.0, -7.6), (s * 1.6, 36.0, -7.9), 0.4, "bone")   # lower fangs
    for k in range(6):
        x = -1.8 + k * 0.72
        spike(w, J, (x, 34.1, -7.6 + abs(x) * 0.3), (x, 35.1, -7.7 + abs(x) * 0.3), 0.22, "bone")
    blob(w, J, (2.2, 0.6, 2.0), (0, 34.5, -4.8), "magma", rough=0.1, seed=18, seg=12)   # glowing gullet

    # bigger, hunched head: scale the head + jaw groups about the neck and move them down / forward
    old_neck, new_neck, hs = Vector((0, 33.0, -1.0)), Vector((0, 30.5, -3.5)), 1.4
    for g in ("Head", "Jaw"):
        gd = w.groups[g]
        for v in gd["bm"].verts:
            v.co = new_neck + (v.co - old_neck) * hs
        gd["pivot"] = new_neck + (gd["pivot"] - old_neck) * hs

    # ---------------- arms (hanging straight down from the shoulder pivots)
    for s, side in ((-1, "L"), (1, "R")):
        U = w.group("Arm%s_Upper" % side, pivot=(s * SHOULDER, SHOULDER_Y, 0), parent=T)
        F = w.group("Arm%s_Fore" % side, pivot=(s * SHOULDER, SHOULDER_Y - UPPER, 0), parent=U)
        Hd = w.group("Arm%s_Hand" % side, pivot=(s * SHOULDER, SHOULDER_Y - UPPER - FORE, 0), parent=F)
        sx = s * SHOULDER
        y0 = SHOULDER_Y
        # upper arm: muscle mass + armour bands
        blob(w, U, (3.6, UPPER * 0.5, 3.6), (sx, y0 - UPPER * 0.5, 0), "obsidian", rough=0.1, seed=20 + s, seg=20)
        for k in range(3):
            yb = y0 - 5.0 - k * 6.0
            w.cyl(U, 3.9 - k * 0.15, 1.6, (sx, yb, 0), "gold_dark" if k == 0 else "obsidian_hi", axis="y", seg=20, bevel=0.2)
            fissure(w, U, (sx - 2.5, yb - 2.0, -3.2), (sx + 2.0, yb - 4.5, -3.0), 0.3)
        blob(w, F, (2.8, 2.6, 2.8), (sx, y0 - UPPER, 0), "obsidian_hi", rough=0.08, seed=22, seg=16)   # elbow
        spike(w, F, (sx, y0 - UPPER, 2.0), (sx, y0 - UPPER + 2.5, 6.5), 1.0, "bone")
        # forearm: armoured gauntlet with a shackle
        tube(w, F, (sx, y0 - UPPER, 0), (sx, y0 - UPPER - FORE, 0), 3.0, 2.3, "obsidian", seg=18, rough=0.08, seed=23, rings=4)
        for k in range(4):
            yb = y0 - UPPER - 3.5 - k * 4.0
            w.box(F, (6.2 - k * 0.3, 2.8, 6.2 - k * 0.3), (sx, yb, 0), "obsidian_hi", rot=(0, 45, 0), bevel=0.4)
        w.cyl(F, 3.1, 2.4, (sx, y0 - UPPER - FORE + 2.0, 0), "iron", axis="y", seg=20, bevel=0.2)   # shackle
        chain(w, F, (sx + s * 3.0, y0 - UPPER - FORE + 2.0, 0), (sx + s * 5.0, y0 - UPPER - FORE - 12.0, 2.0), 1.4, "iron")
        for k in range(3):
            spike(w, F, (sx + s * 2.6, y0 - UPPER - 4.0 - k * 5.0, 0), (sx + s * 6.0, y0 - UPPER - 3.0 - k * 5.0, 0.5), 0.8, "bone_dark")
        # hand: palm block (palm faces -Z), eye core on the back (+Z)
        wy = y0 - UPPER - FORE
        blob(w, Hd, (4.0, HAND * 0.6, 1.8), (sx, wy - HAND * 0.5, 0), "obsidian", rough=0.08, seed=24, seg=18)
        w.box(Hd, (7.0, 4.0, 1.4), (sx, wy - 2.2, 1.2), "obsidian_hi", bevel=0.35)   # back plate
        blob(w, Hd, (1.4, 1.4, 0.9), (sx, wy - 2.2, 2.2), "core", rough=0.0, seed=25, seg=16)   # the eye core
        w.torus(Hd, 1.5, 0.3, (sx, wy - 2.2, 2.0), "gold_dark", axis="z", seg=20, seg_minor=6)
        for k in range(4):   # knuckle spikes on the back
            kx = sx - 2.6 + k * 1.75
            spike(w, Hd, (kx, wy - HAND + 0.4, 1.4), (kx, wy - HAND + 0.6, 3.6), 0.45, "bone")
        # fingers: 2 segments + a claw, curling about X (toward the palm, -Z)
        for k in range(4):
            kx = sx - 2.7 + k * 1.8
            fg = w.group("Arm%s_F%d" % (side, k + 1), pivot=(kx, wy - HAND, 0), parent=Hd)
            l1, l2 = 4.2 - abs(k - 1.5) * 0.4, 3.4 - abs(k - 1.5) * 0.3
            tube(w, fg, (kx, wy - HAND, 0), (kx, wy - HAND - l1, 0), 0.85, 0.7, "obsidian", seg=10)
            blob(w, fg, (0.9, 0.8, 0.9), (kx, wy - HAND - l1, 0), "obsidian_hi", rough=0.05, seed=30 + k, seg=10)
            tube(w, fg, (kx, wy - HAND - l1, 0), (kx, wy - HAND - l1 - l2, -0.4), 0.7, 0.55, "obsidian", seg=10)
            spike(w, fg, (kx, wy - HAND - l1 - l2, -0.4), (kx, wy - HAND - l1 - l2 - 2.6, -1.6), 0.55, "bone")
        th = w.group("Arm%s_Thumb" % side, pivot=(sx - s * 3.6, wy - 1.2, -0.3), parent=Hd)
        a = Vector((sx - s * 3.6, wy - 1.2, -0.3))
        b = a + Vector((-s * 2.2, -2.6, -0.8))
        c = b + Vector((-s * 0.8, -2.4, -0.6))
        tube(w, th, a, b, 0.95, 0.8, "obsidian", seg=10)
        tube(w, th, b, c, 0.8, 0.6, "obsidian", seg=10)
        spike(w, th, c, c + Vector((0, -2.2, -1.2)), 0.6, "bone")
    return w


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wl.reset()
    m = build()
    m.export(os.path.abspath(os.path.join(OUT, "abaddon.glb")))
    if "--preview" in sys.argv:
        # pose the arms forward for the preview (game does this with IK)
        for s, side in ((-1, "L"), (1, "R")):
            up = m._objs["Arm%s_Upper" % side]
            up.rotation_euler = (math.radians(-60), 0, math.radians(s * 25))
            m._objs["Arm%s_Fore" % side].rotation_euler = (math.radians(-40), 0, 0)
            m._objs["Arm%s_Hand" % side].rotation_euler = (math.radians(-30), 0, 0)
        import bpy
        for rot, energy in (((50, 0, 30), 4.0), ((60, 0, 200), 1.5)):
            ld = bpy.data.lights.new("sun", "SUN")
            ld.energy = energy
            lo = bpy.data.objects.new("sun", ld)
            lo.rotation_euler = tuple(math.radians(a) for a in rot)
            bpy.context.scene.collection.objects.link(lo)
        wl.render_preview("/tmp/prev_abaddon.png", objs_center=(0, 36, -8), size=(700, 700), dist=36,
                          angle=(86, 0, 205))
