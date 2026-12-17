extends ShapeCast2D

@export var speed: float = 260.0
@export var max_distance: float = 180.0
@export var damage: int = 20
@export var blockable := true

@onready var flame: Node2D = $Flame
@onready var explosion: AnimatedSprite2D = $Explosion

var direction: Vector2 = Vector2.RIGHT
var player: Node2D
var _travelled: float = 0.0


# Длина снаряда вдоль направления полёта. Нужна стреляющему, чтобы выдержать
# просвет между снарядами серии (вызывается и до добавления в дерево).
func get_travel_length() -> float:
	var sprite: Sprite2D = get_node_or_null("Flame") as Sprite2D
	if sprite == null or sprite.texture == null:
		return 0.0
	# Flame повёрнут на 90°: вдоль полёта идёт высота текстуры.
	return float(sprite.texture.get_height()) * absf(sprite.scale.y)


func _ready() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is CollisionObject2D:
			add_exception(enemy)
	direction = Vector2.RIGHT if direction.is_zero_approx() else direction.normalized()
	flame.rotation = direction.angle() - PI * 0.5
	explosion.animation_finished.connect(queue_free)


func is_in_flight() -> bool:
	return is_physics_processing() and not is_queued_for_deletion()


func _physics_process(delta: float) -> void:
	var step: float = minf(speed * delta, max_distance - _travelled)
	if step <= 0.0:
		queue_free()
		return
	var next_position := global_position + direction * step
	target_position = to_local(next_position)
	# Проверяем круглый коллайдер по всей длине шага.
	force_shapecast_update()
	if is_colliding():
		_hit()
		return

	global_position = next_position
	_travelled += step
	if _travelled >= max_distance:
		queue_free()


func _hit() -> void:
	set_physics_process(false)
	var impact_index := 0
	var hit_player := is_instance_valid(player)
	if hit_player:
		# Преграда принимает удар, если коллайдеры преграды и игрока пересекли шар одновременно.
		for index in range(get_collision_count()):
			if get_collider(index) != player:
				impact_index = index
				hit_player = false
				break

	global_position = get_collision_point(impact_index)
	flame.hide()
	explosion.show()
	explosion.play("Explode")
	if hit_player:
		if player.has_method("take_knockback_damage"):
			player.call("take_knockback_damage", damage, direction.x, blockable)
		else:
			player.call("take_damage", damage)
