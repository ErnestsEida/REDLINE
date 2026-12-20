extends Node
## Dev tool: renders screenshots for visual checks.  godot res://scenes/main.tscn -- --shots
var main: Node3D

func _ready() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("user://shot_%s.png" % name)
	print("saved ", ProjectSettings.globalize_path("user://shot_%s.png" % name))

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	var p: Player = main.player
	Game.god_mode = true
	main.director.paused_by_test = true
	await _wait(10)
	if main.director.power_pick != null and not ("--powershots" in OS.get_cmdline_user_args()):
		main.director.power_pick.queue_free()   # 1.0: the pre-run power pick would cover the shots
		main.director.power_pick = null
		get_tree().paused = false
		await _wait(2)
	if "--propshots" in OS.get_cmdline_user_args():
		var fwd: Vector3 = -p.yaw_pivot.global_basis.z
		var right: Vector3 = p.yaw_pivot.global_basis.x
		var base: Vector3 = p.global_position + fwd * 7.0
		var i := 0
		for k in PowerUp.KINDS:
			PowerUp.drop(base + right * (i - 3) * 1.6, k)
			i += 1
		WorldProp.spawn_prop("crate", base + fwd * 3.0 - right * 2.0)
		WorldProp.spawn_prop("barrel", base + fwd * 3.0 + right * 1.5)
		WorldProp.spawn_prop("barrel", base + fwd * 3.0 + right * 2.6)
		p.weapons.unlock("minigun")
		p.weapons._switch_to(2)
		p.look_at_point(base + Vector3.UP * 0.8 + fwd * 1.0)
		await _wait(40)
		p.look_at_point(base + Vector3.UP * 0.8 + fwd * 1.0)
		await _wait(4)
		await _shot("powerups")
		get_tree().quit()
		return
	if "--hudshots" in OS.get_cmdline_user_args():
		# 1.3: card icons (screen + HUD row) and the bottom-centre HUD stack (power bar, buff chips, speed)
		for id in ["damage", "crit", "vampire", "frost", "drones", "nova", "undying", "luck", "maxhp", "arc"]:
			Upgrades.apply(id, p)
		Upgrades.apply("damage", p)
		main.buffs.give("quad")
		main.buffs.give("haste")
		Run.power = "gigantism"
		main.powers.charge = main.powers.cost()
		p.velocity = Vector3(0, 0, -30)
		p.chain = 3
		await _wait(20)
		await _shot("hud_icons")
		var us: Node = load("res://scripts/run/upgrade_screen.gd").new()
		us.offers = ["frost", "skyfury", "rev_bankshot"]
		us.player = p
		main.add_child(us)
		await _wait(15)
		await _shot("hud_cards")
		get_tree().quit()
		return
	if "--weaponshots" in OS.get_cmdline_user_args():
		# 1.1: every weapon + its second variant in hand (Blender models)
		for id in ["shotgun", "minigun", "railcannon", "rocket"]:
			p.weapons.unlock(id)
		for i in 5:
			var wpn: Node = p.weapons.weapons[i]
			for v in 2:
				p.weapons._switch_to(i)
				if v < wpn.variant_names.size():
					wpn.set_variant(v)
				await _wait(12)
				await _shot("weapon_%d_%d" % [i, v])
		get_tree().quit()
		return
	if "--statshots" in OS.get_cmdline_user_args():   # 1.8.0 TAB sheet + DOPPELGANGER twins
		main.director.open_power_pick()
		await _wait(8)
		await _shot("power_pick8")
		main.director.power_pick.pick(7)
		await _wait(5)
		for id in ["critdmg", "crit", "rev_deadeye", "rev_twin", "quickswap", "hemophage", "tinder", "sg_dragon"]:
			Run.upgrade_stacks[id] = Run.stacks(id) + 1
		p.weapons.unlock("shotgun")
		Input.action_press("stats")
		await _wait(8)
		await _shot("stats_sheet")
		Input.action_release("stats")
		main.director.state = "fighting"
		main.powers.charge = main.powers.cost()
		main.powers.activate()
		await _wait(20)
		await _shot("doppelganger")
		get_tree().quit()
		return
	if "--powershots" in OS.get_cmdline_user_args():
		main.director.open_power_pick()
		var pick: Node = main.director.power_pick
		await _wait(10)
		await _shot("power_pick")
		pick.pick(0)
		await _wait(5)
		var fwd2: Vector3 = -p.yaw_pivot.global_basis.z
		# a teammate as a giant (avatar x6) + a walking sentry
		var av: Node3D = load("res://scripts/net/avatar_model.gd").new()
		av.setup("GIANT", Color(0.2, 0.6, 1.0))
		main.add_child(av)
		av.global_position = p.global_position + fwd2 * 26.0 + p.yaw_pivot.global_basis.x * 6.0
		av.scale = Vector3.ONE * Powers.GIANT_SCALE
		var s1: Node = main.spawn_enemy(EnemyRegistry.script_of("sentry"), p.global_position + fwd2 * 10.0 - p.yaw_pivot.global_basis.x * 3.0, [])
		main.powers.charge = main.powers.cost()
		await _wait(60)
		await _shot("power_ready")
		Run.power = "chronosphere"
		main.powers.charge = main.powers.cost()
		main.powers.activate()
		await _wait(30)
		await _shot("power_chrono")
		main.powers._end()
		Run.power = "hellfire"
		main.powers.charge = main.powers.cost()
		main.powers.activate()
		await _wait(30)
		await _shot("power_hellfire")
		get_tree().quit()
		return
	if "--megashots2" in OS.get_cmdline_user_args():
		await _mega_shots2(p)
		get_tree().quit()
		return
	if "--megashots" in OS.get_cmdline_user_args():
		await _mega_shots(p)
		get_tree().quit()
		return
	for a in OS.get_cmdline_user_args():   # 1.9.0 Blender mob models: --mobshots=husk,ghoul [--grey]
		if a.begins_with("--mobshots="):
			MobSkin.enabled = not ("--grey" in OS.get_cmdline_user_args())
			main.director.paused_by_test = true
			for we in get_tree().current_scene.find_children("*", "WorldEnvironment", true, false):
				var env: Environment = we.environment
				env.fog_enabled = false
				env.volumetric_fog_enabled = false
				env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
				env.ambient_light_color = Color(0.55, 0.55, 0.6)
				env.ambient_light_energy = 0.8
				env.background_mode = Environment.BG_COLOR
				env.background_color = Color(0.16, 0.17, 0.2)
			for l in get_tree().current_scene.find_children("*", "Light3D", true, false):
				l.visible = false
			p.weapons.visible = false
			if p.get("arms") != null:
				p.arms.visible = false
			for c in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
				c.visible = false
			var sun := DirectionalLight3D.new()
			sun.light_energy = 1.3
			sun.shadow_enabled = true
			get_tree().current_scene.add_child(sun)
			sun.global_rotation_degrees = Vector3(-40, p.global_rotation_degrees.y + 30.0, 0)
			for id in a.get_slice("=", 1).split(","):
				if id == "player":
					var av: Node3D = load("res://scripts/net/avatar_model.gd").new()
					av.setup("TEAMMATE", Color(0.2, 0.6, 1.0))
					get_tree().current_scene.add_child(av)
					av.global_position = p.global_position - p.yaw_pivot.global_basis.z * 3.6
					for f in 20:
						av.update_state(1.0 / 60.0, {"weapon_id": "shotgun"})
						await _wait(1)
					for k in 2:
						av.look_at(Vector3(p.global_position.x, av.global_position.y, p.global_position.z), Vector3.UP)
						av.rotate_y(deg_to_rad(35.0 if k == 0 else 95.0))
						p.look_at_point(av.global_position + Vector3.UP * 0.9)
						await _wait(4)
						await _shot("mob_%s_%d" % [id, k])
					av.queue_free()
					continue
				var path: String = EnemyRegistry.by_id(id).get("path", "")
				if path == "":
					path = EnemyRegistry.boss_by_id(id).get("path", "")
				var e: Node = main.spawn_enemy(load(path), p.global_position - p.yaw_pivot.global_basis.z * 30.0, [])
				await _wait(1)
				if not is_instance_valid(e):
					for c in get_tree().get_nodes_in_group("enemy"):
						if String(c.get("enemy_id")) == id:
							e = c
				if not is_instance_valid(e):
					continue
				var h: float = e.body_height
				var d := 1.4 + h * 2.3
				e.set_physics_process(false)
				e.global_position = p.global_position - p.yaw_pivot.global_basis.z * d + Vector3.UP * (1.3 if e.flying else 0.0)
				if id.contains("sentry"):   # stationary: let it deploy first
					e.set_physics_process(true)
					await _wait(150)
					e.set_physics_process(false)
				await _wait(10)
				for k in 2:
					e.look_at(Vector3(p.global_position.x, e.global_position.y, p.global_position.z), Vector3.UP)
					e.rotate_y(deg_to_rad(35.0 if k == 0 else 95.0))
					p.look_at_point(e.global_position + Vector3.UP * h * 0.5)
					await _wait(4)
					await _shot("mob_%s_%d" % [id, k])
				e.queue_free()
				await _wait(3)
			get_tree().quit()
			return
	if "--bossshots" in OS.get_cmdline_user_args():
		for b in ["executioner", "pestilent", "colossus", "devourer", "tempest"]:
			var e: Node = main.spawn_enemy(load(EnemyRegistry.boss_by_id(b)["path"]), p.global_position - p.yaw_pivot.global_basis.z * 11.0, [])
			e.set_physics_process(false)
			e.look_at(Vector3(p.global_position.x, e.global_position.y, p.global_position.z), Vector3.UP)
			if e.flying:
				e.global_position.y += 1.5
			await _wait(40)
			p.look_at_point(e.global_position + Vector3.UP * 2.0)
			await _wait(5)
			await _shot("boss_" + b)
			e.queue_free()
			await _wait(5)
		get_tree().quit()
		return
	if "--mapshots" in OS.get_cmdline_user_args():
		await _map_shots(p)
		get_tree().quit()
		return
	var sp: Transform3D = main.map.get_player_spawn()
	var fwd := -sp.basis.z
	var kinds := ["husk", "brute", "gunner", "shieldbearer", "bloater", "drone", "leaper", "summoner"]
	var mods := [[], ["giant", "burning"], ["armored"], [], ["volatile"], ["swift"], ["tiny", "frenzied"], ["shielded"]]
	for i in kinds.size():
		var sc: Script = EnemyRegistry.script_of(kinds[i])
		var off := sp.basis.x * (i % 4 - 1.5) * 3.5 + fwd * (9 + (i / 4) * 6)
		main.spawn_enemy(sc, sp.origin + off + (Vector3.UP * 4 if kinds[i] == "drone" else Vector3.ZERO), mods[i])
	await _wait(3)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	main.style.add("RICOSHOT", 500.0)
	p.weapons.unlock("rocket")
	p.weapons._switch_to(4)
	await _wait(20)
	await _shot("game")
	# weapon wheel (0.4.1)
	p.weapons.unlock("shotgun")
	p.weapons.unlock("minigun")
	var sel: WeaponSelector = main.hud.find_child("WeaponSelector", true, false)
	sel._open_wheel()
	sel._pick = Vector2(160, -120)
	await _wait(6)
	await _shot("wheel")
	sel._close_wheel(true)
	await _wait(4)
	print("WHEEL_CHECK current=%d variant=%d" % [p.weapons.current, p.weapons.weapons[p.weapons.current].variant])
	await _shot("wheel_after")
	Game.wheel_slow = false
	# server finder table
	var cl := CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	var bgc := ColorRect.new()
	bgc.color = Color(0.05, 0.03, 0.03)
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bgc)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(cc)
	var lp := LobbyPanel.new()
	cc.add_child(lp)
	await _wait(2)
	lp.show_page("join")
	Net.stop_discovery()
	lp.servers = [
		{"ip": "192.168.1.20", "port": 24565, "name": "SLAYER'S PIT", "players": 2, "max": 4, "version": Net.PROTOCOL_VERSION, "in_game": false, "compatible": true, "difficulty": "VIOLENT", "round": 0, "map": "", "ping": 3},
		{"ip": "192.168.1.31", "port": 24565, "name": "V1 FANCLUB", "players": 3, "max": 4, "version": Net.PROTOCOL_VERSION, "in_game": true, "compatible": true, "difficulty": "BRUTAL", "round": 7, "map": "FOUNDRY", "ping": 12},
		{"ip": "192.168.1.44", "port": 24570, "name": "OLD BUILD", "players": 1, "max": 4, "version": "redline-0.3", "in_game": false, "compatible": false, "difficulty": "STANDARD", "round": 0, "map": "", "ping": 95}]
	lp._fill_servers()
	await _wait(6)
	await _shot("servers")
	cl.queue_free()
	Run.round = 40
	main.director.open_upgrade_screen()
	await _wait(20)
	await _shot("upgrade")
	get_tree().quit()


## 0.5.0: aerial + spawn view of the current map, then map events running.
func _map_shots(p: Player) -> void:
	var nm := str(main.map.map_name).to_lower().replace(" ", "_")
	var b: AABB = main.map.get_bounds()
	p.set_physics_process(false)
	p.global_position = Vector3(b.position.x * 0.55, 34.0, b.end.z * 0.55)
	p.look_at_point(Vector3(0, 0, 0))
	await _wait(30)
	await _shot(nm + "_aerial")
	var sp: Transform3D = main.map.get_player_spawn()
	p.global_position = sp.origin
	p.set_view_yaw(sp.basis.get_euler().y)
	await _wait(20)
	await _shot(nm + "_spawn")
	for e in ["rockfall", "hellfire", "rays"]:
		main.map_events.start(e)
	p.global_position = Vector3(b.position.x * 0.3, 16.0, b.end.z * 0.3)
	p.look_at_point(Vector3(0, 0, 0))
	for i in 6:
		main.map_events._spawn_rock(main.map_events._ground_at(Vector2(-6 + i * 3, 4 - i), 30.0))
	await _wait(50)
	await _shot(nm + "_events")

## 1.6.0: ABADDON in THE MAW (--map=res://scripts/maps/the_maw.gd --no-rounds --megashots)
## Poses are forced (state + snap) so it needs only a few rendered frames.
func _mega_face(t: Node, at: Vector3) -> void:
	t.rotation.y = atan2(-at.x, -at.z)

func _mega_pose(t: Node, st: String, time := 0.0) -> void:
	t._set_state(st)
	t.state_time = time
	t._wrist_init = false
	t._animate(10.0)
	t._animate(10.0)

func _mega_shots(p: Node) -> void:
	var d: Node = main.director
	d.paused_by_test = true
	Game.god_mode = true
	Run.boss_stage = true
	Run.round = 24
	d.start_round(25)
	d._spawn_next()
	d.queue.clear()
	await _wait(3)
	var t: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == "abaddon":
			t = e
	t.set_physics_process(false)
	var only: String = OS.get_environment("MEGA_ONLY")
	var want := func(n: String) -> bool: return only == "" or n in only.split(",")
	if want.call("rise"):
		p.global_position = Vector3(0, 0.1, 42)
		_mega_face(t, p.global_position)
		_mega_pose(t, "intro", 4.0)
		p.look_at_point(t.global_position + Vector3.UP * 24.0)
		await _wait(4)
		await _shot("mega_rise")
	if want.call("idle"):
		p.global_position = Vector3(8, 0.1, 43)
		_mega_face(t, p.global_position)
		_mega_pose(t, "chase", 0.0)
		t._rise = 0.0
		t._animate(10.0)
		p.look_at_point(t.global_position + Vector3.UP * 25.0)
		await _wait(4)
		await _shot("mega_idle")
	if want.call("slam"):
		t._p = {"hand": 1, "target": Vector3(9, 0, 31), "dir": Vector3(9, 0, 31).normalized()}
		t.rotation.y = atan2(-9.0, -31.0) + 0.25
		_mega_pose(t, "slam_rest", 0.5)
		p.global_position = Vector3(-4, 0.1, 44)
		p.look_at_point(Vector3(4, 9, 22))
		await _wait(4)
		await _shot("mega_slam")
	if want.call("phase"):
		_mega_face(t, Vector3(0, 0, 44))
		_mega_pose(t, "phase", 1.0)
		p.global_position = Vector3(0, 0.1, 44)
		p.look_at_point(t.global_position + Vector3.UP * 26.0)
		await _wait(4)
		await _shot("mega_roar")
	if want.call("beam"):
		t.phase = 2
		_mega_face(t, Vector3(10, 0, 30))
		t._beam_pt = Vector3(14, 0, 30)
		_mega_pose(t, "beam", 1.0)
		p.global_position = Vector3(-6, 0.1, 44)
		p.look_at_point(Vector3(4, 14, 14))
		await _wait(4)
		await _shot("mega_beam")
	if want.call("fallen"):
		t.phase = 2
		_mega_face(t, Vector3(0, 0, 40))
		t._p = {"fall": Vector3(0, 0, 31)}
		_mega_pose(t, "fallen", 1.0)
		print("MOUTH ", t.mouth_point(), " EYE ", t.eye_point(), " CROWN ", t.crown_point())
		var fwd: Vector3 = -t.global_basis.z
		p.global_position = fwd.rotated(Vector3.UP, 0.9) * 43.0 + Vector3.UP * 0.1
		p.look_at_point(t.mouth_point())
		await _wait(4)
		await _shot("mega_fallen")
		p.global_position = fwd.rotated(Vector3.UP, -0.2) * 44.0 + Vector3.UP * 0.1
		p.look_at_point(t.mouth_point() + Vector3.UP * 2.0)
		await _wait(4)
		await _shot("mega_fallen2")
	if want.call("apoc"):
		t.phase = 3
		_mega_face(t, Vector3(10, 0, 43))
		_mega_pose(t, "apoc_wind", 3.5)
		p.global_position = Vector3(10, 0.1, 43)
		p.look_at_point(t.global_position + Vector3.UP * 30.0)
		await _wait(4)
		await _shot("mega_apoc")

## 1.7.0: megabosses 2-4 (--megashots2, MEGA=seraph|xalthuun|maw, with that boss's arena as --map)
func _mega_run(secs: float) -> void:
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	var sim := 0.0
	while sim < secs:
		await get_tree().physics_frame
		sim += 4.0 / Engine.physics_ticks_per_second
		if Time.get_ticks_msec() - t0 > 120000:
			break
	Engine.time_scale = 1.0

func _mega_shots2(p: Node) -> void:
	var d: Node = main.director
	d.paused_by_test = true
	Game.god_mode = true
	var id := OS.get_environment("MEGA")
	var n: int = {"seraph": 50, "xalthuun": 75, "maw": 100}.get(id, 50)
	Run.boss_stage = true
	Run.round = n - 1
	d.start_round(n)
	d._spawn_next()
	d.queue.clear()
	await _wait(3)
	var t: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.enemy_id == id:
			t = e
	var spawn: Vector3 = Game.map.get_player_spawn().origin
	p.global_position = spawn
	await _mega_run(t.intro_time + 4.0)
	match id:
		"seraph":
			p.global_position = spawn
			p.look_at_point(t.global_position + Vector3.UP * 4.0)
			await _wait(4)
			await _shot("mega_seraph")
			t._start_fan()
			await _mega_run(1.8)
			p.look_at_point(t.global_position + Vector3.DOWN * 8.0)
			await _wait(3)
			await _shot("mega_seraph_fan")
			t.go_phase(3)
			await _mega_run(6.0)
			p.global_position = spawn
			p.look_at_point(t.global_position + Vector3.UP * 4.0)
			await _wait(4)
			await _shot("mega_seraph_fallen")
		"xalthuun":
			p.global_position = Vector3(10, 6.1, 6)
			p.look_at_point(t.global_position)
			await _wait(4)
			await _shot("mega_xalthuun")
			p.global_position = Vector3(30, 0.1, 34)
			p.look_at_point(Vector3(0, 4, 0))
			await _wait(4)
			await _shot("mega_xalthuun_wide")
			t.altar_prog = [1.0, 1.0, 1.0]
			await _mega_run(4.0)
			p.global_position = Vector3(-18, 0.1, 40)
			p.look_at_point(t.global_position)
			await _wait(4)
			await _shot("mega_xalthuun_bound")
		"maw":
			p.global_position = spawn
			p.look_at_point(t.global_position)
			await _wait(4)
			await _shot("mega_maw")
			for e in t.parts_of("maw_tendril"):
				e.take_damage({"amount": 99999.0, "source": "revolver", "premultiplied": true})
			await _mega_run(3.0)
			p.look_at_point(t.global_position)
			await _wait(4)
			await _shot("mega_maw_open")
			t.go_phase(3)
			await _mega_run(4.0)
			p.global_position = Vector3(0, 0.1, 38)
			p.look_at_point(Vector3(0, 6, 0))
			await _wait(4)
			await _shot("mega_maw_singularity")
