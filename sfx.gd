extends Node

# Менеджер звуков. Клади файлы в res://Sounds/ и вызывай Sfx.play("jump").
# Если файла нет — звук просто не проиграется (без ошибок).

const SOUNDS := {
	"jump": "res://Sounds/jump.ogg",
	"swing": "res://Sounds/swing.ogg",
	"throw": "res://Sounds/throw.ogg",
	"teleport": "res://Sounds/teleport.ogg",
	"hurt": "res://Sounds/hurt.ogg",
	"run": "res://Sounds/run.ogg",
}

var _players := {}
var _run_player: AudioStreamPlayer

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
		if _run_player.stream is AudioStreamOggVorbis:
			(_run_player.stream as AudioStreamOggVorbis).loop = true
		add_child(_run_player)

func play(key: String) -> void:
	if _players.has(key):
		var p: AudioStreamPlayer = _players[key]
		if p.stream != null:
			p.play()

func start_run() -> void:
	if _run_player != null and _run_player.stream != null and not _run_player.playing:
		_run_player.play()

func stop_run() -> void:
	if _run_player != null and _run_player.playing:
		_run_player.stop()