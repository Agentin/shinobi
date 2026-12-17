@tool
extends Node2D

const INK := Color("#3d1932")
const OXBLOOD := Color("#681e2b")
const VERMILION := Color("#b3372b")
const SUNLIGHT := Color("#f78650")
const GOLD := Color("#ffd487")


func _draw() -> void:
	var grain := RandomNumberGenerator.new()
	grain.seed = 726
	_crossbar(grain)
	for side in [-1, 1]:
		_post(side, grain)
		_stone(side * 77, -25, 28, 17, grain)
		_stone(side * 77, -9, 36, 9, grain)
	_lintel(grain)
	_plaque()
	_sacred_rope()


func _box(x: int, y: int, w: int, h: int, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)


func _crossbar(grain: RandomNumberGenerator) -> void:
	_box(-108, -121, 216, 16, INK)
	_box(-107, -120, 214, 14, OXBLOOD)
	_box(-107, -120, 214, 11, VERMILION)
	_box(-106, -120, 212, 1, SUNLIGHT)
	_box(-106, -108, 212, 1, Color("#932427"))
	for i in 75:
		_box(grain.randi_range(-106, 101), grain.randi_range(-119, -110),
			grain.randi_range(1, 5), 1, Color("#62172955") if i % 4 else Color("#ff904648"))
	for x in [-68, 68]:
		_box(x - 19, -125, 38, 4, OXBLOOD)
		_box(x - 18, -124, 36, 3, VERMILION)
		_box(x - 18, -124, 36, 1, SUNLIGHT)
		_box(x - 12, -120, 24, 14, Color("#4c102377"))


func _plaque() -> void:
	_box(-12, -145, 24, 29, INK)
	_box(-11, -144, 22, 27, OXBLOOD)
	_box(-10, -143, 20, 25, Color("#d44a32"))
	_box(-9, -143, 18, 24, OXBLOOD)
	_box(-8, -142, 16, 22, Color("#97292a"))
	for x in [-7, 6]:
		for y in [-138, -123]:
			_box(x, y, 1, 1, SUNLIGHT)
	for y in range(-4, 5):
		var dx := 4 - absi(y)
		_box(-dx, -130 + y, 1, 1, SUNLIGHT)
		_box(dx, -130 + y, 1, 1, SUNLIGHT)
	_box(-1, -131, 3, 3, Color("#e0683d"))


func _post(side: int, grain: RandomNumberGenerator) -> void:
	# The inner edges face the setting sun.
	for y in range(-140, -23):
		var x := side * (67 + roundi((y + 140) * 0.087))
		_box(x - 11, y, 22, 1, INK)
		_box(x - 10, y, 20, 1, OXBLOOD)
		_box(x - 8 - side, y, 16, 1, Color("#8e2427"))
		_box(x - 6 - side * 2, y, 12, 1, VERMILION)
		_box(x - 2 - side * 4, y, 5, 1, Color("#cf4228"))
		_box(x - side * 9, y, 1, 1, Color("#dd5730"))
		if grain.randf() < 0.63:
			_box(x - side * 6, y, 1, 1, Color("#ee6b3b"))
		_box(x + grain.randi_range(-8, 8), y, 1, grain.randi_range(1, 4),
			Color("#52142755") if y % 3 else Color("#ff99604d"))
		if y < -126 or y >= -28:
			_box(x - 10, y, 20, 1, Color("#4b16277f"))
	for y in [-139, -133, -27]:
		var x := side * (67 + roundi((y + 140) * 0.087))
		_box(x - 12, y, 24, 4, INK)
		_box(x - 11, y + 1, 22, 2, Color("#8f2827"))
		_box(x - 7 - side * 3, y + 1, 14, 1, Color("#dd5937"))
		_box(x - side * 6, y + 1, 3, 1, GOLD)


func _stone(x: int, y: int, w: int, h: int, grain: RandomNumberGenerator) -> void:
	var left := x - (w >> 1)
	_box(left, y, w, h, INK)
	_box(left + 1, y + 1, w - 2, h - 2, Color("#533245"))
	_box(left + 3, y + 1, w - 6, h - 3, Color("#825064"))
	_box(x - 4 - signi(x) * 4, y + 1, 9, h - 3, Color("#a97578"))
	_box(left + 1, y + 1, w - 2, 1, Color("#e1998c"))
	for i in 32:
		_box(grain.randi_range(left + 1, left + w - 4), grain.randi_range(y + 1, y + h - 4),
			grain.randi_range(1, 3), grain.randi_range(1, 3),
			Color("#30182d66") if i % 3 else Color("#ffc29577"))
	_box(x - signi(x) * 7 - 3, y + 1, 6, 1, Color("#ffd2a3"))


func _lintel(grain: RandomNumberGenerator) -> void:
	for x in range(-131, 131):
		var t := absf(x + 0.5) / 131.0
		var y := -158 - roundi(14.0 * pow(t, 3.2))
		if absi(x) < 112:
			var top := y + 14
			var bottom := -135 - roundi(3.0 * pow(t, 3.2))
			_box(x, top, 1, bottom - top, INK)
			if absi(x) < 111:
				_box(x, top, 1, bottom - top - 1, OXBLOOD)
				_box(x, top + 2, 1, bottom - top - 5, VERMILION)
				_box(x, grain.randi_range(top + 1, bottom - 2), 1, 1, Color("#71152699"))
		if absi(x) < 123:
			_box(x, y + 6, 1, 9, INK)
			_box(x, y + 6, 1, 8, OXBLOOD)
			_box(x, y + 12, 1, 1, Color("#ab3329"))
		# Individual curved roof tiles, with a bright rim and a dark drip edge.
		_box(x, y, 1, 9, Color("#27172d"))
		if posmod(x, 9) != 0:
			_box(x, y + 1, 1, 6, Color("#4f2c48"))
			_box(x, y + 1, 1, 1, Color("#b06a74"))
			_box(x, y + 4, 1, 1, Color("#81506b"))
			if posmod(x, 9) < 4:
				_box(x, y + 1, 1, 1, Color("#ed9484"))
				_box(x, y + 5, 1, 1, Color("#33213c"))


func _sag(x: int) -> int:
	return -93 - roundi(30.0 * x * x / (78 * 78))


func _sacred_rope() -> void:
	for x in [-35, 0, 35]:
		var y := _sag(x) + 4
		_box(x, y, 1, 5, GOLD)
		for i in 4:
			var cx: int = x + (1 if i % 2 else -2)
			for j in range(-2, 3):
				var half := 3 - absi(j)
				_box(cx - half, y + 7 + i * 4 + j, half * 2 + 1, 1,
					Color("#fff4d0") if j <= 0 else Color("#ffc69e"))
	for x in [-52, -18, 18, 52]:
		var y := _sag(x) + 4
		_box(x, y, 1, 9, Color("#9b472e"))
		_box(x, y + 3, 1, 6, GOLD)
		_box(x - 1, y + 8, 3, 7, Color("#c06437"))
		_box(x - 2, y + 13, 5, 3, Color("#db8140"))
		_box(x - 1, y + 9, 1, 5, GOLD)
	for x in range(-78, 79):
		var y := _sag(x)
		var twist := posmod(x - roundi(0.35 * (y + 93)), 6)
		_box(x, y, 1, 7, OXBLOOD)
		_box(x, y + 1, 1, 5, Color("#ae5831"))
		_box(x, y + 1, 1, 3, GOLD)
		_box(x, y + twist, 1, 2, Color("#8e402b"))
		_box(x, y + twist - 1, 1, 1, Color("#ffe4a1"))
	for x in [-69, 69]:
		var y := _sag(x)
		_box(x - 3, y - 1, 6, 9, Color("#a44a27"))
		_box(x - 2, y - 1, 4, 8, Color("#df8b42"))
		_box(x - 2, y, 1, 6, GOLD)
		_box(x + 1, y - 1, 1, 6, GOLD)
