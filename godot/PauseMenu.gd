extends Control

const SAVE_LOAD_SCENE = preload("res://SaveLoadMenu.tscn")
const SETTINGS_SCENE = preload("res://SettingsMenu.tscn")

var _active_sub_menu: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_ensure_settings_button()


func _ensure_settings_button() -> void:
	var vbox = get_node_or_null("Panel/VBoxContainer")
	if not vbox or vbox.get_node_or_null("SettingsButton"):
		return
	var btn = Button.new()
	btn.name = "SettingsButton"
	btn.custom_minimum_size = Vector2(0, 60)
	btn.add_theme_font_size_override("font_size", 24)
	btn.text = "НАСТРОЙКИ"
	btn.pressed.connect(_on_settings_pressed)
	vbox.add_child(btn)
	var exit_btn = vbox.get_node_or_null("ExitButton")
	if exit_btn:
		vbox.move_child(btn, exit_btn.get_index())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_active_sub_menu):
			_active_sub_menu.queue_free()
			_active_sub_menu = null
		else:
			_on_resume_pressed()


func _on_resume_pressed() -> void:
	get_tree().paused = false
	queue_free()


func _on_save_pressed() -> void:
	var menu = SAVE_LOAD_SCENE.instantiate()
	menu.set_mode("save")
	_active_sub_menu = menu
	add_child(menu)


func _on_load_pressed() -> void:
	var menu = SAVE_LOAD_SCENE.instantiate()
	menu.set_mode("load")
	_active_sub_menu = menu
	add_child(menu)


func _on_settings_pressed() -> void:
	var settings = SETTINGS_SCENE.instantiate()
	_active_sub_menu = settings
	add_child(settings)


func _on_exit_pressed() -> void:
	get_tree().paused = false
	var main_node = get_parent()
	if main_node and main_node.has_method("return_to_main_menu"):
		main_node.return_to_main_menu()
	else:
		get_tree().change_scene_to_file("res://Main.tscn")
	queue_free()
