@tool
extends Node2D

const ARENA := Rect2(0, 0, 960, 270)
const JAPAN := "res://Assets/Japan/Parallax/"

var _sky := ShaderMaterial.new()


func _ready() -> void:
	_sky.shader = preload("res://Levels/Arena/sakura_sky.gdshader")
	_sky.set_shader_parameter("clouds", preload("res://Assets/Clouds/Clouds 7/4.png"))
	_sky.set_shader_parameter("wisps", preload("res://Assets/Clouds/Clouds 5/3.png"))
	_sky.set_shader_parameter("peak", preload(JAPAN + "Fuji.png"))
	_sky.set_shader_parameter("ridge", preload(JAPAN + "Mountain_Back.png"))
	_sky.set_shader_parameter("forest", preload(JAPAN + "Mountain_Front.png"))
	_sky.set_shader_parameter("pagoda", preload(JAPAN + "Shrine_Single.png"))
	_sky.set_shader_parameter("sakura", preload(JAPAN + "Trees.png"))
	# Keep the preview material out of the saved scene.
	RenderingServer.canvas_item_set_material(get_canvas_item(), _sky.get_rid())
	set_process(not Engine.is_editor_hint())


func _draw() -> void:
	# Allow the camera to show more of the landscape on taller or ultrawide displays.
	draw_rect(ARENA if Engine.is_editor_hint() else ARENA.grow(960), Color.WHITE)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		var offset := to_local(camera.get_screen_center_position()) - ARENA.get_center()
		_sky.set_shader_parameter("pan", offset)
