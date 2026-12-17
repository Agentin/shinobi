extends Control

const INK := Color("#211328")
const PAPER := Color("#fffaf0")
const SHADOW := Color("#42152cc2")
const RIM := Color("#e6b694")
const EMPHASIS := Color("#9e2834")

@export var lettering: Font
@export var opening_speaker: Node2D
@export_multiline var opening_line := ""

var _speaker: Node2D
var _side := -1.0
var _lines: PackedStringArray
var _widths := PackedFloat32Array()
var _radius: Vector2
var _emphasis_line: int
var _pop: Tween
var _scale := 1.0


func _ready() -> void:
	if opening_speaker != null and not opening_line.is_empty():
		speak(opening_speaker, opening_line)
		_pop.tween_interval(2.6)
		_pop.tween_callback(dismiss)


func speak(speaker: Node2D, line: String) -> void:
	_speaker = speaker
	# Не переворачиваем облако, когда герой пробегает через центр кадра.
	_side = 1.0 if speaker.get_global_transform_with_canvas().origin.x > size.x * 0.5 else -1.0
	_lines = line.split("\n")
	_radius = Vector2(206, 90) if _lines.size() == 3 else Vector2(164, 71)
	_emphasis_line = 0 if _lines.size() == 3 else 1
	_widths.resize(_lines.size())
	for i in _lines.size():
		_widths[i] = lettering.get_string_size(_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(i)).x
		_radius.x = maxf(_radius.x, _widths[i] * 0.5 + 54.0)
	if _pop:
		_pop.kill()
	show()
	modulate.a = 1.0
	_scale = 0.65
	_pop = create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop.tween_property(self, "_scale", 1.0, 0.2)


func dismiss() -> void:
	_pop.kill()
	_pop = create_tween().set_ignore_time_scale(true)
	_pop.tween_property(self, "modulate:a", 0.0, 0.14)
	_pop.tween_callback(hide)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_speaker):
		return
	# Рисуем в координатах интерфейса. Кончик хвоста следует за головой даже при сдвиге камеры.
	var pose := _speaker.get_global_transform_with_canvas()
	var side := _side
	var tip := pose * Vector2(-4.0 * side, -22.0)
	var unit := minf(size.x / 1152.0, size.y / 648.0)
	var radius := _radius
	var center := Vector2(-58 * side, -radius.y - 54)
	# В прыжке уменьшаем облако и сдвигаем его в сторону от полосы здоровья.
	var fit := (tip.y - 36.0) / (radius.y - center.y)
	var zoom := minf(unit * _scale, fit)
	if zoom <= 0.0:
		return
	center.x -= side * radius.x * (unit * _scale - zoom)
	draw_set_transform(tip.round(), 0.0, Vector2.ONE * zoom)
	var outline := _balloon(center, radius, side)
	var shade := Transform2D(0.0, Vector2(4, 7))
	draw_colored_polygon(shade * outline, SHADOW)
	draw_colored_polygon(outline, PAPER)
	# Полутон вдоль края, как на печатной странице.
	for row in 3:
		for i in 16 - 4 * row:
			var angle := 0.13 + (i + row * 1.5) * 0.057
			var dot := center + _rim_point(angle, radius - Vector2.ONE * (10 + 5 * row), side)
			draw_circle(dot, 1.65 - row * 0.42, RIM, true, -1.0, true)
	outline.append(outline[0])
	draw_polyline(outline, INK, 4.5, true)
	_draw_accents(center, radius, -side)
	_draw_text(center)


# Хвост и облако образуют единый непрерывный контур.
func _balloon(center: Vector2, radius: Vector2, side: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 97:
		var angle := lerpf(1.63, TAU + 1.37, i / 96.0)
		points.append(center + _rim_point(angle, radius, side))
	points.append(Vector2(-12 * side, -30))
	points.append(Vector2.ZERO)
	points.append(Vector2(-43 * side, -24))
	return points


func _rim_point(angle: float, radius: Vector2, side: float) -> Vector2:
	var x := cos(angle)
	var y := sin(angle)
	return Vector2(side * signf(x) * pow(absf(x), 0.82), signf(y) * pow(absf(y), 0.83)) * radius


func _draw_accents(center: Vector2, radius: Vector2, side: float) -> void:
	for i in 3:
		var a := -0.89 + 0.22 * i
		var base := center + _rim_point(a, radius, side)
		var ray := Vector2(side * cos(a), sin(a))
		var across := ray.orthogonal() * 3.2
		var end := base + ray * (40 if i == 1 else 28)
		var start := base + ray * 10
		draw_colored_polygon(PackedVector2Array([start - across, start + across, end]), INK)


func _font_size(index: int) -> int:
	return 30 if index == _emphasis_line else 24


func _draw_text(center: Vector2) -> void:
	var y := center.y - 18.0 * (_lines.size() - 1)
	for i in _lines.size():
		var color := EMPHASIS if i == _emphasis_line else INK
		var font_size := _font_size(i)
		var baseline := y + (lettering.get_ascent(font_size) - lettering.get_descent(font_size)) * 0.5
		var origin := Vector2(center.x - _widths[i] * 0.5, baseline).round()
		draw_string(lettering, origin, _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		y += 36.0
