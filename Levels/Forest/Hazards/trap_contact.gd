extends Area2D

const PlayerController = preload("res://Characters/Player/player.gd")
const HIT_INTERVAL := 1.15

@export var damage: int = 26

var _recovery := 0.0


func _physics_process(delta: float) -> void:
	_recovery = maxf(0.0, _recovery - delta)
	if _recovery > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is PlayerController and not body.is_dead:
			body.take_knockback_damage(damage, body.global_position.x - global_position.x, false)
			_recovery = HIT_INTERVAL
			return
