extends Node
## 1.9.0 tool: dump every enemy / boss greybox (pivots + primitive meshes, visual space) to
## tools/blender/mobs/rigs/<script>.json - the Blender mob builders read pivots from it.
## godot --headless res://scenes/main.tscn -- --autotest --suite=mobdump --map=res://scripts/tests/test_range_map.gd --no-rounds
var main: Node

func run() -> int:
	main.director.paused_by_test = true
	Game.god_mode = true
	await get_tree().physics_frame
	MobSkin.enabled = false
	MobSkin.dump_dir = ProjectSettings.globalize_path("res://tools/blender/mobs/rigs")
	var paths := []
	for t in EnemyRegistry.TYPES:
		paths.append(t["path"])
	for t in EnemyRegistry.BOSSES:
		paths.append(t["path"])
	var n := 0
	for path in paths:
		var s: Script = load(path)
		MobSkin.dump_name = path.get_file().get_basename()
		var e: Node3D = s.new()
		e.position = Vector3(0, 0.5, -30.0 - n * 0.1)
		get_tree().current_scene.add_child(e)
		e.set_physics_process(false)
		e.queue_free()
		n += 1
		await get_tree().physics_frame
	MobSkin.dump_name = "player"
	var av: Node3D = load("res://scripts/net/avatar_model.gd").new()
	add_child(av)
	av.queue_free()
	MobSkin.dump_dir = ""
	MobSkin.enabled = true
	print("DUMPED %d" % n)
	return 0
