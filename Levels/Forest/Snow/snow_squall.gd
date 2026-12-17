extends Node2D

var _drift := 0.0
var _time := 0.0
var _storm := 0.0


func advance(delta: float, storm: float) -> void:
	_storm = storm
	_time += delta
	_drift += (20.0 + 375.0 * storm) * delta
	queue_redraw()


func _draw() -> void:
	# Снег летит справа налево. Под настилом порыв постепенно стихает.
	for i in 360:
		var depth := 0.6 + (i % 9) * 0.09
		var x := fposmod(hash(i) % 4096 - _drift * depth, 480.0) - 240.0
		var y := fposmod(hash(i + 253) % 4096 + _time * depth * 32.0, 260.0) - 175.0
		var veil := (1.0 - smoothstep(112.0, 235.0, absf(x))) * (1.0 - smoothstep(18.0, 77.0, y))
		var opacity := veil * (0.15 + 0.50 * _storm) * depth
		var start := Vector2(x, y + sin(_time * 3.5 + i) * 3.0).round()
		var tail := Vector2(roundf(depth * (1.0 + (i % 9) * _storm)), -1)
		draw_line(start, start + tail, Color(0.81, 0.94, 1, opacity), 2 if i % 10 == 0 else 1)
	# Низовая позёмка идёт над досками, не заслоняя край пролома.
	if _storm > 0.1:
		for i in 48:
			var x := fposmod(hash(i) % 512 - _drift, 280.0) - 140.0
			var y := (x + 96.0) / 6.0 + sin(x * 0.045 + _time * 6.0) * 3.0 - i % 17
			var opacity := 0.38 * _storm * (1.0 - smoothstep(85.0, 140.0, absf(x)))
			draw_rect(Rect2(roundf(x), roundf(y), 2 + i % 3, 1), Color(0.92, 0.98, 1, opacity))
