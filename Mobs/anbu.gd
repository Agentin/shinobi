extends CharacterBody2D

const KNOCKBACK := preload("res://Effects/knockback.gd")
const STANDING_HEIGHT_PIXELS := 57.0

const FIREBALL_SCENE := preload("res://Weapons/fireball.tscn")
const FIREBALL_RELEASE_FRAME := 4
const FIREBALL_TARGET_HEIGHT_FRACTION := 0.8
# Скорость отхода назад перед прыжком относительно обычной.
const RUN_UP_SPEED_RATIO := 0.6

@export var health: int = 60
@export var speed: float = 250.0
@export var attack_damage: int = 20
@export var attack_distance: float = 32.0
@export var attack_height_tolerance: float = 20.0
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
# Сцена моба подключает атаки через узлы снаряда и ближнего удара.
@onready var fireball_spawn := get_node_or_null("AnimatedSprite2D/FireballSpawn") as Marker2D
@onready var attack_area := get_node_or_null("AttackArea") as Area2D
@onready var attack_collision := get_node_or_null("AttackArea/CollisionShape2D") as CollisionShape2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var obstacle_check: RayCast2D = $JumpObstacleCheck
@onready var head_check: RayCast2D = $JumpHeadCheck
@onready var floor_check: RayCast2D = $JumpFloorCheck
@onready var landing_check: RayCast2D = $JumpLandingCheck
@onready var _attack_offset: Vector2 = attack_area.position if attack_area != null else Vector2.ZERO

var chase = false
var alive = true
var is_attacking = false
var is_hurt = false
var is_jumping = false

var _death_knockback := KNOCKBACK.new()
var _player: Node2D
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
	# Точка поста: патруль ходит вокруг неё, а не вокруг места, где моб оказался.
	_patrol_anchor = global_position
	anim.animation_finished.connect(_on_animation_finished)
	var candidate := get_node_or_null("../../Player/Player") as Node2D
	if _is_player_body(candidate):
		_player = candidate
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

	_cooldown_remaining = maxf(_cooldown_remaining - delta, 0.0)
	_fireball_cooldown_remaining = maxf(_fireball_cooldown_remaining - delta, 0.0)
	_jump_cooldown_remaining = maxf(_jump_cooldown_remaining - delta, 0.0)
	_jump_check_remaining = maxf(_jump_check_remaining - delta, 0.0)
	_turn_cooldown_remaining = maxf(_turn_cooldown_remaining - delta, 0.0)
	_update_fireball_burst(delta)

	# Получение урона прерывает подготовку и управление прыжком.
	if is_hurt:
		velocity.x = 0.0
		move_and_slide()
		return

	if _escaping_actor:
		_process_actor_escape(delta)
		return

	if _casting_fireball:
		velocity.x = 0.0
		move_and_slide()
		return

	if is_attacking:
		velocity.x = 0.0
		move_and_slide()
		_deal_attack_damage()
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
		else:
			velocity.x = 0.0
		_move_in_air(delta)
		return

	if not chase:
		_process_patrol(delta)
		return

	var offset: Vector2 = _player.global_position - global_position
	# Поворот берётся из устойчивого направления, а не из знака offset.x каждый кадр.
	anim.flip_h = _facing < 0.0
	_update_attack_area()

	var in_attack_range: bool = (
		absf(offset.x) <= attack_distance
		and absf(offset.y) <= attack_height_tolerance
	)
	if in_attack_range and _has_clear_attack_path(global_position, _player.global_position):
		velocity.x = 0.0
		if attack_area != null and attack_collision != null and _cooldown_remaining <= 0.0:
			_start_attack()
		else:
			anim.play("Idle")
	elif not _try_start_fireball(offset):
		var direction: float = _facing
		# Гг висит ровно над головой: шаг в сторону и прыжок выглядят как дрожание.
		# Если гг ниже, моб по-прежнему идёт к краю и прыгает за ним.
		var under_player: bool = (
			absf(offset.x) <= face_dead_zone
			and offset.y < -attack_height_tolerance
		)
		var target_above: bool = offset.y < -attack_height_tolerance
		_update_jump_sensors(direction)
		var blocked: bool = obstacle_check.is_colliding()
		var at_edge: bool = not floor_check.is_colliding()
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
	if obstacle_check.is_colliding() or not floor_check.is_colliding() or _patrol_out_of_bounds():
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
	_update_attack_area()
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


# Горизонтальная скорость в свободном падении: держим торможение на дистанции
# удара, иначе после схода с уступа моб проскакивает гг по инерции.
func _air_desired_velocity(delta: float) -> float:
	var remaining_x: float = _player.global_position.x - global_position.x
	var brake_margin: float = attack_distance * 0.8
	var desired_x: float = maxf(absf(remaining_x) - brake_margin, 0.0) * signf(remaining_x)
	return clampf(desired_x / maxf(delta, 0.001), -speed, speed)


func _player_half_height() -> float:
	var player_shape := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_shape == null or player_shape.shape == null:
		return 15.0
	return player_shape.shape.get_rect().size.y * 0.5 * absf(player_shape.global_scale.y)


# Сойти с уступа без прыжка можно только если под краем есть пол и он на
# уровне ног гг: иначе это прыжок в неизвестную яму.
func _can_step_off(direction: float) -> bool:
	if not _has_live_player():
		return false
	var offset: Vector2 = _player.global_position - global_position
	if offset.y <= attack_height_tolerance:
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
	var landing_y: float = (hit["position"] as Vector2).y
	if landing_y <= global_position.y + half_size.y - 2.0:
		return false
	var player_feet_y: float = _player.global_position.y + _player_half_height()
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
	if jump_run_up_distance <= 0.0:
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
		if _jump_prepare_time < _jump_frame_duration(0):
			move_and_slide()
			return

		# После подготовки повторяем проверку: GG или препятствия могли переместиться.
		_update_jump_sensors(_jump_direction)
		var offset: Vector2 = _player.global_position - global_position
		var plan: Dictionary = _find_jump_plan(_jump_direction, offset.y < -attack_height_tolerance)
		if head_check.is_colliding() or plan.is_empty() or offset.x * _jump_direction < -attack_distance:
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
		is_attacking = false
		_casting_fireball = false
		_cancel_fireball_burst()
		_cooldown_remaining = maxf(_cooldown_remaining, attack_cooldown)
		_escaping_actor = true
	_support_actor = actor
	# Персонажи не должны переносить anbu вместе с собой как платформы.
	platform_floor_layers = 0


func _process_actor_escape(delta: float) -> void:
	velocity.x = _escape_direction * maxf(speed, 60.0)
	anim.flip_h = _escape_direction < 0.0
	_update_attack_area()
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
	var frame: int = first_frame if _air_frame_time < _jump_frame_duration(first_frame) else first_frame + 1
	_set_jump_frame(frame)


func _set_jump_frame(frame: int) -> void:
	anim.animation = "Jump"
	anim.pause()
	anim.set_frame_and_progress(frame, 0.0)


func _jump_frame_duration(frame: int) -> float:
	return anim.sprite_frames.get_frame_duration("Jump", frame) / maxf(anim.sprite_frames.get_animation_speed("Jump"), 0.1)


func _cancel_jump() -> void:
	is_jumping = false
	_jump_preparing = false
	_jump_cooldown_remaining = jump_cooldown
	_air_phase = 0
	_run_up_remaining = 0.0


func _play_ground_animation() -> void:
	anim.speed_scale = 1.0
	anim.play("Run" if not is_zero_approx(velocity.x) else "Idle")


func _body_half_size() -> Vector2:
	return body_collision.shape.get_rect().size * body_collision.global_scale.abs() * 0.5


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
		if target_above and feet_y - surface.y < attack_height_tolerance:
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


func _update_attack_area() -> void:
	if attack_area == null:
		return
	attack_area.position = Vector2(-absf(_attack_offset.x) if anim.flip_h else absf(_attack_offset.x), _attack_offset.y)


func _world_query_exclusions() -> Array[RID]:
	var excluded: Array[RID] = [get_rid()]
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is CollisionObject2D:
			excluded.append(enemy.get_rid())
	if _player is CollisionObject2D and is_instance_valid(_player):
		excluded.append(_player.get_rid())
	return excluded


func _has_clear_attack_path(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, collision_mask, _world_query_exclusions())
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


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
	if not _has_clear_attack_path(origin, target):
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
	if not _has_clear_attack_path(global_position, _player.global_position):
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = attack_collision.shape
	query.transform = attack_collision.global_transform
	query.collision_mask = attack_area.collision_mask
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit["collider"] == _player:
			_attack_hit = true
			_player.call("take_damage", attack_damage)
			return


func _on_detector_body_entered(body: Node2D) -> void:
	if _is_player_body(body):
		_player = body
		chase = alive
		_stop_patrol()


func _on_detector_body_exited(body: Node2D) -> void:
	if body == _player:
		chase = false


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
	is_attacking = false
	_casting_fireball = false
	_cancel_fireball_burst()
	is_hurt = true
	_attack_hit = false
	_cooldown_remaining = attack_cooldown
	velocity.x = 0.0
	anim.stop()
	anim.play("Damage")


func death(direction_x: float = 0.0) -> void:
	if not alive:
		return
	_cancel_jump()
	alive = false
	health = 0
	chase = false
	is_attacking = false
	_casting_fireball = false
	_cancel_fireball_burst()
	is_hurt = false
	_attack_hit = true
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
	elif anim.animation == "Attack1" and is_attacking:
		is_attacking = false
		_cooldown_remaining = attack_cooldown
	elif anim.animation == "Fireball":
		# Серия ещё не достреляла: держим стойку каста до последнего снаряда.
		_casting_fireball = _burst_shots_left > 0
