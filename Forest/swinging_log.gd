extends Node2D

const ARC := 0.96
const PERIOD := 2.8

@export_range(0.0, 1.0, 0.01) var phase := 0.0
@onready var pivot: Node2D = $Pivot

var _time := 0.0


func _ready() -> void:
	_time = phase * PERIOD
	pivot.rotation = ARC * sin(TAU * phase)


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, PERIOD)
	pivot.rotation = ARC * sin(TAU * _time / PERIOD)
