extends Area2D

const PlayerBody = preload("res://Characters/Player/player.gd")
const RING := Vector2(0, -33.2)
const GOLD := Color("#ffc354")

var _elapsed := 0.0


func _ready() -> void:
	set_process(false)


func _on_body_entered(body: Node2D) -> void:
	if not body is PlayerBody or body.is_dead or body.health <= 0:
		return
	body.checkpoint = self
	set_deferred("monitoring", false)
	$Kunai.self_modulate = Color(1.5, 1.28, 0.85)
	set_process(true)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	if not is_processing():
		return
	var pulse := 1.0 + 0.1 * sin(_elapsed * 4.0)
	for radius in range(16, 3, -2):
		draw_circle(RING, radius * pulse, Color(GOLD, 0.09))
	draw_circle(RING, 3.6, GOLD)
	draw_circle(RING, 2.2 * pulse, Color("#fff9c6"))
	if _elapsed < 0.6:
		var t := _elapsed / 0.6
		draw_arc(RING, 6 + 17 * t, 0.0, TAU, 36, Color(GOLD, 1.0 - t), 1.4)
	for i in 6:
		var rise := fposmod(_elapsed * 0.6 + i / 6.0, 1.0)
		var offset := Vector2(sin(i * 2.6 + rise * 2.0) * 9.0, 4.0 - rise * 22.0)
		draw_rect(Rect2((RING + offset).round(), Vector2.ONE * 1.4), Color(GOLD, sin(PI * rise)))
