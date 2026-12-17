@tool
extends Node2D

const GAP_BEGIN := 7
const GAP_END := 10

const INK := Color("#211b29")
const WOOD := Color("#684438")
const LIGHT_WOOD := Color("#ac7449")
const TWINE := Color("#d59a5e")
const HEMP := Color("#865738")
const FROST := Color("#9cb7d4")
const SNOW := Color("#e6f8ff")

# В редакторе правый берег ниже левого на один тайл.
var _deck := PackedFloat32Array([0, 8, 14, 20, 25, 29, 32, 34, 36, 36, 36, 34, 32])
var _wind := 0.0
var _time := 0.0


func update_bridge(offsets: PackedFloat32Array, wind: float, time: float) -> void:
	_deck = offsets
	_wind = wind
	_time = time
	queue_redraw()


func _draw() -> void:
	var rail := PackedVector2Array()
	var cable := PackedVector2Array()
	for i in _deck.size():
		var x := i * 16 - 96
		var y := roundf(_deck[i])
		var sag := roundf(10.0 * sin(PI * i / 12.0))
		rail.append(Vector2(x, y - 36 + sag))
		cable.append(Vector2(x, y + 11))
		if _has_tie(i):
			_box(x - 1, rail[i].y, 3, 37 - sag, INK)
			_box(x, rail[i].y, 1, 37 - sag, TWINE)
	_rope(rail, TWINE)
	_rope(cable, HEMP, true)
	for i in 12:
		if i >= GAP_BEGIN and i < GAP_END:
			continue
		# Сдвиг вдоль Y сохраняет вертикальные стыки при любом наклоне.
		var along := Vector2(1, (_deck[i + 1] - _deck[i]) / 16.0)
		draw_set_transform_matrix(Transform2D(along, Vector2.DOWN, Vector2(i * 16 - 96, _deck[i])))
		_plank(i)
	for edge in [GAP_BEGIN, GAP_END]:
		_splinters(cable[edge], 1 if edge == GAP_BEGIN else -1)
	draw_set_transform(Vector2.ZERO)
	for i in 12:
		if _has_tie(i):
			_knot(rail[i])
			_knot(cable[i] - Vector2(0, 1))
	for side in [-1, 1]:
		draw_set_transform(Vector2(side * 101, _deck[0 if side < 0 else 12]))
		_anchor(side)
	draw_set_transform(Vector2.ZERO)


func _box(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)


func _has_tie(i: int) -> bool:
	return i == GAP_END or (i % 2 == 1 and (i <= GAP_BEGIN or i > GAP_END))


func _splinters(p: Vector2, direction: int) -> void:
	draw_set_transform(p - Vector2(0, 7))
	for j in 3:
		var tip := Vector2(direction * (7 - j * 2), 1 + j * 3)
		draw_line(Vector2(0, j * 2), tip, INK, 3)
		draw_line(Vector2(0, j * 2), tip, TWINE, 1)
	var sway := sin(_time * 3.0 + direction) * 0.1 - _wind * 0.55
	draw_set_transform(p, PI / 2 - sway - direction * 0.52)
	_box(0, -4, 17, 7, INK)
	_box(1, -3, 15, 5, WOOD)
	_box(4, -3, 16, 1, LIGHT_WOOD)
	_box(12, 0, 6, 1, TWINE)


func _rope(anchors: PackedVector2Array, tint: Color, loose := false) -> void:
	var points := PackedVector2Array()
	for i in 12:
		for j in 4:
			var p := anchors[i].lerp(anchors[i + 1], j * 0.25)
			if loose and i >= GAP_BEGIN and i < GAP_END:
				var t := inverse_lerp(GAP_BEGIN, GAP_END, i + j * 0.25)
				p.y += 72 * t * (1 - t)
			points.append(p)
	points.append(anchors[-1])
	draw_polyline(points, INK, 5)
	draw_polyline(points, HEMP, 3)
	draw_polyline(points, tint, 2)
	for p in points:
		_box(p.x, roundf(p.y) - 1, 2, 1, Color("#f0bd7d"))
		_box(p.x + 2, roundf(p.y), 1, 1, INK)


func _knot(p: Vector2) -> void:
	_box(p.x - 3, p.y - 3, 7, 7, INK)
	_box(p.x - 2, p.y - 2, 5, 5, HEMP)
	for j in [-2, 0, 2]:
		_box(p.x + j, p.y - 2, 1, 4, TWINE)
	_box(p.x - 2, p.y, 5, 1, Color("#ffcf83"))


func _plank(i: int) -> void:
	_box(0, 0, 16, 11, INK)
	_box(1, 1, 15, 9, WOOD)
	_box(1, 3, 14, 5, LIGHT_WOOD if i % 3 else Color("#99623e"))
	_box(3 + i % 5, 6, 6, 1, HEMP)
	_box(1, 8, 9, 1, Color("#533330"))
	for x in [2, 12]:
		_box(x, 5, 2, 2, INK)
		_box(x, 5, 1, 1, FROST)
	_box(0, 0, 16, 3, FROST)
	_box(1, 0, 15, 2, SNOW)
	_box(1 + i * 7 % 9, 2, 6, 1, SNOW)
	_box(i * 3 % 10, 3, 4, 1, FROST)


func _anchor(side: int) -> void:
	var toe := Vector2(-side * 2, 29)
	var brace := Vector2(-side * 20, 11 - 2 * side)
	draw_line(toe, brace, INK, 6)
	draw_line(toe, brace, WOOD, 4)
	draw_line(toe, brace, LIGHT_WOOD, 1)
	_box(-5, -49, 10, 84, INK)
	_box(-4, -48, 8, 82, WOOD)
	_box(-3, -48, 2, 81, LIGHT_WOOD)
	_box(2, -48, 1, 82, Color("#482e30"))
	for y in [-7, 21]:
		_box(-6, y, 12, 9, INK)
		_box(-5, y + 1, 10, 6, Color("#454459"))
		_box(-5, y + 1, 10, 1, Color("#8f98ab"))
		_box(-1, y + 3, 2, 2, TWINE)
	for y in [-38, -35, 9, 12]:
		_box(-6, y, 12, 3, INK)
		_box(-5, y, 10, 2, HEMP)
		_box(-4, y, 7, 1, TWINE)
	_box(-6, -50, 12, 3, FROST)
	_box(-5, -51, 10, 3, SNOW)
	_box(-3, -52, 5, 1, SNOW)
	_ribbon(side)


func _ribbon(side: int) -> void:
	# В штиль лента свисает, при порыве вытягивается влево.
	var width := roundi(14 + 21 * _wind)
	for j in width:
		var t := float(j) / width
		var ripple := sin(t * 8.0 - _time * (3 + 10 * _wind) + side)
		var y := -46 + roundi(t * (17 - 19 * _wind + ripple * (2 + 3 * _wind)))
		var x := -4 - j
		var notch := maxi(0, j - width + 4)
		var red := Color("#da3334") if ripple > -0.5 else Color("#b22138")
		_box(x, y, 1, 5 - notch, Color("#58172a"))
		_box(x, y + 1, 1, 4 - notch, red)
		_box(x, y + 5 + notch, 1, 5 - notch, Color("#58172a"))
		_box(x, y + 5 + notch, 1, 4 - notch, red)
		_box(x, y + 1, 1, 1, Color("#ff7b51"))
	_box(-6, -46, 12, 6, Color("#9e2331"))
	_box(-6, -46, 12, 2, Color("#ff6640"))
	_box(-4, -44, 5, 2, Color("#e9ad51"))
