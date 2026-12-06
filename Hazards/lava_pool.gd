extends Area2D

const PLAYER := preload("res://Player/player.gd")


func _on_body_entered(body: Node2D) -> void:
	if body is PLAYER or body.is_in_group(&"enemies"):
		body.death()
