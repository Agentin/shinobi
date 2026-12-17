extends Area2D

const PlayerBody = preload("res://Characters/Player/player.gd")
const TEMPLE := preload("res://Levels/Arena/sakura_temple.tscn")


func _ready() -> void:
	# Смену сцены выполняем после обработки физических столкновений.
	body_entered.connect(_enter_temple, CONNECT_DEFERRED)


func _enter_temple(body: Node2D) -> void:
	if not body is PlayerBody or body.is_dead or body.health <= 0:
		return

	var temple := TEMPLE.instantiate()
	var hero: PlayerBody = temple.get_node("Player/Player")
	hero.health = body.health
	hero.heal_charges = body.heal_charges
	hero.test_immortality = body.test_immortality
	var result := get_tree().change_scene_to_node(temple)
	if result != OK:
		temple.free()
		push_error("Не удалось войти в Храм сакуры: " + error_string(result))
