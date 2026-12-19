extends Node3D
## Blood spray. Heals the player if they are close while it is fresh.

static var _script: Script = null
var heal_amount := 0.0
var life := 0.45
var amount := 18
var spray_dir := Vector3.UP
var attacker: Node = null   # 1.6.0: who drew this blood (gets ranged healing if nobody drinks it)

func _ready() -> void:
	Mk.burst(self, global_position, Color(0.75, 0.02, 0.03), amount, 7.0, 0.09, 0.7, spray_dir, 50.0, -18.0)
	get_tree().create_timer(1.5).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
	if heal_amount <= 0.0:
		return
	if not Net.is_authority():
		heal_amount = 0.0   # co-op: the host's copy of this spray decides who drinks it (Player.heal forwards)
		return
	life -= delta
	for p in (Game.players if not Game.players.is_empty() else [Game.player]):
		if p == null or not is_instance_valid(p) or p.dead:
			continue
		if p.global_position.distance_to(global_position) < Tuning.blood_radius + 1.0:
			p.heal(heal_amount)   # local, or Net.heal_player for a remote player
			if not p.is_remote:
				Sfx.play("heal", -12.0, 0.1)
			heal_amount = 0.0
			break
	if life <= 0.0:
		# 1.6.0 ranged healing: too far to drink it -> the shooter still gets a share
		if attacker != null and is_instance_valid(attacker) and not attacker.dead:
			attacker.heal(heal_amount * Tuning.ranged_heal_frac)
		heal_amount = 0.0

static func spawn(parent: Node, pos: Vector3, dir: Vector3, heal: float, count := 18, from: Node = null) -> void:
	if _script == null:
		_script = load("res://scripts/fx/blood.gd")
	var b: Node3D = _script.new()
	b.heal_amount = heal
	b.amount = count
	b.spray_dir = dir
	b.attacker = from
	b.position = pos  # parent is the scene root at the origin
	parent.add_child(b)
