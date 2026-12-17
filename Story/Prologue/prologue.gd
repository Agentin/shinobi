extends TextureRect

# В четвёртом кадре показываем обе части среднего ряда вместе.
const SHOTS := [
	Rect2(0, 0, 1024, 207),
	Rect2(0, 207, 1024, 535),
	Rect2(0, 742, 440, 388),
	Rect2(0, 742, 1024, 388),
	Rect2(0, 1130, 1024, 406),
]
const DURATIONS := [2.4, 3.2, 2.8, 3.4, 3.2]
const TURN_TIME := 0.65
const DISSOLVE_TIME := 1.15

@export var level: Node
@export var music: AudioStreamPlayer

@onready var _page: ShaderMaterial = material
@onready var _forest: AudioStreamPlayer = $NightForest
@onready var _forest_db := _forest.volume_db
@onready var _roar: AudioStreamPlayer = $Roar
@onready var _collapse: AudioStreamPlayer = $VillageCollapse

var _shot := 0
var _elapsed := 0.0
var _level_mode: ProcessMode
var _music_db: float


func _ready() -> void:
	# Останавливаем только игровой мир. Музыка и пролог по-прежнему реагируют на паузу.
	if level != null:
		_level_mode = level.process_mode
		level.process_mode = Node.PROCESS_MODE_DISABLED
	if music != null:
		_music_db = music.volume_db
		music.volume_db -= 12.0
	_forest.play()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_update_page()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack") or event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		if _shot < SHOTS.size() and _elapsed >= TURN_TIME:
			_advance()


func _process(delta: float) -> void:
	_elapsed += delta
	if _shot < SHOTS.size() and _elapsed >= DURATIONS[_shot]:
		_advance()
	if _shot == SHOTS.size() and _elapsed >= DISSOLVE_TIME:
		if music != null:
			music.volume_db = _music_db
		if level != null:
			level.process_mode = _level_mode
		queue_free()
		return
	_update_page()


func _advance() -> void:
	_shot += 1
	_elapsed = 0.0
	# Звук следует за кадром и при ручном перелистывании.
	if _shot == 1:
		_roar.play()
		_collapse.play()
		create_tween().tween_property(_forest, "volume_db", _forest_db - 18.0, TURN_TIME)
	elif _shot == 3:
		# Вновь видим лес, где Минато слышит отдалённый грохот.
		var cut := create_tween().set_parallel()
		cut.tween_property(_forest, "volume_db", _forest_db - 7.0, TURN_TIME)
		if music != null:
			cut.tween_property(music, "volume_db", _music_db - 5.0, TURN_TIME)
	elif _shot == SHOTS.size():
		var fade := create_tween().set_parallel()
		for sound in [_forest, _roar, _collapse]:
			fade.tween_property(sound, "volume_linear", 0.0, DISSOLVE_TIME)
		if music != null:
			fade.tween_property(music, "volume_db", _music_db, DISSOLVE_TIME)


func _update_page() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var index := mini(_shot, SHOTS.size() - 1)
	var turn := 1.0 if _shot == SHOTS.size() else smoothstep(0.0, TURN_TIME, _elapsed)
	var previous: Rect2 = SHOTS[maxi(0, index - 1)]
	var current: Rect2 = SHOTS[index]
	var center := previous.get_center().lerp(current.get_center(), turn)
	var extent := _view_size(previous).lerp(_view_size(current), turn)
	_page.set_shader_parameter(&"center", center)
	_page.set_shader_parameter(&"extent", extent)
	_page.set_shader_parameter(&"stage", index - 1.0 + turn)
	if _shot == SHOTS.size():
		_page.set_shader_parameter(&"dissolve", _elapsed / DISSOLVE_TIME)


func _view_size(shot: Rect2) -> Vector2:
	var zoom := minf(size.x * 0.96 / shot.size.x, size.y * 0.9 / shot.size.y)
	return size / zoom
