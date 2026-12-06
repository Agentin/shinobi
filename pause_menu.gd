extends CanvasLayer

# Меню паузы — автозагрузка. Esc открывает/закрывает на любой сцене.
# UI создаётся в коде, чтобы не зависеть от загрузки сцены.

const TEX_NORMAL := preload("res://Tiles/Sengoku_Pixel_Pack/ui/ui_sengoku_button_01_vermilion_a_normal.png")
const TEX_HOVER := preload("res://Tiles/Sengoku_Pixel_Pack/ui/ui_sengoku_button_01_vermilion_a_hover.png")
const TEX_PRESSED := preload("res://Tiles/Sengoku_Pixel_Pack/ui/ui_sengoku_button_01_vermilion_a_pressed.png")

var root: Control
var resume_btn: Button
var restart_btn: Button
var mainmenu_btn: Button
var quit_btn: Button

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	root.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _build_ui() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.05, 0.08, 1.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.offset_left = -172.5
	vbox.offset_top = -135.0
	vbox.offset_right = 172.5
	vbox.offset_bottom = 135.0
	vbox.add_theme_constant_override("separation", 16)
	root.add_child(vbox)

	resume_btn = _make_button("Продолжить", _on_resume)
	restart_btn = _make_button("Заново", _on_restart)
	mainmenu_btn = _make_button("В главное меню", _on_main_menu)
	quit_btn = _make_button("Выход", _on_quit)

	vbox.add_child(resume_btn)
	vbox.add_child(restart_btn)
	vbox.add_child(mainmenu_btn)
	vbox.add_child(quit_btn)

func _make_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 32)
	btn.add_theme_stylebox_override("normal", _make_box(TEX_NORMAL))
	btn.add_theme_stylebox_override("hover", _make_box(TEX_HOVER))
	btn.add_theme_stylebox_override("pressed", _make_box(TEX_PRESSED))
	btn.add_theme_color_override("font_color", Color("#fff2d0"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#e0c890"))
	btn.pressed.connect(callback)
	return btn

func _make_box(tex: Texture2D) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.texture_margin_left = 20.0
	box.texture_margin_right = 20.0
	box.texture_margin_top = 14.0
	box.texture_margin_bottom = 14.0
	return box

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
	var new_paused := not get_tree().paused
	get_tree().paused = new_paused
	root.visible = new_paused
	if new_paused:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _on_resume() -> void:
	get_tree().paused = false
	root.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _on_restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_quit() -> void:
	get_tree().quit()