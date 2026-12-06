extends "res://Mobs/ninja_movement.gd"

const KNOCKBACK := preload("res://Effects/knockback.gd")
const STANDING_HEIGHT_PIXELS := 61.0

# Скорость отхода назад перед прыжком относительно обычной.
const RUN_UP_SPEED_RATIO := 0.6
const ATTACK1 := &"Attack1"
const ATTACK2 := &"Attack2"
const ATTACK3 := &"Attack3"
const PILLAR_SCENE := preload("res://Mobs/ground_ninja_pillar.tscn")
const ATTACK3_RADIUS_MULTIPLIER := 3.0
const PILLAR_FLOOR_SEARCH := 112.0
const PILLAR_LEAD_TIME := 0.05
const ATTACK1_DAMAGE := 15
const ATTACK2_DAMAGE := 30
const ATTACK1_LUNGE_WIDTHS := {3: 2.0, 6: 1.0}
# Размеры в пикселях спрайта. Длина шеста меняется вместе с кадром SPECIAL.
const STANDING_WIDTH_PIXELS := 38.0
const ATTACK2_REACH_PIXELS := [53.0, 109.0, 174.0, 256.0, 261.0, 178.0, 102.0]
const ATTACK2_CENTER_Y_PIXELS := 4.5
const ATTACK2_HEIGHT_PIXELS := 17.0

@export var health: int = 60

@export_group("Chase")
@export var speed: float = 250.0
@export var stop_distance: float = 32.0
@export var target_height_tolerance: float = 20.0

@export_group("Attacks")
@export var attack1_range: float = 64.0
@export var attack2_range: float = 144.0
@export var attack_cooldown: float = 0.8
@export var attack3_damage: int = 20
@export var attack3_cooldown: float = 5.0

@export_group("Facing")
# Смещение гг по X, внутри которого моб не разворачивается (защита от дрожания).
@export var face_dead_zone: float = 8.0
# Минимальная пауза между разворотами.
@export var turn_cooldown: float = 0.12

@export_group("Jump")
@export var jump_speed: float = 400.0
@export var jump_horizontal_speed: float = 140.0
@export var jump_cooldown: float = 1.0
@export var jump_search_distance: float = 120.0
@export var jump_max_drop: float = 24.0
# Отход назад перед прыжком: вплотную к стене траектория упирается в неё.
@export var jump_run_up_distance: float = 40.0

@export_group("Ledge")
# Сойти с уступа без прыжка: прыжковый план не строит дуги глубже jump_max_drop,
# из-за чего моб застревал на вершине стены.
@export var step_off_max_drop: float = 160.0
# Пол под уступом должен оказаться на уровне ног гг (плюс-минус этот запас).
@export var step_off_landing_tolerance: float = 24.0

@export_group("Patrol")
# Спокойное хождение по своему участку, пока гг вне зоны видимости.
@export var patrol_enabled: bool = true
@export var patrol_speed: float = 80.0
# Половина длины отрезка патруля вокруг точки появления, по X.
@export var patrol_range: float = 120.0
# Пауза на развороте у стены, у края платформы и на границе участка.
@export var patrol_pause_time: float = 1.0
# Скорость, при которой Walk проигрывается без скольжения ног.
@export var walk_reference_speed: float = 80.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var obstacle_check: RayCast2D = $JumpObstacleCheck
@onready var head_check: RayCast2D = $JumpHeadCheck
@onready var floor_check: RayCast2D = $JumpFloorCheck
@onready var landing_check: RayCast2D = $JumpLandingCheck
@onready var attack3_detector: Area2D = $Attack3Detector

var chase = false
var alive = true
var is_hurt = false
var is_jumping = false

var _death_knockback := KNOCKBACK.new()
var _attack_animation: StringName = &""
var _attack_frame_time: float = 0.0
var _attack_cooldown_remaining: float = 0.0
var _attack3_cooldown_remaining: float = 0.0
var _pillar_follow_up: bool = false
var _special_hit: bool = false
var _attack_shape := RectangleShape2D.new()
var _jump_preparing = false
var _jump_prepare_time: float = 0.0
var _jump_cooldown_remaining: float = 0.0
var _jump_check_remaining: float = 0.0
var _jump_plan_missing: bool = false
var _run_up_remaining: float = 0.0
var _jump_direction: float = 1.0
var _facing: float = 1.0
var _turn_cooldown_remaining: float = 0.0
var _jump_velocity_x: float = 0.0
var _jump_target: Vector2
var _air_phase: int = 0
var _air_frame_time: float = 0.0
var _escaping_actor = false
var _support_actor: CharacterBody2D
var _escape_direction: float = 1.0
var _saved_platform_layers: int = 0
var _patrol_anchor: Vector2
var _patrol_direction: float = 1.0
var _patrol_pause_remaining: float = 0.0
var _patrolling: bool = false
# Патруль идёт обратно на пост и ещё не дошёл до своего отрезка.
var _patrol_returning: bool = false


func _ready() -> void:
	# Патрульный участок отсчитывается от точки появления.
	_patrol_anchor = global_position
	anim.animation_finished.connect(_on_animation_finished)
	var normal_circle := $Detector/CollisionShape2D.shape as CircleShape2D
	var attack3_circle := $Attack3Detector/CollisionShape2D.shape as CircleShape2D
	attack3_circle.radius = normal_circle.radius * ATTACK3_RADIUS_MULTIPLIER
	var candidate := get_node_or_null("../../Player/Player") as Node2D
	if _is_player_body(candidate):
		_player = candidate


func _physics_process(delta: float) -> void:
	if not alive:
		_death_knockback.apply_velocity(self, delta)
		move_and_slide()
		if is_on_wall():
			_death_knockback.stop()
		if not anim.is_playing() and not _death_knockback.is_active():
			queue_free()
		return

	if _escaping_actor and not is_instance_valid(_support_actor):
		_finish_actor_escape()
	var actor_floor: CharacterBody2D = _get_actor_floor()
	if actor_floor != null:
		_start_actor_escape(actor_floor)
	if not is_on_floor() or _escaping_actor:
		velocity += get_gravity() * delta

	_attack_cooldown_remaining = maxf(_attack_cooldown_remaining - delta, 0.0)
	_attack3_cooldown_remaining = maxf(_attack3_cooldown_remaining - delta, 0.0)
	_jump_cooldown_remaining = maxf(_jump_cooldown_remaining - delta, 0.0)
	_jump_check_remaining = maxf(_jump_check_remaining - delta, 0.0)
	_turn_cooldown_remaining = maxf(_turn_cooldown_remaining - delta, 0.0)

	# Получение урона прерывает подготовку и управление прыжком.
	if is_hurt:
		velocity.x = 0.0
		move_and_slide()
		return

	if _escaping_actor:
		_process_actor_escape(delta)
		return

	if _attack_animation != &"":
		_process_attack(delta)
		return

	if not _has_live_player():
		chase = false

	if _has_live_player() and chase:
		_update_facing(_player.global_position.x - global_position.x)

	if is_jumping:
		_process_jump(delta)
		return

	# Падение с платформы и первоначальное появление в воздухе тоже используют Jump.
	if not is_on_floor():
		if chase and _has_live_player():
			# В падении тормозим у гг, а не пролетаем мимо на полной скорости.
			velocity.x = _air_desired_velocity(delta)
			if _lava_ahead(velocity.x * delta):
				velocity.x = 0.0
		else:
			velocity.x = 0.0
		_move_in_air(delta)
		return

	if _has_live_player() and attack3_detector.overlaps_body(_player):
		if _try_start_pillar_attack():
			move_and_slide()
			return
		if not chase:
			_stop_patrol()
			velocity.x = 0.0
			_play_ground_animation()
			move_and_slide()
			return

	if not chase:
		_process_patrol(delta)
		return

	var offset: Vector2 = _player.global_position - global_position
	anim.flip_h = _facing < 0.0

	if _try_start_attack(offset):
		move_and_slide()
		return

	var in_stop_range: bool = (
		absf(offset.x) <= stop_distance
		and absf(offset.y) <= target_height_tolerance
	)
	if in_stop_range and _has_clear_path_to_player():
		velocity.x = 0.0
		anim.play("Idle")
		move_and_slide()
		return

	var direction: float = _facing
	var target_above: bool = offset.y < -target_height_tolerance
	# Замираем под героем, если он прямо над мобом.
	var under_player: bool = absf(offset.x) <= face_dead_zone and target_above
	_update_jump_sensors(direction)
	var blocked: bool = obstacle_check.is_colliding()
	var at_edge: bool = not floor_check.is_colliding() or _lava_ahead(direction * speed * delta)
	# Вплотную к стене дуга прыжка упирается в неё и план не находится.
	# Поэтому сначала отходим назад, пока не появится проходимая траектория.
	if _run_up_remaining > 0.0:
		_process_run_up(direction, target_above, delta)
		move_and_slide()
		return
	if not under_player and (blocked or at_edge or target_above) and _try_start_jump(direction, target_above):
		move_and_slide()
		return
	if _jump_plan_missing and not under_player and blocked and not at_edge and _start_run_up(direction):
		_process_run_up(direction, target_above, delta)
		move_and_slide()
		return
	# С уступа, под которым видно пол, а гг ниже, сходим шагом: прыжок вниз
	# не планируется, и моб иначе навсегда застревает на вершине.
	var step_off: bool = at_edge and not blocked and not target_above and _can_step_off(direction)
	# Без подходящего прыжка не бежим в стену, в пропасть или под самим гг.
	velocity.x = 0.0 if under_player or blocked or (at_edge and not step_off) else direction * speed
	_play_ground_animation()
	move_and_slide()


func _try_start_attack(offset: Vector2) -> bool:
	if _attack_cooldown_remaining > 0.0 or absf(offset.y) > target_height_tolerance:
		return false
	var distance_x: float = absf(offset.x)
	if distance_x > maxf(attack1_range, attack2_range) or not _has_clear_path_to_player():
		return false
	var attack: StringName = ATTACK1 if distance_x <= attack1_range else ATTACK2
	_start_attack(attack, offset.x)
	return true


func _start_attack(attack: StringName, offset_x: float) -> void:
	_attack_animation = attack
	_attack_frame_time = 0.0
	_pillar_follow_up = false
	_special_hit = false
	if not is_zero_approx(offset_x):
		_facing = signf(offset_x)
	anim.flip_h = _facing < 0.0
	velocity.x = 0.0
	anim.animation = _attack_animation
	anim.pause()
	anim.set_frame_and_progress(0, 0.0)


func _process_attack(delta: float) -> void:
	velocity.x = 0.0
	if _pillar_follow_up and chase and _has_live_player() and is_on_floor():
		var distance_in_front: float = (_player.global_position.x - global_position.x) * _facing
		var gap: float = distance_in_front - attack2_range
		velocity.x = _facing * clampf(gap / maxf(delta, 0.001), 0.0, speed)
	move_and_slide()
	_attack_frame_time += delta
	# Ведём кадры вместе с физикой, чтобы оба рывка сработали по одному разу.
	while true:
		if _attack_animation == ATTACK2 and not _special_hit:
			_special_hit = _try_special_hit()
		var duration: float = _frame_duration(_attack_animation, anim.frame)
		if _attack_frame_time < duration:
			return
		_attack_frame_time -= duration
		var next_frame: int = anim.frame + 1
		if next_frame >= anim.sprite_frames.get_frame_count(_attack_animation):
			if _attack_animation == ATTACK3:
				_release_pillar()
			else:
				_finish_attack()
			return
		anim.set_frame_and_progress(next_frame, 0.0)
		if _attack_animation == ATTACK1:
			var lunge_widths: float = ATTACK1_LUNGE_WIDTHS.get(next_frame, 0.0)
			if lunge_widths > 0.0:
				_combo_hit(lunge_widths)


func _combo_hit(lunge_widths: float) -> void:
	var model_width: float = STANDING_WIDTH_PIXELS * absf(anim.global_scale.x)
	var lunge := _facing * model_width * lunge_widths
	if not _lava_ahead(lunge):
		move_and_collide(Vector2(lunge, 0.0))
	_hit_player_in_front(model_width, global_position.y, _body_half_size().y * 2.0, ATTACK1_DAMAGE)


func _try_special_hit() -> bool:
	var reach: float = ATTACK2_REACH_PIXELS[anim.frame] * absf(anim.global_scale.x)
	var center_y: float = anim.to_global(Vector2(0.0, ATTACK2_CENTER_Y_PIXELS)).y
	var height: float = ATTACK2_HEIGHT_PIXELS * absf(anim.global_scale.y)
	return _hit_player_in_front(reach, center_y, height, ATTACK2_DAMAGE)


func _hit_player_in_front(reach: float, center_y: float, height: float, damage: int) -> bool:
	if not _has_live_player() or not _has_clear_path_to_player():
		return false
	var player_body := _player as CollisionObject2D
	if player_body == null:
		return false
	_attack_shape.size = Vector2(reach, height)
	var center := Vector2(global_position.x + _facing * reach * 0.5, center_y)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _attack_shape
	query.transform = Transform2D(0.0, center)
	query.collision_mask = player_body.collision_layer
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit["collider"] == player_body:
			player_body.call("take_damage", damage)
			return true
	return false


func _finish_attack() -> void:
	if _attack_animation == &"":
		return
	_attack_animation = &""
	_pillar_follow_up = false
	_attack_cooldown_remaining = attack_cooldown


func _try_start_pillar_attack() -> bool:
	if _attack_cooldown_remaining > 0.0 or _attack3_cooldown_remaining > 0.0:
		return false
	if _pillar_placement().is_empty():
		return false
	_start_attack(ATTACK3, _player.global_position.x - global_position.x)
	_attack3_cooldown_remaining = attack3_cooldown
	return true


func _pillar_placement() -> Dictionary:
	if not _has_live_player() or not attack3_detector.overlaps_body(_player):
		return {}
	var target := _player as CharacterBody2D
	if target == null:
		return {}
	var target_position: Vector2 = target.global_position
	var half_size: Vector2 = _player_half_size()
	var feet_y: float = target_position.y + half_size.y
	if chase:
		var offset_x: float = target_position.x - global_position.x
		var side: float = signf(offset_x) if not is_zero_approx(offset_x) else _facing
		var lead: float = maxf(target.velocity.x * side, 0.0) * PILLAR_LEAD_TIME
		var clearance: float = GroundNinjaPillar.HALF_WIDTH + half_size.x + 3.0
		var wall_x: float = target_position.x + side * (clearance + lead)
		var wall_ground: Vector2 = _pillar_ground_at(wall_x, feet_y)
		if wall_ground.is_finite() and wall_ground.y - feet_y < GroundNinjaPillar.FULL_HEIGHT:
			return {"position": wall_ground, "blocks_player": true}
	var ground: Vector2 = _pillar_ground_at(target_position.x, feet_y)
	if ground.is_finite():
		return {"position": ground, "blocks_player": false}
	return {}


func _pillar_ground_at(x: float, feet_y: float) -> Vector2:
	var query := PhysicsRayQueryParameters2D.create(
		Vector2(x, feet_y - 20.0),
		Vector2(x, feet_y + PILLAR_FLOOR_SEARCH),
		collision_mask,
		_world_query_exclusions()
	)
	query.hit_from_inside = true
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit["collider"] is GroundNinjaPillar:
		return Vector2.INF
	var normal: Vector2 = hit["normal"]
	if normal.dot(Vector2.UP) < cos(floor_max_angle):
		return Vector2.INF
	return hit["position"]


func _release_pillar() -> void:
	var placement: Dictionary = _pillar_placement()
	if placement.is_empty():
		_finish_attack()
		return
	var pillar := PILLAR_SCENE.instantiate() as GroundNinjaPillar
	pillar.target = _player as CharacterBody2D
	pillar.damage = attack3_damage
	pillar.fallback_direction_x = _player.global_position.x - global_position.x
	pillar.blocks_player = placement["blocks_player"]
	var parent: Node = get_tree().current_scene
	if parent == null or parent == self:
		parent = get_parent()
	var ground: Vector2 = placement["position"]
	pillar.position = parent.to_local(ground) if parent is Node2D else ground
	parent.add_child(pillar)
	if pillar.blocks_player:
		_start_attack(ATTACK2, _player.global_position.x - global_position.x)
		_pillar_follow_up = true
	else:
		_finish_attack()


# Патруль — это спокойное хождение, пока гг вне зоны видимости. Моб шагает по
# отрезку вокруг точки появления, сам разворачивается у стены и у края платформы
# и не сходит вниз: без гг это было бы падение в яму.
func _process_patrol(delta: float) -> void:
	if not patrol_enabled:
		_stop_patrol()
		velocity.x = 0.0
		anim.play("Idle")
		move_and_slide()
		return

	if not _patrolling:
		_start_patrol()

	# Вернулись в свой отрезок — дальше это обычный патруль.
	if _patrol_returning and absf(global_position.x - _patrol_anchor.x) <= patrol_range:
		_patrol_returning = false

	if _patrol_pause_remaining > 0.0:
		# На паузе моб смотрит туда же, куда шёл: разворот виден только с шагом.
		_patrol_pause_remaining = maxf(_patrol_pause_remaining - delta, 0.0)
		velocity.x = 0.0
		anim.speed_scale = 1.0
		anim.play("Idle")
		move_and_slide()
		return

	var direction: float = _patrol_direction
	_update_jump_sensors(direction)
	var unsafe_step := _lava_ahead(direction * patrol_speed * delta)
	if unsafe_step or obstacle_check.is_colliding() or not floor_check.is_colliding() or _patrol_out_of_bounds():
		# Обратная дорога перекрыта стеной или обрывом: пост переносим сюда,
		# иначе моб навсегда замирает у препятствия и никуда не ходит.
		if _patrol_returning:
			_patrol_returning = false
			_patrol_anchor = Vector2(global_position.x, _patrol_anchor.y)
		_turn_patrol()
		velocity.x = 0.0
		anim.speed_scale = 1.0
		anim.play("Idle")
		move_and_slide()
		return

	# Разворот применяем вместе с шагом, чтобы Idle на паузе не дёргался.
	_facing = direction
	anim.flip_h = _facing < 0.0
	velocity.x = direction * patrol_speed
	# Кадры Walk подгоняем под фактическую скорость, иначе ноги скользят.
	anim.speed_scale = clampf(absf(velocity.x) / maxf(walk_reference_speed, 1.0), 0.5, 2.0)
	anim.play("Walk")
	move_and_slide()


func _start_patrol() -> void:
	_patrolling = true
	_patrol_pause_remaining = patrol_pause_time
	_patrol_direction = _facing
	var offset_x: float = _patrol_anchor.x - global_position.x
	# После погони сначала возвращаемся на свой участок.
	_patrol_returning = absf(offset_x) > patrol_range
	if absf(offset_x) > face_dead_zone:
		_patrol_direction = signf(offset_x)


func _stop_patrol() -> void:
	if not _patrolling:
		return
	_patrolling = false
	_patrol_returning = false
	_patrol_pause_remaining = 0.0
	anim.speed_scale = 1.0


func _turn_patrol() -> void:
	_patrol_direction = -_patrol_direction
	_patrol_pause_remaining = patrol_pause_time


func _patrol_out_of_bounds() -> bool:
	if patrol_range <= 0.0:
		return false
	return (global_position.x - _patrol_anchor.x) * _patrol_direction >= patrol_range


func _update_facing(offset_x: float) -> void:
	# Гг может висеть ровно над головой: микроколебания offset.x не должны
	# переворачивать моба каждый кадр.
	if _turn_cooldown_remaining > 0.0 or absf(offset_x) <= face_dead_zone:
		return
	var direction: float = signf(offset_x)
	if is_equal_approx(direction, _facing):
		return
	_facing = direction
	_turn_cooldown_remaining = turn_cooldown


func _update_jump_sensors(direction: float) -> void:
	var half_size: Vector2 = _body_half_size()
	obstacle_check.position = Vector2(0.0, half_size.y - 6.0)
	obstacle_check.target_position = Vector2(direction * (half_size.x + 18.0), 0.0)
	head_check.position = Vector2(0.0, -half_size.y + 1.0)
	head_check.target_position = Vector2(0.0, -20.0)
	floor_check.position = Vector2(direction * (half_size.x + 8.0), 0.0)
	floor_check.target_position = Vector2(0.0, half_size.y + 12.0)
	var excluded: Array[RID] = _world_query_exclusions()
	for ray in [obstacle_check, head_check, floor_check, landing_check]:
		ray.collision_mask = collision_mask
		ray.clear_exceptions()
		for body_rid in excluded:
			ray.add_exception_rid(body_rid)
	obstacle_check.force_raycast_update()
	head_check.force_raycast_update()
	floor_check.force_raycast_update()


# При падении с уступа тормозим перед героем по горизонтали.
func _air_desired_velocity(delta: float) -> float:
	var remaining_x: float = _player.global_position.x - global_position.x
	var brake_margin: float = stop_distance * 0.8
	var desired_x: float = maxf(absf(remaining_x) - brake_margin, 0.0) * signf(remaining_x)
	return clampf(desired_x / maxf(delta, 0.001), -speed, speed)


func _player_half_size() -> Vector2:
	var player_shape := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_shape == null or player_shape.shape == null:
		return Vector2(7.0, 15.0)
	return player_shape.shape.get_rect().size * player_shape.global_scale.abs() * 0.5


# Сойти с уступа без прыжка можно только если под краем есть пол и он на
# уровне ног гг: иначе это прыжок в неизвестную яму.
func _can_step_off(direction: float) -> bool:
	if not _has_live_player():
		return false
	var offset: Vector2 = _player.global_position - global_position
	if offset.y <= target_height_tolerance:
		return false
	var half_size: Vector2 = _body_half_size()
	var origin: Vector2 = global_position + Vector2(direction * (half_size.x + 6.0), half_size.y - 4.0)
	var query := PhysicsRayQueryParameters2D.create(
		origin,
		origin + Vector2(0.0, step_off_max_drop),
		collision_mask,
		_world_query_exclusions()
	)
	query.hit_from_inside = true
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var normal: Vector2 = hit["normal"]
	if normal.dot(Vector2.UP) < cos(floor_max_angle):
		return false
	if _lava_below(origin):
		return false
	var landing_y: float = (hit["position"] as Vector2).y
	if landing_y <= global_position.y + half_size.y - 2.0:
		return false
	var player_feet_y: float = _player.global_position.y + _player_half_size().y
	return absf(landing_y - player_feet_y) <= step_off_landing_tolerance


func _try_start_jump(direction: float, target_above: bool) -> bool:
	_jump_plan_missing = false
	if _jump_cooldown_remaining > 0.0 or _jump_check_remaining > 0.0 or head_check.is_colliding():
		return false
	_jump_check_remaining = 0.2
	var plan: Dictionary = _find_jump_plan(direction, target_above)
	if plan.is_empty():
		_jump_plan_missing = true
		return false
	is_jumping = true
	_jump_preparing = true
	_jump_prepare_time = 0.0
	_jump_direction = direction
	velocity.x = 0.0
	_set_jump_frame(0)
	return true


# Шаг назад от препятствия: только с разгона дуга прыжка перелетает стену.
func _start_run_up(direction: float) -> bool:
	if jump_run_up_distance <= 0.0 or _lava_ahead(-direction * jump_run_up_distance):
		return false
	var origin: Vector2 = global_position + Vector2(0.0, 2.0)
	var query := PhysicsRayQueryParameters2D.create(
		origin,
		origin + Vector2(-direction * jump_run_up_distance, 0.0),
		collision_mask,
		_world_query_exclusions()
	)
	query.hit_from_inside = true
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		# Сзади тоже стена: отходить некуда.
		return false
	_run_up_remaining = jump_run_up_distance
	# Троттлинг попыток (0.2 с) иначе съест весь отход.
	_jump_check_remaining = 0.0
	return true


func _process_run_up(direction: float, target_above: bool, delta: float) -> void:
	var step: float = minf(speed * RUN_UP_SPEED_RATIO * delta, _run_up_remaining)
	_run_up_remaining = maxf(_run_up_remaining - step, 0.0)
	velocity.x = -direction * step / maxf(delta, 0.001)
	_play_ground_animation()
	var can_jump: bool = _jump_cooldown_remaining <= 0.0 and not head_check.is_colliding()
	if can_jump and not _find_jump_plan(direction, target_above).is_empty():
		_run_up_remaining = 0.0
		_try_start_jump(direction, target_above)
		return
	if _run_up_remaining > 0.0:
		return
	# Отойти не помогло: стена выше прыжка. Не дёргаемся у неё каждую секунду.
	_jump_cooldown_remaining = jump_cooldown


func _process_jump(delta: float) -> void:
	if _jump_preparing:
		velocity.x = 0.0
		if not chase or not _has_live_player() or not is_on_floor():
			_cancel_jump()
			return
		_jump_prepare_time += delta
		_set_jump_frame(0)
		if _jump_prepare_time < _frame_duration(&"Jump", 0):
			move_and_slide()
			return

		# После подготовки повторяем проверку: GG или препятствия могли переместиться.
		_update_jump_sensors(_jump_direction)
		var offset: Vector2 = _player.global_position - global_position
		var plan: Dictionary = _find_jump_plan(_jump_direction, offset.y < -target_height_tolerance)
		if head_check.is_colliding() or plan.is_empty() or offset.x * _jump_direction < -stop_distance:
			_cancel_jump()
			return
		_jump_preparing = false
		_jump_target = plan["position"]
		_jump_velocity_x = float(plan["velocity_x"])
		velocity.y = -jump_speed
		_air_phase = 0

	# Не пролетаем выбранное место приземления по горизонтали.
	var remaining_x: float = _jump_target.x - global_position.x
	velocity.x = clampf(remaining_x / maxf(delta, 0.001), -absf(_jump_velocity_x), absf(_jump_velocity_x))
	_move_in_air(delta)


func _move_in_air(delta: float) -> void:
	move_and_slide()
	if not alive or is_hurt:
		return
	if is_on_floor():
		var actor_floor: CharacterBody2D = _get_actor_floor()
		if actor_floor != null:
			_start_actor_escape(actor_floor)
			_update_air_animation(delta)
			return
		if is_jumping:
			is_jumping = false
			_jump_cooldown_remaining = jump_cooldown
		_air_phase = 0
		_play_ground_animation()
	else:
		_update_air_animation(delta)


func _get_actor_floor() -> CharacterBody2D:
	if not is_on_floor():
		return null
	for index in range(get_slide_collision_count()):
		var hit: KinematicCollision2D = get_slide_collision(index)
		var body := hit.get_collider() as CharacterBody2D
		if body != null and hit.get_normal().dot(Vector2.UP) >= cos(floor_max_angle):
			return body
	return null


func _start_actor_escape(actor: CharacterBody2D) -> void:
	if not _escaping_actor:
		_saved_platform_layers = platform_floor_layers
		var offset_x: float = global_position.x - actor.global_position.x
		_escape_direction = signf(offset_x) if not is_zero_approx(offset_x) else _jump_direction
		_cancel_jump()
		_finish_attack()
		_escaping_actor = true
	_support_actor = actor
	# Отключаем перенос моба другими персонажами как платформами.
	platform_floor_layers = 0


func _process_actor_escape(delta: float) -> void:
	if _lava_ahead(_escape_direction * maxf(speed, 60.0) * delta):
		_escape_direction *= -1.0
	velocity.x = _escape_direction * maxf(speed, 60.0)
	if _lava_ahead(velocity.x * delta):
		velocity.x = 0.0
	anim.flip_h = _escape_direction < 0.0
	move_and_slide()
	if not alive or is_hurt:
		return
	if _has_world_floor():
		_finish_actor_escape()
		_play_ground_animation()
		return
	# Если с выбранной стороны стена, сходим с головы в другую сторону.
	for index in range(get_slide_collision_count()):
		var hit: KinematicCollision2D = get_slide_collision(index)
		if not hit.get_collider() is CharacterBody2D and hit.get_normal().x * _escape_direction < -0.5:
			_escape_direction *= -1.0
			break
	_update_air_animation(delta)


func _has_world_floor() -> bool:
	if not is_on_floor():
		return false
	for index in range(get_slide_collision_count()):
		var collision: KinematicCollision2D = get_slide_collision(index)
		if not collision.get_collider() is CharacterBody2D and collision.get_normal().dot(Vector2.UP) >= cos(floor_max_angle):
			return true
	var feet: Vector2 = body_collision.global_position + Vector2.DOWN * _body_half_size().y
	var excluded: Array[RID] = _world_query_exclusions()
	if is_instance_valid(_support_actor) and not excluded.has(_support_actor.get_rid()):
		excluded.append(_support_actor.get_rid())
	var query := PhysicsRayQueryParameters2D.create(feet + Vector2.UP * 2.0, feet + Vector2.DOWN * 4.0, collision_mask, excluded)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and Vector2(hit["normal"]).dot(Vector2.UP) >= cos(floor_max_angle)


func _finish_actor_escape() -> void:
	platform_floor_layers = _saved_platform_layers
	_escaping_actor = false
	_support_actor = null
	_air_phase = 0


func _update_air_animation(delta: float) -> void:
	var phase: int = -1 if velocity.y < 0.0 else 1
	if phase != _air_phase:
		_air_phase = phase
		_air_frame_time = 0.0
	else:
		_air_frame_time += delta
	# Индексы 1–2: подъём. Индексы 3–4: падение.
	var first_frame: int = 1 if phase < 0 else 3
	var frame: int = first_frame if _air_frame_time < _frame_duration(&"Jump", first_frame) else first_frame + 1
	_set_jump_frame(frame)


func _set_jump_frame(frame: int) -> void:
	anim.animation = "Jump"
	anim.pause()
	anim.set_frame_and_progress(frame, 0.0)


func _frame_duration(animation: StringName, frame: int) -> float:
	var weight: float = anim.sprite_frames.get_frame_duration(animation, frame)
	var frames_per_second: float = anim.sprite_frames.get_animation_speed(animation)
	return weight / maxf(frames_per_second, 0.1)


func _cancel_jump() -> void:
	is_jumping = false
	_jump_preparing = false
	_jump_cooldown_remaining = jump_cooldown
	_air_phase = 0
	_run_up_remaining = 0.0


func _play_ground_animation() -> void:
	anim.speed_scale = 1.0
	anim.play("Run" if not is_zero_approx(velocity.x) else "Idle")


func _body_transform_at(point: Vector2) -> Transform2D:
	var result: Transform2D = body_collision.global_transform
	result.origin += point - global_position
	return result


func _find_jump_plan(direction: float, target_above: bool) -> Dictionary:
	var gravity: float = get_gravity().y
	if gravity <= 0.0 or jump_speed <= 0.0 or jump_horizontal_speed <= 0.0:
		return {}
	var half_size: Vector2 = _body_half_size()
	var height: float = jump_speed * jump_speed / (2.0 * gravity)
	var feet_y: float = body_collision.global_position.y + half_size.y
	var flight_limit: float = (jump_speed + sqrt(jump_speed * jump_speed + 2.0 * gravity * maxf(jump_max_drop, 0.0))) / gravity
	var max_distance: float = minf(jump_search_distance, jump_horizontal_speed * flight_limit)
	var excluded: Array[RID] = _world_query_exclusions()
	var best: Dictionary = {}
	var best_score: float = INF
	for distance in range(int(half_size.x * 2.0 + 12.0), int(max_distance) + 1, 8):
		var x: float = global_position.x + direction * float(distance)
		landing_check.global_position = Vector2(x, feet_y - height + 0.5)
		landing_check.target_position = Vector2(0.0, height + maxf(jump_max_drop, 0.0) - 0.5)
		landing_check.force_raycast_update()
		if not landing_check.is_colliding() or landing_check.get_collision_normal().dot(Vector2.UP) < cos(floor_max_angle):
			continue
		var surface: Vector2 = landing_check.get_collision_point()
		if target_above and feet_y - surface.y < target_height_tolerance:
			continue
		var landing: Vector2 = Vector2(x, surface.y - half_size.y - 0.25) - body_collision.position
		var discriminant: float = jump_speed * jump_speed + 2.0 * gravity * (landing.y - global_position.y)
		if discriminant <= 0.0:
			continue
		var flight_time: float = (jump_speed + sqrt(discriminant)) / gravity
		var horizontal_velocity: float = (landing.x - global_position.x) / flight_time
		if absf(horizontal_velocity) > jump_horizontal_speed:
			continue
		if not _landing_is_free(landing, surface, half_size.x, excluded):
			continue
		if not _jump_arc_is_clear(landing, horizontal_velocity, flight_time, gravity, excluded):
			continue
		var score: float = landing.distance_to(_player.global_position)
		if score < best_score:
			best_score = score
			best = {"position": landing, "velocity_x": horizontal_velocity}
	return best


func _landing_is_free(point: Vector2, surface: Vector2, half_width: float, excluded: Array[RID]) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_collision.shape
	query.transform = _body_transform_at(point)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = 0.05
	var space := get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false
	# Проверяем опору с обеих сторон капсулы, чтобы не выбирать край площадки.
	for side in [-1.0, 1.0]:
		var from: Vector2 = Vector2(point.x + side * half_width * 0.8, surface.y - 2.0)
		if _lava_below(from):
			return false
		var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2.DOWN * 6.0, collision_mask, excluded)
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty() or Vector2(hit["normal"]).dot(Vector2.UP) < cos(floor_max_angle):
			return false
	return true


func _jump_arc_is_clear(landing: Vector2, horizontal_velocity: float, flight_time: float, gravity: float, excluded: Array[RID]) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_collision.shape
	query.collision_mask = collision_mask
	query.exclude = excluded
	query.margin = 0.05
	var space := get_world_2d().direct_space_state
	var steps: int = maxi(int(ceil(flight_time * 60.0)), 1)
	var previous: Vector2 = global_position
	for step in range(1, steps + 1):
		var time: float = flight_time * float(step) / float(steps)
		var point: Vector2 = global_position + Vector2(horizontal_velocity * time, -jump_speed * time + 0.5 * gravity * time * time)
		if step == steps:
			point = landing
		query.transform = _body_transform_at(previous)
		query.motion = point - previous
		var fractions: PackedFloat32Array = space.cast_motion(query)
		if fractions[0] < 0.999:
			return false
		previous = point
	return true


func _is_player_body(body: Node2D) -> bool:
	return is_instance_valid(body) and body.name == "Player" and body.get("health") != null


func _has_live_player() -> bool:
	return is_instance_valid(_player) and int(_player.get("health")) > 0


func _has_clear_path_to_player() -> bool:
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		_player.global_position,
		collision_mask,
		_world_query_exclusions()
	)
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _on_detector_body_entered(body: Node2D) -> void:
	if _is_player_body(body):
		_player = body
		chase = alive
		_stop_patrol()


func _on_detector_body_exited(body: Node2D) -> void:
	if body == _player:
		chase = false


func _on_attack3_detector_body_entered(body: Node2D) -> void:
	if _is_player_body(body):
		_player = body


func take_damage(amount: int) -> void:
	take_knockback_damage(amount, 0.0)


func take_knockback_damage(amount: int, direction_x: float) -> void:
	if not alive or amount <= 0:
		return
	health = maxi(health - amount, 0)
	if health <= 0:
		death(direction_x)
		return
	_cancel_jump()
	_finish_attack()
	is_hurt = true
	velocity.x = 0.0
	anim.stop()
	anim.play("Damage")
	Sfx.play("enemy_hurt")


func death(direction_x: float = 0.0) -> void:
	if not alive:
		return
	_cancel_jump()
	_finish_attack()
	alive = false
	health = 0
	chase = false
	is_hurt = false
	velocity.x = 0.0
	_death_knockback.start(self, anim, direction_x, STANDING_HEIGHT_PIXELS)
	set_deferred(&"collision_layer", 0)
	anim.speed_scale = 1.0
	anim.stop()
	anim.play("Death")


func _on_animation_finished() -> void:
	if not alive:
		return
	if anim.animation == "Damage" and is_hurt:
		is_hurt = false
