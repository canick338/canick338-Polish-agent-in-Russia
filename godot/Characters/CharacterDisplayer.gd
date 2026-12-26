## Displays and animates [Character] portraits, for example, entering from the left or the right.
## Place it behind a [TextBox].
class_name CharacterDisplayer
extends Node

## Emitted when the characters finished displaying or finished their animation.
signal display_finished

## Maps animation text ids to a function that animates a character sprite.
const ANIMATIONS := {"enter": "_enter", "leave": "_leave"}
const SIDE_LEFT := "left"
const SIDE_RIGHT := "right"
const COLOR_WHITE_TRANSPARENT = Color(1.0, 1.0, 1.0, 0.0)
const COLOR_SPEAKER_ACTIVE = Color(1.0, 1.0, 1.0, 1.0)
const COLOR_SPEAKER_SOFT_DIM = Color(0.92, 0.92, 0.94, 1.0)
const COLOR_SPEAKER_CLASSIC_DIM = Color(0.78, 0.78, 0.82, 1.0)
const COLOR_NARRATOR_NEUTRAL = Color(0.97, 0.97, 0.98, 1.0)
const SCALE_SPEAKER_ACTIVE := 1.015
const SCALE_SPEAKER_LISTENER := 0.988

## Keeps track of the character displayed on either side.
var _left_character: Character = null
var _right_character: Character = null
var _last_speaking_side: String = ""
var _neutral_gesture_index: int = 0

var _tween: Tween
var _focus_tween: Tween
var _left_change_tween: Tween
var _right_change_tween: Tween
var _left_idle_gen: int = 0
var _right_idle_gen: int = 0
@onready var _left_sprite: Sprite2D = $Left
@onready var _right_sprite: Sprite2D = $Right

var _left_original_position: Vector2
var _right_original_position: Vector2
var _left_original_scale: Vector2
var _right_original_scale: Vector2

var _left_current_position: Vector2
var _right_current_position: Vector2
var _left_current_scale: Vector2
var _right_current_scale: Vector2
var _left_focus_scale_mult: float = 1.0
var _right_focus_scale_mult: float = 1.0
var _camera_solo_side: String = ""
var _solo_fade_tween: Tween = null

## Tween'ы для эффектов (массив для хранения всех tween'ов)
var _left_idle_tweens: Array[Tween] = []
var _right_idle_tweens: Array[Tween] = []


func _ready() -> void:
	_left_sprite.hide()
	_right_sprite.hide()
	
	# Устранение артефактов (белых полос по краям при субпиксельной тряске/scaling'е)
	_left_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	_right_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	
	# Сохраняем оригинальные позиции и масштабы
	_left_original_position = _left_sprite.position
	_right_original_position = _right_sprite.position
	_left_original_scale = _left_sprite.scale
	_right_original_scale = _right_sprite.scale
	
	_left_current_position = _left_original_position
	_right_current_position = _right_original_position
	_left_current_scale = _left_original_scale
	_right_current_scale = _right_original_scale

	if has_node("/root/GameGlobal"):
		GameGlobal.speaker_focus_mode_changed.connect(_on_focus_mode_changed)


func _exit_tree() -> void:
	if has_node("/root/GameGlobal") and GameGlobal.speaker_focus_mode_changed.is_connected(_on_focus_mode_changed):
		GameGlobal.speaker_focus_mode_changed.disconnect(_on_focus_mode_changed)


func _on_focus_mode_changed(_new_mode: String) -> void:
	if _last_speaking_side != "":
		_highlight_speaking_side(_last_speaking_side, true)
	else:
		set_narrator_focus()


func _unhandled_input(event: InputEvent) -> void:
	# If the player presses enter before the character animations ended, we seek to the end.
	if event.is_action_pressed("ui_accept") and _tween and _tween.is_running():
		_tween.custom_step(100.0)
		_tween.kill()

func clear_characters() -> void:
	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	_kill_change_tween(SIDE_LEFT)
	_kill_change_tween(SIDE_RIGHT)
	if _left_sprite:
		_left_sprite.hide()
		_left_sprite.texture = null
		_left_sprite.self_modulate = COLOR_SPEAKER_ACTIVE
		_left_sprite.rotation_degrees = 0.0
	if _right_sprite:
		_right_sprite.hide()
		_right_sprite.texture = null
		_right_sprite.self_modulate = COLOR_SPEAKER_ACTIVE
		_right_sprite.rotation_degrees = 0.0
	_left_character = null
	_right_character = null
	_last_speaking_side = ""
	_left_focus_scale_mult = 1.0
	_right_focus_scale_mult = 1.0
	_camera_solo_side = ""
	if _solo_fade_tween and _solo_fade_tween.is_valid():
		_solo_fade_tween.kill()
	if _left_sprite:
		_left_sprite.modulate.a = 1.0
	if _right_sprite:
		_right_sprite.modulate.a = 1.0
	_stop_idle_effects(SIDE_LEFT)
	_stop_idle_effects(SIDE_RIGHT)


func display(character: Character, side: String = SIDE_LEFT, expression := "", animation := "") -> void:
	# Проверка на null персонажа
	if not character:
		push_error("CharacterDisplayer.display: character is null")
		return
	
	# Определяем какой спрайт использовать
	var sprite: Sprite2D = _left_sprite if side == SIDE_LEFT else _right_sprite
	
	# Использовать статичное изображение
	var texture = character.get_image(expression)
	
	# Проверяем, меняется ли персонаж или эмоция (ДО обновления персонажа и текстуры)
	var is_new_character := false
	var is_expression_change := false
	var previous_texture = sprite.texture
	
	if side == SIDE_LEFT:
		is_new_character = (_left_character != character)
		# Проверяем изменение эмоции: либо новый персонаж, либо та же текстура изменилась
		is_expression_change = (is_new_character or (_left_character == character and previous_texture != texture and previous_texture != null))
	else:
		is_new_character = (_right_character != character)
		is_expression_change = (is_new_character or (_right_character == character and previous_texture != texture and previous_texture != null))
	
	# Проверяем, переходит ли персонаж с одной стороны на другую
	var is_side_change := false
	var previous_side := ""
	
	if side == SIDE_LEFT:
		# Если этот персонаж был справа - это переход!
		if _right_character == character:
			is_side_change = true
			previous_side = SIDE_RIGHT
			_stop_idle_effects(SIDE_RIGHT)
		# Обновляем персонажа слева
		_left_character = character
		# ВАЖНО: НЕ трогаем правого персонажа - он должен оставаться видимым!
	else:
		# Если этот персонаж был слева - это переход!
		if _left_character == character:
			is_side_change = true
			previous_side = SIDE_LEFT
			_stop_idle_effects(SIDE_LEFT)
		# Обновляем персонажа справа
		_right_character = character
		# ВАЖНО: НЕ трогаем левого персонажа - он должен оставаться видимым!
	
	if texture:
		# Останавливаем предыдущие idle эффекты перед применением новых
		if is_expression_change:
			_stop_idle_effects(side)
		
		# Если это переход между сторонами - делаем плавную анимацию
		if is_side_change:
			_transition_character_to_side(character, previous_side, side, texture, expression)
		else:
			# Обычное отображение
			var c_scale: float = 1.0
			if "scale_multiplier" in character and character.scale_multiplier != 0.0:
				c_scale = character.scale_multiplier
				
			var c_offset: Vector2 = Vector2.ZERO
			if "position_offset" in character:
				c_offset = character.position_offset
			
			if side == SIDE_LEFT:
				_left_current_scale = _left_original_scale * c_scale
				_left_current_position = _left_original_position + c_offset
				sprite.position = _left_current_position
			else:
				_right_current_scale = _right_original_scale * c_scale
				_right_current_position = _right_original_position + c_offset
				sprite.position = _right_current_position

			sprite.texture = texture
			sprite.show()
			# Safety guard: if a character speaks while hidden by a solo close-up on the opposite side, restore visibility!
			if _camera_solo_side != "" and _camera_solo_side != side:
				set_camera_solo_side("", 0.22)
			# ВАЖНО: Не скрываем другой спрайт - он должен оставаться видимым!

			var speaker_changed := (_last_speaking_side != side)
			var should_play_effect := (is_expression_change or is_new_character or speaker_changed)

			# Сначала обновляем глубину фокуса и мягкую подсветку (без резкого серого мигания)
			_highlight_speaking_side(side, not (animation == "" and should_play_effect))

			if is_new_character:
				sprite.scale = _get_settled_scale(side)

			if animation == "" and should_play_effect:
				_play_dialogue_change_effect(sprite, side, expression, is_new_character)

			# Обновляем последнего говорящего
			_last_speaking_side = side

			if animation == "":
				_schedule_idle_effects(sprite, side, expression, 0.40)
			elif animation == "enter":
				_schedule_idle_effects(sprite, side, expression, 0.58)
	else:
		if expression != "":
			push_error("CharacterDisplayer.display: texture is null for expression: " + expression)
		sprite.hide()
		_stop_idle_effects(side)

	if animation != "" and ANIMATIONS.has(animation):
		call(ANIMATIONS[animation], side, sprite)


func _get_focus_mode() -> String:
	if has_node("/root/GameGlobal"):
		return GameGlobal.speaker_focus_mode
	return "soft"


func _get_settled_scale(side: String) -> Vector2:
	if side == SIDE_LEFT:
		return _left_current_scale * _left_focus_scale_mult
	return _right_current_scale * _right_focus_scale_mult


func _kill_change_tween(side: String) -> void:
	if side == SIDE_LEFT:
		if _left_change_tween and _left_change_tween.is_valid():
			_left_change_tween.kill()
		_left_change_tween = null
	else:
		if _right_change_tween and _right_change_tween.is_valid():
			_right_change_tween.kill()
		_right_change_tween = null


func _highlight_speaking_side(active_side: String, tween_active_scale: bool = true) -> void:
	var active_sprite: Sprite2D = _left_sprite if active_side == SIDE_LEFT else _right_sprite
	var other_sprite: Sprite2D = _right_sprite if active_side == SIDE_LEFT else _left_sprite
	var other_side: String = SIDE_RIGHT if active_side == SIDE_LEFT else SIDE_LEFT
	var both_visible: bool = (_left_sprite and _left_sprite.visible and _right_sprite and _right_sprite.visible)

	var mode := _get_focus_mode()
	var listener_color: Color = COLOR_SPEAKER_SOFT_DIM
	match mode:
		"none":
			listener_color = COLOR_SPEAKER_ACTIVE
		"classic":
			listener_color = COLOR_SPEAKER_CLASSIC_DIM
		_:
			listener_color = COLOR_SPEAKER_SOFT_DIM

	var active_mult := SCALE_SPEAKER_ACTIVE if both_visible else 1.0
	var other_mult := SCALE_SPEAKER_LISTENER if both_visible else 1.0
	if active_side == SIDE_LEFT:
		_left_focus_scale_mult = active_mult
		_right_focus_scale_mult = other_mult
	else:
		_right_focus_scale_mult = active_mult
		_left_focus_scale_mult = other_mult

	if active_sprite and active_sprite.visible:
		active_sprite.z_index = 0
		move_child(active_sprite, get_child_count() - 1)
	if other_sprite and other_sprite.visible:
		other_sprite.z_index = 0

	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_tween = create_tween().set_parallel(true)

	if active_sprite and active_sprite.visible:
		_focus_tween.tween_property(active_sprite, "self_modulate", COLOR_SPEAKER_ACTIVE, 0.30).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		if tween_active_scale:
			_focus_tween.tween_property(active_sprite, "scale", _get_settled_scale(active_side), 0.30).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

	if other_sprite and other_sprite.visible:
		_focus_tween.tween_property(other_sprite, "self_modulate", listener_color, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_focus_tween.tween_property(other_sprite, "scale", _get_settled_scale(other_side), 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func set_camera_solo_side(solo_side: String, duration: float = 0.26, cross_pan: bool = false) -> void:
	"""Smoothly hides the opposite character during a tight solo close-up so no half-sliced face sits on the screen border.
	When cross_pan is true (shot-reverse-shot glance exchange), fades the outgoing speaker slightly faster and brings the incoming speaker in cleanly mid-sweep."""
	_camera_solo_side = solo_side
	if _solo_fade_tween and _solo_fade_tween.is_valid():
		_solo_fade_tween.kill()
	var left_a := 0.0 if solo_side == SIDE_RIGHT else 1.0
	var right_a := 0.0 if solo_side == SIDE_LEFT else 1.0
	if duration <= 0.01:
		if _left_sprite and _left_sprite.visible:
			_left_sprite.modulate.a = left_a
		if _right_sprite and _right_sprite.visible:
			_right_sprite.modulate.a = right_a
		return
	_solo_fade_tween = create_tween().set_parallel(true)
	if cross_pan and solo_side != "":
		var out_dur := maxf(duration * 0.48, 0.11)
		var in_dur := maxf(duration * 0.68, 0.16)
		var in_delay := 0.05
		if _left_sprite and _left_sprite.visible:
			if left_a < 0.5:
				_solo_fade_tween.tween_property(_left_sprite, "modulate:a", 0.0, out_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			else:
				_solo_fade_tween.tween_property(_left_sprite, "modulate:a", 1.0, in_dur).set_delay(in_delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _right_sprite and _right_sprite.visible:
			if right_a < 0.5:
				_solo_fade_tween.tween_property(_right_sprite, "modulate:a", 0.0, out_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			else:
				_solo_fade_tween.tween_property(_right_sprite, "modulate:a", 1.0, in_dur).set_delay(in_delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		if _left_sprite and _left_sprite.visible:
			_solo_fade_tween.tween_property(_left_sprite, "modulate:a", left_a, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _right_sprite and _right_sprite.visible:
			_solo_fade_tween.tween_property(_right_sprite, "modulate:a", right_a, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func set_narrator_focus() -> void:
	"""Выравнивает обоих видимых персонажей, когда говорит рассказчик, чтобы никто не зависал затемнённым (не ломая активный solo close-up)."""
	_last_speaking_side = ""
	_left_focus_scale_mult = 1.0
	_right_focus_scale_mult = 1.0

	var target_color: Color = COLOR_SPEAKER_ACTIVE if _get_focus_mode() == "none" else COLOR_NARRATOR_NEUTRAL
	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()

	var any_visible := (_left_sprite and _left_sprite.visible) or (_right_sprite and _right_sprite.visible)
	if not any_visible:
		return

	_focus_tween = create_tween().set_parallel(true)
	if _left_sprite and _left_sprite.visible:
		_left_sprite.z_index = 0
		_focus_tween.tween_property(_left_sprite, "self_modulate", target_color, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_focus_tween.tween_property(_left_sprite, "scale", _left_current_scale, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	if _right_sprite and _right_sprite.visible:
		_right_sprite.z_index = 0
		_focus_tween.tween_property(_right_sprite, "self_modulate", target_color, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_focus_tween.tween_property(_right_sprite, "scale", _right_current_scale, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func _schedule_idle_effects(sprite: Sprite2D, side: String, expression: String, delay: float) -> void:
	var gen := 0
	if side == SIDE_LEFT:
		_left_idle_gen += 1
		gen = _left_idle_gen
	else:
		_right_idle_gen += 1
		gen = _right_idle_gen

	if not is_inside_tree():
		return
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or not is_instance_valid(sprite) or not sprite.visible:
		return
	var current_gen := _left_idle_gen if side == SIDE_LEFT else _right_idle_gen
	if gen != current_gen:
		return
	_start_idle_effects(sprite, side, expression)


## Fades in and moves the character to the anchor position.
func _enter(from_side: String, node: Node) -> void:
	var offset := -200 if from_side == SIDE_LEFT else 200
	
	if node is Sprite2D:
		var sprite := node as Sprite2D
		var start = sprite.position + Vector2(offset, 0.0)
		var end = sprite.position
		
		_tween = create_tween()
		_tween.finished.connect(_on_tween_finished)
		_tween.set_parallel(true)
		_tween.tween_property(
			sprite, "position", end, 0.5
		).from(start).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		_tween.tween_property(sprite, "modulate", Color.WHITE, 0.25).from(COLOR_WHITE_TRANSPARENT)
		
		sprite.position = start
		sprite.modulate = COLOR_WHITE_TRANSPARENT


func _leave(from_side: String, node: Node) -> void:
	var offset := -200 if from_side == SIDE_LEFT else 200
	
	if node is Sprite2D:
		var sprite := node as Sprite2D
		var start := sprite.position
		var end := sprite.position + Vector2(offset, 0.0)


		_tween = create_tween()
		_tween.finished.connect(_on_tween_finished)
		_tween.set_parallel(true)
		_tween.tween_property(
			sprite, "position", end, 0.5
		).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT).from(start)
		_tween.tween_property(
			sprite,
			"modulate",
			COLOR_WHITE_TRANSPARENT,
			0.25,
		).set_delay(.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_LINEAR).from(Color.WHITE)
		
		# Очищаем ссылку на персонажа после анимации
		_tween.finished.connect(func():
			sprite.hide()
			if from_side == SIDE_LEFT:
				_left_character = null
			else:
				_right_character = null
		)


func _on_tween_finished() -> void:
	display_finished.emit()


## ============================================
## ПЛАВНЫЕ ПЕРЕХОДЫ МЕЖДУ СТОРОНАМИ
## ============================================

func _transition_character_to_side(character: Character, from_side: String, to_side: String, texture: Texture2D, expression: String) -> void:
	"""Плавный переход персонажа с одной стороны на другую"""
	var from_sprite: Sprite2D = _left_sprite if from_side == SIDE_LEFT else _right_sprite
	var to_sprite: Sprite2D = _left_sprite if to_side == SIDE_LEFT else _right_sprite
	
	var from_pos: Vector2 = _left_current_position if from_side == SIDE_LEFT else _right_current_position
	var base_to_pos: Vector2 = _left_original_position if to_side == SIDE_LEFT else _right_original_position
	var base_to_scale: Vector2 = _left_original_scale if to_side == SIDE_LEFT else _right_original_scale
	
	var c_scale: float = 1.0
	if "scale_multiplier" in character and character.scale_multiplier != 0.0:
		c_scale = character.scale_multiplier
		
	var c_offset: Vector2 = Vector2.ZERO
	if "position_offset" in character:
		c_offset = character.position_offset
	
	var to_pos: Vector2 = base_to_pos + c_offset
	var to_scale: Vector2 = base_to_scale * c_scale
	
	if to_side == SIDE_LEFT:
		_left_current_position = to_pos
		_left_current_scale = to_scale
	else:
		_right_current_position = to_pos
		_right_current_scale = to_scale
	
	# Устанавливаем текстуру на новом спрайте
	to_sprite.texture = texture
	to_sprite.scale = to_scale
	to_sprite.self_modulate = COLOR_SPEAKER_ACTIVE
	to_sprite.rotation_degrees = 0.0
	to_sprite.modulate = from_sprite.modulate  # Сохраняем прозрачность
	
	# Начальная позиция для нового спрайта (с противоположной стороны)
	var start_offset := 300.0 if to_side == SIDE_LEFT else -300.0
	var start_pos: Vector2 = to_pos + Vector2(start_offset, 0)
	
	# Позиционируем новый спрайт в начальной позиции
	to_sprite.position = start_pos
	to_sprite.show()
	
	# Создаем плавный переход
	var transition_tween := create_tween()
	transition_tween.set_parallel(true)
	
	# Анимация движения
	transition_tween.tween_property(
		to_sprite, "position",
		to_pos,
		0.6  # Плавный переход 0.6 сек
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	
	# Анимация появления (fade in)
	to_sprite.modulate = COLOR_WHITE_TRANSPARENT
	transition_tween.tween_property(
		to_sprite, "modulate",
		Color.WHITE,
		0.4
	).set_ease(Tween.EASE_IN_OUT)
	
	# Одновременно скрываем старый спрайт
	var fade_out_tween := create_tween()
	fade_out_tween.set_parallel(true)
	
	# Fade out старого спрайта
	fade_out_tween.tween_property(
		from_sprite, "modulate",
		COLOR_WHITE_TRANSPARENT,
		0.3
	).set_ease(Tween.EASE_IN_OUT)
	
	# Движение старого спрайта в сторону (опционально, для красоты)
	var old_end_offset := -200.0 if from_side == SIDE_LEFT else 200.0
	fade_out_tween.tween_property(
		from_sprite, "position",
		from_pos + Vector2(old_end_offset, 0),
		0.4
	).set_ease(Tween.EASE_IN_OUT)
	
	# Скрываем старый спрайт после анимации
	fade_out_tween.finished.connect(func():
		from_sprite.hide()
		from_sprite.position = from_pos  # Возвращаем в исходную позицию
		from_sprite.modulate = Color.WHITE  # Возвращаем прозрачность
	)
	
	# После завершения перехода запускаем idle эффекты
	transition_tween.finished.connect(func():
		if not is_instance_valid(to_sprite) or not to_sprite.visible:
			return
		_play_dialogue_change_effect(to_sprite, to_side, expression, false)
		_schedule_idle_effects(to_sprite, to_side, expression, 0.3)
	)


## ============================================
## СИСТЕМА ЭФФЕКТОВ "ЖИВОСТИ" ПЕРСОНАЖЕЙ
## ============================================

func _start_idle_effects(sprite: Sprite2D, side: String, expression: String) -> void:
	"""Запустить эффекты живости для персонажа"""
	# Останавливаем предыдущие эффекты
	_stop_idle_effects(side)
	
	# Определяем интенсивность эффектов в зависимости от эмоции
	var intensity_multiplier := 1.0
	var shake_enabled := false
	
	var base_expr := expression.trim_prefix("casual_").trim_prefix("officer_")
	match base_expr:
		"worried", "nervous", "scared", "fear", "cry", "angry", "surprised", "shocked", "chief_shocked", "chief_crazy_pointing", "chief_shouting", "chief_furious", "chief_shouting_messenger", "excited", "asking_money":
			intensity_multiplier = 1.5
			shake_enabled = true
		"tired", "panting", "tired_at_factory", "tired_factory", "sad", "sad_factory", "serious", "serious_factory", "chief_serious_dark", "facepalm":
			intensity_multiplier = 0.8
		"happy", "smile", "smiling", "tired_but_happy_factory", "chief_smile", "chief_smug", "chief_smoking", "chief_sweating_proud", "chief_pointing_smile", "smirk", "confident", "hand", "offer_hand":
			intensity_multiplier = 1.2
		_:
			intensity_multiplier = 1.0
	
	# Сохраняем оригинальную позицию и масштаб (с учётом текущей глубины фокуса)
	var original_pos: Vector2
	var original_scale: Vector2

	if side == SIDE_LEFT:
		original_pos = _left_current_position
		original_scale = _get_settled_scale(SIDE_LEFT)
	else:
		original_pos = _right_current_position
		original_scale = _get_settled_scale(SIDE_RIGHT)
	
	# Создаем отдельные tween'ы для каждого эффекта (параллельно)
	# Эффект 1: Дыхание (естественное движение вверх-вниз, как в VN)
	# СИЛЬНО УМЕНЬШЕНО для естественности
	var breathe_amount := 0.8 * intensity_multiplier  # Было 1.5, теперь 0.8
	var breathe_duration := 4.0 + randf() * 1.0  # 4.0-5.0 сек (медленнее)
	
	var breathe_tween := create_tween()
	breathe_tween.set_loops()  # Бесконечный цикл
	# Вдох (вверх) - очень легкий
	breathe_tween.tween_property(
		sprite, "position:y",
		original_pos.y - breathe_amount * 0.5,  # Вдох меньше
		breathe_duration * 0.45
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	# Выдох (вниз) - тоже легкий
	breathe_tween.tween_property(
		sprite, "position:y",
		original_pos.y + breathe_amount * 0.3,  # Выдох меньше
		breathe_duration * 0.55
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	
	# Эффект 2: Естественное покачивание (как в VN - ОЧЕНЬ легкое)
	# СИЛЬНО УМЕНЬШЕНО
	var sway_amount := 0.4 * intensity_multiplier  # Было 0.8, теперь 0.4
	var sway_duration := 6.0 + randf() * 2.0  # 6.0-8.0 сек (очень медленно)
	
	var sway_tween := create_tween()
	sway_tween.set_loops()  # Бесконечный цикл
	# Покачивание вправо
	sway_tween.tween_property(
		sprite, "position:x",
		original_pos.x + sway_amount,
		sway_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	# Покачивание влево
	sway_tween.tween_property(
		sprite, "position:x",
		original_pos.x - sway_amount,
		sway_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	
	# Эффект 3: Очень легкая пульсация (почти незаметная, как в VN)
	var pulse_amount := 0.005 * intensity_multiplier  # Было 0.01, теперь 0.005 (еще тоньше)
	var pulse_duration := 6.0 + randf() * 2.0  # 6.0-8.0 сек (очень медленно)
	
	var pulse_tween := create_tween()
	pulse_tween.set_loops()  # Бесконечный цикл
	# Легкое увеличение
	pulse_tween.tween_property(
		sprite, "scale",
		original_scale * (1.0 + pulse_amount),
		pulse_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	# Возврат к нормальному размеру
	pulse_tween.tween_property(
		sprite, "scale",
		original_scale,
		pulse_duration
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	
	# Сохраняем все tween'ы
	if side == SIDE_LEFT:
		_left_idle_tweens = [breathe_tween, sway_tween, pulse_tween]
	else:
		_right_idle_tweens = [breathe_tween, sway_tween, pulse_tween]
	
	# Если нужен эффект дрожания (для нервных эмоций)
	if shake_enabled:
		_start_shake_effect(sprite, side, intensity_multiplier)


func _start_shake_effect(sprite: Sprite2D, side: String, intensity: float) -> void:
	"""Эффект дрожания через sprite.offset (не конфликтует с position в дыхании/покачивании)"""
	var shake_tween := create_tween()
	shake_tween.set_loops()
	
	var shake_amount := 0.8 * intensity
	var shake_duration := 0.08
	
	shake_tween.tween_property(sprite, "offset", Vector2(shake_amount, 0.0), shake_duration).set_ease(Tween.EASE_IN_OUT)
	shake_tween.tween_property(sprite, "offset", Vector2(-shake_amount, 0.0), shake_duration).set_ease(Tween.EASE_IN_OUT)
	shake_tween.tween_property(sprite, "offset", Vector2(0.0, -shake_amount * 0.7), shake_duration).set_ease(Tween.EASE_IN_OUT)
	shake_tween.tween_property(sprite, "offset", Vector2(0.0, shake_amount * 0.7), shake_duration).set_ease(Tween.EASE_IN_OUT)
	shake_tween.tween_property(sprite, "offset", Vector2.ZERO, shake_duration).set_ease(Tween.EASE_IN_OUT)
	
	if side == SIDE_LEFT:
		_left_idle_tweens.append(shake_tween)
	else:
		_right_idle_tweens.append(shake_tween)


func _play_dialogue_change_effect(sprite: Sprite2D, side: String, expression: String, _is_new: bool) -> void:
	"""Разнообразные живые VN-жесты под эмоцию, чтобы смена спикера ощущалась органично."""
	_kill_change_tween(side)

	var original_pos: Vector2 = _left_current_position if side == SIDE_LEFT else _right_current_position
	var settled_scale: Vector2 = _get_settled_scale(side)
	var toward_center: float = 1.0 if side == SIDE_LEFT else -1.0

	sprite.rotation_degrees = 0.0
	sprite.offset = Vector2.ZERO

	# Выбираем жест по эмоции (7 разных характеров вместо одного шаблонного эффекта)
	var gesture := "nod"
	var base_expr := expression.trim_prefix("casual_").trim_prefix("officer_")
	match base_expr:
		"worried", "nervous", "scared", "fear", "cry", "shocked", "chief_shocked", "nervous_factory", "asking_money":
			gesture = "shiver"
		"angry", "angry_factory", "determined", "determined_factory", "determined_fabric", "chief_shouting", "chief_furious", "chief_shouting_messenger", "chief_crazy_pointing":
			gesture = "lunge"
		"happy", "smile", "smiling", "tired_but_happy_factory", "chief_smile", "chief_sweating_proud", "chief_pointing_smile", "excited":
			gesture = "hop"
		"sad", "sad_factory", "tired", "panting", "tired_at_factory", "tired_factory", "facepalm":
			gesture = "slump"
		"thinking", "thinking_factory", "thoughtful", "surprised", "surprised_factory", "skeptic", "awkward", "blush", "embarrassed":
			gesture = "tilt"
		"serious", "serious_factory", "chief_serious_dark", "chief_smug", "chief_smoking", "smirk", "malicious", "hand", "offer_hand", "confident":
			gesture = "lean"
		_:
			# Спокойная речь: органично чередуем мягкий кивок и лёгкий наклон к собеседнику
			_neutral_gesture_index = (_neutral_gesture_index + 1) % 3
			gesture = "lean" if _neutral_gesture_index == 1 else "nod"

	var change_tween := create_tween()
	if side == SIDE_LEFT:
		_left_change_tween = change_tween
	else:
		_right_change_tween = change_tween

	match gesture:
		"shiver":
			# Быстрое нервное вздрагивание через offset + лёгкий шаг назад
			var amt := 3.0
			change_tween.tween_property(sprite, "scale", settled_scale * 0.99, 0.06).set_ease(Tween.EASE_OUT)
			change_tween.parallel().tween_property(sprite, "offset", Vector2(amt, 0.0), 0.05)
			change_tween.tween_property(sprite, "offset", Vector2(-amt, 0.0), 0.05)
			change_tween.tween_property(sprite, "offset", Vector2(amt * 0.5, 0.0), 0.05)
			change_tween.tween_property(sprite, "offset", Vector2.ZERO, 0.06)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale, 0.14).set_ease(Tween.EASE_OUT)

		"lunge":
			# Энергичный выпад вперёд к собеседнику (крик, решительность, злость)
			change_tween.tween_property(sprite, "scale", settled_scale * 1.032, 0.10).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			change_tween.parallel().tween_property(sprite, "position", original_pos + Vector2(toward_center * 8.0, -3.0), 0.10).set_ease(Tween.EASE_OUT)
			change_tween.parallel().tween_property(sprite, "rotation_degrees", toward_center * 0.9, 0.10).set_ease(Tween.EASE_OUT)
			change_tween.tween_property(sprite, "scale", settled_scale, 0.18).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "position", original_pos, 0.18).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "rotation_degrees", 0.0, 0.18).set_ease(Tween.EASE_IN_OUT)

		"hop":
			# Живой приподнятый отклик (улыбка, радость, азарт)
			change_tween.tween_property(sprite, "position:y", original_pos.y - 7.0, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			change_tween.parallel().tween_property(sprite, "rotation_degrees", toward_center * 1.0, 0.11).set_ease(Tween.EASE_OUT)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale * 1.012, 0.11).set_ease(Tween.EASE_OUT)
			change_tween.tween_property(sprite, "position:y", original_pos.y, 0.16).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "rotation_degrees", 0.0, 0.16).set_ease(Tween.EASE_IN_OUT)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale, 0.16).set_ease(Tween.EASE_IN_OUT)

		"slump":
			# Тяжёлый выдох / опускание плеч (усталость, грусть)
			change_tween.tween_property(sprite, "position:y", original_pos.y + 7.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale * 0.992, 0.18).set_ease(Tween.EASE_OUT)
			change_tween.tween_property(sprite, "position:y", original_pos.y, 0.24).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale, 0.24).set_ease(Tween.EASE_IN_OUT)

		"tilt":
			# Лёгкий вопросительный наклон головы (размышление, удивление)
			change_tween.tween_property(sprite, "rotation_degrees", -toward_center * 1.35, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale, 0.14).set_ease(Tween.EASE_OUT)
			change_tween.tween_property(sprite, "rotation_degrees", 0.0, 0.22).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

		"lean":
			# Мягкий наклон в сторону собеседника
			change_tween.tween_property(sprite, "position:x", original_pos.x + toward_center * 6.0, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "rotation_degrees", toward_center * 0.55, 0.14).set_ease(Tween.EASE_OUT)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale, 0.14).set_ease(Tween.EASE_OUT)
			change_tween.tween_property(sprite, "position:x", original_pos.x, 0.22).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "rotation_degrees", 0.0, 0.22).set_ease(Tween.EASE_IN_OUT)

		"nod":
			# Спокойный естественный кивок
			change_tween.tween_property(sprite, "position:y", original_pos.y + 4.5, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			change_tween.parallel().tween_property(sprite, "scale", settled_scale, 0.11).set_ease(Tween.EASE_OUT)
			change_tween.tween_property(sprite, "position:y", original_pos.y, 0.16).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


func _stop_idle_effects(side: String) -> void:
	"""Остановить эффекты живости для персонажа"""
	var sprite: Sprite2D
	var idle_tweens: Array[Tween]
	var original_pos: Vector2
	var original_scale: Vector2
	
	if side == SIDE_LEFT:
		_left_idle_gen += 1
		sprite = _left_sprite
		idle_tweens = _left_idle_tweens
		original_pos = _left_current_position
		original_scale = _get_settled_scale(SIDE_LEFT)
		_left_idle_tweens = []
	else:
		_right_idle_gen += 1
		sprite = _right_sprite
		idle_tweens = _right_idle_tweens
		original_pos = _right_current_position
		original_scale = _get_settled_scale(SIDE_RIGHT)
		_right_idle_tweens = []

	for tween in idle_tweens:
		if tween and tween.is_valid():
			tween.kill()

	if sprite:
		sprite.position = original_pos
		sprite.scale = original_scale
		sprite.offset = Vector2.ZERO
		sprite.rotation_degrees = 0.0

func hide_all() -> void:
	"""Скрыть всех персонажей"""
	if _focus_tween and _focus_tween.is_valid():
		_focus_tween.kill()
	_kill_change_tween(SIDE_LEFT)
	_kill_change_tween(SIDE_RIGHT)
	_stop_idle_effects(SIDE_LEFT)
	_stop_idle_effects(SIDE_RIGHT)
	_left_sprite.hide()
	_right_sprite.hide()
	_left_sprite.self_modulate = COLOR_SPEAKER_ACTIVE
	_right_sprite.self_modulate = COLOR_SPEAKER_ACTIVE
	_left_sprite.rotation_degrees = 0.0
	_right_sprite.rotation_degrees = 0.0
	_left_character = null
	_right_character = null
	_last_speaking_side = ""
	_left_focus_scale_mult = 1.0
	_right_focus_scale_mult = 1.0
	_camera_solo_side = ""
	if _solo_fade_tween and _solo_fade_tween.is_valid():
		_solo_fade_tween.kill()
	if _left_sprite:
		_left_sprite.modulate.a = 1.0
	if _right_sprite:
		_right_sprite.modulate.a = 1.0
