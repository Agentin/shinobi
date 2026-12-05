extends Control

const PlayerBody = preload("res://Player/player.gd")
const TRAIL_HOLD_TIME := 0.25
const TRAIL_CATCH_UP_TIME := 0.35

@export var player: PlayerBody

@onready var damage_trail: TextureProgressBar = $DamageTrail
@onready var current_bar: TextureProgressBar = $Current
@onready var health_label: Label = $Health

var _trail_tween: Tween


func _ready() -> void:
	if player == null:
		return
	current_bar.max_value = PlayerBody.MAX_HEALTH
	damage_trail.max_value = PlayerBody.MAX_HEALTH
	_show_health(player.health)
	damage_trail.value = current_bar.value
	player.health_changed.connect(_on_health_changed)


func _on_health_changed(health: int) -> void:
	var took_damage: bool = health < current_bar.value
	_show_health(health)
	if _trail_tween != null and _trail_tween.is_valid():
		_trail_tween.kill()
	if not took_damage:
		damage_trail.value = current_bar.value
		return

	_trail_tween = create_tween().set_ignore_time_scale(true)
	_trail_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_trail_tween.tween_interval(TRAIL_HOLD_TIME)
	_trail_tween.tween_property(damage_trail, "value", current_bar.value, TRAIL_CATCH_UP_TIME)


func _show_health(health: int) -> void:
	current_bar.value = health
	health_label.text = "%d / %d" % [int(current_bar.value), int(current_bar.max_value)]
