@tool
extends Node2D

const TREES := preload("res://Assets/Japan/Parallax/Trees.png")
const AUTUMN_TINT := Color("#ffb448")

@export_range(0, 2) var variant: int = 0:
	set(value):
		variant = value
		queue_redraw()
@export var autumn := false:
	set(value):
		autumn = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint():
		_add_petals()


func _draw() -> void:
	var tint := AUTUMN_TINT if autumn else Color.WHITE
	if variant == 1:
		draw_texture_rect_region(TREES, Rect2(-78, -122, 156, 122), Rect2(147, 58, 125, 98), tint)
	else:
		# У зацикленного фона половины большой кроны лежат по краям текстуры.
		if variant == 2:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-0.84, 1.1))
		draw_texture_rect_region(TREES, Rect2(-80, -124, 43, 124), Rect2(310, 32, 43, 124), tint)
		draw_texture_rect_region(TREES, Rect2(-37, -124, 130, 124), Rect2(0, 32, 130, 124), tint)


func _add_petals() -> void:
	var petals := CPUParticles2D.new()
	petals.position = Vector2(0, -85)
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(54, 10)
	petals.amount = 9
	petals.lifetime = 5.0
	petals.preprocess = 4.0
	petals.fixed_fps = 15
	petals.direction = Vector2(0.4, 1.0)
	petals.spread = 30.0
	petals.gravity = Vector2(1, 1)
	petals.initial_velocity_min = 13.0
	petals.initial_velocity_max = 18.0
	petals.angular_velocity_min = 45.0
	petals.angular_velocity_max = 130.0
	petals.scale_amount_min = 1.2
	petals.scale_amount_max = 2.5
	petals.color = Color("#ffb45c") if autumn else Color("#ffcadf")
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.82, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	petals.color_ramp = fade
	add_child(petals)
