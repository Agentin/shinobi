@tool
extends Node2D

const PACK := "res://Assets/Sengoku/"
const SAKURA := preload(PACK + "backgrounds/bg_sengoku_mid_04_00.png")
const STONE := preload(PACK + "terrain/tilesets/tr_sengoku_set_temple_tileset.png")
const LANTERN := preload(PACK + "fx/jp_bgan_lantern_rack_frames/jp_bgan_lantern_rack_00.png")
const ROCK := preload("res://Assets/OakWoods/decorations/rock_3.png")


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1924
	_garden(rng)
	draw_set_transform(Vector2(960, 0), 0.0, Vector2(-1, 1))
	_garden(rng)
	draw_set_transform(Vector2.ZERO)
	_paving(rng)


func _garden(rng: RandomNumberGenerator) -> void:
	# Низкие ветки за стволом и нависающая над двором крона.
	draw_texture_rect(SAKURA, Rect2(-72, 96, 201, 164), false, Color("#ce83ae"))
	draw_texture_rect(SAKURA, Rect2(-122, -62, 360, 289), false, Color("#ff93b9"))
	# Группы мелких цветов на освещённых концах ветвей.
	for center in [Vector2(12, 16), Vector2(156, 9), Vector2(214, 55),
			Vector2(183, 83), Vector2(119, 41), Vector2(143, 102), Vector2(47, 57)]:
		_blossom_cluster(rng, center, 18)
	draw_texture_rect(SAKURA, Rect2(42, 198, 112, 90), false, Color("#ee7e9f"))
	draw_texture_rect(SAKURA, Rect2(-63, 183, 132, 108), false, Color("#f275a5"))
	_blossom_cluster(rng, Vector2(32, 201), 13)
	_blossom_cluster(rng, Vector2(130, 216), 12)
	draw_texture(ROCK, Vector2(4, 207), Color("#d1a3bf"))
	_lantern()
	for i in 72:
		var x := rng.randi_range(0, 172)
		var y := 223 - rng.randi_range(0, 12) * (1.0 - x / 172.0)
		draw_rect(Rect2(x, roundf(y), rng.randi_range(1, 3), 2), Color("#fc96ac"))


func _blossom_cluster(rng: RandomNumberGenerator, center: Vector2, radius: int) -> void:
	for i in 16:
		var point := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, radius)
		point = point.round()
		draw_rect(Rect2(point, Vector2(3, 3)), Color("#ed507c"))
		draw_rect(Rect2(point - Vector2(1, 0), Vector2(4, 2)), Color("#ffafbd"))
		draw_rect(Rect2(point - Vector2(0, 1), Vector2(2, 2)), Color("#ffdfcf"))


func _lantern() -> void:
	draw_texture_rect_region(LANTERN, Rect2(71, 144, 38, 80), Rect2(0, 14, 114, 254), Color("#efb7c8"))
	for x in [81, 93]:
		draw_rect(Rect2(x, 169, 8, 8), Color("#ef762e"))
		draw_rect(Rect2(x + 1, 170, 6, 7), Color("#ffbf42"))
		draw_rect(Rect2(x + 2, 172, 4, 4), Color("#fffbc0"))
	for radius in range(32, 4, -2):
		draw_circle(Vector2(91, 173), radius, Color(1.0, 0.54, 0.15, 0.045))
	for x in [81, 93]:
		draw_rect(Rect2(x + 2, 171, 4, 5), Color("#fffbc0"))


func _paving(rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(0, 224, 960, 960), Color("#281c32"))
	for row in 4:
		var x := -20 if row % 2 == 1 else 0
		while x < 960:
			var width := rng.randi_range(32, 49)
			var light := 1.0 - absf(x + width * 0.5 - 480) / 480.0
			var tint := Color("#856579").lerp(Color("#b07878"), light) * (1.0 - row * 0.18)
			tint.a = 1.0
			var dest := Rect2(x, 224 + row * 17, width, 17)
			var source := Rect2(32 * rng.randi_range(1, 3), 28, 32, 32)
			if row == 0:
				tint = Color(1.26, 0.89, 0.99).lerp(Color(1.60, 1.08, 0.96), light)
				tint = tint.darkened(rng.randf_range(0.0, 0.12))
				source = Rect2(32 * rng.randi_range(1, 3), 0, 32, 28)
				draw_rect(Rect2(x, 224, width, 5), Color("#ffceab"))
			draw_texture_rect_region(STONE, dest, source, tint)
			if row == 0:
				draw_rect(Rect2(x + 1, 224, width - 2, 2), Color("#ffebc5"))
				draw_rect(Rect2(x + 2, 229, width - 4, 1), Color("#ffcdac"))
			for i in 8:
				var chip := Vector2(x + rng.randi_range(1, width - 4), dest.end.y - rng.randi_range(2, 9))
				draw_rect(Rect2(chip, Vector2(2, 2)), Color("#34193436"))
				draw_rect(Rect2(chip + Vector2.DOWN, Vector2(2, 1)), Color("#ffbf9d35"))
			x += width
	for i in 95:
		var x := rng.randi_range(0, 959)
		var y := rng.randi_range(224, 228)
		draw_rect(Rect2(x, y, rng.randi_range(1, 4), 1), Color("#d57b82"))
