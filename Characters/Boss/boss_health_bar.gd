extends Control

const BossBody := preload("res://Characters/Mobs/patrolling_ninja.gd")
const TEXT_COLOR := Color("#fff1d2")
const INK := Color("#160f13")
const CAP_COLORS := {12: INK, 10: Color("#d3ad69"), 8: Color("#604026"), 4: Color("#ffd996")}

@export var boss: BossBody
@export var title_font: Font
@export var shade: Texture2D

var _title: String
var _maximum: int
var _current: int
var _trail: float
var _damage := 0
var _tween: Tween


func _ready() -> void:
	if not is_instance_valid(boss) or boss.health <= 0:
		hide()
		return
	_title = boss.name
	_maximum = boss.health
	_current = _maximum
	_trail = _maximum
	boss.health_changed.connect(_on_health_changed)
	boss.tree_exiting.connect(hide)


func _on_health_changed(hp: int) -> void:
	hp = clampi(hp, 0, _maximum)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var lost := _current - hp
	_current = hp
	if lost <= 0:
		_damage = 0
		_set_trail(hp)
		return

	# При серии попаданий показываем суммарный урон, не обнуляя след между ударами.
	_damage += lost
	queue_redraw()
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_interval(0.25)
	_tween.tween_method(_set_trail, _trail, float(hp), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if hp == 0:
		_tween.tween_property(self, "modulate:a", 0.0, 0.18)
		_tween.tween_callback(hide)
	else:
		_tween.tween_interval(0.45)
		_tween.tween_callback(_clear_damage)


func _set_trail(value: float) -> void:
	_trail = value
	queue_redraw()


func _clear_damage() -> void:
	_damage = 0
	queue_redraw()


func _draw() -> void:
	if _maximum <= 0:
		return
	draw_texture_rect(shade, Rect2(Vector2.ZERO, size), false)
	var width := roundf(size.x * 0.7)
	var track := Rect2(roundf((size.x - width) * 0.5), size.y - 48.0, width, 12.0)
	var baseline := track.position + Vector2(0, -12)
	_caption(_title, baseline, 25)
	if _damage > 0:
		var amount := str(_damage)
		var text_width := title_font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		_caption(amount, baseline + Vector2(width - text_width, 0), 21)

	draw_rect(track.grow(4), INK)
	draw_rect(track.grow(3), Color("#997044"))
	draw_rect(track.grow(2), Color("#39251e"))
	draw_rect(track.grow(1), Color("#110e10"))
	draw_rect(track, Color("#28171a"))
	draw_rect(Rect2(track.position, Vector2(roundf(width * _trail / _maximum), 12)), Color("#e5ae55"))
	if _current > 0:
		var fill := maxf(1, roundf(width * _current / _maximum))
		draw_rect(Rect2(track.position, Vector2(fill, 12)), Color("#800d19"))
		draw_rect(Rect2(track.position, Vector2(fill, 9)), Color("#bd1721"))
		draw_rect(Rect2(track.position, Vector2(fill, 4)), Color("#db2b27"))
		draw_rect(Rect2(track.position + Vector2.DOWN, Vector2(fill, 1)), Color("#ff6950"))
	_end_cap(Vector2(track.position.x - 5, track.get_center().y))
	_end_cap(Vector2(track.end.x + 5, track.get_center().y))


func _caption(text: String, origin: Vector2, font_size: int) -> void:
	draw_string_outline(title_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, INK)
	draw_string(title_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT_COLOR)


func _end_cap(center: Vector2) -> void:
	var diamond := PackedVector2Array([Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN])
	for radius in CAP_COLORS:
		draw_set_transform(center, 0.0, Vector2.ONE * radius)
		draw_colored_polygon(diamond, CAP_COLORS[radius])
	draw_set_transform(Vector2.ZERO)
