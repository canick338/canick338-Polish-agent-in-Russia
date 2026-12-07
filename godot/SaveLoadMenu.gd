extends Control

# Mode: "save" or "load"
var mode: String = "load"

@onready var title_label = $Panel/TitleLabel
@onready var grid = $Panel/GridContainer
@onready var close_button = $Panel/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Connect slot buttons ONCE in _ready to prevent duplicate .bind() connections on refresh
	for i in range(1, 7):
		var btn = grid.get_node_or_null("Slot" + str(i))
		if btn and btn is Button:
			btn.pressed.connect(_on_slot_pressed.bind(i))
	_update_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func set_mode(new_mode: String) -> void:
	mode = new_mode
	if is_node_ready():
		_update_ui()


func _update_ui() -> void:
	if mode == "save":
		title_label.text = "СОХРАНИТЬ ИГРУ"
	else:
		title_label.text = "ЗАГРУЗИТЬ ИГРУ"

	for i in range(1, 7):
		var btn = grid.get_node_or_null("Slot" + str(i))
		if not btn:
			continue

		for child in btn.get_children():
			btn.remove_child(child)
			child.queue_free()

		var info = GameGlobal.get_slot_info(i)

		var hbox = HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		hbox.offset_left = 5
		hbox.offset_top = 5
		hbox.offset_right = -5
		hbox.offset_bottom = -5
		btn.add_child(hbox)

		var screenshot_rect = TextureRect.new()
		screenshot_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screenshot_rect.custom_minimum_size = Vector2(160, 90)
		screenshot_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		screenshot_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

		if not info["empty"]:
			var screenshot_path = GameGlobal.get_screenshot_path(i)
			if FileAccess.file_exists(screenshot_path):
				var img = Image.load_from_file(screenshot_path)
				if img and img.get_size() != Vector2i.ZERO:
					var tex = ImageTexture.create_from_image(img)
					if tex:
						screenshot_rect.texture = tex
					else:
						screenshot_rect.modulate = Color(0.3, 0.3, 0.3)
				else:
					screenshot_rect.modulate = Color(0.3, 0.3, 0.3)
			else:
				screenshot_rect.modulate = Color(0.3, 0.3, 0.3)
		else:
			screenshot_rect.modulate = Color(0.2, 0.2, 0.2)

		hbox.add_child(screenshot_rect)

		var spacer = Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.custom_minimum_size = Vector2(10, 0)
		hbox.add_child(spacer)

		var vbox = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var slot_label = Label.new()
		slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_label.add_theme_font_size_override("font_size", 16)

		btn.text = ""
		if info["empty"]:
			slot_label.text = "Пустой слот %d" % i
			btn.disabled = (mode == "load")
		else:
			btn.disabled = false
			var timestamp = info.get("timestamp", "???")
			var money = int(info.get("money", 0))
			var currency = str(info.get("currency", "zł"))
			slot_label.text = "Слот %d\n%s\nДеньги: %d %s" % [i, timestamp, money, currency]

		vbox.add_child(slot_label)
		hbox.add_child(vbox)


func _on_slot_pressed(slot_id: int) -> void:
	if mode == "save":
		GameGlobal.save_game(slot_id)
		_update_ui()
		if has_node("/root/NotificationLayer"):
			get_node("/root/NotificationLayer").show_notification("Слот %d сохранён" % slot_id)
	else:
		if GameGlobal.load_game(slot_id):
			get_tree().paused = false
			var parent = get_parent()
			if is_instance_valid(parent) and parent is Control and parent.get_script() and parent != get_tree().root:
				if not parent.is_queued_for_deletion():
					parent.queue_free()
			if not is_queued_for_deletion():
				queue_free()


func _on_close_pressed() -> void:
	queue_free()
