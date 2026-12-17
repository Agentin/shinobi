extends StaticBody2D

const PlayerBody = preload("res://Characters/Player/player.gd")
const BridgeArt = preload("res://Levels/Forest/Snow/snow_bridge_art.gd")
const PLANKS := 12
const PLANK_WIDTH := 16.0
const HALF_SPAN := PLANKS * PLANK_WIDTH * 0.5
const RIGHT_BANK := 32.0
const PERIOD := 5.0
const WARNING := 1.0
const GUST_DURATION := 1.2
const WIND_SPEED := 220.0

@onready var _deck: BridgeArt = $Deck
@onready var _wind: AudioStreamPlayer2D = $Wind

var _player: PlayerBody
var _normal_snap := 0.0
var _planks: Array[CollisionShape2D] = []
var _heights := PackedFloat32Array()
# При непрерывном беге первый порыв приходится на середину моста.
var _time := 2.2
var _load := 0.0
var _creak_cooldown := 0.0


func _ready() -> void:
	_heights.resize(PLANKS + 1)
	_planks.resize(PLANKS)
	for i in PLANKS:
		if i >= BridgeArt.GAP_BEGIN and i < BridgeArt.GAP_END:
			continue
		var plank := CollisionShape2D.new()
		plank.shape = RectangleShape2D.new()
		plank.one_way_collision = true
		add_child(plank)
		_planks[i] = plank
	_update_deck(0.0)
	set_physics_process(false)


func _on_approach(body: Node2D) -> void:
	if body is PlayerBody:
		_player = body
		_normal_snap = _player.floor_snap_length
		_wind.play()
		set_physics_process(true)


func _on_leave(body: Node2D) -> void:
	if body == _player:
		_player.floor_snap_length = _normal_snap
		_player = null
		_wind.stop()
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	_time += delta
	# Сначала усиливаются звук, снег и движение флажков, затем сам ветер.
	var t := fmod(_time, PERIOD) - (PERIOD - GUST_DURATION)
	var fade := 1.0 - smoothstep(GUST_DURATION - 0.35, GUST_DURATION, t)
	var storm := smoothstep(-WARNING, 0.12, t) * fade
	var gust := smoothstep(0.0, 0.22, t) * fade
	_wind.volume_db = lerpf(-25.0, -9.0, storm)
	$Blizzard.advance(delta, storm)

	var pos := to_local(_player.global_position)
	# Берега и нижняя тропа укрыты от порыва.
	var exposure := 1.0 - smoothstep(HALF_SPAN - 18.0, HALF_SPAN, absf(pos.x))
	exposure *= 1.0 - smoothstep(26.0, 56.0, pos.y)
	_player.wind_velocity_x = -WIND_SPEED * gust * exposure

	# За кадр бега спуск настила может превысить стандартную привязку к полу.
	# При привязке без удара движок не добавляет контакт в slide_collisions.
	var over_deck := absf(pos.x) <= HALF_SPAN and pos.y < 38.0
	_player.floor_snap_length = maxf(_normal_snap, 4.0) if over_deck else _normal_snap
	var on_bridge := over_deck and _player.is_on_floor()
	_creak_cooldown -= delta
	if on_bridge and _creak_cooldown <= 0.0:
		Sfx.play("bridge_creak")
		_creak_cooldown = 1.6
	_load = move_toward(_load, float(on_bridge), delta * 4.0)
	_update_deck(storm)


func _update_deck(storm: float) -> void:
	# Точки настила общие для отрисовки и коллизий. Оба конца закреплены.
	var sway := sin(_time * 4.2) * (0.65 + 2.8 * storm)
	for i in PLANKS + 1:
		var u := float(i) / PLANKS
		_heights[i] = RIGHT_BANK * u + 4.0 * u * (1.0 - u) * (15.0 + 4.0 * _load + sway)
	for i in PLANKS:
		var plank := _planks[i]
		if not plank:
			continue
		var start := Vector2(i * PLANK_WIDTH - HALF_SPAN, _heights[i])
		var span := Vector2(PLANK_WIDTH, _heights[i + 1] - _heights[i])
		var shape := plank.shape as RectangleShape2D
		shape.size = Vector2(span.length() + 0.1, 8)
		plank.rotation = span.angle()
		plank.position = start + span * 0.5 + Vector2.DOWN.rotated(plank.rotation) * 4.0
	_deck.update_bridge(_heights, storm, _time)
