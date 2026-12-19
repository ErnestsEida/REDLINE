"""Shared helpers for the megaboss models (organic shapes on top of weaponlib's groups).
Godot coordinates (metres, +Y up, models face -Z)."""
import math
import weaponlib as wl
import bmesh
from mathutils import Matrix, Vector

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




def blade(w, g, a, b, width, thick, mat, hint=(0, 0, -1), taper=0.15):
    """Flat tapered blade / feather from a to b; its flat face looks along `hint` (roughly)."""
    a, b = Vector(a), Vector(b)
    d = (b - a)
    length = d.length
    d.normalize()
    h = Vector(hint)
    side = d.cross(h)
    if side.length < 0.01:
        side = d.cross(Vector((0, 1, 0)))
    side.normalize()
    nrm = side.cross(d).normalized()
    bm = bmesh.new()
    pts = []
    for (t, wd) in ((0.0, width), (0.75, width * 0.8), (1.0, width * taper)):
        for sx in (-0.5, 0.5):
            for sz in (-0.5, 0.5):
                p = a + d * (length * t) + side * (wd * sx) + nrm * (thick * sz * (1.0 - t * 0.6))
                pts.append(bm.verts.new(p))
    # rows of 4 verts: (-,-) (-,+) (+,-) (+,+) -> ring order 0,1,3,2
    rows = [[pts[r * 4 + i] for i in (0, 1, 3, 2)] for r in range(3)]
    for r in range(2):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[2])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    w._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), False)
