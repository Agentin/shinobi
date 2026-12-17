extends Node2D

const PlayerBody := preload("res://Characters/Player/player.gd")
const TobiBody := preload("res://Characters/Boss/tobi.gd")
const COURT_WIDTH := 960
const FLOOR_Y := 224
const DIALOGUE_GAP := 180.0
const TOBI_LINE := "Ты не пройдешь!\nДемон-лис должен\nуничтожить деревню"
const HERO_LINE := "Не стой у меня\nна пути!"

enum Phase { ENTRANCE, TOBI, HERO, STARTING, FIGHT, ENDING }

@onready var camera: Camera2D = $Player/Player/Camera2D
@onready var hero: PlayerBody = $Player/Player
@onready var tobi: TobiBody = $Tobi
@onready var bubble := $CanvasLayer/SpeechBubble

var _phase := Phase.ENTRANCE
var _elapsed := 0.0
var _boss_alpha: float


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	# Камера, анимации и лепестки продолжают работать, пока управление и бой выключены.
	hero.set_physics_process(false)
	tobi.set_physics_process(false)
	$CanvasLayer/HealthBar.hide()
	$CanvasLayer/BossHealthBar.hide()
	hero.anim.play(&"Idle")
	_boss_alpha = tobi.anim.self_modulate.a
	tobi.anim.self_modulate.a = 1.0
	tobi.anim.flip_h = true
	tobi.anim.play(&"Run")
	$CanvasLayer/Fade.show()
	var fade := create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_property($CanvasLayer/Fade, "modulate:a", 0.0, 0.35)
	fade.tween_callback($CanvasLayer/Fade.hide)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	match _phase:
		Phase.ENTRANCE:
			var stop_x := hero.global_position.x + DIALOGUE_GAP
			tobi.velocity.x = -minf(tobi.speed, (tobi.global_position.x - stop_x) / delta)
			tobi.velocity.y += tobi.get_gravity().y * delta
			tobi.move_and_slide()
			if tobi.global_position.x <= stop_x + 0.1:
				tobi.velocity = Vector2.ZERO
				tobi.anim.play(&"Idle")
				_phase = Phase.TOBI
				_elapsed = 0.0
				bubble.speak(tobi, TOBI_LINE)
		Phase.TOBI, Phase.HERO:
			if _elapsed >= (4.0 if _phase == Phase.TOBI else 2.4):
				_advance_dialogue()
		Phase.STARTING:
			# Даём отпустить кнопку перелистывания перед возвратом управления.
			if _elapsed >= 0.25:
				_start_fight()


func _unhandled_input(event: InputEvent) -> void:
	if _phase != Phase.TOBI and _phase != Phase.HERO:
		return
	if event.is_action_pressed(&"attack") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"jump"):
		get_viewport().set_input_as_handled()
		if _elapsed >= 0.2:
			_advance_dialogue()


func _advance_dialogue() -> void:
	_elapsed = 0.0
	if _phase == Phase.TOBI:
		_phase = Phase.HERO
		bubble.speak(hero, HERO_LINE)
	else:
		_phase = Phase.STARTING
		bubble.dismiss()


func _start_fight() -> void:
	_phase = Phase.FIGHT
	set_physics_process(false)
	set_process_unhandled_input(false)
	tobi.anim.self_modulate.a = _boss_alpha
	tobi.tree_exiting.connect(_on_tobi_exiting)
	hero.set_physics_process(true)
	tobi.set_physics_process(true)
	$CanvasLayer/HealthBar.show()
	$CanvasLayer/BossHealthBar.show()


func _on_tobi_exiting() -> void:
	# Тоби удаляется после анимации смерти и отбрасывания. Выход из арены не считается победой.
	if not tobi.is_queued_for_deletion() or tobi.alive or hero.is_dead:
		return
	_phase = Phase.ENDING
	hero._cancel_actions()
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	$CanvasLayer/HealthBar.hide()
	$CanvasLayer/BossHealthBar.hide()

	var screen: ColorRect = $CanvasLayer/Fade
	var caption: Label = $CanvasLayer/Fade/Ending
	screen.color = Color.BLACK
	screen.modulate.a = 0.0
	screen.show()
	caption.modulate.a = 0.0
	caption.show()
	var ending := create_tween().set_trans(Tween.TRANS_SINE)
	ending.tween_property(screen, "modulate:a", 1.0, 0.8)
	ending.parallel().tween_property($Music, "volume_linear", 0.0, 0.8)
	ending.tween_callback($Music.stop)
	ending.tween_property(caption, "modulate:a", 1.0, 0.6)
	ending.tween_callback(func(): process_mode = Node.PROCESS_MODE_DISABLED)


func _fit_camera() -> void:
	# Даже при смене формата окна в кадре остаётся половина двора.
	var screen := get_viewport_rect().size
	if screen.x <= 0.0:
		return
	var zoom := screen.x / (COURT_WIDTH * 0.5)
	var height := roundi(screen.y / zoom)
	camera.zoom = Vector2.ONE * zoom
	camera.limit_left = 0
	camera.limit_right = COURT_WIDTH
	camera.limit_bottom = FLOOR_Y + roundi(height * 0.17)
	camera.limit_top = mini(0, camera.limit_bottom - height)
	camera.reset_smoothing()
	camera.force_update_scroll()
