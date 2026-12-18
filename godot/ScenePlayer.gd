## Loads and plays a scene's dialogue sequences, delegating to other nodes to display images or text.
class_name ScenePlayer
extends Control

signal scene_finished
signal restart_requested
signal transition_finished
signal scene_event(event_name, args)

const KEY_END_OF_SCENE := -1
const KEY_RESTART_SCENE := -2

var next_scene_path: String = ""

## Maps transition keys to a corresponding function to call.
const TRANSITIONS := {
	fade_in = "_appear_async",
	fade_out = "_disappear_async",
}

const CUTSCENE_PLAYER := preload("res://Cutscenes/CutscenePlayer.tscn")
const FACTORY_JAM_SCENE := preload("res://Factory/FactoryJamScene.tscn")
const CARD_GAME_SCENE := preload("res://CardGame/CardGameScene.tscn")
const CINEMATIC_LAYER_SCENE := preload("res://Cinematic/CinematicLayer.tscn")
const COOKING_SCENE := preload("res://Cooking/CookingScene.tscn")

var _scene_data := {}
var _cutscene_player: Control = null
var _minigame_instance: Control = null
var _cinematic_layer: Control = null
var _current_node_index := 0  # Track current position for save/load
var _current_background_id := ""  # Track current background for save/load
var _dialogue_history: Array[Dictionary] = []


func _ready() -> void:
	clip_contents = true
	add_to_group("ScenePlayer")


func get_current_position() -> int:
	"""Returns the current dialogue node index for save/load."""
	return _current_node_index


func get_current_background() -> String:
	return _current_background_id


func get_dialogue_history() -> Array[Dictionary]:
	return _dialogue_history


@onready var _text_box := $TextBox
@onready var _character_displayer := $CharacterDisplayer
@onready var _anim_player: AnimationPlayer = $FadeAnimationPlayer
@onready var _background := $Background


func run_scene(start_key: int = 0, restored_background: String = "") -> void:
	# Ensure all @onready variables are initialized
	if not is_node_ready():
		await ready
	
	# If resuming from a saved position, restore background
	if restored_background != "":
		_apply_background(restored_background)
	elif start_key > 0:
		_restore_background_for_position(start_key)
	
	var key = start_key
	_current_node_index = start_key
	while key != KEY_END_OF_SCENE:
		if not is_inside_tree():
			return
		_current_node_index = key  # Update position tracker
		if not _scene_data.has(key):
			break
		
		var node: SceneTranspiler.BaseNode = _scene_data[key]
			
		var character: Character = null
		if "character" in node and node.character != "":
			if node.character.begins_with("==="):
				character = null
			else:
				character = ResourceDB.get_character(node.character)
		else:
			character = ResourceDB.get_narrator()
		
		if not character:
			var char_id = node.character if "character" in node and node.character != "" else "narrator"
			
			if not char_id.begins_with("==="):
				push_error("Character not found: " + char_id)
				character = ResourceDB.get_narrator()
			
			if not character and not char_id.begins_with("==="):
				push_error("Narrator not found! Creating fallback character.")
				character = Character.new()
				character.id = "narrator"
				character.display_name = ""
				character.images = {"neutral": null}

		# Emit event if present
		if node.event and not node.event.is_empty():
			var evt_name = node.event.get("name", "")
			var evt_args = node.event.get("args", [])
			if evt_name != "":
				scene_event.emit(evt_name, evt_args)
				
				if evt_name == "shake_camera":
					var intensity = float(evt_args[0]) if evt_args.size() > 0 else 1.0
					_trigger_screen_shake(intensity)
				elif evt_name == "play_music" or evt_name == "play_bgm":
					if evt_args.size() > 0:
						var track_path := str(evt_args[0])
						var fade_s := float(evt_args[1]) if evt_args.size() > 1 else AudioManager.CROSSFADE_TIME
						var target_db := float(evt_args[2]) if evt_args.size() > 2 else AudioManager.get_recommended_bgm_db(track_path)
						AudioManager.play_bgm(track_path, fade_s, target_db)
				elif evt_name == "stop_music" or evt_name == "stop_bgm":
					var fade_s := float(evt_args[0]) if evt_args.size() > 0 else AudioManager.CROSSFADE_TIME
					AudioManager.stop_bgm(fade_s)
				elif evt_name == "music_and_event":
					var track_path := str(evt_args[0]) if evt_args.size() > 0 else ""
					var fade_s := float(evt_args[1]) if evt_args.size() > 1 else AudioManager.CROSSFADE_TIME
					if track_path == "":
						AudioManager.stop_bgm(fade_s)
					else:
						AudioManager.play_bgm(track_path, fade_s, AudioManager.get_recommended_bgm_db(track_path))
					if evt_args.size() > 2 and str(evt_args[2]) != "":
						AudioManager.play_event(str(evt_args[2]))
				elif evt_name == "shake_music_and_event":
					var intensity := float(evt_args[0]) if evt_args.size() > 0 else 0.5
					var track_path := str(evt_args[1]) if evt_args.size() > 1 else ""
					var fade_s := float(evt_args[2]) if evt_args.size() > 2 else AudioManager.CROSSFADE_TIME
					_trigger_screen_shake(intensity)
					if track_path == "":
						AudioManager.stop_bgm(fade_s)
					else:
						AudioManager.play_bgm(track_path, fade_s, AudioManager.get_recommended_bgm_db(track_path))
					if evt_args.size() > 3 and str(evt_args[3]) != "":
						AudioManager.play_event(str(evt_args[3]))
				elif evt_name == "play_sfx":
					if evt_args.size() > 0:
						var vol = float(evt_args[1]) if evt_args.size() > 1 else -5.0
						AudioManager.play_sfx(str(evt_args[0]), vol)
				elif evt_name == "play_event":
					if evt_args.size() > 0:
						AudioManager.play_event(str(evt_args[0]))
				elif evt_name == "play_ambience":
					if evt_args.size() > 0:
						AudioManager.play_ambience(str(evt_args[0]))
				elif evt_name == "stop_ambience":
					AudioManager.stop_ambience()
				elif evt_name == "shake_and_play_sfx":
					var intensity = float(evt_args[0]) if evt_args.size() > 0 else 1.0
					_trigger_screen_shake(intensity)
					if evt_args.size() > 1:
						var vol = float(evt_args[2]) if evt_args.size() > 2 else -5.0
						AudioManager.play_sfx(str(evt_args[1]), vol)
				elif evt_name == "shake_and_play_event":
					var intensity = float(evt_args[0]) if evt_args.size() > 0 else 1.0
					_trigger_screen_shake(intensity)
					if evt_args.size() > 1:
						AudioManager.play_event(str(evt_args[1]))

		if node is SceneTranspiler.BackgroundCommandNode:
			_apply_background(node.background)

			# Hide cinematic layer BEFORE running fade_in so old CG never flashes during background fade-in!
			var screen_black: bool = ($ColorRect and $ColorRect.modulate.a > 0.9)
			if _cinematic_layer and _cinematic_layer.visible:
				if screen_black:
					_cinematic_layer.hide()
					_cinematic_layer.reset_layer()
				else:
					await _cinematic_layer.fade_out_and_hide(0.45)
					if not is_inside_tree():
						return

			# Handle transition if specified
			if "transition" in node and node.transition != "" and TRANSITIONS.has(node.transition):
				var skip_redundant_fade_in: bool = (node.transition == "fade_in" and $ColorRect and $ColorRect.modulate.a < 0.1)
				if not skip_redundant_fade_in:
					call(TRANSITIONS[node.transition])
					await self.transition_finished
					if not is_inside_tree():
						return

		# Displaying a character (or balancing both sprites when the narrator speaks).
		var has_speaker: bool = ("character" in node and node.character != "" and character != null)
		if has_speaker:
			var side: String = "left"
			if "side" in node and node.side != "":
				side = node.side
			var animation: String = node.animation if "animation" in node else ""
			var expression: String = node.expression if "expression" in node else ""
			
			_character_displayer.display(character, side, expression, animation)
			if not "line" in node:
				await _character_displayer.display_finished
				if not is_inside_tree():
					return
		elif "line" in node and _character_displayer != null:
			_character_displayer.set_narrator_focus()

		# Normal text reply.
		if "line" in node:
			await _ensure_visible()
			if not is_inside_tree():
				return
			
			if not _text_box.visible or _text_box.self_modulate.a < 0.5:
				_text_box.show()
				await _text_box.fade_in_async()
				if not is_inside_tree():
					return
			await get_tree().process_frame
			if not is_inside_tree():
				return
			
			var display_name = ""
			var speaker_id = ""
			if has_speaker:
				display_name = tr(character.display_name) if character else "Unknown"
				speaker_id = character.id if "id" in character else str(node.character)
				if has_node("/root/GameGlobal") and GameGlobal.has_method("register_met_character"):
					GameGlobal.register_met_character(speaker_id)
			
			var text_to_show = node.line
			if "translation_key" in node and node.translation_key != "":
				var translated = tr(node.translation_key)
				if translated != node.translation_key and translated.strip_edges() != "":
					text_to_show = translated
			
			var resolved_text: String = _text_box.display(text_to_show, display_name, -1.0, speaker_id)
			_record_history(display_name, resolved_text)
			AudioManager.play_event("text_appear")
			await _text_box.next_requested
			if not is_inside_tree():
				return
			key = node.next

		# Transition animation.
		elif node is SceneTranspiler.TransitionCommandNode:
			if node.transition != "" and TRANSITIONS.has(node.transition):
				# Prevent duplicate fade_in flash/sound if a cinematic reveal already lifted the black curtain!
				var already_visible: bool = (node.transition == "fade_in" and $ColorRect and $ColorRect.modulate.a < 0.1)
				if not already_visible:
					AudioManager.play_event("transition_fade")
					call(TRANSITIONS[node.transition])
					if node.transition == "fade_out" and _character_displayer != null:
						if not (_cinematic_layer and _cinematic_layer.visible):
							_character_displayer.clear_characters()
					await self.transition_finished
					if not is_inside_tree():
						return
			key = node.next

		# Cutscene video playback
		elif node is SceneTranspiler.CutsceneCommandNode:
			await _play_cutscene(node.video_path, node.can_skip, node.auto_continue)
			if not is_inside_tree():
				return
			key = node.next

		# Minigame
		elif node is SceneTranspiler.MinigameCommandNode:
			await _play_minigame(node.minigame_name)
			if not is_inside_tree():
				return
			key = node.next
			if _text_box and not _text_box.visible:
				_text_box.show()
			await get_tree().process_frame

		# Manage variables
		elif node is SceneTranspiler.SetCommandNode:
			if node.symbol == "system_pass_time":
				AudioManager.play_event("time_pass")
				var time = int(Variables.get_variable("current_time", 0))
				time += int(node.value)
				if time >= 4:
					time -= 4
					var day = int(Variables.get_variable("current_day", 1))
					if day == 0: day = 1
					Variables.add_variable("current_day", day + 1)
				Variables.add_variable("current_time", time)
				Variables.add_variable("is_night", 1 if time == 3 else 0)
			elif node.symbol == "system_sleep":
				AudioManager.play_event("sleep")
			else:
				Variables.add_variable(node.symbol, node.value)
				if node.symbol == "academy_done" and int(node.value) == 1 and has_node("/root/GameGlobal"):
					GameGlobal.unlock_danila_officer_outfit()
					GameGlobal.unlock_achievement("agent_zero")
			key = node.next

		# Change to another scene
		elif node is SceneTranspiler.SceneCommandNode:
			if node.scene_path == "next_scene" or node.scene_path == "WorldMap":
				next_scene_path = ""
				key = KEY_END_OF_SCENE
			else:
				next_scene_path = node.scene_path
				key = KEY_END_OF_SCENE

		# Restart current scene
		elif node is SceneTranspiler.RestartCommandNode:
			restart_requested.emit()
			return

		# Shake screen / camera
		elif node is SceneTranspiler.ShakeCommandNode:
			_trigger_screen_shake(node.intensity)
			key = node.next

		# Wait pause
		elif node is SceneTranspiler.WaitCommandNode:
			if node.duration > 0.0:
				await get_tree().create_timer(node.duration).timeout
				if not is_inside_tree():
					return
			key = node.next

		# Unlock Card/Dossier
		elif node is SceneTranspiler.UnlockCommandNode:
			AudioManager.play_event("unlock")
			GameGlobal.unlock_card(node.card_id)
			key = node.next

		# Unlock Achievement
		elif node is SceneTranspiler.AchievementCommandNode:
			AudioManager.play_event("unlock")
			if GameGlobal.has_method("unlock_achievement"):
				GameGlobal.unlock_achievement(node.achievement_id)
			key = node.next

		# Cinematic CG
		elif node is SceneTranspiler.CinematicCommandNode:
			await _play_cinematic(node)
			if not is_inside_tree():
				return
			key = node.next

		# Choices.
		elif node is SceneTranspiler.ChoiceTreeNode:
			await _ensure_visible()
			if not is_inside_tree():
				return

			AudioManager.play_event("choice_appear")
			_text_box.display_choice(node.choices)

			key = await _text_box.choice_made
			if not is_inside_tree():
				return
			AudioManager.play_event("choice_select")

			if key == KEY_RESTART_SCENE:
				restart_requested.emit()
				return
		elif node is SceneTranspiler.ConditionalTreeNode:
			var variables_list: Dictionary = Variables.get_stored_variables_list()

			if _evaluate_condition(node.if_block.condition, variables_list):
				key = node.if_block.next
			else:
				var elif_condition_fulfilled := false
				for block in node.elif_blocks:
					if _evaluate_condition(block.condition, variables_list):
						key = block.next
						elif_condition_fulfilled = true
						break

				if not elif_condition_fulfilled:
					if node.else_block:
						key = node.else_block.next
					else:
						key = node.next

		else:
			key = node.next

	if is_inside_tree():
		_character_displayer.hide()
		scene_finished.emit()


func _apply_background(bg_id: String) -> void:
	_current_background_id = bg_id
	if bg_id == "black":
		if _background:
			_background.texture = null
		return
	var bg: Background = ResourceDB.get_background(bg_id)
	if bg and bg.texture:
		if _background:
			_background.texture = bg.texture
			_try_unlock_gallery_photo(bg_id)
			if has_node("/root/AudioManager"):
				AudioManager.play_ambience_for_background(bg_id)
		else:
			push_error("Background node not ready!")
	else:
		push_error("Background not found: " + bg_id)


func _record_history(speaker: String, line_text: String) -> void:
	_dialogue_history.append({
		"speaker": speaker,
		"text": line_text,
	})
	if _dialogue_history.size() > 200:
		_dialogue_history.pop_front()
	if _text_box and _text_box.has_method("set_dialogue_history"):
		_text_box.set_dialogue_history(_dialogue_history)


func _trigger_screen_shake(intensity: float = 1.0) -> void:
	if _cinematic_layer and _cinematic_layer.visible:
		_cinematic_layer.trigger_impact(intensity)
		return
	var target: Control = _background if _background else self
	target.pivot_offset = target.size * 0.5
	var base_pos := Vector2.ZERO
	var mag := clampf(14.0 * intensity, 4.0, 32.0)
	target.scale = Vector2(1.06, 1.06)
	var tw := create_tween()
	for i in range(6):
		var decay := 1.0 - (float(i) / 6.0)
		var off := Vector2(randf_range(-mag, mag) * decay, randf_range(-mag, mag) * decay)
		tw.tween_property(target, "position", base_pos + off, 0.04)
	tw.tween_property(target, "position", base_pos, 0.05)
	tw.parallel().tween_property(target, "scale", Vector2.ONE, 0.08)


func load_scene(dialogue: SceneTranspiler.DialogueTree) -> void:
	# The main script
	_scene_data = dialogue.nodes
	_current_node_index = dialogue.index # Start at the beginning? No, typically 0/start_key

func load_scene_from_file(path: String) -> void:
	var dialogue_tree: SceneTranspiler.DialogueTree = null
	
	if path.ends_with(".json"):
		print("Loading JSON scene: " + path)
		AudioManager.play_scene_bgm(path)
		var loader = JSONDialogueLoader.new()
		dialogue_tree = loader.load_scene(path)
	elif path.ends_with(".txt"):
		print("Loading TXT scene: " + path)
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			var lexer = SceneLexer.new()
			var parser = SceneParser.new()
			var transpiler = SceneTranspiler.new()
			
			var tokens = lexer.tokenize(content)
			var ast = parser.parse(tokens)
			dialogue_tree = transpiler.transpile(ast, 0)
		else:
			push_error("Failed to open file: " + path)
			return
	
	if dialogue_tree:
		load_scene(dialogue_tree)
	else:
		push_error("Failed to load scene from: " + path)


func _restore_background_for_position(start_key: int) -> void:
	"""Finds and applies the most recent background command before the given position."""
	# Scan backwards from start_key to find the last background command
	var key = start_key - 1
	while key >= 0:
		if _scene_data.has(key):
			var node = _scene_data[key]
			if node is SceneTranspiler.BackgroundCommandNode:
				# Found the background! Apply it (restores texture, ID, and matching ambience)
				_apply_background(node.background)
				print("Restored background: ", node.background)
				break
		key -= 1
	
	# If no background found, that's okay - some scenes start without one


func _appear_async() -> void:
	# Убеждаемся, что text_box видим
	if _text_box:
		_text_box.show()
	_anim_player.play("fade_in")
	await _anim_player.animation_finished
	#await _text_box.fade_in_async().completed
	if _text_box:
		await _text_box.fade_in_async()
	transition_finished.emit()


func _ensure_visible() -> void:
	"""Check if the screen is faded out (black) and fade it in if necessary."""
	# Check if the fade overlay is visible/opaque
	var color_rect = $ColorRect
	if color_rect and color_rect.modulate.a > 0.9: # If almost fully opaque
		print("Auto-fading in because screen is black.")
		await _appear_async()


func _disappear_async() -> void:
	#await _text_box.fade_out_async().completed
	if _text_box:
		await _text_box.fade_out_async()
	_anim_player.play("fade_out")
	await _anim_player.animation_finished
	transition_finished.emit()


## Проиграть кат-сцену
func _play_cutscene(video_path: String, can_skip: bool, auto_continue: bool) -> void:
	# Создать плеер если его нет
	if not _cutscene_player:
		_cutscene_player = CUTSCENE_PLAYER.instantiate()
		add_child(_cutscene_player)
	
	# Скрыть UI визуальной новеллы
	_text_box.hide()
	_character_displayer.hide()
	
	# Проиграть видео
	_cutscene_player.play_cutscene(video_path, can_skip, auto_continue)
	await _cutscene_player.cutscene_finished
	
	# Показать UI обратно
	_text_box.show()
	_character_displayer.show()


func _play_minigame(minigame_name: String) -> void:
	"""Проиграть мини-игру"""
	match minigame_name:
		"factory_jam", "jam_factory", "расфасовка":
			print("ScenePlayer: Matched factory_jam")
			await _play_factory_jam_game()
		"card_game", "cards", "карты", "21", "очки":
			print("ScenePlayer: Matched card_game")
			await _play_card_game()
		"cooking", "varka", "варка":
			print("ScenePlayer: Matched cooking")
			await _play_cooking_game()
		_:
			push_error("Unknown minigame: " + minigame_name)
			print("ScenePlayer: Unknown minigame name: ", minigame_name)


func _play_factory_jam_game() -> void:
	"""Проиграть мини-игру расфасовки повидла"""
	# Score reset is handled by the mini-game scene itself.
	
	# Создать экземпляр мини-игры
	# ... instantiation logic stays same ...
	# Just checking if I can use ... to skip lines in replace_file_content? No, I must provide complete chunks.
	if not _minigame_instance and FACTORY_JAM_SCENE:
		_minigame_instance = FACTORY_JAM_SCENE.instantiate()
		if _minigame_instance:
			add_child(_minigame_instance)
	
	if not _minigame_instance:
		push_error("Failed to create FactoryJamScene instance")
		return
	
	# Подключить сигнал окончания (если еще не подключен)
	if _minigame_instance.has_signal("factory_game_finished"):
		# Отключаем предыдущее подключение, если есть
		if _minigame_instance.factory_game_finished.is_connected(_on_factory_game_finished):
			_minigame_instance.factory_game_finished.disconnect(_on_factory_game_finished)
		_minigame_instance.factory_game_finished.connect(_on_factory_game_finished)
	
	# Скрыть UI визуальной новеллы и заблокировать ввод TextBox на время мини-игры
	if _text_box:
		_text_box.set_input_blocked(true)
		_text_box.hide()
	if _character_displayer:
		_character_displayer.hide()
	
	# Ждать окончания игры
	await _minigame_instance.factory_game_finished
	
	# Удалить мини-игру
	if _minigame_instance:
		_minigame_instance.queue_free()
		_minigame_instance = null
	
	# Небольшая задержка, чтобы финальный клик/Enter в мини-игре не пролистал диалог
	await get_tree().create_timer(0.18).timeout
	if not is_inside_tree():
		return
	
	# Показать UI обратно и вернуть ввод
	if _text_box:
		_text_box.show()
		await get_tree().process_frame
		if is_instance_valid(_text_box):
			_text_box.set_input_blocked(false)
	if _character_displayer:
		_character_displayer.show()
		if is_inside_tree():
			await get_tree().process_frame


# ... (card game logic omitted) ...
	# Money is also awarded by the mini-game scene.


func _play_cinematic(node: SceneTranspiler.CinematicCommandNode) -> void:
	"""Plays a cinematic CG reveal and camera motion on the Cinematic Layer."""
	# 1. Instantiate layer if needed (placed above CharacterDisplayer, below TextBox & Fade ColorRect)
	if not _cinematic_layer:
		_cinematic_layer = CINEMATIC_LAYER_SCENE.instantiate()
		add_child(_cinematic_layer)
		if _text_box:
			move_child(_cinematic_layer, _text_box.get_index())

	var is_screen_black: bool = ($ColorRect and $ColorRect.modulate.a > 0.9)

	# Hide stale dialogue box cleanly during a timed new-CG reveal so the player enjoys unobstructed artwork
	if node.image_path != "" and node.duration > 0.0 and _text_box:
		_text_box.set_input_blocked(true)
		if not is_screen_black and _text_box.visible and _text_box.self_modulate.a > 0.1:
			await _text_box.fade_out_async()
			if not is_inside_tree():
				return
			_text_box.hide()

	if not _cinematic_layer.visible:
		_cinematic_layer.show()

	# 2. Show Image (instant behind black curtain, smooth fade otherwise)
	if node.image_path != "":
		_cinematic_layer.show_image(node.image_path, 0.65, is_screen_black)
		if "cg_intel_brochure" in node.image_path and has_node("/root/AudioManager"):
			AudioManager.play_event("paper_rustle")
		if "cg_intel_brochure" in node.image_path and has_node("/root/GameGlobal"):
			if not GameGlobal.is_photo_unlocked("photo_intel_brochure"):
				GameGlobal.unlock_photo("photo_intel_brochure")
		if has_node("/root/GameGlobal"):
			var cg_photo_map := {
				"cg_chief_workout": "photo_chief_workout",
				"cg_chief_kebab_throw": "photo_chief_kebab",
				"cg_chief_smoke_portraits": "photo_chief_smoke"
			}
			for cg_key in cg_photo_map:
				if cg_key in node.image_path:
					var pid: String = cg_photo_map[cg_key]
					if not GameGlobal.is_photo_unlocked(pid):
						GameGlobal.unlock_photo(pid)

	# 3. Apply Continuous Effects (Idle / Smooth Ken Burns / Camera Move)
	var is_deferred_burst: bool = is_screen_black and (node.effect == "impact" or node.effect.begins_with("flash"))
	if node.effect != "" and not is_deferred_burst:
		if node.effect in ["breathing", "shake", "handheld", "heartbeat", "wiggle", "bounce"]:
			_cinematic_layer.start_idle(node.effect)
		elif node.effect == "slow_zoom":
			_cinematic_layer.start_slow_zoom(1.0, 1.11, 11.0, Vector2(0, -10))
		elif node.effect == "slow_zoom_out":
			_cinematic_layer.start_slow_zoom(1.12, 1.0, 11.0, Vector2.ZERO)
		elif node.effect == "zoom_in":
			_cinematic_layer.move_camera(1.14, Vector2.ZERO, maxf(node.duration, 0.6))
		elif node.effect == "zoom_out":
			_cinematic_layer.start_slow_zoom(1.14, 1.0, maxf(node.duration, 0.8), Vector2.ZERO)
		elif node.effect == "pan_right":
			_cinematic_layer.move_camera(1.15, Vector2(-80, 0), maxf(node.duration, 0.8))
		elif node.effect == "pan_left":
			_cinematic_layer.move_camera(1.15, Vector2(80, 0), maxf(node.duration, 0.8))
		elif node.effect in ["sepia", "night", "danger", "bw", "dark", "normal"]:
			_cinematic_layer.apply_mood(node.effect, 1.0)
		elif node.effect.begins_with("flash"):
			var color = "white"
			if "red" in node.effect: color = "red"
			elif "black" in node.effect: color = "black"
			_cinematic_layer.trigger_flash(color, 0.5)
		elif node.effect == "impact":
			_cinematic_layer.trigger_impact(1.0)

	# 4. If screen was faded out, smoothly lift the black curtain directly onto the unobstructed CG!
	if is_screen_black and _anim_player:
		_anim_player.play("fade_in")
		await _anim_player.animation_finished
		if not is_inside_tree():
			return

	# Fire one-shot impact/flash AFTER lifting curtain so the player actually sees the slam!
	if is_deferred_burst:
		if node.effect.begins_with("flash"):
			var color = "white"
			if "red" in node.effect: color = "red"
			elif "black" in node.effect: color = "black"
			_cinematic_layer.trigger_flash(color, 0.5)
		elif node.effect == "impact":
			_cinematic_layer.trigger_impact(1.0)

	# 5. Hold unobstructed reveal beat if duration specified
	if node.duration > 0.0:
		var hold_s: float = node.duration
		if is_screen_black and not is_deferred_burst:
			hold_s = maxf(node.duration - 0.50, 0.35)
		await get_tree().create_timer(hold_s).timeout
		if not is_inside_tree():
			return

	if _text_box:
		_text_box.set_input_blocked(false)

func _on_factory_game_finished(score: int, jars_labeled: int, jars_missed: int) -> void:
	"""Мини-игра закончена"""
	print("ScenePlayer: Factory Jam Game finished. Score: %d" % score)
	Variables.add_variable("factory_jam_final_score", score)


func _play_card_game() -> void:
	"""Проиграть карточную игру"""
	# Создать экземпляр мини-игры
	if not _minigame_instance and CARD_GAME_SCENE:
		_minigame_instance = CARD_GAME_SCENE.instantiate()
		if _minigame_instance:
			add_child(_minigame_instance)
	
	if not _minigame_instance:
		push_error("Failed to create CardGameScene instance")
		return
	
	# Подключить сигнал окончания (если еще не подключен)
	if _minigame_instance.has_signal("card_game_finished"):
		# Отключаем предыдущее подключение, если есть
		if _minigame_instance.card_game_finished.is_connected(_on_card_game_finished):
			_minigame_instance.card_game_finished.disconnect(_on_card_game_finished)
		_minigame_instance.card_game_finished.connect(_on_card_game_finished)
	
	# Скрыть UI визуальной новеллы и заблокировать ввод TextBox
	if _text_box:
		_text_box.set_input_blocked(true)
		_text_box.hide()
	if _character_displayer:
		_character_displayer.hide()
	
	# Ждать окончания игры
	await _minigame_instance.card_game_finished
	
	# Удалить мини-игру
	if _minigame_instance:
		_minigame_instance.queue_free()
		_minigame_instance = null
	
	await get_tree().create_timer(0.18).timeout
	if not is_inside_tree():
		return
	
	# Показать UI обратно и вернуть ввод
	if _text_box:
		_text_box.show()
		await get_tree().process_frame
		if is_instance_valid(_text_box):
			_text_box.set_input_blocked(false)
	if _character_displayer:
		_character_displayer.show()
		if is_inside_tree():
			await get_tree().process_frame


func _on_card_game_finished(player_won: bool, player_score: int, dealer_score: int) -> void:
	"""Обработчик окончания карточной игры"""
	print("Card game finished! Player won: ", player_won, " (Player: ", player_score, ", Dealer: ", dealer_score, ")")
	
	if not player_won and player_score == 0 and dealer_score == 0:
		Variables.add_variable("card_game_skipped", 1)
		Variables.add_variable("card_game_won", 0)
	else:
		Variables.add_variable("card_game_skipped", 0)
		Variables.add_variable("card_game_won", 1 if player_won else 0)
		
	Variables.add_variable("card_game_player_score", player_score)
	Variables.add_variable("card_game_dealer_score", dealer_score)


func _play_cooking_game() -> void:
	"""Проиграть мини-игру ВАРКА"""
	print("ScenePlayer: Starting Cooking Game...")
	if _minigame_instance:
		print("ScenePlayer WARNING: _minigame_instance is not null! Cleaning up...")
		_minigame_instance.queue_free()
		_minigame_instance = null
		
	if not _minigame_instance and COOKING_SCENE:
		print("ScenePlayer: Instantiating Cooking Scene...")
		_minigame_instance = COOKING_SCENE.instantiate()
		if _minigame_instance:
			print("ScenePlayer: Adding Cooking Scene to tree...")
			add_child(_minigame_instance)
			print("ScenePlayer: Cooking Scene added.")
		else:
			push_error("ScenePlayer: Failed to instantiate COOKING_SCENE (null result).")
	
	if not _minigame_instance:
		push_error("Failed to create CookingScene instance. COOKING_SCENE resource: " + str(COOKING_SCENE))
		return
	
	# Connect signal
	if _minigame_instance.has_signal("cooking_finished"):
		if _minigame_instance.cooking_finished.is_connected(_on_cooking_game_finished):
			_minigame_instance.cooking_finished.disconnect(_on_cooking_game_finished)
		_minigame_instance.cooking_finished.connect(_on_cooking_game_finished)
	
	# Hide VN UI and block TextBox input
	print("ScenePlayer: Hiding UI...")
	if _text_box:
		_text_box.set_input_blocked(true)
		_text_box.hide()
	if _character_displayer: _character_displayer.hide()
	
	# Wait for finish
	print("ScenePlayer: Waiting for cooking_finished signal...")
	await _minigame_instance.cooking_finished
	print("ScenePlayer: Cooking Game Finished Signal Received.")
	
	# Cleanup
	if _minigame_instance:
		_minigame_instance.queue_free()
		_minigame_instance = null
	
	await get_tree().create_timer(0.18).timeout
	if not is_inside_tree():
		return
	
	# Restore UI
	if _text_box:
		_text_box.show()
		await get_tree().process_frame
		if is_instance_valid(_text_box):
			_text_box.set_input_blocked(false)
	if _character_displayer:
		_character_displayer.show()
		if is_inside_tree():
			await get_tree().process_frame

func _on_cooking_game_finished(score: int) -> void:
	print("Cooking game finished! Score: ", score)
	Variables.add_variable("cooking_score", score)


func _evaluate_condition(condition: SceneParser.BaseExpression, variables_list: Dictionary) -> bool:
	"""Оценить условие с переменными"""
	if not condition:
		return false
	
	# RAW STRING CONDITION (from JSON)
	if condition.type == "RAW_STRING":
		var condition_str = str(condition.value)
		
		# PRE-PROCESS: Auto-fill missing variables with 0 to prevent Expression crashes
		var regex = RegEx.new()
		if regex.compile("[a-zA-Z_]\\w*") == OK:
			for m in regex.search_all(condition_str):
				var w = m.get_string()
				if not w in ["and", "or", "not", "true", "false", "in", "null"] and not variables_list.has(w):
					variables_list[w] = 0
		
		# OPTIMIZED EXPRESSION EVALUATION
		var expression = Expression.new()
		var input_names_arr = variables_list.keys()
		var input_names = PackedStringArray()
		for n in input_names_arr:
			input_names.append(str(n))
		
		var input_values = variables_list.values()
		
		var error = expression.parse(condition_str, input_names)
		if error != OK:
			push_error("Expression parse error: " + expression.get_error_text() + " in " + condition_str)
			return false
			
		var result = expression.execute(input_values, self)
		if expression.has_execute_failed():
			push_error("Expression execution failed: " + condition_str)
			return false
			
		print("ScenePlayer EVAL RESULT (Optimized): ", result)
		return bool(result)

	# Если условие - массив выражений (например, ["factory_jam_labeled", ">=", "15"])
	if condition.value is Array:
		var expressions = condition.value
		if expressions.size() == 0:
			return false
		
		# Собираем строку условия
		var condition_str = ""
		for expr in expressions:
			if expr is SceneParser.BaseExpression:
				# Проверяем тип через строку, так как это может быть TOKEN_TYPES
				var expr_type = expr.type
				if expr_type == SceneLexer.TOKEN_TYPES.SYMBOL or expr_type == "Symbol":
					# Это переменная или оператор
					var val = str(expr.value)  # Преобразуем в строку для безопасности
					if variables_list.has(val):
						# Заменяем переменную на её значение
						var var_value = variables_list[val]
						# Преобразуем в строку для безопасной конкатенации
						if var_value is String:
							# Если это строка-число, используем как есть (без кавычек)
							if var_value.is_valid_int() or var_value.is_valid_float():
								condition_str += var_value
							else:
								condition_str += '"' + var_value + '"'
						elif var_value is int or var_value is float:
							# Число преобразуем в строку
							condition_str += str(var_value)
						else:
							# Другие типы тоже в строку
							condition_str += str(var_value)
					else:
						# Если слово похоже на название переменной, но его нет - ставим 0
						if val.is_valid_identifier() and not val in ["and", "or", "not", "true", "false"]:
							condition_str += "0"
						else:
							condition_str += val
				elif expr_type == SceneLexer.TOKEN_TYPES.STRING_LITERAL or expr_type == "String":
					condition_str += '"' + str(expr.value) + '"'
				else:
					condition_str += str(expr.value)
			else:
				condition_str += str(expr)
		
		# Выполняем выражение
		if condition_str != "":
			print("ScenePlayer: Evaluating condition array: ", condition_str)
			# Безопасное выполнение выражения
			var script = GDScript.new()
			var script_code = "func eval():\n\treturn " + condition_str
			
			print("ScenePlayer EVAL DEBUG: condition_str='%s'" % condition_str)
			
			script.set_source_code(script_code)
			var parse_result = script.reload()
			if parse_result != OK:
				push_error("Failed to parse condition: " + condition_str)
				return false
			var obj = RefCounted.new()
			obj.set_script(script)
			if not obj.has_method("eval"):
				push_error("Script does not have eval method")
				return false
			var result = obj.eval()
			print("ScenePlayer EVAL RESULT: ", result, " (type: ", typeof(result), ")")
			return bool(result)
	
	# Если условие - просто переменная (проверка на truthiness)
	# Проверяем тип через строку
	var condition_type = condition.type
	if condition_type == SceneLexer.TOKEN_TYPES.SYMBOL or condition_type == "Symbol":
		if variables_list.has(condition.value):
			var value = variables_list[condition.value]
			print("ScenePlayer: Checking single variable ", condition.value, " = ", value)
			# Преобразовать в bool, учитывая числа
			if value is String:
				if value.is_valid_int():
					return int(value) != 0
				elif value.is_valid_float():
					return float(value) != 0.0
			elif value is int or value is float:
				return value != 0
			return bool(value)
		else:
			print("ScenePlayer: Variable not found for condition: ", condition.value)
		return false
	
	return false




## Saves a dictionary representing a scene to the disk using `var2str`.
func _store_scene_data(data: Dictionary, path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(var_to_str(_scene_data))
	file.close()


## Maps background IDs to gallery photo IDs for auto-unlocking.
const _BG_TO_GALLERY := {
	"orphanhome": "photo_orphanage",
	"polish_home": "photo_polish_home",
	"polish_shop": "photo_shlomo_shop",
	"intelligence_hq": "photo_hq_bunker",
	"pizzeria_inside": "test_warsaw_3",
	"bar_inside": "test_warsaw_4",
	"polish_gateway": "test_warsaw_2",
	"warsaw_street": "test_warsaw_2",
	"factory_inside": "photo_factory",
	"office": "test_warsaw_6",
}

func _try_unlock_gallery_photo(background_id: String) -> void:
	"""Automatically unlocks a gallery photo when a matching background is shown."""
	if _BG_TO_GALLERY.has(background_id):
		var photo_id = _BG_TO_GALLERY[background_id]
		if not GameGlobal.is_photo_unlocked(photo_id):
			GameGlobal.unlock_photo(photo_id)
