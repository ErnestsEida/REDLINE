class_name MobSkin
## 1.9.0: Blender-made mob models (assets/models/mobs/<key>.glb, built by tools/blender/mobs/*.py).
## The procedural pivots (rig parts / named nodes) stay - they carry the animation and hitbox logic -
## only the greybox meshes hanging on them are swapped for the modelled ones.
##
## GLB layout: one mesh object per pivot, named "<pivot>" or "<pivot>__<n>", vertices in that pivot's
## local space (the exporter bakes the pivot's rest transform out). Pivot "VISUAL" = the enemy's `visual`
## node itself, "RIG" = the Rig root. Material names map to game slots:
##   body -> the enemy's body material (variant colour + hit flash), head -> head material (+ wind-up glow);
##   anything else keeps the imported material.
## Every greybox mesh under `visual` is removed unless it has meta "keep" (code references it) or a script / children.

static var enabled := true
static var _cache := {}
static var dump_dir := ""    # tools: write the greybox pivots + meshes as JSON (tools/blender/mobs/rigs)
static var dump_name := ""      # path -> Array of [pivot, Mesh, Array[Material|String]]

## Model key for a script: its file name; variants fall back to the script they extend.
static func key_for(s: Script) -> String:
	while s != null:
		var k := s.resource_path.get_file().get_basename()
		if ResourceLoader.exists(path_of(k)):
			return k
		s = s.get_base_script()
	return ""

static func path_of(key: String) -> String:
	return "res://assets/models/mobs/%s.glb" % key

static func _load(path: String) -> Array:
	if _cache.has(path):
		return _cache[path]
	var out := []
	var ps: PackedScene = load(path)
	if ps != null:
		var inst := ps.instantiate()
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var pivot := String(mi.name).get_slice("__", 0)
			var mats := []
			for i in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(i)
				mats.append([m.resource_name if m != null else "", m])
			out.append([pivot, mi.mesh, mats])
		inst.free()
	_cache[path] = out
	return out

## Pivot lookup for a visual subtree: every named node, plus VISUAL / RIG.
static func pivots(visual: Node3D) -> Dictionary:
	var d := {"VISUAL": visual}
	for n in visual.find_children("*", "Node3D", true, false):
		if n is Rig:
			d["RIG"] = n
		var nm := String(n.name)
		if not nm.begins_with("@") and not (n is MeshInstance3D) and not d.has(nm):
			d[nm] = n
	return d

static func _plain(c: Node) -> bool:
	return c is MeshInstance3D and c.get_script() == null and c.get_child_count() == 0 \
		and not c.has_meta("keep")

## Swap the greybox meshes of `visual` for the model `key`. Returns the number of meshes added.
## slots: material name -> game material (enemies: body / head). deep = false only clears the meshes sitting
## directly on rig parts (the player avatar keeps its weapon / arm / effect nodes).
static func apply(visual: Node3D, key: String, bm: Material, hm: Material, slots := {}, deep := true) -> int:
	if dump_dir != "":
		var own: Node = visual.get_parent()
		var nm := dump_name if dump_name != "" else key
		if own != null and own.get_script() != null:
			nm = own.get_script().resource_path.get_file().get_basename()
		dump(visual, nm)
	if not enabled or key == "":
		return 0
	var parts := _load(path_of(key))
	if parts.is_empty():
		return 0
	if slots.is_empty():
		slots = {"body": bm, "head": hm}
	var piv := pivots(visual)
	var victims: Array = visual.find_children("*", "MeshInstance3D", true, false)
	if not deep:
		victims = []
		for r in visual.find_children("*", "Rig", true, false):
			for pn in r.parts:
				victims.append_array(r.parts[pn].get_children())
	for c in victims:
		if _plain(c):
			c.get_parent().remove_child(c)
			c.free()
	var added := 0
	for e in parts:
		var p: Node3D = piv.get(e[0], null)
		if p == null:
			push_warning("MobSkin %s: no pivot '%s'" % [key, e[0]])
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Skin"
		mi.set_meta("no_merge", true)
		mi.mesh = e[1]
		var mats: Array = e[2]
		for i in mats.size():
			mi.set_surface_override_material(i, slots.get(mats[i][0], mats[i][1]))
		p.add_child(mi)
		added += 1
	return added

# ------------------------------------------------------------------ tools: greybox dump for Blender
static func _xf(t: Transform3D) -> Array:
	return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
		t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]

## Transform of n relative to root (works outside the scene tree).
static func _rel(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n != root:
		if n is Node3D:
			t = n.transform * t
		n = n.get_parent()
	return t

static func dump(visual: Node3D, name: String) -> void:
	for r in visual.find_children("*", "Rig", true, false):   # rest pose (builders may edit rests after part())
		for pn in r.parts:
			r.parts[pn].position = r._rest_pos[pn]
			r.parts[pn].rotation_degrees = r._rest_rot[pn]
	var piv := pivots(visual)
	var pv := {}
	var back := {}
	for k in piv:
		back[piv[k]] = k
	for k in piv:
		var n: Node3D = piv[k]
		pv[k] = {"xf": _xf(_rel(n, visual)), "parent": back.get(n.get_parent(), "")}
	var meshes := []
	for mi in visual.find_children("*", "MeshInstance3D", true, false):
		var p: Node = mi.get_parent()
		while p != null and not back.has(p):
			p = p.get_parent()
		if p == null:
			continue
		var m: Material = mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh != null else null)
		var d := {"pivot": back[p], "xf": _xf(_rel(p, visual).affine_inverse() * _rel(mi, visual)),
			"type": mi.mesh.get_class() if mi.mesh else "", "keep": not _plain(mi)}
		if m is BaseMaterial3D:
			d["color"] = [m.albedo_color.r, m.albedo_color.g, m.albedo_color.b, m.albedo_color.a]
			d["emit"] = m.emission_energy_multiplier if m.emission_enabled else 0.0
		var mesh: Mesh = mi.mesh
		if mesh is BoxMesh:
			d["size"] = [mesh.size.x, mesh.size.y, mesh.size.z]
		elif mesh is SphereMesh:
			d["size"] = [mesh.radius, mesh.height]
		elif mesh is CylinderMesh:
			d["size"] = [mesh.top_radius, mesh.bottom_radius, mesh.height]
		elif mesh is CapsuleMesh:
			d["size"] = [mesh.radius, mesh.height]
		elif mesh is PrismMesh:
			d["size"] = [mesh.size.x, mesh.size.y, mesh.size.z]
		elif mesh is TorusMesh:
			d["size"] = [mesh.inner_radius, mesh.outer_radius]
		var owner_n: Node = visual.get_parent() if visual.get_parent() != null else visual
		if m != null:
			d["slot"] = "body" if m == owner_n.get("_body_mat") else ("head" if m == owner_n.get("_head_mat") else "")
			for sn in ["_armor_mat", "_under_mat", "_accent_mat", "_visor_mat"]:
				if m == visual.get(sn):
					d["slot"] = sn.substr(1, sn.length() - 5)
		meshes.append(d)
	var f := FileAccess.open(dump_dir.path_join(name + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"pivots": pv, "meshes": meshes}, " "))
	f.close()
