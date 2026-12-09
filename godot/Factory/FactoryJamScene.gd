extends Control

# === CONFIGURATION ===
const MAX_LIVES: int = 3
const TARGET_JARS_TO_WIN: int = 15
const BASE_JAR_SPEED: float = 210.0
const SPAWN_INTERVAL_START: float = 1.75
const MIN_SPAWN_INTERVAL: float = 0.75
const ACCELERATION_RATE: float = 0.06
const MIN_SCORE_TO_PAY: int = 8

const TEX_CONVEYOR: Texture2D = preload("res://Factory/conveyor.png")
const TEX_JAR_GOOD: Texture2D = preload("res://Factory/jar_filled.png")
const TEX_JAR_BAD: Texture2D = preload("res://Factory/jar_filled_bad.png")

# === ENUMS ===
enum BasketPos { LT = 0, LB = 1, RT = 2, RB = 3 }
enum Lane { LT = 0, LB = 1, RT = 2, RB = 3 }
enum GameState { WAITING, PLAYING, FINISHED }

# === STATE ===
var _state: int = GameState.WAITING
var _score: int = 0
var _lives: int = MAX_LIVES
var _current_basket: int = BasketPos.LB
var _spawn_timer: float = 0.0
var _current_spawn_interval: float = SPAWN_INTERVAL_START
var _input_cooldown: float = 0.0
var _last_size: Vector2 = Vector2.ZERO
var _result_emitted: bool = false

# === DATA CLASSES ===
class JarData:
	var node: Control
	var lane: int
	var progress: float = 0.0
	var speed: float
	var is_bad: bool

var _active_jars: Array[JarData] = []

# === NODES ===
@onready var _danila_sprites: Dictionary = {
	BasketPos.LT: $GameArea/DanilaLT,
	BasketPos.LB: $GameArea/DanilaLB,
	BasketPos.RT: $GameArea/DanilaRT,
	BasketPos.RB: $GameArea/DanilaRB
}
@onready var _jars_container: Control = $GameArea/JarsContainer
@onready var _ui_score: Label = $UI/InfoPanelContainer/InfoPanel/ScoreLabel
@onready var _ui_lives: Label = $UI/InfoPanelContainer/InfoPanel/LivesLabel
@onready var _ui_game_over: Panel = $UI/GameOverPanel
@onready var _ui_final_score: Label = $UI/GameOverPanel/FinalScoreLabel

# === SIGNALS ===
signal factory_game_finished(score: int, caught: int, broken: int)

func _ready() -> void:
	# Hide legacy GameLogic node warning if exists
	if has_node("FactoryJamGame"):
		get_node("FactoryJamGame").queue_free()
	
	_ui_game_over.visible = false
	
	# Fix container offsets to ensure precise positioning
	_jars_container.offset_left = 0
	_jars_container.offset_top = 0
	_jars_container.offset_right = 0
	_jars_container.offset_bottom = 0
	
	_update_lane_visuals()
	_update_basket_visuals()
	_update_ui()
	_setup_controls_hint_and_continue()
	
	# Auto-start after short delay
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree():
		return
	
	# Reset global variable to ensure no stale high scores affect dialogue
	if has_node("/root/Variables"):
		get_node("/root/Variables").add_variable("factory_jam_final_score", 0)
		
	_start_game()


func _setup_controls_hint_and_continue() -> void:
	# Controls hint at bottom
	var hint = Label.new()
	hint.name = "ControlsHint"
	hint.text = "Управление: WASD / Стрелки или клик по углу экрана • План смены: %d банок (избегайте зелёных!)" % TARGET_JARS_TO_WIN
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -42
	hint.offset_bottom = -10
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9, 0.85))
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hint.add_theme_constant_override("shadow_offset_y", 2)
	$UI.add_child(hint)

	# Early exit / skip button in top-right so player is never trapped in minigame
	if not $UI.get_node_or_null("FinishEarlyButton"):
		var skip_btn = Button.new()
		skip_btn.name = "FinishEarlyButton"
		skip_btn.text = "ЗАВЕРШИТЬ СМЕНУ >>"
		skip_btn.focus_mode = Control.FOCUS_NONE
		skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		skip_btn.offset_left = -255
		skip_btn.offset_top = 18
		skip_btn.offset_right = -20
		skip_btn.offset_bottom = 62
		skip_btn.add_theme_font_size_override("font_size", 16)
		skip_btn.pressed.connect(func():
			_end_game(false, true)
		)
		$UI.add_child(skip_btn)

	# Continue button inside GameOverPanel so player can read their results
	if _ui_game_over and not _ui_game_over.get_node_or_null("ContinueButton"):
		var btn = Button.new()
		btn.name = "ContinueButton"
		btn.text = "ПРОДОЛЖИТЬ"
		btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		btn.offset_left = -120
		btn.offset_top = -70
		btn.offset_right = 120
		btn.offset_bottom = -20
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(_emit_finished_once)
		_ui_game_over.add_child(btn)


func _emit_finished_once() -> void:
	if _result_emitted:
		return
	_result_emitted = true
	factory_game_finished.emit(_score, _score, MAX_LIVES - _lives)

func _update_lane_visuals() -> void:
	# Draw lines for visual reference
	var _set_line = func(name: String, lane_enum: int, flip: bool = false):
		var line = $GameArea.get_node_or_null(name)
		if line and line is Line2D:
			var coords = _get_lane_coords(lane_enum)
			if flip:
				line.points = PackedVector2Array([coords.end, coords.start])
			else:
				line.points = PackedVector2Array([coords.start, coords.end])
				
			line.width = 220.0 # Thicker conveyor to scale up texture
			line.default_color = Color.WHITE
			
			# Apply Texture
			if TEX_CONVEYOR:
				line.texture = TEX_CONVEYOR
				line.texture_mode = Line2D.LINE_TEXTURE_TILE
				line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	# Visual Chutes based on jar paths
	# Note: Right lanes flipped to correct texture direction
	_set_line.call("LaneLT", Lane.LT, false)
	_set_line.call("LaneLB", Lane.LB, false)
	_set_line.call("LaneRT", Lane.RT, true)
	_set_line.call("LaneRB", Lane.RB, true)

func _process(delta: float) -> void:
	if _state != GameState.PLAYING:
		# Still update layout in waiting state if needed
		if size != _last_size:
			_update_layout()
		return
	
	if size != _last_size:
		_update_layout()
		
	# 1. Spawning
	_process_spawner(delta)
	
	# 2. Movement & Physics
	_process_jars(delta)
	
	# 3. Input Cooldown
	if _input_cooldown > 0:
		_input_cooldown -= delta

func _input(event: InputEvent) -> void:
	if _state == GameState.FINISHED:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_emit_finished_once()
		return
	if _state != GameState.PLAYING: return
	if _input_cooldown > 0: return

	var old_pos = _current_basket
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_W, KEY_UP:
				if _current_basket == BasketPos.LB: _current_basket = BasketPos.LT
				elif _current_basket == BasketPos.RB: _current_basket = BasketPos.RT
			KEY_S, KEY_DOWN:
				if _current_basket == BasketPos.LT: _current_basket = BasketPos.LB
				elif _current_basket == BasketPos.RT: _current_basket = BasketPos.RB
			KEY_A, KEY_LEFT:
				if _current_basket == BasketPos.RT: _current_basket = BasketPos.LT
				elif _current_basket == BasketPos.RB: _current_basket = BasketPos.LB
			KEY_D, KEY_RIGHT:
				if _current_basket == BasketPos.LT: _current_basket = BasketPos.RT
				elif _current_basket == BasketPos.LB: _current_basket = BasketPos.RB
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var center: Vector2 = get_viewport_rect().size / 2.0
		var is_left: bool = event.position.x < center.x
		var is_top: bool = event.position.y < center.y
		if is_left and is_top: _current_basket = BasketPos.LT
		elif is_left and not is_top: _current_basket = BasketPos.LB
		elif not is_left and is_top: _current_basket = BasketPos.RT
		else: _current_basket = BasketPos.RB

	if old_pos != _current_basket:
		get_viewport().set_input_as_handled()
		_update_basket_visuals()

# === CORE LOGIC ===

func _start_game() -> void:
	_state = GameState.PLAYING
	_score = 0
	_lives = MAX_LIVES
	_active_jars.clear()
	_current_spawn_interval = SPAWN_INTERVAL_START
	_update_ui()
	AudioManager.play_event("minigame_start")
	print("FactoryJam: Started")

func _end_game(quota_reached: bool = false, exited_early: bool = false) -> void:
	if _state == GameState.FINISHED: return
	_state = GameState.FINISHED

	var skip_btn = $UI.get_node_or_null("FinishEarlyButton")
	if skip_btn:
		skip_btn.visible = false

	AudioManager.play_event("match_victory" if (quota_reached or _score >= MIN_SCORE_TO_PAY) else "match_defeat")

	if has_node("/root/Variables"):
		get_node("/root/Variables").add_variable("factory_jam_final_score", _score)

	# Clear remaining jars on conveyor
	for j in _active_jars.duplicate():
		_remove_jar(j)

	if exited_early:
		_emit_finished_once()
		return

	_ui_game_over.visible = true
	if quota_reached:
		_ui_final_score.text = "ПЛАН СМЕНЫ ВЫПОЛНЕН!\nПоймано банок: %d / %d\nБронислав выдаст премию!" % [_score, TARGET_JARS_TO_WIN]
	elif _score >= MIN_SCORE_TO_PAY:
		_ui_final_score.text = "Смена окончена!\nПоймано банок: %d / %d\nСтандартная ставка за смену." % [_score, TARGET_JARS_TO_WIN]
	else:
		_ui_final_score.text = "Смена окончена\nПоймано банок: %d / %d\nБронислав будет недоволен..." % [_score, TARGET_JARS_TO_WIN]

func _process_spawner(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer <= 0:
		_spawn_jar()
		_spawn_timer = _current_spawn_interval
		# Accelerate
		_current_spawn_interval = max(MIN_SPAWN_INTERVAL, _current_spawn_interval - ACCELERATION_RATE)

func _process_jars(delta: float) -> void:
	var to_remove: Array[JarData] = []
	
	for jar in _active_jars:
		# Move visual progress 0.0 -> 1.0
		# Calculate distance dynamically
		var coords = _get_lane_coords(jar.lane)
		var dist = coords.start.distance_to(coords.end)
		if dist <= 0.1: dist = 1.0 # Safety
		
		jar.progress += (jar.speed / dist) * delta
		_update_jar_visual(jar)
		
		if jar.progress >= 1.0:
			# Collision Check
			if jar.lane == _current_basket:
				_on_catch(jar)
				to_remove.append(jar)
			elif jar.progress >= 1.05:
				_on_miss(jar)
				to_remove.append(jar)
	
	for j in to_remove:
		_remove_jar(j)

func _spawn_jar() -> void:
	var lane = randi() % 4
	var is_bad = (randf() < 0.2) # 20% Rotten
	var speed = BASE_JAR_SPEED
	
	var node = TextureRect.new()
	var tex = TEX_JAR_BAD if is_bad else TEX_JAR_GOOD
	
	if tex:
		node.texture = tex
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.size = Vector2(80, 100)
	else:
		node.custom_minimum_size = Vector2(80, 100) # Fallback
	
	# Set pivot to center for correct rotation
	node.pivot_offset = node.size / 2.0
	
	if is_bad: node.modulate = Color.GREEN # Double ensure green
	
	_jars_container.add_child(node)
	
	var jar = JarData.new()
	jar.node = node
	jar.lane = lane
	jar.speed = speed
	jar.is_bad = is_bad
	_active_jars.append(jar)

func _remove_jar(jar: JarData) -> void:
	if jar.node: jar.node.queue_free()
	_active_jars.erase(jar)

# === EVENTS ===

func _on_catch(jar: JarData) -> void:
	if jar.is_bad:
		# Caught Bad = Penalty
		AudioManager.play_event("ingredient_wrong")
		_modify_lives(-1)
		_show_popup(jar.node.position, "-1 ЖИЗНЬ", Color.RED)
		_input_cooldown = 0.5 # Stun
	else:
		# Caught Good = Score
		AudioManager.play_event("ingredient_drop")
		_score += 1
		_update_ui()
		_show_popup(jar.node.position, "+1", Color.GREEN)
		if _score >= TARGET_JARS_TO_WIN:
			_end_game(true, false)

func _on_miss(jar: JarData) -> void:
	if jar.is_bad:
		# Missed Bad = Good (Ignore)
		pass
	else:
		# Missed Good = Penalty
		AudioManager.play_event("cook_fail")
		_modify_lives(-1)
		_show_popup(jar.node.position, "РАЗБИЛ!", Color.RED)

func _modify_lives(amount: int) -> void:
	_lives += amount
	_update_ui()
	if _lives <= 0:
		_end_game()

# === VISUALS ===

func _update_layout() -> void:
	_last_size = size
	var center = get_viewport_rect().size / 2
	
	for s in _danila_sprites.values():
		if s: s.position = center
		
	_update_lane_visuals()

func _update_basket_visuals() -> void:
	for k in _danila_sprites:
		var sprite = _danila_sprites[k]
		if sprite: sprite.visible = (k == _current_basket)

func _update_jar_visual(jar: JarData) -> void:
	# Visual Trajectory (Diagonal Chutes)
	var coords = _get_lane_coords(jar.lane)
	var start = coords.start
	var end = coords.end
	
	jar.node.position = start.lerp(end, jar.progress) - (jar.node.size / 2)
	
	# Perpendicular alignment (no spin)
	var direction = (end - start).normalized()
	# Angle + 90 degrees (PI/2) to face perpendicular to the path
	jar.node.rotation = direction.angle() + (PI / 2.0)

func _get_lane_coords(lane: int) -> Dictionary:
	var viewport_size = get_viewport_rect().size
	var center = viewport_size / 2
	
	var start = Vector2.ZERO
	var end = Vector2.ZERO
	
	# Relative offsets from 1920x1080 baseline:
	# Center (960, 540)
	# Basket Offsets: X +/- 300, Y +/- 100
	
	var basket_x_offset = 300
	var basket_y_offset_top = -100 # 440 - 540
	var basket_y_offset_bottom = 100 # 640 - 540
	
	# Start Y Offsets
	var start_y_offset_top = -340 # 200 - 540
	var start_y_offset_bottom = -32 # 508 - 540
	
	match lane:
		Lane.LT: 
			# Start Left Edge
			start = Vector2(0, center.y + start_y_offset_top)
			end = Vector2(center.x - basket_x_offset, center.y + basket_y_offset_top)
		Lane.LB:
			# Start Left Edge
			start = Vector2(0, center.y + start_y_offset_bottom)
			end = Vector2(center.x - basket_x_offset, center.y + basket_y_offset_bottom)
		Lane.RT:
			# Start Right Edge
			start = Vector2(viewport_size.x, center.y + start_y_offset_top)
			end = Vector2(center.x + basket_x_offset, center.y + basket_y_offset_top)
		Lane.RB:
			# Start Right Edge
			start = Vector2(viewport_size.x, center.y + start_y_offset_bottom)
			end = Vector2(center.x + basket_x_offset, center.y + basket_y_offset_bottom)
			
	return {"start": start, "end": end}

func _update_ui() -> void:
	if _ui_score: _ui_score.text = "План: %d / %d" % [_score, TARGET_JARS_TO_WIN]
	if _ui_lives: _ui_lives.text = "Жизни: %d" % max(0, _lives)

func _show_popup(pos: Vector2, text: String, color: Color) -> void:
	var label = Label.new()
	label.text = text
	label.modulate = color
	label.position = pos
	label.add_theme_font_size_override("font_size", 24)
	add_child(label)
	
	var tw = create_tween()
	tw.tween_property(label, "position:y", pos.y - 50, 0.5)
	tw.tween_callback(label.queue_free)
