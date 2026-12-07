extends Control

signal back_requested

@onready var master_slider: HSlider = $Panel/VBoxContainer/VolumeContainer/MasterSlider
@onready var fullscreen_check: CheckButton = $Panel/VBoxContainer/FullscreenContainer/FullscreenCheck
@onready var back_button: Button = $Panel/VBoxContainer/BackButton
@onready var main_container = $Panel/VBoxContainer

var lang_option: OptionButton
var music_slider: HSlider
var sfx_slider: HSlider
var ambience_slider: HSlider
var text_speed_slider: HSlider
var text_speed_val_label: Label
var speaker_focus_option: OptionButton

const SETTINGS_FILE = "user://settings.cfg"
var _config = ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Expand panel slightly to fit extra audio + text speed controls comfortably
	var panel = get_node_or_null("Panel")
	if panel:
		panel.offset_top = -335
		panel.offset_bottom = 335
		panel.offset_left = -290
		panel.offset_right = 290

	_setup_extra_controls()
	_load_settings()
	_connect_signals()

	modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _connect_signals() -> void:
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	if master_slider:
		master_slider.value_changed.connect(_on_bus_volume_changed.bind("Master", "master_volume"))
	if music_slider:
		music_slider.value_changed.connect(_on_bus_volume_changed.bind("Music", "music_volume"))
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_bus_volume_changed.bind("SFX", "sfx_volume"))
	if ambience_slider:
		ambience_slider.value_changed.connect(_on_bus_volume_changed.bind("Ambience", "ambience_volume"))
	if text_speed_slider:
		text_speed_slider.value_changed.connect(_on_text_speed_changed)
	if fullscreen_check:
		fullscreen_check.toggled.connect(_on_fullscreen_toggled)


func _setup_extra_controls() -> void:
	if not main_container:
		return

	# 1. Language selector at top
	var hbox = HBoxContainer.new()
	hbox.name = "LanguageContainer"
	var label = Label.new()
	label.text = "UI_SETTINGS_LANGUAGE"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(label)

	lang_option = OptionButton.new()
	lang_option.name = "LanguageOption"
	lang_option.add_item("Русский", 0)
	lang_option.add_item("English (WIP)", 1)
	lang_option.add_item("Polski (WIP)", 2)
	lang_option.item_selected.connect(_on_language_selected)
	hbox.add_child(lang_option)
	main_container.add_child(hbox)
	main_container.move_child(hbox, 0)

	# 2. Separate audio sliders (Music, SFX, Ambience) right after VolumeContainer
	var vol_container = main_container.get_node_or_null("VolumeContainer")
	var insert_idx = vol_container.get_index() + 1 if vol_container else 2

	music_slider = _add_slider_row("Музыка", 0.0, 1.0, 0.05, 0.85, insert_idx)
	sfx_slider = _add_slider_row("Эффекты (SFX)", 0.0, 1.0, 0.05, 0.9, insert_idx + 1)
	ambience_slider = _add_slider_row("Атмосфера", 0.0, 1.0, 0.05, 0.8, insert_idx + 2)

	# 3. Text speed slider
	var ts_box = VBoxContainer.new()
	var ts_header = HBoxContainer.new()
	var ts_lbl = Label.new()
	ts_lbl.text = "Скорость текста"
	ts_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_speed_val_label = Label.new()
	text_speed_val_label.text = "35 симв/с"
	ts_header.add_child(ts_lbl)
	ts_header.add_child(text_speed_val_label)
	text_speed_slider = HSlider.new()
	text_speed_slider.min_value = 15.0
	text_speed_slider.max_value = 100.0
	text_speed_slider.step = 5.0
	text_speed_slider.value = 35.0
	ts_box.add_child(ts_header)
	ts_box.add_child(text_speed_slider)
	main_container.add_child(ts_box)
	main_container.move_child(ts_box, insert_idx + 3)

	# 4. Speaker focus mode selector
	var focus_box = HBoxContainer.new()
	focus_box.name = "SpeakerFocusContainer"
	var focus_lbl = Label.new()
	focus_lbl.text = "Фокус спикера"
	focus_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_box.add_child(focus_lbl)

	speaker_focus_option = OptionButton.new()
	speaker_focus_option.name = "SpeakerFocusOption"
	speaker_focus_option.add_item("Живой фокус", 0)
	speaker_focus_option.add_item("Без затемнения", 1)
	speaker_focus_option.add_item("Классика VN", 2)
	speaker_focus_option.item_selected.connect(_on_speaker_focus_selected)
	focus_box.add_child(speaker_focus_option)
	main_container.add_child(focus_box)
	main_container.move_child(focus_box, insert_idx + 4)


func _add_slider_row(title: String, min_v: float, max_v: float, step_v: float, default_v: float, idx: int) -> HSlider:
	var box = VBoxContainer.new()
	var lbl = Label.new()
	lbl.text = title
	var slider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = default_v
	box.add_child(lbl)
	box.add_child(slider)
	main_container.add_child(box)
	main_container.move_child(box, idx)
	return slider


func _load_settings() -> void:
	_config.load(SETTINGS_FILE)

	var master_vol = float(_config.get_value("audio", "master_volume", 1.0))
	var music_vol = float(_config.get_value("audio", "music_volume", 0.85))
	var sfx_vol = float(_config.get_value("audio", "sfx_volume", 0.9))
	var ambience_vol = float(_config.get_value("audio", "ambience_volume", 0.8))

	if master_slider: master_slider.value = master_vol
	if music_slider: music_slider.value = music_vol
	if sfx_slider: sfx_slider.value = sfx_vol
	if ambience_slider: ambience_slider.value = ambience_vol

	var speed = float(_config.get_value("gameplay", "text_speed", 35.0))
	if text_speed_slider:
		text_speed_slider.value = speed
	if text_speed_val_label:
		text_speed_val_label.text = "%d симв/с" % int(speed)

	var focus_mode = str(_config.get_value("gameplay", "speaker_focus_mode", "soft"))
	if speaker_focus_option:
		match focus_mode:
			"soft": speaker_focus_option.selected = 0
			"none": speaker_focus_option.selected = 1
			"classic": speaker_focus_option.selected = 2
			_: speaker_focus_option.selected = 0

	var is_fullscreen = bool(_config.get_value("display", "fullscreen", false))
	if fullscreen_check:
		fullscreen_check.button_pressed = is_fullscreen

	var locale = str(_config.get_value("localization", "current_locale", "ru"))
	if lang_option:
		match locale:
			"ru": lang_option.selected = 0
			"en": lang_option.selected = 1
			"pl": lang_option.selected = 2
			_: lang_option.selected = 0

	GameGlobal.apply_settings()


func _on_bus_volume_changed(value: float, bus_name: String, config_key: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.set_bus_volume_linear(bus_name, value)
	_config.set_value("audio", config_key, value)
	_save_settings()


func _on_text_speed_changed(value: float) -> void:
	if text_speed_val_label:
		text_speed_val_label.text = "%d симв/с" % int(value)
	_config.set_value("gameplay", "text_speed", value)
	_save_settings()
	GameGlobal.text_speed = value
	GameGlobal.text_speed_changed.emit(value)


func _on_speaker_focus_selected(index: int) -> void:
	var mode = "soft"
	match index:
		0: mode = "soft"
		1: mode = "none"
		2: mode = "classic"
	_config.set_value("gameplay", "speaker_focus_mode", mode)
	_save_settings()
	GameGlobal.speaker_focus_mode = mode
	GameGlobal.speaker_focus_mode_changed.emit(mode)


func _on_fullscreen_toggled(toggled: bool) -> void:
	if toggled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_config.set_value("display", "fullscreen", toggled)
	_save_settings()


func _on_language_selected(index: int) -> void:
	var locale = "ru"
	match index:
		0: locale = "ru"
		1: locale = "en"
		2: locale = "pl"
	_config.set_value("localization", "current_locale", locale)
	_save_settings()
	GameGlobal.apply_settings()


func _save_settings() -> void:
	_config.save(SETTINGS_FILE)


func _on_back_pressed() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	back_requested.emit()
	queue_free()
