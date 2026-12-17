extends "res://Levels/Forest/Hazards/trap_contact.gd"

enum Kind { WIND, ICE, STORM }

const PERIODS := [3.2, 3.6, 3.0]
const ACTIVE_TIMES := [0.94, 0.72, 1.05]
const WARNING_TIME := 0.75
const ICE_FALL_TIME := 0.42
const INK := Color("#231d30")
const BRASS := Color("#b9763d")
const GOLD := Color("#ffce73")
const FROST := Color("#94e8ff")
const JADE := Color("#78ffda")
const SPARK := Color("#efc0ff")

@export var kind := Kind.WIND
@export_range(0.0, 1.0, 0.01) var phase := 0.0

@onready var _hitbox: CollisionShape2D = $CollisionShape2D
@onready var _effect: Sprite2D = $Effect

var _clock := 0.0
var _charge := 0.0


func _ready() -> void:
	_clock = phase * PERIODS[kind]
	_update_cycle()


func _physics_process(delta: float) -> void:
	_clock = fmod(_clock + delta, PERIODS[kind])
	_update_cycle()
	if _charge == 1.0:
		super._physics_process(delta)
	else:
		# Урон проходит один раз за вспышку, даже если гг остался на месте.
		_recovery = 0.0


func _update_cycle() -> void:
	# Сначала безопасная пауза, затем предупреждение и активная фаза.
	var elapsed: float = _clock - (PERIODS[kind] - ACTIVE_TIMES[kind])
	var previous_charge := _charge
	_charge = clampf(1.0 + elapsed / WARNING_TIME, 0.0, 1.0)
	_effect.visible = elapsed >= 0.0
	if _charge == 0.0 and previous_charge == 0.0:
		return

	match kind:
		Kind.WIND:
			# Небольшой вихрь у решётки предваряет выброс.
			_effect.visible = _charge > 0.0
			_set_frame(0 if elapsed < 0.0 else 1 + int(elapsed * 12.0) % 7)
		Kind.ICE:
			var fall := clampf(elapsed / ICE_FALL_TIME, 0.0, 1.0)
			_hitbox.position.y = roundf(lerpf(-91.0, -19.0, fall * fall))
			_effect.visible = elapsed >= ICE_FALL_TIME
			if _effect.visible:
				_set_frame(1 + int((elapsed - ICE_FALL_TIME) * 16.0))
		Kind.STORM:
			if _effect.visible:
				_set_frame(1 + int(elapsed * 18.0) % 4)
				_effect.flip_h = int(elapsed * 12.0) % 2 == 1
	queue_redraw()


func _set_frame(index: int) -> void:
	# В каждом кадре Sengoku 256×256. Обрезаем прозрачные поля и края атласа.
	var region := _effect.region_rect
	region.position.x = 56 + index * 256
	_effect.region_rect = region


func _draw() -> void:
	match kind:
		Kind.WIND:
			_draw_vent()
		Kind.ICE:
			_draw_icefall()
		Kind.STORM:
			_draw_posts()


func _draw_vent() -> void:
	draw_rect(Rect2(-21, -5, 42, 7), INK)
	draw_rect(Rect2(-19, -6, 38, 5), BRASS)
	draw_rect(Rect2(-18, -5, 36, 1), GOLD)
	for x in range(-15, 16, 5):
		draw_rect(Rect2(x - 2, -5, 4, 5), INK)
		draw_rect(Rect2(x - 1, -4, 2, 3), Color("#337379").lerp(JADE, _charge))
	if _charge > 0.0:
		for i in range(9):
			var rise := fposmod(_clock * 1.6 + float(i) / 9.0, 1.0)
			var x := roundf(17.0 * sin(rise * TAU + i))
			var y := roundf(-6.0 - rise * _charge * 65.0)
			draw_rect(Rect2(x, y, 3, 1), JADE)


func _draw_icefall() -> void:
	for side in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(13 * side, 1), Vector2(19 * side, -7), Vector2(22 * side, 1)
		]), Color("#3987b7"))
		draw_line(Vector2(14 * side, 0), Vector2(19 * side, -6), FROST, 2.0)
	if _charge <= 0.0:
		return
	var width := roundf(_charge * 17.0)
	draw_rect(Rect2(-width, -2, width * 2.0, 2), FROST)
	if _effect.visible:
		return
	# Ледяные осколки растут над меткой, затем падают вместе с зоной попадания.
	for i in range(-1, 2):
		var height := maxf(1.0, roundf((42.0 - absf(i) * 11.0) * _charge))
		var top := Vector2(i * 11, _hitbox.position.y - 21.0)
		var shard := Rect2(top - Vector2(8, 0), Vector2(16, height))
		draw_texture_rect_region(_effect.texture, shard, Rect2(112, 1, 32, 87), FROST)
	for i in range(6):
		var y := roundf(fposmod(_clock * 80.0 + i * 19.0, 106.0))
		draw_rect(Rect2((i * 13) % 31 - 15, -110.0 + y, 1, 4), FROST)


func _draw_posts() -> void:
	for side in [-1, 1]:
		var x: int = side * 44
		draw_rect(Rect2(x - 7, -5, 14, 6), INK)
		draw_rect(Rect2(x - 5, -14, 10, 12), INK)
		draw_rect(Rect2(x - 3, -12, 6, 9), Color("#594261"))
		draw_rect(Rect2(x - 6, -4, 12, 2), BRASS)
		draw_rect(Rect2(x - 7, -13, 14, 2), GOLD)
		draw_circle(Vector2(x, -17), 6, INK)
		draw_circle(Vector2(x, -17), 4, Color("#8d53c1").lerp(SPARK, _charge))
		draw_rect(Rect2(x - 2, -20, 2, 2), Color.WHITE)
		if _charge > 0.0:
			for i in range(4):
				var t := fposmod(_clock * 2.0 + i * 0.25, 1.0)
				var spark_x := roundf(x * (1.0 - t * _charge))
				var spark_y := roundf(-16.0 + 5.0 * sin(t * TAU + i))
				draw_rect(Rect2(spark_x, spark_y, 3, 2), SPARK)
