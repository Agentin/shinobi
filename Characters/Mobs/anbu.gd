extends "res://Characters/Mobs/patrolling_ninja.gd"

const FIREBALL_SCENE := preload("res://Weapons/fireball.tscn")
const FIREBALL_RELEASE_FRAME := 4
const FIREBALL_TARGET_HEIGHT_FRACTION := 0.8

@export var attack_damage: int = 20
@export var attack_distance: float = 32.0:
	get:
		return _stop_distance
	set(value):
		_stop_distance = value
@export var attack_height_tolerance: float = 20.0:
	get:
		return _target_height_tolerance
	set(value):
		_target_height_tolerance = value
@export var attack_cooldown: float = 0.8
@export var attack_start_frame: int = 1
@export var attack_end_frame: int = 2

@export_group("Fireball")
@export var fireball_min_distance: float = 64.0
@export var fireball_max_distance: float = 150.0
@export var fireball_cooldown: float = 3.0
# Шансы серии: 2 снаряда — 10%, 3 снаряда — 5%, остальное одиночный выстрел.
@export_range(0.0, 1.0, 0.01) var fireball_two_shot_chance: float = 0.10
@export_range(0.0, 1.0, 0.01) var fireball_three_shot_chance: float = 0.05
# Просвет между снарядами серии в длинах самого снаряда.
@export var fireball_burst_gap_lengths: float = 2.0

# Сцена моба подключает атаки через узлы снаряда и ближнего удара.
@onready var fireball_spawn := get_node_or_null("AnimatedSprite2D/FireballSpawn") as Marker2D
@onready var attack_area := get_node_or_null("AttackArea") as Area2D
@onready var attack_collision := get_node_or_null("AttackArea/CollisionShape2D") as CollisionShape2D
@onready var _attack_offset: Vector2 = attack_area.position if attack_area != null else Vector2.ZERO

var is_attacking = false
var _cooldown_remaining: float = 0.0
var _attack_hit = false
var _casting_fireball: bool = false
var _fireball_released: bool = false
var _fireball_cooldown_remaining: float = 0.0
var _fireball_direction: Vector2 = Vector2.RIGHT
# Сколько снарядов должно выйти за текущий каст и сколько ещё не вышло.
var _burst_count: int = 1
var _burst_shots_left: int = 0
# Сколько ещё должен пролететь последний снаряд серии до выстрела следующего.
var _burst_gap_remaining: float = 0.0
var _fireball_length: float = 24.0
var _fireball_speed: float = 260.0


func _ready() -> void:
	super()
	if fireball_spawn != null:
		anim.frame_changed.connect(_on_animation_frame_changed)
		_measure_fireball()
	_update_attack_area()


# Длину и скорость снаряда берём из его сцены: правка fireball.tscn не требует
# пересчёта интервала серии в этом скрипте.
func _measure_fireball() -> void:
	var template: Node = FIREBALL_SCENE.instantiate()
	_fireball_length = maxf(float(template.call("get_travel_length")), 1.0)
	_fireball_speed = maxf(float(template.get("speed")), 1.0)
	template.free()


func _process_action(delta: float) -> bool:
	_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
	_fireball_cooldown_remaining = maxf(_fireball_cooldown_remaining - delta, 0.0)
	_update_fireball_burst(delta)
	if is_hurt or _escaping_actor:
		return false
	if not _casting_fireball and not is_attacking:
		return false
	velocity.x = 0.0
	move_and_slide()
	if is_attacking:
		_deal_attack_damage()
	return true


func _interrupt_action() -> void:
	is_attacking = false
	_casting_fireball = false
	_cancel_fireball_burst()
	_attack_hit = not alive
	_cooldown_remaining = maxf(_cooldown_remaining, attack_cooldown)


func _face(direction: float) -> void:
	super(direction)
	_update_attack_area()


func _handle_target(offset: Vector2) -> bool:
	if _target_in_reach(offset):
		velocity.x = 0.0
		if attack_area != null and attack_collision != null and _cooldown_remaining <= 0.0:
			_start_attack()
		else:
			anim.play("Idle")
		return true
	return _try_start_fireball(offset)


func _update_attack_area() -> void:
	if attack_area == null:
		return
	attack_area.position = Vector2(-absf(_attack_offset.x) if anim.flip_h else absf(_attack_offset.x), _attack_offset.y)


func _try_start_fireball(offset: Vector2) -> bool:
	if fireball_spawn == null or _fireball_cooldown_remaining > 0.0:
		return false
	var distance: float = offset.length()
	if distance < fireball_min_distance or distance > fireball_max_distance:
		return false
	var facing: float = _facing if is_zero_approx(offset.x) else signf(offset.x)
	var mouth_offset: Vector2 = fireball_spawn.position
	mouth_offset.x = absf(mouth_offset.x) * facing
	var origin: Vector2 = anim.to_global(mouth_offset)
	var target: Vector2 = _player.global_position
	var player_collision := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_collision != null and player_collision.shape != null:
		var bounds: Rect2 = player_collision.shape.get_rect()
		var target_y: float = lerpf(bounds.end.y, bounds.position.y, FIREBALL_TARGET_HEIGHT_FRACTION)
		target = player_collision.to_global(Vector2(bounds.get_center().x, target_y))
	if not _has_clear_path(origin, target):
		return false

	_casting_fireball = true
	_fireball_released = false
	_fireball_cooldown_remaining = fireball_cooldown
	_fireball_direction = origin.direction_to(target)
	_burst_count = _roll_fireball_burst()
	_burst_shots_left = 0
	_burst_gap_remaining = 0.0
	_facing = facing
	anim.flip_h = _facing < 0.0
	fireball_spawn.position = mouth_offset
	velocity.x = 0.0
	anim.stop()
	anim.play("Fireball")
	return true


func _roll_fireball_burst() -> int:
	var roll: float = randf()
	if roll < fireball_three_shot_chance:
		return 3
	if roll < fireball_three_shot_chance + fireball_two_shot_chance:
		return 2
	return 1


# Снаряды летят с одинаковой скоростью, поэтому следующий выходит, когда
# предыдущий ушёл на две длины: в полёте между ними остаётся тот же просвет.
func _fireball_gap_distance() -> float:
	return maxf(fireball_burst_gap_lengths, 0.0) * _fireball_length


func _update_fireball_burst(delta: float) -> void:
	if _burst_shots_left <= 0:
		return
	if not alive or is_hurt or not _has_live_player():
		_cancel_fireball_burst()
		# Стойка каста не должна остаться навсегда, если серию прервали.
		if _casting_fireball and not anim.is_playing():
			_casting_fireball = false
		return
	var step: float = _fireball_speed * delta
	# Округление до ближайшего кадра: иначе просвет скачет на целый кадр (4 px).
	_burst_gap_remaining -= step
	if _burst_gap_remaining > step * 0.5:
		return
	_spawn_fireball()
	_burst_shots_left -= 1
	_burst_gap_remaining = _fireball_gap_distance()
	# Анимация каста могла закончиться раньше последнего снаряда серии.
	if _burst_shots_left <= 0 and _casting_fireball and not anim.is_playing():
		_casting_fireball = false
		_play_ground_animation()


func _cancel_fireball_burst() -> void:
	_burst_shots_left = 0
	_burst_gap_remaining = 0.0


func _spawn_fireball() -> void:
	if not _has_live_player():
		return
	var fireball = FIREBALL_SCENE.instantiate()
	fireball.direction = _fireball_direction
	fireball.player = _player
	var projectile_parent: Node = get_tree().current_scene
	if projectile_parent == null or projectile_parent == self:
		projectile_parent = get_parent()
	if projectile_parent is Node2D:
		fireball.position = projectile_parent.to_local(fireball_spawn.global_position)
	else:
		fireball.position = fireball_spawn.global_position
	projectile_parent.add_child(fireball)
	Sfx.play("fireball")


func _on_animation_frame_changed() -> void:
	if not _casting_fireball or _fireball_released or anim.animation != "Fireball":
		return
	if anim.frame < FIREBALL_RELEASE_FRAME or not _has_live_player():
		return
	_fireball_released = true
	_spawn_fireball()
	# Первый снаряд вышел, остальные серии — по пройденной дистанции.
	_burst_shots_left = maxi(_burst_count - 1, 0)
	_burst_gap_remaining = _fireball_gap_distance()


func _start_attack() -> void:
	is_attacking = true
	is_hurt = false
	_attack_hit = false
	velocity.x = 0.0
	_update_attack_area()
	anim.stop()
	anim.play("Attack1")


func _deal_attack_damage() -> void:
	if not alive or is_hurt or not is_attacking or _attack_hit:
		return
	if not _has_live_player() or anim.animation != "Attack1":
		return
	if anim.frame < attack_start_frame or anim.frame > attack_end_frame:
		return
	if not _has_clear_path(global_position, _player.global_position):
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = attack_collision.shape
	query.transform = attack_collision.global_transform
	query.collision_mask = attack_area.collision_mask
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit["collider"] == _player:
			_attack_hit = true
			_player.call("take_damage", attack_damage, _facing)
			return


func _on_animation_finished() -> void:
	super()
	if not alive:
		return
	if anim.animation == "Attack1" and is_attacking:
		is_attacking = false
		_cooldown_remaining = attack_cooldown
	elif anim.animation == "Fireball":
		# Серия ещё не достреляла: держим стойку каста до последнего снаряда.
		_casting_fireball = _burst_shots_left > 0
