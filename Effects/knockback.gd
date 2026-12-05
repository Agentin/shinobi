extends RefCounted

const BODY_LENGTHS := 3.0
const TRAVEL_TIME := 0.5

var _remaining_distance: float = 0.0
var _speed: float = 0.0
var _direction: float = 0.0


func start(body: CharacterBody2D, sprite: AnimatedSprite2D, direction_x: float, standing_height_pixels: float) -> void:
	_direction = signf(direction_x)
	if is_zero_approx(direction_x):
		_direction = 1.0 if sprite.flip_h else -1.0
	sprite.flip_h = _direction > 0.0
	_remaining_distance = BODY_LENGTHS * standing_height_pixels * absf(sprite.global_scale.y)
	_speed = _remaining_distance / TRAVEL_TIME
	body.velocity.y = -body.get_gravity().y * TRAVEL_TIME * 0.5


func apply_velocity(body: CharacterBody2D, delta: float) -> void:
	var step: float = minf(_remaining_distance, _speed * delta)
	_remaining_distance -= step
	body.velocity.x = _direction * step / maxf(delta, 0.001)
	body.velocity += body.get_gravity() * delta


func is_active() -> bool:
	return _remaining_distance > 0.0


func stop() -> void:
	_remaining_distance = 0.0
