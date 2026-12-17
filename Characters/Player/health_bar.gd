extends Control

const PlayerBody = preload("res://Characters/Player/player.gd")
const TRAIL_HOLD_TIME := 0.25
const TRAIL_CATCH_UP_TIME := 0.35

@export var player: PlayerBody

@onready var damage_trail: TextureProgressBar = $DamageTrail
@onready var current_bar: TextureProgressBar = $Current
@onready var health_label: Label = $Health
@onready var heal_orb: ColorRect = $HealOrb
@onready var charge_label: Label = $HealOrb/Charges

var _trail_tween: Tween
var _orb_tween: Tween


func _ready() -> void:
	if player == null:
		return
	current_bar.max_value = PlayerBody.MAX_HEALTH
	damage_trail.max_value = PlayerBody.MAX_HEALTH
	_show_health(player.health)
	damage_trail.value = current_bar.value
	charge_label.text = str(player.heal_charges)
	player.health_changed.connect(_on_health_changed)
	player.heal_used.connect(_on_heal_used)


func _on_heal_used(remaining_charges: int) -> void:
	charge_label.text = str(remaining_charges)
	if _orb_tween != null and _orb_tween.is_valid():
		_orb_tween.kill()
	_orb_tween = create_tween().set_ignore_time_scale(true)
	_orb_tween.tween_property(heal_orb, "scale", Vector2.ONE * 1.15, 0.08)
	_orb_tween.tween_property(heal_orb, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE)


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
