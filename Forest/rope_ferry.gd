extends AnimatableBody2D

const TRAVEL_DISTANCE := 364.0
const TRAVEL_TIME := 3.8
const DOCK_TIME := 1.0
const LEG_TIME := DOCK_TIME + TRAVEL_TIME
const WHEEL_RADIUS := 5.0

@onready var left_wheel: Node2D = $LeftWheel
@onready var right_wheel: Node2D = $RightWheel

var elapsed := 0.0

func _physics_process(delta: float) -> void:
	elapsed = fmod(elapsed + delta, 2.0 * LEG_TIME)
	var progress := smoothstep(DOCK_TIME, LEG_TIME, fmod(elapsed, LEG_TIME))
	if elapsed >= LEG_TIME:
		progress = 1.0 - progress
	var distance_along_cable := TRAVEL_DISTANCE * progress
	position.x = distance_along_cable
	left_wheel.rotation = distance_along_cable / WHEEL_RADIUS
	right_wheel.rotation = left_wheel.rotation
