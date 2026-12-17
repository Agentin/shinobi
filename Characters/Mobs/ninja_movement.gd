extends CharacterBody2D

const LAVA_LAYER := 8

@onready var body_collision: CollisionShape2D = $CollisionShape2D
var _player: Node2D


func _body_half_size() -> Vector2:
	return body_collision.shape.get_rect().size * body_collision.global_scale.abs() * 0.5


func _world_query_exclusions() -> Array[RID]:
	var excluded: Array[RID] = [get_rid()]
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is CollisionObject2D:
			excluded.append(enemy.get_rid())
	if is_instance_valid(_player) and _player is CollisionObject2D:
		excluded.append(_player.get_rid())
	return excluded


# Проверяем движение самого тела, чтобы учитывать направление односторонних настилов.
func _can_follow_jump_arc(landing: Vector2, launch_velocity: Vector2, flight_time: float, gravity: float, excluded: Array[RID]) -> bool:
	var params := PhysicsTestMotionParameters2D.new()
	params.exclude_bodies = excluded
	params.margin = safe_margin
	var pose := global_transform
	var steps := maxi(ceili(flight_time * Engine.physics_ticks_per_second), 1)
	for step in range(1, steps + 1):
		var time := flight_time * step / steps
		var point := global_position + launch_velocity * time + Vector2.DOWN * (0.5 * gravity * time * time)
		if step == steps:
			point = landing
		params.from = pose
		params.motion = point - pose.origin
		if PhysicsServer2D.body_test_motion(get_rid(), params):
			return false
		pose.origin = point
	return true


# A trestle or a bank between the probe and the pool is a safe floor.
func _lava_below(point: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(point, point + Vector2.DOWN * 384.0, LAVA_LAYER)
	ray.collide_with_bodies = false
	ray.collide_with_areas = true
	ray.hit_from_inside = true
	var lava := space.intersect_ray(ray)
	if lava.is_empty():
		return false
	var surface: Vector2 = lava.position
	if surface.y <= point.y + 0.1:
		return true
	ray.to = surface
	ray.collision_mask = collision_mask
	ray.collide_with_bodies = true
	ray.collide_with_areas = false
	ray.exclude = _world_query_exclusions()
	return space.intersect_ray(ray).is_empty()


# Sweep the leading foot as well as the destination of a multi-tile sword lunge.
func _lava_ahead(distance: float) -> bool:
	if is_zero_approx(distance):
		return false
	var start := body_collision.global_position
	start.x += signf(distance) * _body_half_size().x
	var steps := maxi(1, ceili(absf(distance) / 8.0))
	for step in range(1, steps + 1):
		var x := start.x + distance * step / steps
		if _lava_below(Vector2(x, start.y)):
			return true
	return false
