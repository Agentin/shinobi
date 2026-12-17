@tool
extends StaticBody2D

## The top of the one-way collider is also the top of the deck.
@export var material_sheet: Texture2D:
	set(value):
		material_sheet = value
		queue_redraw()
## Transparent pixels above the walking surface at the rendered scale.
@export_range(0, 6) var surface_inset := 0:
	set(value):
		surface_inset = value
		queue_redraw()
@export var handrail := false:
	set(value):
		handrail = value
		queue_redraw()
@export_enum("None:0", "Left:-1", "Right:1") var jump_wall := 0:
	set(value):
		jump_wall = value
		queue_redraw()


func _draw() -> void:
	var collider := get_node_or_null("Deck") as CollisionShape2D
	if not collider or not collider.shape is RectangleShape2D or not material_sheet:
		return
	var width: float = collider.shape.size.x
	var left := -width * 0.5
	var count := roundi(width / 24)
	# Sengoku uses columns 0, 1 and 4 for the hanging platforms. The two
	# extra ground variants between the centre and right cap can be empty.
	if handrail:
		_draw_rail(left + 5, width - 10)
	for i in count:
		var tile := 1
		if i == 0:
			tile = 0
		elif i == count - 1:
			tile = 4
		draw_texture_rect_region(material_sheet, Rect2(left + i * 24, -surface_inset, 24, 26),
				Rect2(tile * 32, 64, 32, 64))
	if jump_wall != 0:
		_draw_wall_marker(jump_wall * (width * 0.5 - 14))


func _draw_rail(start: float, span: float) -> void:
	var sections := maxi(1, roundi(span / 110))
	var step := span / sections
	for i in sections + 1:
		var x := roundf(start + step * i)
		draw_rect(Rect2(x - 3, -28, 6, 30), Color("33252a"))
		draw_rect(Rect2(x - 2, -27, 3, 27), Color("875038"))
		draw_rect(Rect2(x - 3, -28, 6, 3), Color("deb674"))
		for y in [-23, -20]:
			draw_rect(Rect2(x - 4, y, 8, 2), Color("c2975e"))
		if i == sections:
			break
		var rope := PackedVector2Array()
		for j in 13:
			var t := j / 12.0
			rope.append(Vector2(roundf(x + t * step), roundf(-21 + 32 * t * (1 - t))))
		draw_polyline(rope, Color("3a2627"), 3.0)
		draw_polyline(rope, Color("dea867"), 1.0)


func _draw_wall_marker(x: float) -> void:
	# A pennant hangs below the landing, against the side to bounce from.
	draw_set_transform(Vector2(x, 21))
	draw_rect(Rect2(-10, 0, 20, 43), Color("4c2224"))
	draw_rect(Rect2(-8, 0, 16, 41), Color("b13026"))
	draw_rect(Rect2(-11, 3, 22, 3), Color("eab965"))
	draw_rect(Rect2(-9, 36, 18, 2), Color("eab965"))
	for y in [10, 20]:
		for i in 7:
			draw_rect(Rect2(-i - 1, y + i, 2, 4), Color("ffeb96"))
			draw_rect(Rect2(i - 1, y + i, 2, 4), Color("ffeb96"))
