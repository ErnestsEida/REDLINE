extends Node
## 1.9.0: every enemy / boss / variant and the player avatar wear their Blender model (MobSkin):
## the model loads, no greybox mesh is left behind (except the ones the code animates: meta "keep"),
## and the animated nodes the code drives still exist.
## godot --headless res://scenes/main.tscn -- --autotest --suite=mobskin --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node
var failures := 0

func _check(label: String, ok: bool, detail := "") -> void:
	print(("PASS " if ok else "FAIL ") + "[mobskin] " + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		failures += 1

func _greybox_left(visual: Node) -> int:
	var n := 0
	for mi in visual.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in ["Skin", "ShadowProxy"] or mi.has_meta("keep") or mi.get_script() != null or mi.get_child_count() > 0:
			continue
		if mi.get_parent().has_meta("keep"):
			continue
		n += 1
	return n

func run() -> int:
	main.director.paused_by_test = true
	Game.god_mode = true
	await get_tree().physics_frame
	var paths := []
	for t in EnemyRegistry.TYPES:
		paths.append(t["path"])
	for t in EnemyRegistry.BOSSES:
		paths.append(t["path"])
	paths.append("res://scripts/enemies/bosses/priest_totem.gd")
	var n := 0
	for path in paths:
		var s: Script = load(path)
		var e: Node3D = s.new()
		e.position = Vector3(0, 0.5, -30.0 - n * 0.1)
		get_tree().current_scene.add_child(e)
		var id: String = path.get_file().get_basename()
		var skins: int = e.visual.find_children("Skin", "MeshInstance3D", true, false).size()
		_check("%s wears its model (%s)" % [id, MobSkin.key_for(s)], e.skinned and skins > 0, "%d skin meshes" % skins)
		var left := _greybox_left(e.visual)
		_check("%s: no greybox left" % id, left == 0, "%d left" % left)
		e.set_physics_process(false)
		e.queue_free()
		n += 1
		await get_tree().physics_frame
	# variants with their own models
	for k in ["juggernaut", "warden", "priest_totem"]:
		_check("%s has its own model" % k, MobSkin.key_for(load(EnemyRegistry.by_id(k).get("path", "res://scripts/enemies/bosses/priest_totem.gd"))) == k)
	_check("ghoul falls back to the husk model", MobSkin.key_for(load(EnemyRegistry.by_id("ghoul")["path"])) == "husk")
	# player avatar keeps weapons / arms
	var av: Node3D = load("res://scripts/net/avatar_model.gd").new()
	add_child(av)
	av.update_state(0.016, {"weapon_id": "shotgun"})
	var skins_av: int = av.find_children("Skin", "MeshInstance3D", true, false).size()
	_check("player avatar wears its model", skins_av > 10, "%d" % skins_av)
	_check("avatar keeps its weapon models", av.get("_weapons").size() == 5 and av.get("_feedbacker").get_child_count() > 0)
	av.queue_free()
	# a skinned enemy still flashes / dies normally
	var h: Node3D = load("res://scripts/enemies/husk.gd").new()
	h.position = Vector3(0, 0.5, -12)
	get_tree().current_scene.add_child(h)
	await get_tree().physics_frame
	h.take_damage({"amount": 0.5, "source": "revolver"})
	_check("skinned husk takes damage + flashes", h.hp < h.max_hp and h.get("_flash") > 0.0)
	h.take_damage({"amount": 999.0, "source": "revolver"})
	await get_tree().physics_frame
	_check("skinned husk dies", h == null or not is_instance_valid(h) or h.dead)
	return failures
