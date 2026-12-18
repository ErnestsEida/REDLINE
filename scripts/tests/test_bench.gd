extends Node
## Performance benchmark (0.9.1): many enemies at round-20 scaling on a real map.
##   --suite=bench --map=res://scripts/maps/foundry.gd --no-rounds [--bench-n=30]
var main: Node3D

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func run() -> int:
	var n := 30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bench-n="):
			n = int(a.substr(10))
	Game.god_mode = true
	Run.round = 20
	main.director.apply_round_scaling(20)
	await _frames(30)
	var types: Array = EnemyRegistry.available()
	var pts: Array = Game.map.get_spawn_points()
	var t0 := Time.get_ticks_usec()
	for i in n:
		var t: Dictionary = types[i % types.size()]
		var p: Vector3 = pts[i % pts.size()] + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		if t.get("flying", false):
			p += Vector3.UP * 4.0
		main.spawn_enemy(load(t["path"]), p, Elites.roll(20, 0))
	var spawn_ms := (Time.get_ticks_usec() - t0) / 1000.0
	await _frames(10)
	for a in OS.get_cmdline_user_args():
		if a == "--bench-freeze":
			for e in get_tree().get_nodes_in_group("enemy"):
				e.set_physics_process(false)
		if a == "--bench-noshadow":
			for e in get_tree().get_nodes_in_group("enemy"):
				for m in e.find_children("*", "GeometryInstance3D", true, false):
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if a == "--bench-noprocess":
			for e in get_tree().get_nodes_in_group("enemy"):
				e.set_process(false)
	# measure 8 s of play: frame-to-frame physics time and engine monitors
	var samples: Array[float] = []
	var phys: Array[float] = []
	var proc: Array[float] = []
	var last := Time.get_ticks_usec()
	var ticks := 0
	var tick_start := Engine.get_physics_frames()
	var wall0 := Time.get_ticks_usec()
	for i in 480:
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		samples.append((now - last) / 1000.0)
		last = now
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	var wall := (Time.get_ticks_usec() - wall0) / 1000.0

	ticks = Engine.get_physics_frames() - tick_start
	print("BENCH wall %.0f ms for %d physics ticks = %.2f ms/tick (budget 8.33)" % [wall, ticks, wall / ticks])
	samples.sort()
	var avg := 0.0
	for s in samples:
		avg += s
	avg /= samples.size()
	var pa := 0.0
	for s in phys: pa += s
	var pr := 0.0
	for s in proc: pr += s
	var alive := get_tree().get_nodes_in_group("enemy").size()
	print("BENCH n=%d alive=%d spawn=%.1fms frame avg=%.2fms p95=%.2fms max=%.2fms | physics_process avg %.2fms | process avg %.2fms | nodes %d | objects %d" % [
		n, alive, spawn_ms, avg, samples[int(samples.size() * 0.95)], samples[-1], pa / phys.size(), pr / proc.size(),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	print("BENCH render: draw calls %d objects %d primitives %d | lights? | particles nodes %d" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), _count_type(get_tree().current_scene, "CPUParticles3D")])
	var e0: Node = get_tree().get_nodes_in_group("enemy")[0] if alive > 0 else null
	if e0:
		print("BENCH one enemy (%s): %d meshes" % [e0.enemy_id, _count_type(e0, "MeshInstance3D")])
		var per := {}
		for m in e0.find_children("*", "MeshInstance3D", true, false):
			var k: String = "%s/%s" % [m.get_parent().name, (m.material_override.resource_name if m.material_override else "?") + str(m.material_override.get_instance_id() if m.material_override else 0)]
			per[k] = per.get(k, 0) + 1
		print("BENCH parts: ", per)
	return 0

func _count_type(n: Node, cls: String) -> int:
	var c := 1 if n.is_class(cls) else 0
	for ch in n.get_children():
		c += _count_type(ch, cls)
	return c
