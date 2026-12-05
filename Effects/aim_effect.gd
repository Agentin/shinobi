extends CanvasLayer

# Эффект прицеливания: экран в ч/б и короткие чёрные полосы, летящие справа
# налево. Замедление и картинка живут, пока зажата E (но не дольше duration);
# сняли прицел раньше — гаснет всё сразу.

const LINE_COUNT := 14
const LINE_THICKNESS := 1.0
const LINE_MIN_SPEED := 200.0
const LINE_MAX_SPEED := 520.0
# Насколько далеко за правым краем появляется полоса после оборота.
const LINE_SPAWN_MARGIN := 120.0
const LINE_Y_JITTER := 8.0

var line_length: float = 54.0

var _shade: ColorRect
var _lines: Array[ColorRect] = []
var _line_speeds: PackedFloat32Array = PackedFloat32Array()
var _remaining: float = 0.0
var _active: bool = false
var _slowmo_active: bool = false
var _saved_time_scale: float = 1.0
var _viewport_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	layer = 2
	visible = false
	set_process(false)
	_viewport_size = get_viewport().get_visible_rect().size
	_build()
	_scatter_lines()


func _build() -> void:
	_shade = ColorRect.new()
	_shade.name = "Grayscale"
	_shade.color = Color.WHITE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.position = Vector2.ZERO
	_shade.size = _viewport_size
	var material := ShaderMaterial.new()
	material.shader = preload("res://Effects/grayscale.gdshader")
	_shade.material = material
	add_child(_shade)

	for index in range(LINE_COUNT):
		var line := ColorRect.new()
		line.name = "Line%d" % index
		line.color = Color.BLACK
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.size = Vector2(line_length, LINE_THICKNESS)
		add_child(line)
		_lines.append(line)
		_line_speeds.append(randf_range(LINE_MIN_SPEED, LINE_MAX_SPEED))


# Полосы раскидываем по всей высоте экрана, чтобы они были по всему кадру.
func _scatter_lines() -> void:
	var height: float = maxf(_viewport_size.y, 1.0)
	var width: float = maxf(_viewport_size.x, 1.0)
	for index in range(_lines.size()):
		var slot: float = (float(index) + 0.5) / float(_lines.size())
		_lines[index].position = Vector2(
			randf_range(0.0, width),
			clampf(height * slot + randf_range(-LINE_Y_JITTER, LINE_Y_JITTER), 0.0, height - LINE_THICKNESS)
		)
		_line_speeds[index] = randf_range(LINE_MIN_SPEED, LINE_MAX_SPEED)


func play(length: float, duration: float, slowmo: float) -> void:
	line_length = maxf(length, 1.0)
	_remaining = maxf(duration, 0.0)
	if not _active:
		_saved_time_scale = Engine.time_scale
		_active = true
	Engine.time_scale = clampf(slowmo, 0.01, 1.0)
	_slowmo_active = true
	for line in _lines:
		line.size.x = line_length
	_scatter_lines()
	visible = true
	set_process(true)


func _process(delta: float) -> void:
	if not _active:
		return
	# Отсчёт и полосы идут в реальном времени: замедление их не тормозит.
	var real_delta: float = delta / maxf(Engine.time_scale, 0.001)
	_refresh_layout()
	var width: float = _viewport_size.x
	for index in range(_lines.size()):
		var line := _lines[index]
		line.position.x -= _line_speeds[index] * real_delta
		if line.position.x + line_length < 0.0:
			line.position.x = width + randf_range(0.0, LINE_SPAWN_MARGIN)
	_remaining -= real_delta
	if _remaining <= 0.0:
		_finish()


func _refresh_layout() -> void:
	var current: Vector2 = get_viewport().get_visible_rect().size
	if current == _viewport_size:
		return
	_viewport_size = current
	_shade.size = current
	for line in _lines:
		line.position.y = clampf(line.position.y, 0.0, maxf(current.y - LINE_THICKNESS, 0.0))


func _finish() -> void:
	if not _active:
		return
	_active = false
	visible = false
	set_process(false)
	_restore_time_scale()


# Сняли прицел раньше срока — гасим эффект целиком: и скорость, и картинку.
# Если к этому моменту эффект уже доиграл сам, делать нечего.
func cancel() -> void:
	_finish()


func _restore_time_scale() -> void:
	if not _slowmo_active:
		return
	_slowmo_active = false
	Engine.time_scale = _saved_time_scale


func _exit_tree() -> void:
	# Смена сцены во время эффекта не должна оставить игру замедленной.
	_active = false
	_restore_time_scale()
