extends ShapeCast2D

signal captured

const BIND_DURATION := 4.0
const SPEED := 380.0

@export var max_distance: float = 360.0

@onready var spin: Node2D = $Spin

var _target: Node2D
var _destination: Vector2


func _ready() -> void:
	# Во время замаха болас вращается в руке.
	set_physics_process(false)


func launch(target: Node2D, aim_point: Vector2) -> void:
	_target = target
	# После выпуска болас летит по прямой даже при промахе.
	_destination = global_position + global_position.direction_to(aim_point) * max_distance
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is CollisionObject2D:
			add_exception(enemy)
	set_physics_process(true)


func _process(delta: float) -> void:
	spin.rotate(6.0 * PI * delta)


func _physics_process(delta: float) -> void:
	var next_position := global_position.move_toward(_destination, SPEED * delta)
	target_position = to_local(next_position)
	force_shapecast_update()
	if is_colliding():
		# Преграда на том же шаге полёта защищает героя.
		for index in range(get_collision_count()):
			if get_collider(index) != _target:
				queue_free()
				return
		if is_instance_valid(_target) and _target.apply_bolas(BIND_DURATION, next_position.x - global_position.x):
			captured.emit()
		queue_free()
		return
	global_position = next_position
	if next_position == _destination:
		queue_free()
