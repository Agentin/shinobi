@tool
extends Node2D

const LANTERN := preload("res://Assets/Sengoku/fx/jp_bgan_lantern_frames/jp_bgan_lantern_00.png")

@export_range(2, 10) var lamp_count := 5:
	set(value):
		lamp_count = value
		queue_redraw()


func _draw() -> void:
	var span := (lamp_count + 1) * 40
	for x in [0, span]:
		draw_rect(Rect2(x - 3, -115, 6, 115), Color("36202a"))
		draw_rect(Rect2(x - 2, -113, 2, 113), Color("91533a"))
		for y in [-112, -104, -12]:
			draw_rect(Rect2(x - 4, y, 8, 3), Color("cd9353"))
	var cord := PackedVector2Array()
	for i in lamp_count + 2:
		var t := float(i) / float(lamp_count + 1)
		var hook := Vector2(i * 40, -107 + roundf(80 * t * (1.0 - t)))
		cord.append(hook)
		if i == 0 or i == lamp_count + 1:
			continue
		var center := hook + Vector2(0, 15)
		draw_line(hook, center, Color("38202e"), 2.0)
		for r in [24, 19, 15, 11]:
			draw_circle(center, r, Color(1.0, 0.5, 0.12, 0.055))
		draw_texture_rect(LANTERN, Rect2(center - Vector2(7, 11), Vector2(14, 23)), false)
		draw_rect(Rect2(center.x - 4, center.y - 6, 2, 10), Color("ffb76d"))
		draw_rect(Rect2(center.x - 1, center.y + 11, 2, 5), Color("f2bc61"))
	draw_polyline(cord, Color("442531"), 2.0)
