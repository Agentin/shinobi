extends "res://Characters/Mobs/patrolling_ninja.gd"

const PLAYER_BODY := preload("res://Characters/Player/player.gd")
const FIREBALL := preload("res://Weapons/fireball.gd")
const PRISON_SCENE := preload("res://Characters/Boss/amaterasu_prison.tscn")
const ATTACK_COMBO := &"AttackCombo"
const ATTACK_COMBO_AIR := &"AttackComboAir"
const STRONG_ATTACK := &"StrongAttack"
const AMATERASU_PRISON := &"AmaterasuPrison"
const PRISON_HAND := Vector2(30, -5) # Ладонь на последнем кадре относительно центра спрайта.
const STRONG_DASH_TIME := 0.2
const CHARGED_ATTACKS := [STRONG_ATTACK, AMATERASU_PRISON]
const CHARGE_FLASH_INTERVAL := 0.2
const INTANGIBLE_ALPHA := 0.65
const LUNGE_TIME := 0.12
const AIR_INTERCEPT_TIME := 0.3
const AIR_FINISHER_TIME := 0.6 # Время до удара на снижении в AttackComboAir.
const GUARD_LIMIT := 5.0
const RETREAT_TIME := 0.5
const MELEE_CHAIN_WINDOW := 0.8
const QUICK_RETREAT_TIME := 0.3
const QUICK_CHARGE_TIME := 0.5
const QUICK_DAMAGE_SCALE := 0.6

## На арене Тоби преследует эту цель с начала боя независимо от расстояния.
@export var arena_target: PLAYER_BODY

@export_group("Attack Combo")
@export var strike_damage := 8
@export var finisher_damage := 14
@export_range(0.0, 80.0, 1.0, "suffix:px") var strike_lunge := 28.0
@export_range(0.0, 80.0, 1.0, "suffix:px") var finisher_lunge := 44.0
@export_range(0.0, 5.0, 0.05) var combo_cooldown := 1.15

@export_group("Attack Combo Air")
@export_range(0.0, 300.0, 1.0, "suffix:px") var air_attack_range := 160.0

@export_group("Strong Attack")
@export var strong_damage := 30
@export_range(0.0, 200.0, 1.0, "suffix:px") var strong_lunge := 100.0

@export_group("Amaterasu Prison")
@export var prison_damage := 40
@export_range(0.0, 360.0, 1.0, "suffix:px") var prison_min_distance := 165.0
@export_range(0.0, 360.0, 1.0, "suffix:px") var prison_max_distance := 220.0
@export_range(0.0, 15.0, 0.1, "suffix:s") var prison_cooldown := 5.0

@onready var _attack_area: Area2D = $AttackArea
@onready var _hitbox: CollisionShape2D = $AttackArea/CollisionShape2D
@onready var _sprite_material: ShaderMaterial = $AnimatedSprite2D.material

var is_attacking := false
var _cooldown_remaining := 0.0
var _prison_cooldown_remaining := 0.0
var _prison_shot: FIREBALL
var _guard_elapsed := 0.0
var _melee_streak := 0
var _melee_time_left := 0.0
var _quick_counter := false
var _charge_elapsed := 0.0
var _strike := 0
var _strike_hit := false
var _lunge_end_x := 0.0
var _contact_distance := 0.0


func _init() -> void:
	speed = 290.0
	_stop_distance = 22.0
	_target_height_tolerance = 16.0


func _ready() -> void:
	super()
	_set_vulnerable(false)
	if arena_target != null:
		$Detector.monitoring = false
		patrol_enabled = false
		_player = arena_target
		_on_target_health_changed(arena_target.health)
		arena_target.health_changed.connect(_on_target_health_changed)
	_bind_player(_player)


func _on_detector_body_entered(body: Node2D) -> void:
	super(body)
	if body == _player:
		_bind_player(body)


func _bind_player(body: Node2D) -> void:
	if body is PLAYER_BODY:
		add_collision_exception_with(body)
		_contact_distance = _body_half_size().x + body._body_half_size().x
		if not body.melee_attack_started.is_connected(_on_melee_attack_started):
			body.melee_attack_started.connect(_on_melee_attack_started)


func _on_melee_attack_started() -> void:
	# Считаем начатые взмахи, в том числе прошедшие сквозь неосязаемого Тоби.
	if alive and chase:
		_melee_streak += 1
		_melee_time_left = MELEE_CHAIN_WINDOW


func _set_vulnerable(enabled: bool) -> void:
	# Слой тела видят меч, кунай и телепорт. Маска пола и стен остаётся включённой.
	set_collision_layer_value(1, enabled)
	anim.self_modulate.a = 1.0 if enabled or not alive else INTANGIBLE_ALPHA


func take_knockback_damage(amount: int, direction_x: float) -> void:
	# Список пересечений Area2D может ещё содержать Тоби после закрытия окна.
	if get_collision_layer_value(1):
		super(amount, direction_x)


func _on_target_health_changed(hp: int) -> void:
	chase = alive and hp > 0


func _handle_target(offset: Vector2) -> bool:
	# Если ГГ остановился внутри Тоби, отходим сами, не выталкивая игрока.
	if absf(offset.x) < _contact_distance - safe_margin and absf(offset.y) <= _target_height_tolerance:
		if is_zero_approx((_player as PLAYER_BODY).velocity.x):
			var away := -_facing if is_zero_approx(offset.x) else -signf(offset.x)
			if test_move(global_transform, Vector2(away * _contact_distance, 0.0)):
				away = -away
			velocity.x = 0.0 if _lava_ahead(away * _contact_distance) else away * speed
			_play_ground_animation()
			return true

	if _can_cast_prison(offset):
		velocity.x = 0.0
		_start_attack(AMATERASU_PRISON)
		return true

	# После отбрасывания не забегаем прямо под падающего героя.
	var waiting := _cooldown_remaining > 0.0 and absf(offset.x) <= _stop_distance
	if not waiting and not _target_in_reach(offset):
		return false
	velocity.x = 0.0
	if waiting or offset.x * _facing <= 0.0:
		anim.play(&"Idle")
		return true
	_start_attack(ATTACK_COMBO)
	return true


func _start_attack(animation: StringName) -> void:
	is_attacking = true
	_strike = 0
	anim.speed_scale = 1.0
	anim.stop()
	anim.play(animation)
	_set_vulnerable(animation == ATTACK_COMBO or animation == ATTACK_COMBO_AIR or animation in CHARGED_ATTACKS)
	if animation in CHARGED_ATTACKS:
		anim.pause()
		_charge_elapsed = 0.0
		_sprite_material.set_shader_parameter(&"flash_white", true)


func _process_action(delta: float) -> bool:
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	_prison_cooldown_remaining = maxf(0.0, _prison_cooldown_remaining - delta)
	_check_retreat(delta)
	# До первого удара Тоби ещё может сменить наземный замах на перехват.
	if not is_attacking or (anim.animation == ATTACK_COMBO and _strike == 0):
		_try_start_air_combo()
	if not is_attacking:
		return false
	if not _has_live_player():
		_interrupt_action()
		return false
	if anim.animation == &"Jump":
		_process_jump(delta)
		if is_attacking and not is_jumping:
			velocity.x = 0.0
			_update_facing(_player.global_position.x - global_position.x)
			_face(_facing)
			# Выбираем один раз при приземлении для обоих вариантов отскока.
			_start_attack(AMATERASU_PRISON if randf() < 0.5 else STRONG_ATTACK)
		return true
	if anim.animation == ATTACK_COMBO_AIR:
		_process_air_combo(delta)
		return true
	if not is_on_floor():
		_interrupt_action()
		return false
	if anim.animation in CHARGED_ATTACKS and anim.frame == 0 and _process_charge(delta):
		return true
	if anim.animation == STRONG_ATTACK:
		_process_strong_attack(delta)
		return true
	if anim.animation == AMATERASU_PRISON:
		_process_prison()
		return true

	# До конца серии сохраняем направление замаха. ГГ может уйти за спину.
	match anim.frame:
		2, 3:
			_process_strike(1, Vector2(13, 0), delta)
		6, 7:
			_process_strike(2, Vector2(9, -7), delta)
		13, 14:
			_process_strike(3, Vector2(14, -2), delta)
		_:
			velocity.x = 0.0
			move_and_slide()
	return true


func _check_retreat(delta: float) -> void:
	var target := _player as PLAYER_BODY
	if not chase or not is_instance_valid(target):
		_guard_elapsed = 0.0
		_melee_streak = 0
		return
	# Попадания по блоку перезапускают анимацию Guard, но не саму стойку.
	_guard_elapsed = _guard_elapsed + delta if target.is_guarding else 0.0
	_melee_time_left = maxf(_melee_time_left - delta, 0.0)
	if (_melee_time_left <= 0.0 or target.is_guarding or target.is_hurt or target.is_bound()
			or target.is_aiming or target.is_throwing or target.is_teleport_combo):
		_melee_streak = 0
	var quick := _melee_streak >= 3
	if not quick and (_guard_elapsed <= GUARD_LIMIT or is_equal_approx(_guard_elapsed, GUARD_LIMIT)):
		return
	if (is_hurt and not quick) or is_jumping or _escaping_actor or not is_on_floor():
		return
	if is_attacking and anim.animation != ATTACK_COMBO:
		return
	var offset := target.global_position - global_position
	# С одной точки приземления до героя должны доставать оба удара.
	var distance := minf(jump_horizontal_speed * RETREAT_TIME, strong_lunge - absf(offset.x))
	if distance <= 0.0 or absf(offset.y) > _target_height_tolerance:
		return
	if not _has_clear_path(global_position, target.global_position):
		return

	_guard_elapsed = 0.0
	_melee_streak = 0
	_quick_counter = quick
	is_hurt = false
	_facing = signf(offset.x) if not is_zero_approx(offset.x) else _facing
	_face(_facing)
	_start_attack(&"Jump")
	is_jumping = true
	_jump_preparing = false
	_jump_target = global_position - Vector2(_facing * distance, 0.0)
	var duration := QUICK_RETREAT_TIME if quick else RETREAT_TIME
	_jump_velocity_x = distance / duration
	velocity.y = -get_gravity().y * duration * 0.5


func _can_cast_prison(offset: Vector2) -> bool:
	if _cooldown_remaining > 0.0 or _prison_cooldown_remaining > 0.0:
		return false
	var distance := offset.length()
	if distance < prison_min_distance or distance > prison_max_distance:
		return false
	# Если до вершины прыжка успеваем сблизиться, оставляем воздушный перехват.
	var target := _player as CharacterBody2D
	if target != null and target.velocity.y < 0.0:
		var rise_time := -target.velocity.y / maxf(target.get_gravity().y, 1.0)
		var closing_speed := speed - target.velocity.x * signf(offset.x)
		if absf(offset.x) - closing_speed * rise_time <= air_attack_range:
			return false
	return _has_clear_path(global_position, _player.global_position)


func _process_prison() -> void:
	velocity.x = 0.0
	move_and_slide()
	if _strike == 0:
		if anim.frame < anim.sprite_frames.get_frame_count(AMATERASU_PRISON) - 1:
			return
		_strike = 1
		anim.pause()
		_release_prison()
	# Попадание завершает стойку сразу, пока взрыв ещё проигрывается.
	if not is_instance_valid(_prison_shot) or not _prison_shot.is_in_flight():
		_interrupt_action()
		anim.play(&"Idle")


func _release_prison() -> void:
	# Целимся один раз при выпуске, чтобы от шара можно было увернуться.
	var target := _player.global_position
	if absf(target.x - global_position.x) > face_dead_zone:
		_facing = signf(target.x - global_position.x)
		_face(_facing)
	var origin := anim.to_global(Vector2(PRISON_HAND.x * _facing, PRISON_HAND.y))
	# У стены для отскока может не хватить места. Не выпускаем шар за спиной ГГ.
	var gap := (target.x - global_position.x) * _facing
	if gap > 0.0 and absf(target.y - origin.y) <= _target_height_tolerance and (target.x - origin.x) * _facing < 1.0:
		origin.x = target.x - _facing
	if not _has_clear_path(global_position, origin):
		return
	_prison_shot = PRISON_SCENE.instantiate()
	_prison_shot.player = _player
	_prison_shot.damage = _counter_damage(prison_damage)
	_prison_shot.direction = origin.direction_to(target)
	_prison_shot.position = get_parent().to_local(origin)
	get_parent().add_child(_prison_shot)
	Sfx.play("fireball")


func _counter_damage(base_damage: int) -> int:
	return roundi(base_damage * QUICK_DAMAGE_SCALE) if _quick_counter else base_damage


func _process_charge(delta: float) -> bool:
	# После трёх взмахов ЛКМ обе контратаки имеют одинаковую короткую подготовку.
	var frames := anim.sprite_frames
	var charge_time := QUICK_CHARGE_TIME
	if not _quick_counter:
		charge_time = frames.get_frame_duration(anim.animation, 0) / frames.get_animation_speed(anim.animation)
	_charge_elapsed += delta
	if _charge_elapsed < charge_time and not is_equal_approx(_charge_elapsed, charge_time):
		var white := floori((_charge_elapsed + 0.000001) / CHARGE_FLASH_INTERVAL) % 2 == 0
		_sprite_material.set_shader_parameter(&"flash_white", white)
		velocity.x = 0.0
		move_and_slide()
		return true
	_sprite_material.set_shader_parameter(&"flash_white", false)
	_set_vulnerable(false)
	# Быстрый фаербол выпускаем сразу по окончании мигания.
	var release_frame := 1
	if _quick_counter and anim.animation == AMATERASU_PRISON:
		release_frame = frames.get_frame_count(AMATERASU_PRISON) - 1
	anim.set_frame_and_progress(release_frame, 0.0)
	anim.play()
	return false


func _process_strong_attack(delta: float) -> void:
	if _strike == 0:
		_lunge_end_x = global_position.x + _facing * strong_lunge
		_begin_strike(1, Vector2(14, -2))

	_move_lunge(strong_lunge / STRONG_DASH_TIME, delta)
	_try_hit()


func _try_start_air_combo() -> void:
	if not chase or is_hurt or _escaping_actor or _cooldown_remaining > 0.0 or not _has_live_player():
		return
	var target := _player as CharacterBody2D
	if target == null:
		return
	var offset := target.global_position - global_position
	if absf(offset.x) > air_attack_range:
		return
	var launch_velocity := velocity.y
	if is_on_floor():
		if _jump_cooldown_remaining > 0.0:
			return
		if target.is_on_floor():
			if not _can_catch_runner(offset, target.velocity.x):
				return
			launch_velocity = -jump_speed * 0.8
		else:
			if offset.y >= 0.0:
				return
			# Гравитация одинакова, поэтому для перехвата достаточно разницы скоростей.
			var intercept_speed := target.velocity.y + offset.y / AIR_INTERCEPT_TIME
			launch_velocity = clampf(intercept_speed, -jump_speed, -jump_speed * 0.6)
		_update_jump_sensors(_facing)
		if head_check.is_colliding():
			return
	elif not is_jumping or _jump_preparing:
		return
	if not _has_clear_path(global_position, target.global_position):
		return

	if not is_zero_approx(offset.x):
		_facing = signf(offset.x)
	_face(_facing)
	velocity.y = launch_velocity
	_jump_preparing = false
	is_jumping = true
	_start_attack(ATTACK_COMBO_AIR)


func _can_catch_runner(offset: Vector2, target_speed_x: float) -> bool:
	if is_attacking or absf(offset.y) > _target_height_tolerance or absf(offset.x) <= _stop_distance:
		return false
	var away_speed := target_speed_x * signf(offset.x)
	var gap_at_kick := absf(offset.x) - (speed - away_speed) * AIR_FINISHER_TIME
	return away_speed > 0.0 and gap_at_kick <= _stop_distance


func _process_air_combo(delta: float) -> void:
	# Гравитацию уже применил patrolling_ninja. В полёте не разворачиваемся.
	velocity.x = _facing * maxf(0.0, _air_desired_velocity(delta) * _facing)
	if _lava_ahead(velocity.x * delta):
		velocity.x = 0.0
	move_and_slide()
	if is_on_floor():
		_interrupt_action()
		_play_ground_animation()
		return
	match anim.frame:
		1, 2:
			_begin_strike(1, Vector2(12, -3))
		5, 6:
			_begin_strike(2, Vector2(14, -4))
		8, 9:
			_begin_strike(3, Vector2(10, 4))
		_:
			return
	_try_hit()


func _begin_strike(number: int, center: Vector2) -> void:
	if number == _strike:
		return
	_strike = number
	_strike_hit = false
	_attack_area.position = Vector2(center.x * _facing, center.y)
	Sfx.play("swing")


func _process_strike(number: int, center: Vector2, delta: float) -> void:
	var distance := finisher_lunge if number == 3 else strike_lunge
	if number != _strike:
		_begin_strike(number, center)
		_lunge_end_x = global_position.x + _facing * distance
	_move_lunge(distance / LUNGE_TIME, delta)
	_try_hit()


func _move_lunge(lunge_speed: float, delta: float) -> void:
	# При контакте с ГГ продолжаем выпад вслед за ним, пока активен удар.
	var remaining := maxf(0.0, (_lunge_end_x - global_position.x) * _facing)
	var offset := _player.global_position - global_position
	var gap := offset.x * _facing
	if _strike_hit and anim.animation == STRONG_ATTACK:
		# У стены оставляем место для приземления, не подныривая под героя.
		remaining = clampf(gap - _stop_distance, 0.0, remaining)
	elif anim.animation == ATTACK_COMBO and gap > 0.0:
		remaining = minf(remaining, _combo_room(offset))
	var step := _facing * minf(remaining, lunge_speed * delta)
	velocity.x = 0.0 if _lava_ahead(step) else step / delta
	move_and_slide()


func _combo_room(offset: Vector2) -> float:
	# При блоке останавливаем выпад перед ГГ. Сам ГГ может пройти сквозь Тоби.
	var gap := offset.x * _facing
	var target := _player as CharacterBody2D
	if _strike_hit and target.is_on_wall():
		return maxf(0.0, gap - _contact_distance)
	# При подбрасывании учитываем скругления капсул обоих персонажей.
	var straight := _body_half_size().y + _player_half_height() - _contact_distance
	var dy := maxf(0.0, absf(offset.y) - straight)
	if dy >= _contact_distance:
		return INF
	return maxf(0.0, gap - sqrt(_contact_distance * _contact_distance - dy * dy))


func _try_hit() -> void:
	if _strike_hit or (_player.global_position.x - global_position.x) * _facing <= 0.0:
		return
	if not _has_clear_path(global_position, _player.global_position):
		return

	# Проверяем текущую позу сразу, не дожидаясь обновления Area2D на следующем такте.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _hitbox.shape
	query.transform = _hitbox.global_transform
	query.collision_mask = _attack_area.collision_mask
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit["collider"] != _player:
			continue
		_strike_hit = true
		if anim.animation == STRONG_ATTACK:
			_player.call("take_knockback_damage", _counter_damage(strong_damage), _facing, false)
		elif _strike == 3:
			_player.call("take_knockback_damage", finisher_damage, _facing)
		else:
			_player.call("take_damage", strike_damage, _facing, strike_lunge, anim.animation == ATTACK_COMBO_AIR)
		return


func _interrupt_action() -> void:
	if is_attacking:
		_set_vulnerable(false)
		if anim.animation in CHARGED_ATTACKS:
			_sprite_material.set_shader_parameter(&"flash_white", false)
		if anim.animation == AMATERASU_PRISON:
			_prison_shot = null
			_prison_cooldown_remaining = prison_cooldown
		if is_jumping:
			_cancel_jump()
		_quick_counter = false
		is_attacking = false
		velocity.x = 0.0
		_cooldown_remaining = combo_cooldown


func _on_animation_finished() -> void:
	super()
	if anim.animation == ATTACK_COMBO or anim.animation == ATTACK_COMBO_AIR or anim.animation == STRONG_ATTACK:
		_interrupt_action()
