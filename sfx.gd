extends Node

# Менеджер звуков. Клади файлы в res://Sounds/ и вызывай Sfx.play("jump").
# Если файла нет — звук не проиграется (без ошибок).

const SOUNDS := {
	"jump": "res://Sounds/jump.wav",
	"swing": "res://Sounds/swing.wav",
	"throw": "res://Sounds/throw.wav",
	"teleport": "res://Sounds/teleport.wav",
	"hurt": "res://Sounds/hurt.mp3",
	"enemy_hurt": "res://Sounds/enemy_hurt.wav",
	"fireball": "res://Sounds/fireball.wav",
	"run": "res://Sounds/run.ogg",
}

# Интервал между шагами при беге (сек).
const RUN_INTERVAL := 0.4

var _players := {}
var _run_player: AudioStreamPlayer
var _running := false
var _run_timer := 0.0

func _ready() -> void:
	for key in SOUNDS:
		var path: String = SOUNDS[key]
		if ResourceLoader.exists(path):
			var p := AudioStreamPlayer.new()
			p.stream = load(path)
			add_child(p)
			_players[key] = p
	if ResourceLoader.exists(SOUNDS["run"]):
		_run_player = AudioStreamPlayer.new()
		_run_player.stream = load(SOUNDS["run"])
		add_child(_run_player)

func _process(delta: float) -> void:
	if not _running:
		return
	_run_timer -= delta
	if _run_timer <= 0.0:
		_run_timer = RUN_INTERVAL
		if _run_player != null and _run_player.stream != null:
			_run_player.play()

func play(key: String) -> void:
	if _players.has(key):
		var p: AudioStreamPlayer = _players[key]
		if p.stream != null:
			p.play()

func start_run() -> void:
	_running = true
	_run_timer = 0.0

func stop_run() -> void:
	_running = false
	if _run_player != null:
		_run_player.stop()