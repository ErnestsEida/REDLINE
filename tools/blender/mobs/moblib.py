"""REDLINE 1.9.0 mob modelling helpers (Blender bpy, headless).

Every mob keeps its procedural pivots (rig parts / named nodes) from the game; a builder adds geometry to a
pivot group in the mob's VISUAL space (Godot coords, metres, +Y up, the mob faces -Z) and the exporter
bakes the pivot's rest transform out, so each mesh object lands in its pivot's local space.

Pivot rest transforms come from tools/blender/mobs/rigs/<key>.json, written by the game:
    godot --headless res://scenes/main.tscn -- --autotest --suite=mobdump --map=res://scripts/tests/test_range_map.gd --no-rounds

Materials: "body" and "head" are the game's per-enemy slots (variant colour, hit flash, wind-up glow);
every other material keeps the colour given here.

    m = Mob("husk")
    m.limb("hip_l", "knee_l", 0.09, 0.07, "body")      # tube from pivot to pivot, owned by the first
    m.export()                                         # -> assets/models/mobs/husk.glb
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import weaponlib as wl  # noqa: E402
import bosslib as bl  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "assets", "models", "mobs")
TAU = math.tau

wl.MATERIALS.update({
    "bone": ((0.82, 0.76, 0.62), 0.0, 0.65, 0.0),
    "bone_dark": ((0.5, 0.44, 0.36), 0.0, 0.7, 0.0),
    "gore": ((0.5, 0.03, 0.04), 0.0, 0.35, 0.0),
    "flesh": ((0.42, 0.1, 0.09), 0.0, 0.55, 0.0),
    "sinew": ((0.25, 0.05, 0.05), 0.0, 0.5, 0.0),
    "skin_dark": ((0.16, 0.05, 0.05), 0.0, 0.7, 0.0),
    "iron": ((0.24, 0.23, 0.24), 0.7, 0.45, 0.0),
    "iron_dark": ((0.12, 0.11, 0.12), 0.6, 0.5, 0.0),
    "steel": ((0.55, 0.56, 0.6), 0.75, 0.32, 0.0),
    "brass": ((0.78, 0.55, 0.22), 0.85, 0.3, 0.0),
    "leather": ((0.26, 0.15, 0.09), 0.0, 0.7, 0.0),
    "cloth": ((0.12, 0.1, 0.1), 0.0, 0.85, 0.0),
    "eye": ((1.0, 0.35, 0.1), 0.0, 0.3, 3.0),
    "eye_cyan": ((0.3, 0.95, 1.0), 0.0, 0.3, 3.0),
    "eye_green": ((0.5, 1.0, 0.2), 0.0, 0.3, 3.0),
    "glow_purple": ((0.75, 0.3, 1.0), 0.0, 0.3, 3.0),
    "acid": ((0.55, 1.0, 0.15), 0.0, 0.35, 2.0),
    "plasma": ((1.0, 0.5, 0.15), 0.0, 0.3, 3.0),
})


ALPHA = {"wing": 0.35, "wing_dark": 0.5, "ghost": 0.4, "glass": 0.3}   # translucent, double-sided
wl.MATERIALS.update({
    "wing": ((0.8, 0.9, 0.7), 0.0, 0.3, 0.0),
    "wing_dark": ((0.25, 0.2, 0.2), 0.0, 0.4, 0.0),
    "ghost": ((0.6, 0.85, 1.0), 0.0, 0.3, 1.0),
    "glass": ((0.6, 0.9, 1.0), 0.0, 0.1, 0.5),
})


def _m(xf):
    """Godot basis columns + origin (12 floats) -> 4x4 Matrix (Godot coords)."""
    m = Matrix.Identity(4)
    for i in range(3):
        m[i][0], m[i][1], m[i][2], m[i][3] = xf[i], xf[3 + i], xf[6 + i], xf[9 + i]
    return m


class Mob(wl.Weapon):
    def __init__(self, key, rig=None):
        super().__init__(key)
        self.key = key
        with open(os.path.join(HERE, "rigs", (rig or key) + ".json")) as f:
            self.rig = json.load(f)
        self.X = {k: _m(v["xf"]) for k, v in self.rig["pivots"].items()}
        for name, gd in self.rig["pivots"].items():
            self.groups[name] = {"pivot": Vector(), "parent": None, "bm": bmesh.new(), "mats": []}
            self.order.append(name)
        # greybox reference (pivot-local primitives -> visual space)
        self.grey = []
        for d in self.rig["meshes"]:
            if d["pivot"] in self.X:
                self.grey.append(dict(d, world=self.X[d["pivot"]] @ _m(d["xf"])))
        for d in self.grey:   # preview colours of the game slots
            if d.get("slot") in ("body", "head") and "color" in d:
                c = d["color"]
                wl.MATERIALS.setdefault(d["slot"], ((c[0], c[1], c[2]), 0.0, 0.65, 0.0))

    # ------------------------------------------------------------------ pivot queries (visual space)
    def P(self, name, off=(0, 0, 0)):
        """World (visual-space) position of a point given in pivot `name`'s local space."""
        return (self.X[name] @ Vector((*off, 1.0))).xyz

    def D(self, name, d):
        """A pivot-local direction in visual space."""
        return (self.X[name].to_3x3() @ Vector(d)).normalized()

    def greybox(self, pivot):
        """The game's greybox primitives on a pivot (dicts with type/size/world/color)."""
        return [d for d in self.grey if d["pivot"] == pivot]

    def box_size(self, pivot, i=0):
        bs = [d for d in self.greybox(pivot) if d["type"] == "BoxMesh"]
        return Vector(bs[i]["size"]) if i < len(bs) else Vector((0.1, 0.1, 0.1))

    # ------------------------------------------------------------------ shapes (visual space)
    def tube(self, g, a, b, ra, rb, mat, seg=12, rough=0.0, seed=1, rings=1):
        bl.tube(self, g, a, b, ra, rb, mat, seg=seg, rough=rough, seed=seed, rings=rings)

    def limb(self, g, b, ra, rb, mat, a_off=(0, 0, 0), b_off=(0, 0, 0), seg=12, bulge=0.0, rough=0.0, seed=1):
        """Segment from pivot g (+a_off local) to pivot b (+b_off local in b), owned by g. bulge = muscle swell."""
        A, B = self.P(g, a_off), self.P(b, b_off)
        if bulge <= 0:
            self.tube(g, A, B, ra, rb, mat, seg=seg, rough=rough, seed=seed)
            return
        secs = []
        for k in range(6):
            t = k / 5
            r = ra + (rb - ra) * t + bulge * math.sin(t * math.pi) * (1.0 - t * 0.3)
            secs.append((t, r))
        self.spindle(g, A, B, secs, mat, seg=seg, rough=rough, seed=seed)

    def spindle(self, g, a, b, secs, mat, seg=12, rough=0.0, seed=1, flat=1.0):
        """Lofted tube along a->b, secs = [(t, radius), ...]; flat squashes the local X radius."""
        a, b = Vector(a), Vector(b)
        L = (b - a).length
        bm = bmesh.new()
        rows = []
        for (t, r) in secs:
            row = []
            for i in range(seg):
                ang = i * TAU / seg
                p = Vector((math.cos(ang) * r * flat, math.sin(ang) * r, t * L))
                if rough > 0:
                    p.x *= 1.0 + rough * bl._noise(p * 6.0, seed)
                    p.y *= 1.0 + rough * bl._noise(p * 6.0, seed + 3)
                row.append(bm.verts.new(p))
            rows.append(row)
        for k in range(len(rows) - 1):
            for i in range(seg):
                j = (i + 1) % seg
                bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(a) @ bl._orient(b - a), verts=bm.verts)
        self._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)

    def loft_y(self, g, sections, mat, seg=24, rough=0.0, seed=1):
        """Loft in pivot g's local frame: sections = [(y, rx, rz, z_off), ...] bottom -> top."""
        bm = bmesh.new()
        rows = []
        for (y, rx, rz, zo) in sections:
            row = []
            for i in range(seg):
                ang = i * TAU / seg
                p = Vector((math.cos(ang) * rx, y, math.sin(ang) * rz + zo))
                if rough > 0:
                    p *= 1.0 + rough * bl._noise(p * 6.0, seed)
                row.append(bm.verts.new(p))
            rows.append(row)
        for k in range(len(rows) - 1):
            for i in range(seg):
                j = (i + 1) % seg
                bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.transform(bm, matrix=self.X[g], verts=bm.verts)
        self._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)

    def blob(self, g, radii, pos, mat, rot=(0, 0, 0), rough=0.06, seed=1, seg=16):
        bl.blob(self, g, radii, pos, mat, rot=rot, rough=rough, seed=seed, seg=seg)

    def ball(self, g, r, pos, mat, seg=12):
        self.sphere(g, r, pos, mat, seg=seg)

    def spike(self, g, base, tip, r, mat, seg=7):
        bl.spike(self, g, base, tip, r, mat, seg=seg)

    def horn(self, g, base, direction, bend, length, r0, mat, steps=6, seg=10):
        bl.horn(self, g, base, direction, bend, length, r0, mat, steps=steps, seg=seg)

    def blade(self, g, a, b, width, thick, mat, hint=(0, 0, -1), taper=0.15):
        bl.blade(self, g, a, b, width, thick, mat, hint=hint, taper=taper)

    def plate(self, g, size, pos, mat, rot=(0, 0, 0), bevel=0.015):
        """Bevelled armour plate / block (rot in degrees, Godot YXZ)."""
        self.box(g, size, pos, mat, rot=rot, bevel=bevel)

    def oriented_box(self, g, size, pos, mat, basis_pivot, bevel=0.01):
        """Box aligned with a pivot's rest orientation."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        self._bevel(bm, min(bevel, min(size) * 0.45))
        r = self.X[basis_pivot].to_3x3().to_4x4()
        bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(pos)) @ r, verts=bm.verts)
        self._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)

    def local_box(self, g, size, off, mat, rot=(0, 0, 0), bevel=0.01):
        """Box in pivot g's local frame (off/rot local) - like the game's rig.attach(Mk.box(...))."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        self._bevel(bm, min(bevel, min(size) * 0.45))
        bmesh.ops.transform(bm, matrix=self.X[g] @ Matrix.Translation(Vector(off)) @ wl._rot(rot), verts=bm.verts)
        self._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)

    def local_cyl(self, g, r, length, off, mat, axis="z", seg=16, r_front=None, rot=(0, 0, 0)):
        """Cylinder in pivot g's local frame (axis local x / y / z)."""
        tmp = Mob.__new__(Mob)
        tmp.groups = {"t": {"pivot": Vector(), "parent": None, "bm": bmesh.new(), "mats": []}}
        tmp.order = ["t"]
        wl.Weapon.cyl(tmp, "t", r, length, (0, 0, 0), mat, axis=axis, seg=seg, r_front=r_front)
        bm = tmp.groups["t"]["bm"]
        bmesh.ops.transform(bm, matrix=self.X[g] @ Matrix.Translation(Vector(off)) @ wl._rot(rot), verts=bm.verts)
        self._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)

    def local_blob(self, g, radii, off, mat, rot=(0, 0, 0), rough=0.06, seed=1, seg=16):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(8, seg // 2), radius=1.0)
        for v in bm.verts:
            n = v.co.normalized()
            v.co = Vector((n.x * radii[0], n.y * radii[1], n.z * radii[2])) * (1.0 + rough * bl._noise(n * 3.0, seed))
        bmesh.ops.transform(bm, matrix=self.X[g] @ Matrix.Translation(Vector(off)) @ wl._rot(rot), verts=bm.verts)
        self._commit(g, bm, mat, (0, 0, 0), (0, 0, 0), True)

    def mirror(self, fn):
        """Call fn(side, sfx) for the left (-1, '_l') and right (+1, '_r') sides."""
        for side, sfx in ((-1, "_l"), (1, "_r")):
            fn(side, sfx)

    # ------------------------------------------------------------------ output
    def _material(self, name):
        new = bpy.data.materials.get(name) is None
        mat = super()._material(name)
        if new:
            a = ALPHA.get(name)
            mat.use_backface_culling = a is None
            if a is not None:
                mat.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value = a
                try:
                    mat.surface_render_method = "BLENDED"
                except Exception:
                    mat.blend_method = "BLEND"
        return mat

    def export(self, path=None):
        path = path or os.path.join(OUT, self.key + ".glb")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        objs = []
        tris = 0
        for name in self.order:
            gd = self.groups[name]
            bm = gd["bm"]
            if len(bm.faces) == 0:
                bm.free()
                continue
            inv = self.X[name].inverted()
            for v in bm.verts:
                v.co = wl._g2b(inv @ v.co)
            # mirrored pivots (negative determinant) flip the winding
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            me = bpy.data.meshes.new(name)
            bm.to_mesh(me)
            bm.free()
            for mn in gd["mats"]:
                me.materials.append(self._material(mn))
            try:
                me.set_sharp_from_angle(angle=math.radians(48))
            except Exception:
                pass
            ob = bpy.data.objects.new(name, me)
            bpy.context.scene.collection.objects.link(ob)
            objs.append(ob)
            tris += sum(len(p.vertices) - 2 for p in me.polygons)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                                  export_materials="EXPORT", use_selection=False)
        print("EXPORTED %s  pivots=%d  tris=%d" % (os.path.relpath(path), len(objs), tris))


def reset():
    wl.reset()
