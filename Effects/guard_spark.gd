extends Node2D

const LIFETIME := 0.14
const RAYS := [Vector2(7, -11), Vector2(10, -3), Vector2(6, 6), Vector2(-4, 8), Vector2(-4, -5)]

var _age := 0.0


func _ready() -> void:
	hide()
	set_process(false)


func play(direction: float) -> void:
	_age = 0.0
	position = Vector2(2.0 + direction * 9.0, -6.0)
	scale.x = direction
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		hide()
		set_process(false)
	else:
		queue_redraw()


func _draw() -> void:
	var progress := _age / LIFETIME
	var color := Color("#fff9d6").lerp(Color("#ff963a"), progress)
	if progress < 0.35:
		draw_rect(Rect2(-2, -2, 4, 4), Color("#fff8c2"))
	for ray: Vector2 in RAYS:
		draw_line((ray * progress).round(), (ray * (0.4 + progress * 0.6)).round(), color, 1.0)
