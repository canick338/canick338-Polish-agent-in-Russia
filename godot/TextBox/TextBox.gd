## Displays character replies in a dialogue, with Auto-Read and Backlog (History) support.
extends Control

## Emitted when all the text finished displaying.
signal display_finished
## Emitted when the next line was requested
signal next_requested
signal choice_made(target_id)

## Speed at which the characters appear in the text body in characters per second.
@export var display_speed := 35.0
@export var text := "": set = set_bbcode_text

@onready var _skip_button: Button = $MarginContainer/SkipButton
@onready var _name_label: Label = $NameBackground/NameLabel
@onready var _name_background: TextureRect = $NameBackground
@onready var _rich_text_label: RichTextLabel = $RichTextLabel
@onready var _choice_selector: ChoiceSelector = $ChoiceSelector
@onready var _blinking_arrow: Control = $RichTextLabel/BlinkingArrow
@onready var _anim_player: AnimationPlayer = $FadeAnimationPlayer

const SPEAKER_NAME_COLORS := {
	"danila": Color(0.80, 0.93, 1.0, 1.0),
	"chief": Color(1.0, 0.74, 0.46, 1.0),
	"erika": Color(1.0, 0.74, 0.85, 1.0),
	"boss_of_factory": Color(0.96, 0.80, 0.54, 1.0),
	"karl": Color(0.68, 0.96, 0.82, 1.0),
	"mario": Color(1.0, 0.82, 0.50, 1.0),
	"jew": Color(0.98, 0.90, 0.58, 1.0),
	"hobo": Color(0.86, 0.88, 0.78, 1.0),
	"worker": Color(0.86, 0.90, 0.94, 1.0),
	"volkov": Color(1.0, 0.68, 0.62, 1.0),
	"anna": Color(0.96, 0.78, 0.96, 1.0),
}
const DEFAULT_SPEAKER_COLOR := Color(0.97, 0.96, 0.92, 1.0)

var _tween: Tween
var _var_regex: RegEx
var _auto_read_enabled: bool = false
var _auto_timer: Timer
var _auto_btn: Button
var _history_btn: Button
var _history_overlay: CanvasLayer
var _history_vbox: VBoxContainer
var _history_scroll: ScrollContainer
var _dialogue_history: Array[Dictionary] = []
var _is_showing_choice: bool = false
var input_blocked: bool = false


func set_input_blocked(blocked: bool) -> void:
	input_blocked = blocked
	if blocked and _auto_timer:
		_auto_timer.stop()


func _ready() -> void:
	hide()
	_blinking_arrow.hide()

	_name_label.text = ""
	_rich_text_label.text = ""
	_rich_text_label.visible_characters = 0

	_var_regex = RegEx.new()
	_var_regex.compile("(\\[([a-zA-Z0-9_]+)\\]|\\{([a-zA-Z0-9_]+)\\})")

	if has_node("/root/GameGlobal"):
		display_speed = GameGlobal.text_speed
		GameGlobal.text_speed_changed.connect(_on_text_speed_changed)

	_auto_timer = Timer.new()
	_auto_timer.one_shot = true
	_auto_timer.timeout.connect(_on_auto_timer_timeout)
	add_child(_auto_timer)

	_setup_vn_toolbar()
	_setup_history_overlay()

	_choice_selector.choice_made.connect(_on_ChoiceSelector_choice_made)
	_skip_button.timer_ticked.connect(_on_SkipButton_timer_ticked)


func _exit_tree() -> void:
	if has_node("/root/GameGlobal") and GameGlobal.text_speed_changed.is_connected(_on_text_speed_changed):
		GameGlobal.text_speed_changed.disconnect(_on_text_speed_changed)


func _on_text_speed_changed(new_speed: float) -> void:
	display_speed = maxf(new_speed, 10.0)


func _setup_vn_toolbar() -> void:
	var bar = HBoxContainer.new()
	bar.name = "VNToolbar"
	bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bar.offset_left = -280
	bar.offset_top = 12
	bar.offset_right = -20
	bar.offset_bottom = 48
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 8)

	_auto_btn = Button.new()
	_auto_btn.text = "АВТО [A]"
	_auto_btn.toggle_mode = true
	_auto_btn.focus_mode = Control.FOCUS_NONE
	_auto_btn.add_theme_font_size_override("font_size", 14)
	_auto_btn.toggled.connect(_on_auto_toggled)
	bar.add_child(_auto_btn)

	_history_btn = Button.new()
	_history_btn.text = "ИСТОРИЯ [H]"
	_history_btn.focus_mode = Control.FOCUS_NONE
	_history_btn.add_theme_font_size_override("font_size", 14)
	_history_btn.pressed.connect(toggle_history)
	bar.add_child(_history_btn)

	add_child(bar)


func _setup_history_overlay() -> void:
	_history_overlay = CanvasLayer.new()
	_history_overlay.name = "BacklogOverlay"
	_history_overlay.layer = 95
	_history_overlay.visible = false

	var dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.03, 0.06, 0.88)
	_history_overlay.add_child(dim)

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 160)
	margin.add_theme_constant_override("margin_right", 160)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 70)
	_history_overlay.add_child(margin)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 16)
	margin.add_child(root_vbox)

	var header = HBoxContainer.new()
	var title = Label.new()
	title.text = "ИСТОРИЯ ДИАЛОГОВ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	header.add_child(title)

	var close_btn = Button.new()
	close_btn.text = "ЗАКРЫТЬ [H / ESC]"
	close_btn.custom_minimum_size = Vector2(200, 44)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.pressed.connect(toggle_history)
	header.add_child(close_btn)
	root_vbox.add_child(header)

	_history_scroll = ScrollContainer.new()
	_history_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(_history_scroll)

	_history_vbox = VBoxContainer.new()
	_history_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_vbox.add_theme_constant_override("separation", 12)
	_history_scroll.add_child(_history_vbox)

	add_child(_history_overlay)


func set_dialogue_history(history: Array[Dictionary]) -> void:
	_dialogue_history = history


func toggle_history() -> void:
	if not _history_overlay:
		return
	if _history_overlay.visible:
		_history_overlay.visible = false
	else:
		_set_auto_read(false)
		_rebuild_history_view()
		_history_overlay.visible = true


func _rebuild_history_view() -> void:
	if not _history_vbox:
		return
	for child in _history_vbox.get_children():
		_history_vbox.remove_child(child)
		child.queue_free()

	if _dialogue_history.is_empty():
		var empty = Label.new()
		empty.text = "История пока пуста."
		empty.add_theme_font_size_override("font_size", 20)
		empty.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
		_history_vbox.add_child(empty)
		return

	for entry in _dialogue_history:
		var panel = PanelContainer.new()
		var st = StyleBoxFlat.new()
		st.bg_color = Color(0.1, 0.11, 0.16, 0.85)
		st.corner_radius_top_left = 8
		st.corner_radius_top_right = 8
		st.corner_radius_bottom_left = 8
		st.corner_radius_bottom_right = 8
		st.content_margin_left = 16
		st.content_margin_right = 16
		st.content_margin_top = 10
		st.content_margin_bottom = 10
		panel.add_theme_stylebox_override("panel", st)

		var vb = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		var speaker: String = str(entry.get("speaker", ""))
		if speaker != "":
			var sp_lbl = Label.new()
			sp_lbl.text = speaker
			sp_lbl.add_theme_font_size_override("font_size", 18)
			sp_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
			vb.add_child(sp_lbl)

		var line_lbl = RichTextLabel.new()
		line_lbl.bbcode_enabled = true
		line_lbl.fit_content = true
		line_lbl.scroll_active = false
		line_lbl.add_theme_font_size_override("normal_font_size", 20)
		line_lbl.text = str(entry.get("text", ""))
		vb.add_child(line_lbl)

		panel.add_child(vb)
		_history_vbox.add_child(panel)

	await get_tree().process_frame
	if is_instance_valid(_history_scroll):
		var vbar = _history_scroll.get_v_scroll_bar()
		if vbar:
			_history_scroll.scroll_vertical = int(vbar.max_value)


func _on_auto_toggled(enabled: bool) -> void:
	_auto_read_enabled = enabled
	if _auto_btn:
		_auto_btn.modulate = Color(0.4, 1.0, 0.5) if enabled else Color.WHITE
	if enabled and _blinking_arrow.visible and not _is_showing_choice:
		_start_auto_timer()
	elif not enabled and _auto_timer:
		_auto_timer.stop()


func _set_auto_read(enabled: bool) -> void:
	if _auto_btn:
		_auto_btn.set_pressed_no_signal(enabled)
	_on_auto_toggled(enabled)


func _start_auto_timer() -> void:
	if not _auto_read_enabled or _is_showing_choice or not visible:
		return
	var delay: float = GameGlobal.auto_read_delay if has_node("/root/GameGlobal") else 1.8
	_auto_timer.start(delay)


func _on_auto_timer_timeout() -> void:
	if input_blocked:
		return
	if _auto_read_enabled and visible and _blinking_arrow.visible and not _is_showing_choice and not (_history_overlay and _history_overlay.visible):
		next_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if input_blocked:
		return
	# Handle History overlay open state first
	if _history_overlay and _history_overlay.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H):
			get_viewport().set_input_as_handled()
			toggle_history()
		return

	if not visible:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			get_viewport().set_input_as_handled()
			visible = true
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H:
			get_viewport().set_input_as_handled()
			toggle_history()
			return
		elif event.keycode == KEY_A and not _is_showing_choice:
			get_viewport().set_input_as_handled()
			_set_auto_read(not _auto_read_enabled)
			return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		get_viewport().set_input_as_handled()
		toggle_history()
		return

	if _is_showing_choice:
		return

	# Note: `ui_accept` in project.godot already binds Enter, Space, Joypad A, and Left Mouse Button.
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_auto_timer.stop()
		advance_dialogue()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		get_viewport().set_input_as_handled()
		_set_auto_read(false)
		visible = not visible


func advance_dialogue() -> void:
	if _blinking_arrow.visible:
		next_requested.emit()
	elif _tween and _tween.is_valid():
		_tween.custom_step(1000.0)


func clear_display() -> void:
	"""Clears stale speaker name and dialogue text before fading the box back in after a CG reveal."""
	_auto_timer.stop()
	if _tween and _tween.is_valid():
		_tween.kill()
	if _name_label:
		_name_label.text = ""
	if _name_background:
		_name_background.hide()
	if _rich_text_label:
		_rich_text_label.text = ""
		_rich_text_label.visible_characters = 0
	if _blinking_arrow:
		_blinking_arrow.hide()


func display(_text: String, character_name := "", speed := -1.0, character_id := "") -> String:
	_is_showing_choice = false
	_auto_timer.stop()

	var final_text = _substitute_variables(_text)
	if speed > 0.0:
		display_speed = speed
	elif has_node("/root/GameGlobal"):
		display_speed = GameGlobal.text_speed

	set_bbcode_text(final_text)

	var narrator = ResourceDB.get_narrator()
	var narrator_name = narrator.display_name if narrator else ""
	if character_name == "" or character_name == narrator_name:
		_name_background.hide()
		_name_label.text = ""
	else:
		_name_background.show()
		var prev_name := _name_label.text
		var speaker_color: Color = SPEAKER_NAME_COLORS.get(character_id.to_lower(), DEFAULT_SPEAKER_COLOR)
		_name_label.add_theme_color_override("font_color", speaker_color)
		_name_label.text = character_name
		if prev_name == "" or prev_name != character_name:
			_name_label.appear()

	return final_text


func display_choice(choices: Array) -> void:
	_is_showing_choice = true
	_set_auto_read(false)
	_skip_button.hide()
	_name_background.disappear()
	_rich_text_label.hide()
	_blinking_arrow.hide()
	_choice_selector.display(choices)


func set_bbcode_text(_text: String) -> void:
	text = _text
	if not is_inside_tree():
		await self.ready

	_blinking_arrow.hide()
	_rich_text_label.text = text
	call_deferred("_begin_dialogue_display")


func _begin_dialogue_display() -> void:
	if not is_inside_tree():
		return
	if _tween and _tween.is_valid():
		_tween.kill()

	var character_count := _rich_text_label.get_total_character_count()
	if character_count <= 0:
		_rich_text_label.visible_characters = -1
		_on_tween_finished()
		return

	_rich_text_label.visible_characters = 0
	var duration := float(character_count) / maxf(display_speed, 10.0)
	_tween = create_tween()
	_tween.finished.connect(_on_tween_finished)
	_tween.tween_property(_rich_text_label, "visible_characters", character_count, duration)


func fade_in_async() -> void:
	_anim_player.play("fade_in")
	_anim_player.seek(0.0, true)
	await _anim_player.animation_finished


func fade_out_async() -> void:
	_anim_player.play("fade_out")
	await _anim_player.animation_finished


func _on_tween_finished() -> void:
	display_finished.emit()
	_blinking_arrow.show()
	if _auto_read_enabled:
		_start_auto_timer()


func _on_ChoiceSelector_choice_made(target_id: int) -> void:
	_is_showing_choice = false
	choice_made.emit(target_id)
	_skip_button.show()
	_name_background.appear()
	_rich_text_label.show()


func _on_SkipButton_timer_ticked() -> void:
	if input_blocked:
		return
	if not _is_showing_choice:
		advance_dialogue()


func _substitute_variables(text_to_process: String) -> String:
	if not _var_regex:
		return text_to_process
	var matches = _var_regex.search_all(text_to_process)
	if matches.is_empty():
		return text_to_process

	var result = text_to_process
	var vars_snapshot: Dictionary = Variables.get_stored_variables_list()

	for regex_match in matches:
		var full_match = regex_match.get_string(0)
		var var_name = regex_match.get_string(2)
		if var_name == "":
			var_name = regex_match.get_string(3)

		var val = null
		if vars_snapshot.has(var_name):
			val = vars_snapshot[var_name]
		elif var_name == "PLAYER_NAME":
			val = GameGlobal.player_name if "player_name" in GameGlobal else "Данила"
		elif var_name in GameGlobal:
			val = GameGlobal.get(var_name)

		if val != null:
			result = result.replace(full_match, str(val))

	return result
