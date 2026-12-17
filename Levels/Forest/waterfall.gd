@tool
extends Node2D

const WATERFALL_SIZE := Vector2(672, 1240)
const FLOW := preload("res://Levels/Forest/waterfall.gdshader")


func _ready() -> void:
	var surface := ColorRect.new()
	surface.name = "Cascade"
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.size = WATERFALL_SIZE
	var water := ShaderMaterial.new()
	water.shader = FLOW
	water.set_shader_parameter(&"size_px", WATERFALL_SIZE)
	surface.material = water
	add_child(surface)
