class_name GroundNinjaPillar
extends StaticBody2D

const HALF_WIDTH := 22.0
const FULL_HEIGHT := 92.0
const HEIGHTS := [17.0, 52.0, FULL_HEIGHT]

@export var hold_time: float = 1.6

var target: CharacterBody2D
var damage: int = 0
var fallback_direction_x: float = 0.0
var blocks_player: bool = false

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _collider: CollisionShape2D = $CollisionShape2D
@onready var _shape: RectangleShape2D = _collider.shape as RectangleShape2D

var _elapsed: float = 0.0
var _rise_fps: float
var _rise_duration: float
var _hit: bool = false


func _ready() -> void:
	if not blocks_player:
		collision_layer = 0
	_rise_fps = maxf(_sprite.sprite_frames.get_animation_speed(&"Rise"), 0.1)
	_rise_duration = float(HEIGHTS.size()) / _rise_fps
	_set_growth_frame(0)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _rise_duration + hold_time:
		queue_free()
		return
	var frame: int = mini(int(_elapsed * _rise_fps), HEIGHTS.size() - 1)
	if _sprite.frame != frame:
		_set_growth_frame(frame)
	if _elapsed < _rise_duration and not _hit and is_instance_valid(target):
		_try_hit_player()


func _set_growth_frame(frame: int) -> void:
	_sprite.frame = frame
	var height: float = HEIGHTS[frame]
	_shape.size = Vector2(HALF_WIDTH * 2.0, height)
	_collider.position.y = -height * 0.5


func _try_hit_player() -> void:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.transform = _collider.global_transform
	query.collision_mask = target.collision_layer
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit["collider"] == target:
			_hit = true
			if target.has_method("take_knockback_damage"):
				var direction_x: float = target.global_position.x - global_position.x
				if is_zero_approx(direction_x):
					direction_x = fallback_direction_x
				target.call("take_knockback_damage", damage, direction_x, false)
			else:
				target.call("take_damage", damage)
			return
