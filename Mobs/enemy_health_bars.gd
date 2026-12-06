extends Node


func _process(_delta: float) -> void:
	for mob in get_tree().get_nodes_in_group(&"enemies"):
		if not mob is Node2D or mob.is_in_group(&"bosses") or mob.has_node(^"EnemyHealthBar"):
			continue
		var health: Variant = mob.get(&"health")
		if health is int or health is float:
			var bar := EnemyHealthBar.new()
			bar.name = &"EnemyHealthBar"
			mob.add_child(bar)


class EnemyHealthBar extends Node2D:
	const SIZE := Vector2(23.0, 2.3)
	const BORDER := 0.35
	const HEAD_GAP := 4.0
	const DEFAULT_HEAD_HEIGHT := 16.0
	const FRAME_COLOR := Color("#1c1820")
	const TRACK_COLOR := Color("#372530")
	const HEALTH_COLOR := Color("#d74548")
	const HIGHLIGHT_COLOR := Color("#f87f72")

	@onready var _mob: Node2D = get_parent() as Node2D

	var _body_shape: CollisionShape2D
	var _max_health: float = 1.0
	var _fill_fraction: float = -1.0


	func _ready() -> void:
		top_level = true
		z_index = 5
		for child in _mob.get_children():
			if child is CollisionShape2D and child.shape != null:
				_body_shape = child
				break
		_refresh()


	func _process(_delta: float) -> void:
		_refresh()


	func _refresh() -> void:
		var health: Variant = _mob.get(&"health")
		if not _mob.is_in_group(&"enemies") or _mob.is_in_group(&"bosses") or not (health is int or health is float):
			hide()
			return

		var current: float = float(health)
		var maximum: Variant = _mob.get(&"max_health")
		if (maximum is int or maximum is float) and float(maximum) > 0.0:
			_max_health = float(maximum)
		else:
			_max_health = maxf(_max_health, current)
		visible = current > 0.0
		if not visible:
			return

		var head: Vector2 = _mob.global_position + Vector2.UP * DEFAULT_HEAD_HEIGHT
		if is_instance_valid(_body_shape) and _body_shape.shape != null:
			var bounds: Rect2 = _body_shape.shape.get_rect()
			head = _body_shape.to_global(Vector2(bounds.get_center().x, bounds.position.y))
		global_position = head + Vector2.UP * HEAD_GAP

		var fraction: float = clampf(current / _max_health, 0.0, 1.0)
		if not is_equal_approx(fraction, _fill_fraction):
			_fill_fraction = fraction
			queue_redraw()


	func _draw() -> void:
		var frame := Rect2(Vector2(-SIZE.x * 0.5, -SIZE.y), SIZE)
		var track: Rect2 = frame.grow(-BORDER)
		draw_rect(frame, FRAME_COLOR)
		draw_rect(track, TRACK_COLOR)
		if _fill_fraction > 0.0:
			var fill := Rect2(track.position, Vector2(track.size.x * _fill_fraction, track.size.y))
			draw_rect(fill, HEALTH_COLOR)
			draw_rect(Rect2(fill.position, Vector2(fill.size.x, 0.4)), HIGHLIGHT_COLOR)
