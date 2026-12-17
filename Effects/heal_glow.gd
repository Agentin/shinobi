extends Node2D

const LIFETIME := 1.1
const VIOLET := Color("#a56aff")
const MINT := Color("#bbffef")
const CROSS_ORIGINS := [Vector2(-15, 9), Vector2(16, 4), Vector2(-21, 14), Vector2(20, 12)]

@export var halo: Texture2D

@onready var _sprite: AnimatedSprite2D = $"../AnimatedSprite2D"
@onready var _shine: ShaderMaterial = _sprite.material

var _progress := 0.0


func _ready() -> void:
	set_process(false)


func play(_remaining_charges: int) -> void:
	_progress = 0.0
	_shine.set_shader_parameter(&"progress", _progress)
	visible = _sprite.visible
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	# При прицеливании время замедляется, но вспышка длится столько же, сколько обычно.
	_progress += delta / (LIFETIME * maxf(Engine.time_scale, 0.001))
	if _progress >= 1.0 or _sprite.animation == &"Death":
		_shine.set_shader_parameter(&"progress", 1.0)
		hide()
		set_process(false)
		return
	visible = _sprite.visible
	_shine.set_shader_parameter(&"progress", _progress)
	queue_redraw()


func _draw() -> void:
	var pulse := smoothstep(0.0, 0.08, _progress) * (1.0 - smoothstep(0.25, 0.93, _progress))
	var center := Vector2(0, lerpf(10, -14, smoothstep(0, 0.7, _progress)))
	var radius := Vector2(30, 25) * (0.7 + 0.3 * pulse)
	draw_texture_rect(halo, Rect2(center - radius, radius * 2), false, Color(VIOLET, pulse * 0.44))

	# Знаки лечения поднимаются по очереди с двух сторон от героя.
	for i in CROSS_ORIGINS.size():
		var t := (_progress - i * 0.13) / 0.61
		if t <= 0.0 or t >= 1.0:
			continue
		var origin: Vector2 = CROSS_ORIGINS[i]
		var point := (origin + Vector2(2.0 * sin(t * TAU + i), -38.0 * t)).round()
		var alpha := sin(t * PI)
		draw_texture_rect(halo, Rect2(point - Vector2(9, 9), Vector2(18, 18)), false, Color(VIOLET, alpha))
		_draw_cross(point, 2.0, Color("#603695", alpha * 0.88))
		_draw_cross(point, 1.0, Color(MINT, alpha))

	for i in 10:
		var t := (_progress - i * 0.055) / 0.5
		if t <= 0.0 or t >= 1.0:
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (9.0 + i * 7 % 16 + sin(i + t * TAU) * 2.0)
		var y := 15.0 - i * 5 % 11 - t * (26.0 + i * 7 % 19)
		var point := Vector2(x, y).round()
		var alpha := sin(t * PI)
		var length := 2.5 * alpha
		var color := Color(1.0, 0.94, 1.0, alpha)
		draw_line(point - Vector2.UP * length, point + Vector2.UP * length, color, 0.8)
		draw_line(point - Vector2.RIGHT * alpha, point + Vector2.RIGHT * alpha, color, 0.8)


func _draw_cross(point: Vector2, width: float, color: Color) -> void:
	var half_size := Vector2(width, width + 2.0)
	draw_rect(Rect2(point - half_size, half_size * 2.0), color)
	half_size = Vector2(half_size.y, half_size.x)
	draw_rect(Rect2(point - half_size, half_size * 2.0), color)
