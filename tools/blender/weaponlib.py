"""REDLINE weapon modelling helpers for Blender (bpy, headless).

All positions / sizes are in GODOT coordinates (metres, +Y up, the gun points down -Z), so numbers can be
copied from the game code. Parts are added to named GROUPS; every group becomes one mesh object whose
origin is the group's pivot (the game animates these by name). Groups can be nested (parent=...).
Material names are kept in the .glb so the game can swap some of them (accent, core, coil, band...).

Usage:
    w = Weapon("revolver")
    w.group("Body")
    w.group("Cylinder", pivot=(0, 0.038, -0.01))
    w.box("Body", (0.05, 0.08, 0.13), (0, 0.03, -0.01), "gunmetal")
    w.export("assets/models/weapons/revolver.glb")
"""
import math
import bpy
import bmesh
from mathutils import Matrix, Vector, Euler

# name: (base colour rgb, metallic, roughness, emission strength)
MATERIALS = {
    "gunmetal": ((0.36, 0.37, 0.4), 0.45, 0.45, 0.0),
    "steel": ((0.62, 0.63, 0.66), 0.6, 0.34, 0.0),
    "dark": ((0.11, 0.11, 0.12), 0.45, 0.5, 0.0),
    "black": ((0.05, 0.05, 0.055), 0.3, 0.6, 0.0),
    "brass": ((0.9, 0.66, 0.28), 0.8, 0.28, 0.0),
    "copper": ((0.85, 0.45, 0.25), 0.8, 0.3, 0.0),
    "wood": ((0.40, 0.2, 0.09), 0.0, 0.55, 0.0),
    "wood_dark": ((0.26, 0.12, 0.05), 0.0, 0.5, 0.0),
    "rubber": ((0.1, 0.095, 0.095), 0.0, 0.9, 0.0),
    "poly": ((0.19, 0.18, 0.17), 0.0, 0.7, 0.0),
    "olive": ((0.29, 0.32, 0.21), 0.25, 0.5, 0.0),
    "tan": ((0.52, 0.4, 0.17), 0.2, 0.5, 0.0),
    "white": ((0.78, 0.79, 0.81), 0.15, 0.5, 0.0),
    "red": ((0.75, 0.12, 0.08), 0.3, 0.45, 0.0),
    "rocket_white": ((0.78, 0.78, 0.75), 0.3, 0.45, 0.0),
    # override slots (the game replaces these with its own animated / variant-coloured materials)
    "accent": ((1.0, 0.8, 0.25), 0.0, 0.4, 2.0),
    "core": ((0.3, 1.0, 0.4), 0.0, 0.4, 3.0),
    "coil": ((0.4, 1.0, 0.9), 0.0, 0.4, 2.0),
    "band": ((0.4, 0.85, 1.0), 0.0, 0.4, 2.0),
    "heat": ((1.0, 0.35, 0.05), 0.0, 0.4, 0.3),
    "meter": ((0.4, 1.0, 0.9), 0.0, 0.4, 3.0),
    "lens": ((0.4, 1.0, 0.9), 0.0, 0.2, 2.0),
    "lamp_red": ((1.0, 0.3, 0.2), 0.0, 0.3, 3.0),
    "shell": ((0.9, 0.7, 0.3), 0.6, 0.35, 0.4),
    "saw_glow": ((1.0, 0.55, 0.1), 0.0, 0.4, 1.8),
    "tesla": ((1.0, 0.85, 0.3), 0.0, 0.4, 2.5),
    "ball_ring": ((1.0, 0.5, 0.15), 0.0, 0.4, 2.0),
}

def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _g2b(v):
    """Godot (x, y, z) -> Blender (x, -z, y)."""
    return Vector((v[0], -v[2], v[1]))

def _rot(rot_deg):
    if not rot_deg or rot_deg == (0, 0, 0):
        return Matrix.Identity(4)
    # Godot euler order YXZ (applied Z, then X, then Y)
    rx, ry, rz = (math.radians(a) for a in rot_deg)
    return (Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z"))


class Weapon:
    def __init__(self, name):
        self.name = name
        self.groups = {}      # name -> {"pivot": Vector, "parent": str|None, "bm": BMesh, "mats": [names]}
        self.order = []

    def group(self, name, pivot=(0, 0, 0), parent=None):
        self.groups[name] = {"pivot": Vector(pivot), "parent": parent, "bm": bmesh.new(), "mats": []}
        self.order.append(name)
        return name

    # ------------------------------------------------------------------ part plumbing
    def _mat_index(self, g, mat):
        mats = self.groups[g]["mats"]
        if mat not in mats:
            mats.append(mat)
        return mats.index(mat)

    def _commit(self, g, bm, mat, pos, rot, smooth):
        """Transform the part (built around the origin, Godot coords) and merge it into the group."""
        m = Matrix.Translation(Vector(pos)) @ _rot(rot)
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        idx = self._mat_index(g, mat)
        for f in bm.faces:
            f.material_index = idx
            f.smooth = smooth
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        bm.free()
        self.groups[g]["bm"].from_mesh(me)
        bpy.data.meshes.remove(me)

    @staticmethod
    def _bevel(bm, amount, edges=None, segments=2):
        if amount <= 0:
            return
        bmesh.ops.bevel(bm, geom=list(edges if edges is not None else bm.edges), offset=amount,
                        offset_type="OFFSET", segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)

    # ------------------------------------------------------------------ primitives (Godot coords)
    def box(self, g, size, pos, mat, rot=(0, 0, 0), bevel=0.003):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        self._bevel(bm, min(bevel, min(size) * 0.45))
        self._commit(g, bm, mat, pos, rot, True)

    def wedge(self, g, size, pos, mat, rot=(0, 0, 0), bevel=0.002):
        """Box whose top face slopes down toward -Z (front)."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            if v.co.y > 0 and v.co.z < 0:
                v.co.y = -0.1
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        self._bevel(bm, min(bevel, min(size) * 0.3))
        self._commit(g, bm, mat, pos, rot, True)

    def cyl(self, g, r, length, pos, mat, axis="z", seg=24, r_front=None, rot=(0, 0, 0), bevel=0.0015):
        """Cylinder along an axis; r_front tapers the -Z (front) end (axis z only)."""
        bm = bmesh.new()
        rf = r if r_front is None else r_front
        # create_cone: radius1 at -depth/2 (front = -Z), radius2 at +depth/2
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=rf, radius2=r, depth=length)
        caps = [e for e in bm.edges if len(e.link_faces) == 2 and
                abs(e.link_faces[0].normal.dot(e.link_faces[1].normal)) < 0.5]
        self._bevel(bm, min(bevel, length * 0.3, r * 0.3), caps, 2)
        pre = Matrix.Identity(4)
        if axis == "x":
            pre = Matrix.Rotation(math.radians(90), 4, "Y")
        elif axis == "y":
            pre = Matrix.Rotation(math.radians(90), 4, "X")
        bmesh.ops.transform(bm, matrix=pre, verts=bm.verts)
        self._commit(g, bm, mat, pos, rot, True)

    def ring(self, g, r_in, r_out, length, pos, mat, axis="z", seg=28, rot=(0, 0, 0)):
        bm = bmesh.new()
        h = length * 0.5
        rows = []
        for (r, z) in ((r_out, -h), (r_out, h), (r_in, h), (r_in, -h)):
            rows.append([bm.verts.new((math.cos(i * math.tau / seg) * r, math.sin(i * math.tau / seg) * r, z))
                         for i in range(seg)])
        for k in range(4):
            a, b = rows[k], rows[(k + 1) % 4]
            for i in range(seg):
                j = (i + 1) % seg
                bm.faces.new((a[i], a[j], b[j], b[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        pre = Matrix.Identity(4)
        if axis == "x":
            pre = Matrix.Rotation(math.radians(90), 4, "Y")
        elif axis == "y":
            pre = Matrix.Rotation(math.radians(90), 4, "X")
        bmesh.ops.transform(bm, matrix=pre, verts=bm.verts)
        self._commit(g, bm, mat, pos, rot, True)

    def sphere(self, g, r, pos, mat, seg=16):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg // 2), radius=r)
        self._commit(g, bm, mat, pos, (0, 0, 0), True)

    def torus(self, g, r_major, r_minor, pos, mat, axis="z", seg=24, seg_minor=8, rot=(0, 0, 0)):
        bm = bmesh.new()
        grid = []
        for i in range(seg):
            a = i * math.tau / seg
            row = []
            for k in range(seg_minor):
                b = k * math.tau / seg_minor
                rr = r_major + math.cos(b) * r_minor
                row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, math.sin(b) * r_minor)))
            grid.append(row)
        for i in range(seg):
            for k in range(seg_minor):
                i2, k2 = (i + 1) % seg, (k + 1) % seg_minor
                bm.faces.new((grid[i][k], grid[i2][k], grid[i2][k2], grid[i][k2]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        pre = Matrix.Identity(4)
        if axis == "x":
            pre = Matrix.Rotation(math.radians(90), 4, "Y")
        elif axis == "y":
            pre = Matrix.Rotation(math.radians(90), 4, "X")
        bmesh.ops.transform(bm, matrix=pre, verts=bm.verts)
        self._commit(g, bm, mat, pos, rot, True)

    def trigger_guard(self, g, pos, mat, w=0.012, r=0.028, t=0.006):
        """Half ring (open at the top) in the YZ plane."""
        bm = bmesh.new()
        seg = 14
        verts = []
        for i in range(seg + 1):
            a = math.pi + i * math.pi / seg        # lower half circle
            row = []
            for (rr, x) in ((r + t, -w / 2), (r + t, w / 2), (r, w / 2), (r, -w / 2)):
                row.append(bm.verts.new((x, math.sin(a) * rr, math.cos(a) * rr)))
            verts.append(row)
        for i in range(seg):
            for k in range(4):
                k2 = (k + 1) % 4
                bm.faces.new((verts[i][k], verts[i + 1][k], verts[i + 1][k2], verts[i][k2]))
        bm.faces.new(verts[0][::-1])
        bm.faces.new(verts[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self._commit(g, bm, mat, pos, (0, 0, 0), True)

    # ------------------------------------------------------------------ output
    def _material(self, name):
        m = bpy.data.materials.get(name)
        if m:
            return m
        rgb, metal, rough, emit = MATERIALS.get(name, ((0.5, 0.5, 0.5), 0.0, 0.5, 0.0))
        rgb = tuple(_lin(c) for c in rgb)   # table is sRGB (like Godot Color), Blender wants linear
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        p = m.node_tree.nodes.get("Principled BSDF")
        p.inputs["Base Color"].default_value = (*rgb, 1.0)
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rough
        if emit > 0:
            p.inputs["Emission Color"].default_value = (*rgb, 1.0)
            p.inputs["Emission Strength"].default_value = emit
        return m

    def export(self, path):
        objs = {}
        for name in self.order:
            gd = self.groups[name]
            bm = gd["bm"]
            # world (Godot) -> relative to pivot -> Blender axes
            piv = gd["pivot"]
            for v in bm.verts:
                v.co = _g2b(v.co - piv)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            me = bpy.data.meshes.new(name)
            bm.to_mesh(me)
            bm.free()
            for mn in gd["mats"]:
                me.materials.append(self._material(mn))
            try:
                me.set_sharp_from_angle(angle=math.radians(50))
            except Exception:
                pass
            ob = bpy.data.objects.new(name, me)
            bpy.context.scene.collection.objects.link(ob)
            objs[name] = ob
        for name in self.order:
            gd = self.groups[name]
            ob = objs[name]
            if gd["parent"]:
                par = objs[gd["parent"]]
                ob.parent = par
                ob.location = _g2b(gd["pivot"] - self.groups[gd["parent"]]["pivot"])
            else:
                ob.location = _g2b(gd["pivot"])
        self._objs = objs
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                                  export_materials="EXPORT", use_selection=False)
        tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs.values())
        print("EXPORTED %s  groups=%d  tris=%d" % (path, len(objs), tris))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def render_preview(path, objs_center=(0, 0.02, -0.12), size=(640, 300), dist=0.75, angle=(78, 0, 62)):
    """Quick Cycles render of the current scene (side/three-quarter view) for review."""
    sc = bpy.context.scene
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = 50
    cam = bpy.data.objects.new("cam", cam_data)
    sc.collection.objects.link(cam)
    tgt = _g2b(objs_center)
    import mathutils
    rot = mathutils.Euler(tuple(math.radians(a) for a in angle), "XYZ")
    cam.rotation_euler = rot
    cam.location = tgt + rot.to_matrix() @ mathutils.Vector((0, 0, dist))
    sc.camera = cam
    for (loc, energy) in (((0.6, -0.6, 0.8), 60.0), ((-0.8, 0.4, 0.4), 25.0), ((0.0, 0.8, -0.3), 15.0)):
        ld = bpy.data.lights.new("l", "POINT")
        ld.energy = energy
        lo = bpy.data.objects.new("l", ld)
        lo.location = tgt + mathutils.Vector(loc)
        sc.collection.objects.link(lo)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.05, 0.06, 1)
    sc.world = world
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.device = "CPU"
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
