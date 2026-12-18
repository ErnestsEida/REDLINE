extends Node3D
class_name PowerUp
## 0.8.0 power-up pickup: a floating, spinning, glowing icon in a shimmering shell with a light beam.
## Spawned by the host (Net.spawn) from enemy drops and supply crates. Co-op: whoever touches it first
## asks the host (request_call "claim"); the host grants it once (entity_call "granted") -> every peer
## sees the pickup burst, and only the claimer applies the buff locally (main.buffs).

const SELF := "res://scripts/combat/powerup.gd"
const KINDS := {
	"health":    {"name": "HEALTH",          "color": Color(0.3, 1.0, 0.4)},
	"quad":      {"name": "QUAD DAMAGE",     "color": Color(0.75, 0.3, 1.0)},
	"haste":     {"name": "HASTE",           "color": Color(0.3, 0.9, 1.0)},
	"aegis":     {"name": "AEGIS",           "color": Color(0.35, 0.55, 1.0)},
	"ricochet":  {"name": "RICOCHET ROUNDS", "color": Color(1.0, 0.82, 0.25)},
	"explosive": {"name": "EXPLOSIVE ROUNDS", "color": Color(1.0, 0.45, 0.1)},
	"bloodlust": {"name": "BLOODLUST",       "color": Color(1.0, 0.15, 0.2)},
}
const WEIGHTS := {"health": 3.0, "quad": 1.0, "haste": 1.5, "aegis": 1.2, "ricochet": 1.3, "explosive": 1.2, "bloodlust": 1.2}
const LIFE := 25.0
const PICK_RADIUS := 1.7

var kind := "health"
var life := LIFE
var taken := false
var _asked := false
var _t := 0.0
var _icon: Node3D
var _ring: MeshInstance3D
var _shell_mat: StandardMaterial3D
var _spark_t := 0.0
var _base_y := 0.0

static func roll_kind(r: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in WEIGHTS:
		total += WEIGHTS[k]
	var x := r.randf() * total
	for k in WEIGHTS:
		x -= WEIGHTS[k]
		if x <= 0.0:
			return k
	return "health"

## Host / offline: drop a power-up (replicated to every peer).
static func drop(pos: Vector3, k := "") -> Node:
	if k == "":
		k = roll_kind(Run.rng)
	return Net.spawn(SELF, {"kind": k, "position": pos + Vector3.UP * 0.2})

func color() -> Color:
	return KINDS.get(kind, KINDS["health"])["color"]

func _ready() -> void:
	add_to_group("powerup")
	_base_y = position.y
	var c := color()
	# shell
	_shell_mat = StandardMaterial3D.new()
	_shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shell_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shell_mat.albedo_color = Color(c.r, c.g, c.b, 0.18)
	var shell := Mk.sphere(0.55, _shell_mat, Vector3(0, 1.0, 0))
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	# spinning ring
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.7
	_ring.mesh = tm
	_ring.material_override = Mk.mat(c, 3.0)
	_ring.position = Vector3(0, 1.0, 0)
	add_child(_ring)
	# icon
	_icon = Node3D.new()
	_icon.position = Vector3(0, 1.0, 0)
	add_child(_icon)
	_build_icon(Mk.mat(c, 2.5), Mk.mat(Color(1, 1, 1), 1.5))
	# ground beam + glow disc + light
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.albedo_color = Color(c.r, c.g, c.b, 0.12)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam := Mk.cylinder(0.12, 7.0, bm, Vector3(0, 3.5, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var disc := Mk.cylinder(0.8, 0.02, bm, Vector3(0, 0.03, 0))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.shadow_enabled = false
	l.position = Vector3(0, 1.0, 0)
	add_child(l)
	Mk.burst(get_tree().current_scene, global_position + Vector3.UP, c, 16, 5.0, 0.07, 0.5, Vector3.UP, 120.0)

func _build_icon(m: StandardMaterial3D, w: StandardMaterial3D) -> void:
	match kind:
		"health":
			_icon.add_child(Mk.box(Vector3(0.5, 0.16, 0.16), m))
			_icon.add_child(Mk.box(Vector3(0.16, 0.5, 0.16), m))
		"quad":
			var gem := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.28
			sm.height = 0.56
			sm.radial_segments = 4
			sm.rings = 2
			gem.mesh = sm
			gem.material_override = m
			_icon.add_child(gem)
			for k in 4:
				var sp := Mk.box(Vector3(0.06, 0.06, 0.5), w)
				sp.rotation = Vector3(0, k * PI * 0.25, PI * 0.25)
				_icon.add_child(sp)
		"haste":
			for k in 3:   # lightning bolt
				var b := Mk.box(Vector3(0.1, 0.24, 0.08), m, Vector3((k - 1) * 0.06, (1 - k) * 0.17, 0))
				b.rotation.z = 0.5 if k != 1 else -0.6
				_icon.add_child(b)
		"aegis":
			var hex := Mk.cylinder(0.3, 0.07, m)
			hex.rotation.x = PI * 0.5
			hex.mesh = hex.mesh.duplicate()
			var cm: CylinderMesh = hex.mesh
			cm.radial_segments = 6
			_icon.add_child(hex)
			_icon.add_child(Mk.box(Vector3(0.06, 0.3, 0.09), w))
		"ricochet":
			for k in 3:
				var coin := Mk.cylinder(0.12, 0.03, m, Vector3(cos(k * TAU / 3.0), sin(k * TAU / 3.0), 0) * 0.22)
				coin.rotation.x = PI * 0.5
				_icon.add_child(coin)
			_icon.add_child(Mk.sphere(0.07, w))
		"explosive":
			_icon.add_child(Mk.sphere(0.24, Mk.mat(Color(0.12, 0.1, 0.1))))
			_icon.add_child(Mk.box(Vector3(0.05, 0.16, 0.05), Mk.mat(Color(0.5, 0.4, 0.3)), Vector3(0.1, 0.25, 0)))
			_icon.add_child(Mk.sphere(0.06, m, Vector3(0.12, 0.35, 0)))
			_icon.add_child(Mk.box(Vector3(0.5, 0.05, 0.05), m, Vector3(0, 0, 0.2)))
		"bloodlust":
			var drop := Mk.sphere(0.2, m, Vector3(0, -0.06, 0))
			_icon.add_child(drop)
			var tip := Mk.box(Vector3(0.17, 0.17, 0.17), m, Vector3(0, 0.12, 0))
			tip.rotation = Vector3(0, 0, PI * 0.25)
			_icon.add_child(tip)

func _process(delta: float) -> void:
	_t += delta
	_icon.rotation.y += delta * 2.2
	_icon.position.y = 1.0 + sin(_t * 2.5) * 0.12
	_ring.rotation = Vector3(_t * 1.3, _t * 0.7, 0)
	var expiring := life < 5.0
	visible = not expiring or fmod(_t, 0.3) < 0.2
	_spark_t -= delta
	if _spark_t <= 0.0:
		_spark_t = 0.35
		Mk.burst(get_tree().current_scene, global_position + Vector3(randf_range(-0.4, 0.4), 1.0 + randf_range(-0.3, 0.3), randf_range(-0.4, 0.4)),
			color(), 2, 1.5, 0.04, 0.6, Vector3.UP, 60.0, 1.0)

func _physics_process(delta: float) -> void:
	life -= delta
	if not Net.is_puppet(self) and life <= 0.0 and not taken:
		Net.despawn(self)
		return
	var p: Node = Game.player
	if _asked or taken or p == null or not is_instance_valid(p) or p.dead:
		return
	if (p.global_position + Vector3.UP * 0.9).distance_to(global_position + Vector3.UP * 1.0) < PICK_RADIUS:
		_asked = true
		Net.request_call(self, "claim", [Net.local_id()])

## Host: first claim wins.
func claim(peer: int) -> void:
	if taken:
		return
	taken = true
	Net.entity_call(self, "granted", [peer])
	granted(peer)
	Net.despawn(self)

## Every peer: pickup FX; the claimer gets the buff.
func granted(peer: int) -> void:
	taken = true
	var c := color()
	var scene := get_tree().current_scene
	Mk.burst(scene, global_position + Vector3.UP, c, 30, 9.0, 0.09, 0.5, Vector3.UP, 180.0)
	Mk.flash_light(scene, global_position + Vector3.UP, c, 6.0, 8.0, 0.2)
	Sfx.play_at("upgrade_pick" if Sfx.has_sound("upgrade_pick") else "coin_hit", global_position, 0.0)
	if peer == Net.local_id() and scene != null and "buffs" in scene and scene.buffs != null:
		scene.buffs.give(kind)
	visible = false
