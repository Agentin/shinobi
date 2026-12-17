@tool
extends StaticBody2D

const PlayerBody = preload("res://Characters/Player/player.gd")
const CRACK_TIME := 0.7
const FALL_TIME := 0.45
const RESET_TIME := 3.0
const REGROW_TIME := 0.5
const SHARD_WIDTH := 12

enum State { INTACT, CRACKING, BROKEN }

@export var material_sheet: Texture2D:
	set(value):
		material_sheet = value
		queue_redraw()
## Расстояние от поверхности льда до земли. Скала на заднем плане проходима.
@export_range(0, 256) var support_depth := 64:
	set(value):
		support_depth = value
		queue_redraw()

@onready var _deck: CollisionShape2D = $Deck
var _sensor: Area2D
var _state := State.INTACT
var _time := 0.0
var _strike_x := 0.0


func _ready() -> void:
	set_physics_process(not Engine.is_editor_hint())
	if Engine.is_editor_hint():
		return
	# Область остаётся активной и после обвала, чтобы не восстановить лёд внутри тела.
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.monitorable = false
	var bounds := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = _deck.shape.get_rect().size + Vector2(16, 24)
	bounds.shape = shape
	bounds.position = _deck.position
	_sensor.add_child(bounds)
	add_child(_sensor)
	process_physics_priority = 1


func _physics_process(delta: float) -> void:
	match _state:
		State.INTACT:
			for body in _sensor.get_overlapping_bodies():
				if body is PlayerBody and _standing_on_ice(body):
					_strike_x = to_local(body.global_position).x
					_state = State.CRACKING
					_time = 0.0
					Sfx.play("ice_crack")
					queue_redraw()
					break
		State.CRACKING:
			_time += delta
			if _time >= CRACK_TIME:
				_state = State.BROKEN
				_time = 0.0
				_deck.set_deferred("disabled", true)
				if get_viewport_rect().grow(48).has_point(get_global_transform_with_canvas().origin):
					Sfx.play("ice_break")
			queue_redraw()
		State.BROKEN:
			_time += delta
			if _time >= RESET_TIME - REGROW_TIME:
				queue_redraw()
				for body in _sensor.get_overlapping_bodies():
					if body is CharacterBody2D:
						_time = RESET_TIME - REGROW_TIME
						return
			if _time >= RESET_TIME or is_equal_approx(_time, RESET_TIME):
				_deck.set_deferred("disabled", false)
				_state = State.INTACT
			elif _time < FALL_TIME + delta:
				queue_redraw()


func _standing_on_ice(hero: CharacterBody2D) -> bool:
	if hero.is_on_floor():
		for i in hero.get_slide_collision_count():
			var hit := hero.get_slide_collision(i)
			if hit.get_collider() == self and hit.get_normal().dot(Vector2.UP) > 0.7:
				return true
	return false


func _draw() -> void:
	if not is_instance_valid(_deck) or not _deck.shape or not material_sheet:
		return
	var width := _deck.shape.get_rect().size.x
	_draw_rock(width)
	var growth := 1.0
	if _state == State.BROKEN and _time >= FALL_TIME:
		# Лёд намерзает от скалы к краям уступа, пока коллизия отключена.
		growth = smoothstep(RESET_TIME - REGROW_TIME, RESET_TIME, _time)
		if growth <= 0.0:
			return

	# Те же грани, что образуют настил, разлетаются после разлома.
	var count := roundi(width / SHARD_WIDTH)
	for i in count:
		var x := (i + 0.5) * SHARD_WIDTH - width * 0.5
		if _state == State.BROKEN and _time < FALL_TIME:
			var side := signf(x - _strike_x)
			var dx := side * _time * (19 + i * 7 % 33)
			var dy := _time * (360 * _time - i * 21 % 60)
			draw_set_transform(Vector2(x + dx, dy).round(), side * _time * (2 + i % 6))
			_draw_shard(i, count, 1.0 - smoothstep(0.19, FALL_TIME, _time))
		else:
			draw_set_transform(Vector2(x * growth, 9 * (1.0 - growth)), 0, Vector2(growth, growth))
			_draw_shard(i, count, 1.0)
	draw_set_transform(Vector2.ZERO)
	if _state == State.CRACKING:
		_draw_cracks(width)


func _draw_rock(width: float) -> void:
	for y in range(9, support_depth, 18):
		var span := roundf(width * 0.43 + (y - 9) * 0.42)
		var left := roundf(-span * 0.5 + y % 7 - 4)
		var height := mini(18, support_depth - y)
		var tint := Color("#a3c4db").lerp(Color("#617397"), float(y) / support_depth)
		draw_texture_rect_region(material_sheet, Rect2(left, y, span, height),
				Rect2(10 + y % 31, 32, span * 1.45, height * 1.45), tint)
		var ledge := left if y % 4 == 1 else left + span - 9
		draw_rect(Rect2(ledge, y, 9, 2), Color("#7497b8"))
		draw_rect(Rect2(ledge + 1, y - 1, 6, 1), Color("#9fc9dd"))


func _draw_shard(i: int, count: int, alpha: float) -> void:
	var depth := 15 + i * 5 % 7
	var axis := i * 7 % 9 - 4
	var face := PackedVector2Array([Vector2(-6, 3), Vector2(6, 3), Vector2(6, 13),
			Vector2(axis, depth), Vector2(-5, depth - 2), Vector2(-6, 13)])
	draw_colored_polygon(face, Color(Color("#21436a"), alpha))
	var top := Color("#81cded") if i % 3 else Color("#63b7db")
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 3), Vector2(6, 3),
			Vector2(6, 12), Vector2(axis, depth - 2), Vector2(-6, 12)]), Color(top, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 12), Vector2(6, 10),
			Vector2(axis, depth - 1)]), Color(Color("#3a81b3"), alpha))
	if i % 3 != 1:
		draw_line(Vector2(axis - 1, 10 + i % 4), Vector2(axis + 3, 6), Color(Color("#d4ffff"), alpha), 1 + i % 2)
	draw_rect(Rect2(-5, 9 + i % 3, 3, 1), Color(Color("#aff4ff"), alpha))
	draw_texture_rect_region(material_sheet, Rect2(-6, 0, 12, 6),
			Rect2(i * 160.0 / count, 0, 160.0 / count, 18), Color(Color.WHITE, alpha))


func _draw_cracks(width: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(width)
	for x in range(-int(width / 2) + 6, int(width / 2), SHARD_WIDTH):
		var edge := x + rng.randi_range(-4, 4)
		var kink := rng.randi_range(4, 9)
		var side := 1 if rng.randi() % 2 else -1
		var progress := clampf(0.16 + _time / CRACK_TIME - absf(x - _strike_x) / width, 0, 1)
		if progress <= 0.0:
			continue
		var path := PackedVector2Array([Vector2(edge, 0), Vector2(x - 4 * side, kink),
				Vector2(x + 2 * side, kink + 2), Vector2(edge - side, 16)])
		draw_polyline(path.slice(0, 2 + roundi(2 * progress)), Color("#17314e"), 1.0 + progress)
		if progress > 0.45 and kink > 6:
			draw_line(path[1], Vector2(x - 9 * side, 11), Color("#17314e"))
