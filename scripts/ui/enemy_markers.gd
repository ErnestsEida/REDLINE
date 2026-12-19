extends Control
class_name EnemyMarkers
## 1.1: when only a few enemies are left in the round (5 or fewer, counting the ones still to spawn),
## every living enemy gets a marker: a pulsing diamond + distance over it when it's on screen, an
## arrow on the screen edge pointing at it when it's off screen or behind you. Works in co-op (clients
## count the host's queue through RoundDirector.remaining()).

const SHOW_AT := 5
const EDGE := 48.0

var director: Node
var player: Node
var _font: Font
var _alpha := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func _active() -> bool:
	if director == null or not is_instance_valid(director) or director.state != "fighting":
		return false
	return director.remaining() <= SHOW_AT and director.alive_count() > 0

func _process(delta: float) -> void:
	_alpha = move_toward(_alpha, 1.0 if _active() else 0.0, delta * 4.0)
	if _alpha > 0.0 or visible:
		queue_redraw()

func _draw() -> void:
	if _alpha <= 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vs := get_viewport_rect().size
	var center := vs * 0.5
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or e.dead:
			continue
		var wp: Vector3 = e.global_position + Vector3.UP * (float(e.body_height) * float(e.size_mult) + 0.6)
		var dist := cam.global_position.distance_to(wp)
		var col := Color(1.0, 0.25, 0.15, _alpha)
		if e.get("is_boss"):
			col = Color(1.0, 0.7, 0.1, _alpha)
		var behind := cam.is_position_behind(wp)
		var sp := cam.unproject_position(wp)
		var on_screen := not behind and sp.x > EDGE and sp.x < vs.x - EDGE and sp.y > EDGE and sp.y < vs.y - EDGE
		if on_screen:
			var r := 9.0 * pulse
			var pts := PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0)])
			draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.35 * _alpha))
			pts.append(sp + Vector2(0, -r))
			draw_polyline(pts, col, 2.0, true)
			_text(sp + Vector2(0, -r - 6.0), "%dm" % int(dist), col)
		else:
			# direction on screen (flip when behind), clamp to the edge of an inset rectangle
			var d := sp - center
			if behind:
				d = -d
			if d.length() < 0.01:
				d = Vector2(0, 1)
			var half := center - Vector2(EDGE, EDGE)
			var k := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
			var p := center + d * k
			var ang := d.angle()
			var s := 14.0 * pulse
			var tip := p + Vector2.from_angle(ang) * s
			var l := p + Vector2.from_angle(ang + 2.5) * s * 0.8
			var rr := p + Vector2.from_angle(ang - 2.5) * s * 0.8
			draw_colored_polygon(PackedVector2Array([tip, l, p, rr]), col)
			_text(p - Vector2.from_angle(ang) * 18.0 + Vector2(0, 5), "%dm" % int(dist), col)

func _text(pos: Vector2, t: String, col: Color) -> void:
	var size := 14
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
	var at := pos - Vector2(w * 0.5, 0)
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, col.a))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
