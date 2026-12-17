extends Node2D

# Панорама в пикселях исходного неба. На широком экране открывается больше долины.
const HEIGHT := 324.0
const MORNING := preload("res://Assets/Clouds/Clouds 4/1.png")
const SUNSET := preload("res://Assets/Clouds/Clouds 7/1.png")
const NIGHT := preload("res://Assets/Clouds/Clouds 3/1.png")
const MOON := preload("res://Assets/Clouds/Clouds 3/2.png")
const HIGH_CLOUDS := preload("res://Assets/Clouds/Clouds 5/3.png")
const CLOUD_BANK := preload("res://Assets/Clouds/Clouds 5/5.png")
const RIDGE := preload("res://Assets/Japan/Parallax/Mountain_Back.png")
const HILLS := preload("res://Assets/Japan/Parallax/Mountain_Middle.png")
const BRUSH := preload("res://Assets/Japan/Parallax/Mountain_Front.png")

const BACKGROUNDS := "res://Assets/Sengoku/backgrounds/bg_sengoku_"
const FALLS := preload(BACKGROUNDS + "far_04_01.png")
const SHRINE := preload(BACKGROUNDS + "far_04_00.png")
const FUJI := preload(BACKGROUNDS + "far_03_00.png")
const CASTLE := preload(BACKGROUNDS + "far_02_01.png")
const TEMPLE := preload(BACKGROUNDS + "mid_07_00.png")
const PAGODA := preload(BACKGROUNDS + "mid_07_01.png")
const CHERRY := preload(BACKGROUNDS + "mid_04_00.png")
const MAPLE := preload(BACKGROUNDS + "mid_04_01.png")
const PINE := preload(BACKGROUNDS + "mid_04_02.png")
const GINKGO := preload(BACKGROUNDS + "mid_04_05.png")
const HOUSES := [
	preload(BACKGROUNDS + "town_01_00.png"),
	preload(BACKGROUNDS + "town_03_00.png"),
	preload(BACKGROUNDS + "town_03_02.png"),
	preload(BACKGROUNDS + "town_01_03.png"),
]
# Центры четырёх фонарей на фасаде town_03_00.
const LANTERNS := [Vector2(30, 61), Vector2(113, 61), Vector2(19, 142), Vector2(124, 142)]

var _center: Vector2
var _half_width: float
var _rise: float
var _elapsed := 0.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		hide()
		return
	_center = camera.get_screen_center_position()
	# При подъёме старый лес просвечивает, пока герой не достиг края крон.
	modulate.a = smoothstep(9400.0, 10050.0, _center.x) * smoothstep(0.0, 200.0, 340.0 - _center.y)
	visible = modulate.a > 0.0
	if not visible:
		return
	var viewport_size := get_viewport_rect().size
	scale = Vector2.ONE * viewport_size.y / HEIGHT
	position.x = viewport_size.x * 0.5
	_half_width = position.x / scale.x
	_rise = roundf(clampf((-800.0 - _center.y) * 0.09, -62.0, 34.0))
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	var sunset := smoothstep(11800.0, 13800.0, _center.x)
	var night := smoothstep(14300.0, 16500.0, _center.x) * (1.0 - smoothstep(18900.0, 21100.0, _center.x))
	var sky := Rect2(-_half_width, 0, _half_width * 2.0, HEIGHT)
	draw_texture_rect(MORNING, sky, false)
	draw_texture_rect(SUNSET, sky, false, Color(Color.WHITE, sunset))
	draw_texture_rect(NIGHT, sky, false, Color(Color.WHITE, night))
	_draw_sun_and_moon(sunset, night)

	var haze := Color("edfcff").lerp(Color("ffe5b8"), sunset).lerp(Color("6579a4"), night)
	_band(HIGH_CLOUDS, 0.03, 0, 1.0, Color(haze, 0.7), _elapsed * 3.0)
	_band(CLOUD_BANK, 0.06, -12 + _rise * 0.4, 0.92, Color(haze, 0.58), _elapsed * 5.0)
	_landmark(FALLS, 11250, 196, 158, 0.22, Color("a4cadb"))
	_landmark(SHRINE, 14250, 196, 134, 0.22, Color("edb7ac"))
	_landmark(FUJI, 16550, 196, 174, 0.22, Color("d7e0ff").lerp(Color("879fd6"), night))
	_landmark(CASTLE, 19300, 196, 167, 0.22, Color("fcd1bc").lerp(Color("8a9dcf"), night))

	var mountain_tint := Color("88aec0").lerp(Color("d68e92"), sunset).lerp(Color("526594"), night)
	_band(RIDGE, 0.28, -12 + _rise, 1.35, mountain_tint)
	_landmark(PAGODA, 14950, 205, 119, 0.36, Color("c9a2bc"))
	_landmark(TEMPLE, 20700, 205, 139, 0.36, Color("ffdfdd"))
	_band(HIGH_CLOUDS, 0.38, 83 + _rise, 0.7, Color(haze, 0.32), _elapsed * 6.0)
	var hills_tint := Color("9ac7e8").lerp(Color("c995ce"), sunset).lerp(Color("6571b1"), night)
	_band(HILLS, 0.42, 13 + _rise, 1.3, hills_tint)

	# Ближние кроны и крыши движутся быстрее дальних ориентиров.
	var veil := Color("f4d4dc").lerp(Color("8c9cca"), night)
	_landmark(GINKGO, 12400, 247, 133, 0.56, veil)
	_landmark(MAPLE, 12850, 247, 172, 0.56, veil)
	_landmark(GINKGO, 13420, 247, 180, 0.56, veil)
	_landmark(MAPLE, 13900, 247, 143, 0.56, veil)
	_landmark(PINE, 16320, 247, 115, 0.56, veil)
	_landmark(PINE, 17160, 247, 136, 0.56, veil)
	_landmark(PINE, 17600, 247, 177, 0.56, veil)
	for i in range(13):
		_landmark(HOUSES[i % HOUSES.size()], 18000 + 143 * i, 247, 96 + (i * 31) % 52, 0.56, veil)
	_landmark(CHERRY, 20100, 247, 160, 0.56, veil)
	_landmark(CHERRY, 20920, 247, 138, 0.56, veil)
	_landmark(CHERRY, 21600, 247, 182, 0.56, veil)
	var brush_tint := Color("99a0bf").lerp(Color("53548a"), night)
	_band(BRUSH, 0.65, 37 + _rise, 1.35, brush_tint)
	var bottom := 37 + _rise + 242
	draw_rect(Rect2(-_half_width, bottom, _half_width * 2.0, HEIGHT - bottom), Color("4c6052") * brush_tint)
	# Воздушная перспектива отделяет дальний план от игровых объектов.
	draw_rect(sky, Color(haze, 0.16))
	_draw_snow()


func _draw_snow() -> void:
	var density := smoothstep(16150.0, 16450.0, _center.x) * (1.0 - smoothstep(17800.0, 18100.0, _center.x))
	if density <= 0.0:
		return
	# Для каждого хлопья начальная позиция постоянна даже при возврате в ущелье.
	var width := _half_width * 2.0
	for i in range(ceili(width / 6.0)):
		var side := 2 if i % 5 == 0 else 1
		var wind := _elapsed * (6 + i % 9) + 4.0 * sin(i + _elapsed * 1.6)
		var x := hash(Vector2i(i, 0)) % 4096 - wind - _center.x * (0.28 * side)
		var y := hash(Vector2i(i, 1)) % 4096 + _elapsed * (10 + side * 6 + i % 13) + _rise
		x = floorf(fposmod(x, width) - _half_width)
		y = floorf(fposmod(y, HEIGHT))
		draw_rect(Rect2(x, y, side, side), Color(0.84, 0.94, 1.0, 0.32 * side * density))


func _draw_sun_and_moon(sunset: float, night: float) -> void:
	var x := roundf((15800.0 - _center.x) * 0.029)
	var y := roundf(38.0 + _rise * 0.25)
	if night < 0.5:
		# Ступенчатый контур диска с шагом, равным пикселю текстуры луны.
		var sun := Color("fffada").lerp(Color("ffcd79"), sunset)
		sun.a = 1.0 - smoothstep(0.2, 0.5, night)
		var sun_y := roundf(y + 21 + 176 * night)
		for row in range(-10, 11):
			var radius := floorf(sqrt(110 - row * row))
			draw_rect(Rect2(x + 56 - radius * 2, sun_y + row * 2, radius * 4 + 2, 2), sun)
	if night > 0.5:
		var moon := Rect2(x - 76, y, 42, 42)
		draw_texture_rect_region(MOON, moon, Rect2(246, 79, 21, 21), Color(Color.WHITE, night * 2.0 - 1.0))


func _band(texture: Texture2D, speed: float, top: float, ratio: float, tint: Color, wind := 0.0) -> void:
	var size := (texture.get_size() * ratio).round()
	var scroll := floorf(_center.x * speed + wind)
	var first := floori((scroll - _half_width) / size.x)
	var last := floori((scroll + _half_width) / size.x)
	for tile in range(first, last + 1):
		var dst := Rect2(Vector2(tile * size.x - scroll, roundf(top)), size)
		# Края ближних крон разной высоты. Зеркальные копии стыкуются без ступени.
		if texture == BRUSH and tile % 2 != 0:
			dst.size.x *= -1.0
		draw_texture_rect(texture, dst, false, tint)


func _landmark(texture: Texture2D, world_x: float, base: float, height: float, speed: float, tint: Color) -> void:
	var x := (world_x - _center.x) * speed
	var width := roundf(height * texture.get_width() / texture.get_height())
	if absf(x) > _half_width + width * 0.5:
		return
	var origin := Vector2(roundf(x - width * 0.5), base + _rise - height)
	var size := Vector2(width, height)
	draw_texture_rect(texture, Rect2(origin, size), false, tint)
	if texture == HOUSES[1]:
		var ratio := size / texture.get_size()
		for lantern in LANTERNS:
			var center: Vector2 = origin + lantern * ratio
			var pulse := sin(_elapsed * 3.0 + world_x + lantern.x)
			draw_circle(center, ratio.x * (18.0 + pulse), Color("ff85322c"))
			draw_circle(center, ratio.x * 7.0, Color("ffbf63d9"))
