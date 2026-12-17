extends RefCounted

const BODY_LENGTHS := 3.0
const TRAVEL_TIME := 0.5

var _remaining_distance: float = 0.0
var _speed: float = 0.0
var _direction: float = 0.0


func start(body: CharacterBody2D, sprite: AnimatedSprite2D, direction_x: float, standing_height_pixels: float) -> void:
	var direction := signf(direction_x)
	if is_zero_approx(direction_x):
		direction = 1.0 if sprite.flip_h else -1.0
	sprite.flip_h = direction > 0.0
	start_horizontal(direction * BODY_LENGTHS * standing_height_pixels * absf(sprite.global_scale.y), TRAVEL_TIME)
	body.velocity.y = -body.get_gravity().y * TRAVEL_TIME * 0.5


func start_horizontal(distance_x: float, duration: float = 0.12) -> void:
	_direction = signf(distance_x)
	_remaining_distance = absf(distance_x)
	_speed = _remaining_distance / maxf(duration, 0.001)


func apply_velocity(body: CharacterBody2D, delta: float) -> void:
	var step: float = minf(_remaining_distance, _speed * delta)
	_remaining_distance -= step
	body.velocity.x = _direction * step / maxf(delta, 0.001)
	body.velocity += body.get_gravity() * delta


func is_active() -> bool:
	return _remaining_distance > 0.0


func stop() -> void:
	_remaining_distance = 0.0
