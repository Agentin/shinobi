extends Node

# Менеджер звуков. Клади файлы в res://Audio/Sounds/ и вызывай Sfx.play("jump").
# Если файла нет — звук не проиграется (без ошибок).

const SOUNDS := {
	"jump": "res://Audio/Sounds/jump.wav",
	"swing": "res://Audio/Sounds/swing.wav",
	"guard": "res://Audio/Sounds/guard.wav",
	"throw": "res://Audio/Sounds/throw.wav",
	"teleport": "res://Audio/Sounds/teleport.wav",
	"hurt": "res://Audio/Sounds/hurt.mp3",
	"enemy_hurt": "res://Audio/Sounds/enemy_hurt.wav",
	"fireball": "res://Audio/Sounds/fireball.wav",
	"run": "res://Audio/Sounds/run.ogg",
	"ice_crack": "res://Audio/Sounds/ice_crack.wav",
	"ice_break": "res://Audio/Sounds/ice_break.wav",
	"bridge_creak": "res://Audio/Sounds/bridge_creak.wav",
}

# Интервал между шагами при беге (сек).
const RUN_INTERVAL := 0.4

var _players := {}
var _run_timer := Timer.new()

func _ready() -> void:
	for key in SOUNDS:
		var path: String = SOUNDS[key]
		if ResourceLoader.exists(path):
			var p := AudioStreamPlayer.new()
			p.stream = load(path)
			add_child(p)
			_players[key] = p

	_run_timer.wait_time = RUN_INTERVAL
	_run_timer.timeout.connect(play.bind("run"))
	add_child(_run_timer)

func play(key: String) -> void:
	if _players.has(key):
		var p: AudioStreamPlayer = _players[key]
		if p.stream != null:
			p.play()

func start_run() -> void:
	if not _run_timer.is_stopped():
		return
	play("run")
	_run_timer.start()

func stop_run() -> void:
	if _run_timer.is_stopped():
		return
	_run_timer.stop()
	if _players.has("run"):
		_players["run"].stop()
