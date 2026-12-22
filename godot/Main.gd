extends Node


@export var scripts : Array[String]

const SCENE_PLAYER := preload("res://ScenePlayer.tscn")
const SLOT_MACHINE_SCENE := preload("res://Casino/SlotMachineScene.tscn")
const MAIN_MENU_SCENE := preload("res://MainMenu.tscn")
const PAUSE_MENU_SCENE := preload("res://PauseMenu.tscn")
const WORLD_MAP_SCENE := preload("res://WorldMap.tscn")
const INTRO_CUTSCENE_SCENE := preload("res://IntroCutscene.tscn")
const WORLD_LOAD_SCRIPT := preload("res://WorldLoadTransition.gd")

var _current_scene_path: String = ""
var _pending_destination_scene: String = ""
var _scene_player: ScenePlayer = null
var _casino_instance: Control = null
var _main_menu_instance: Control = null
var _world_map_instance: Control = null
var _intro_cutscene_instance: Control = null
var _is_loading_world: bool = false


func _ready() -> void:
	# Сначала показываем кинематографическую заставку, потом меню
	_show_splash()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not get_tree().paused and not _is_loading_world:
			if _main_menu_instance != null or _intro_cutscene_instance != null or get_node_or_null("SplashScreen") != null:
				return
			show_pause_menu()
	elif event is InputEventKey and event.pressed and not event.echo:
		if _main_menu_instance != null or _intro_cutscene_instance != null or get_tree().paused or _is_loading_world:
			return
		if event.keycode == KEY_F5:
			GameGlobal.capture_pending_screenshot()
			GameGlobal.save_game(0)
			if has_node("/root/NotificationLayer"):
				get_node("/root/NotificationLayer").show_notification("Быстрое сохранение (F5)")
		elif event.keycode == KEY_F9:
			if GameGlobal.load_game(0):
				if has_node("/root/NotificationLayer"):
					get_node("/root/NotificationLayer").show_notification("Загружено быстрое сохранение (F9)")

func show_pause_menu():
	if PAUSE_MENU_SCENE:
		# Capture clean gameplay frame BEFORE PauseMenu overlays the screen
		GameGlobal.capture_pending_screenshot()
		var menu = PAUSE_MENU_SCENE.instantiate()
		add_child(menu)

func _show_splash() -> void:
	"""Показать заставку студии перед главным меню"""
	var splash_scene = load("res://SplashScreen.tscn")
	if splash_scene:
		var splash = splash_scene.instantiate()
		add_child(splash)
		splash.splash_finished.connect(show_main_menu)
	else:
		show_main_menu()

func show_main_menu() -> void:
	"""Показать главное меню"""
	if MAIN_MENU_SCENE:
		_main_menu_instance = MAIN_MENU_SCENE.instantiate()
		add_child(_main_menu_instance)
		
		if _main_menu_instance.has_signal("start_game_requested"):
			_main_menu_instance.start_game_requested.connect(_on_main_menu_start_game)
		if _main_menu_instance.has_signal("exit_requested"):
			_main_menu_instance.exit_requested.connect(func(): get_tree().quit())


func return_to_main_menu() -> void:
	"""Очищает все активные сцены и возвращает в главное меню"""
	_pending_destination_scene = ""
	if has_node("/root/AudioManager"):
		AudioManager.stop_all_gameplay_audio(0.35)
	if _scene_player:
		_scene_player.queue_free()
		_scene_player = null
		
	if _world_map_instance:
		_world_map_instance.queue_free()
		_world_map_instance = null
		
	if _casino_instance:
		_casino_instance.queue_free()
		_casino_instance = null
		
	if _main_menu_instance:
		_main_menu_instance.queue_free()
		_main_menu_instance = null

	if _intro_cutscene_instance:
		_intro_cutscene_instance.queue_free()
		_intro_cutscene_instance = null
		
	show_main_menu()


func show_casino() -> void:
	"""Показать слот-машину в начале игры"""
	if SLOT_MACHINE_SCENE:
		_casino_instance = SLOT_MACHINE_SCENE.instantiate()
		add_child(_casino_instance)
		
		# Подключить сигнал окончания казино
		if _casino_instance.has_signal("casino_finished"):
			_casino_instance.casino_finished.connect(_on_casino_finished)
	# Fallback if slot machine fails to load
	else:
		show_world_map()

func _on_casino_finished(is_win: bool) -> void:
	"""Казино закончено - переход к сюжету"""
	print("Казино закончено! Выигрыш: ", is_win)
	
	# Удалить казино
	if _casino_instance:
		_casino_instance.queue_free()
		_casino_instance = null
	
	# Загрузить хаб (карту)
	show_world_map()

func show_world_map() -> void:
	"""Показать глобальную карту (Hub) - Варшава (Пролог) или Обоянь"""
	_current_scene_path = ""
	
	if _scene_player:
		_scene_player.queue_free()
		_scene_player = null
		
	if WORLD_MAP_SCENE:
		_world_map_instance = WORLD_MAP_SCENE.instantiate()
		add_child(_world_map_instance)
		_world_map_instance.scene_requested.connect(_on_world_map_scene_requested)
		if _world_map_instance.has_signal("transit_event_requested"):
			_world_map_instance.transit_event_requested.connect(_on_world_map_transit_event_requested)
	else:
		push_error("WorldMap scene not found!")

func _on_world_map_scene_requested(path: String) -> void:
	_pending_destination_scene = ""
	if _world_map_instance:
		_world_map_instance.queue_free()
		_world_map_instance = null
		
	_play_scene_from_path(path)

func _on_world_map_transit_event_requested(event_path: String, destination_path: String) -> void:
	"""Plays a short random transit encounter on the way to destination_path without losing the trip or time."""
	_pending_destination_scene = destination_path
	if _world_map_instance:
		_world_map_instance.queue_free()
		_world_map_instance = null
	_play_scene_from_path(event_path)

func _play_scene_from_path(path: String, start_node: int = 0, restored_background: String = "") -> void:
	_current_scene_path = path

	if _scene_player:
		_scene_player.queue_free()

	_scene_player = SCENE_PLAYER.instantiate()
	add_child(_scene_player)
	
	AudioManager.play_scene_bgm(path)
	var loader = JSONDialogueLoader.new()
	var tree = loader.load_scene(path)
	if tree:
		_scene_player.load_scene(tree)
		_scene_player.scene_finished.connect(_on_ScenePlayer_scene_finished)
		_scene_player.restart_requested.connect(_on_ScenePlayer_restart_requested)
		_scene_player.run_scene(start_node, restored_background)
	else:
		push_error("Failed to load scene from path: " + path)
		show_world_map()


func start_story_test(path: String) -> void:
	"""Helper to run a specific scene file directly for testing."""
	_play_scene_from_path(path)


func get_current_state() -> Dictionary:
	"""Returns current game state for saving."""
	var state = {
		"scene_path": _current_scene_path,
		"node_index": 0,
		"background_id": ""
	}
	
	if _scene_player:
		state["node_index"] = _scene_player.get_current_position()
		state["background_id"] = _scene_player.get_current_background()
	
	return state


func _play_world_load_transition(badge: String, scene_path: String, on_midpoint: Callable) -> void:
	"""Plays the stylized noir 'ЗАГРУЗКА МИРА' sector transition cleanly around world/save loads."""
	var is_oboyan := false
	var day := 1
	var time_idx := 0
	var money := 0
	var currency := "zł"
	if has_node("/root/Variables"):
		var V = get_node("/root/Variables")
		is_oboyan = int(V.get_variable("warsaw_prologue_done", 0)) == 1
		day = maxi(1, int(V.get_variable("current_day", 1)))
		time_idx = clampi(int(V.get_variable("current_time", 0)), 0, 3)
	if has_node("/root/GameGlobal"):
		money = GameGlobal.player_money
		currency = GameGlobal.get_currency_symbol()
		if currency == "₽":
			is_oboyan = true

	var time_names := ["УТРО", "ДЕНЬ", "ВЕЧЕР", "НОЧЬ"]
	var loc_title := GameGlobal.get_scene_display_name(scene_path, is_oboyan) if has_node("/root/GameGlobal") else "КАРТА ГОРОДА"

	_is_loading_world = true
	var overlay = WORLD_LOAD_SCRIPT.new()
	overlay.badge_text = badge
	overlay.sector_text = "СЕКТОР // ОБОЯНЬ, КУРСКАЯ ОБЛ." if is_oboyan else "СЕКТОР // ВАРШАВА, ПРОЛОГ"
	overlay.title_text = loc_title
	overlay.meta_text = "ДЕНЬ %d  •  %s  •  %d %s" % [day, time_names[time_idx], money, currency]
	overlay.is_oboyan = is_oboyan
	add_child(overlay)
	overlay.transition_finished.connect(func(): _is_loading_world = false)
	overlay.run_transition(on_midpoint)


func load_from_state(state: Dictionary) -> void:
	"""Восстанавливает игру из сохранённого состояния через стилизованный экран загрузки мира."""
	_pending_destination_scene = ""
	if has_node("/root/AudioManager"):
		AudioManager.stop_menu_music_if_playing(0.3)
	var scene_path := str(state.get("scene_path", ""))
	var node_idx := int(state.get("node_index", 0))
	var bg_id := str(state.get("background_id", ""))

	_play_world_load_transition("ЗАГРУЗКА МИРА // АРХИВ", scene_path, func():
		if _scene_player:
			_scene_player.queue_free()
			_scene_player = null
		if _world_map_instance:
			_world_map_instance.queue_free()
			_world_map_instance = null
		if _casino_instance:
			_casino_instance.queue_free()
			_casino_instance = null
		if _main_menu_instance:
			_main_menu_instance.queue_free()
			_main_menu_instance = null
		if _intro_cutscene_instance:
			_intro_cutscene_instance.queue_free()
			_intro_cutscene_instance = null

		if scene_path != "":
			_play_scene_from_path(scene_path, node_idx, bg_id)
		else:
			show_world_map()
	)


func _on_main_menu_start_game() -> void:
	"""Начало игры из меню"""
	if has_node("/root/AudioManager"):
		AudioManager.stop_menu_music_if_playing(0.25)
	# Check if there's a pending load from main menu
	var has_pending_load = GameGlobal.save_data.has("pending_load")
	
	if _main_menu_instance:
		_main_menu_instance.queue_free()
		_main_menu_instance = null
	
	# Small delay to ensure menu is cleaned up
	await get_tree().process_frame
	
	if has_pending_load:
		var pending = GameGlobal.save_data["pending_load"]
		GameGlobal.save_data.erase("pending_load")
		
		print("Loading from saved position: scene=%s, node=%d" % [pending.get("scene_path", ""), pending.get("node_index", 0)])
		
		# Load the game
		await get_tree().process_frame
		load_from_state(pending)
	else:
		# Normal new game start — play kinetic detective/spy intro cold open, then St. Lawrence Orphanage!
		Variables.clear_all_variables()
		if GameGlobal and GameGlobal.has_method("reset_new_game"):
			GameGlobal.reset_new_game()
		Variables.add_variable("current_day", 1)
		Variables.add_variable("current_time", 0)
		Variables.add_variable("is_night", 0)
		Variables.add_variable("hunger", 100)
		Variables.add_variable("energy", 100)
		Variables.add_variable("days_left", -1)
		show_intro_cutscene()


func show_intro_cutscene() -> void:
	"""Кинематографическая детективно-шпионская заставка перед прологом в приюте Святого Лаврентия."""
	if _intro_cutscene_instance:
		_intro_cutscene_instance.queue_free()
		_intro_cutscene_instance = null
	if INTRO_CUTSCENE_SCENE:
		_intro_cutscene_instance = INTRO_CUTSCENE_SCENE.instantiate()
		_intro_cutscene_instance.mode = "opening"
		add_child(_intro_cutscene_instance)
		_intro_cutscene_instance.intro_finished.connect(_on_intro_cutscene_finished)
	else:
		_play_scene_from_path("res://Story/00_Warsaw/01_intro_streets.json")


func _on_intro_cutscene_finished() -> void:
	_intro_cutscene_instance = null
	_play_scene_from_path("res://Story/00_Warsaw/01_intro_streets.json")


func show_agent_reveal_card() -> void:
	"""Взрывная карточка в стиле TF2 «Представляем класс: ПОЛЬСКИЙ ШПИОН» после выпуска из Академии."""
	if _scene_player:
		_scene_player.queue_free()
		_scene_player = null
	if _intro_cutscene_instance:
		_intro_cutscene_instance.queue_free()
		_intro_cutscene_instance = null
	if INTRO_CUTSCENE_SCENE:
		_intro_cutscene_instance = INTRO_CUTSCENE_SCENE.instantiate()
		_intro_cutscene_instance.mode = "agent_reveal"
		add_child(_intro_cutscene_instance)
		_intro_cutscene_instance.intro_finished.connect(_on_agent_reveal_finished)
	else:
		show_world_map()


func _on_agent_reveal_finished() -> void:
	_intro_cutscene_instance = null
	_play_world_load_transition("ПЕРЕБРОСКА В СЕКТОР", "", func():
		show_world_map()
	)


func _on_ScenePlayer_scene_finished() -> void:
	# Если закончилась дорожная случайная встреча — доставляем игрока в изначально выбранную локацию БЕЗ траты времени
	if _pending_destination_scene != "":
		var dest := _pending_destination_scene
		_pending_destination_scene = ""
		Variables.add_variable("random_event_is_transit", 0)
		_play_scene_from_path(dest)
		return

	# Посвящение в Агента Ноль после выпускного экзамена в Академии -> карточка TF2 «ПОЛЬСКИЙ ШПИОН»!
	if _current_scene_path.ends_with("06_academy.json") \
		and int(Variables.get_variable("academy_done", 0)) == 1 \
		and int(Variables.get_variable("agent_card_shown", 0)) == 0:
		Variables.add_variable("agent_card_shown", 1)
		if GameGlobal and GameGlobal.has_method("unlock_danila_officer_outfit"):
			GameGlobal.unlock_danila_officer_outfit()
			GameGlobal.unlock_achievement("agent_zero")
		Variables.add_variable("academy_done_today", 0)
		Variables.add_variable("current_time", 0)
		Variables.add_variable("is_night", 0)
		Variables.add_variable("energy", 100)
		Variables.add_variable("hunger", 100)
		show_agent_reveal_card()
		return

	if _scene_player and _scene_player.next_scene_path != "":
		var next_path = _scene_player.next_scene_path
		_scene_player.next_scene_path = ""
		_play_scene_from_path(next_path)
		return

	# Нормализуем сытость и энергию в безопасный диапазон 0..100
	var cur_h := clampi(int(Variables.get_variable("hunger", 100)), 0, 100)
	var cur_e := clampi(int(Variables.get_variable("energy", 100)), 0, 100)
	Variables.add_variable("hunger", cur_h)
	Variables.add_variable("energy", cur_e)

	# Этап Академии (0..3): каждый тренировочный день заканчивается вечером/ночью — пора домой выспаться
	if _current_scene_path.ends_with("06_academy.json") and int(Variables.get_variable("academy_stage", 0)) < 5:
		Variables.add_variable("academy_done_today", 1)
		Variables.add_variable("current_time", 3)
		Variables.add_variable("is_night", 1)
		show_world_map()
		return

	# Вход/выход из квартиры, сон, пролог, брифинг штаба и экран провала НЕ прокручивают время
	if _current_scene_path.ends_with("08_home.json") \
		or _current_scene_path.ends_with("system_sleep.json") \
		or _current_scene_path.ends_with("01_intro_streets.json") \
		or _current_scene_path.ends_with("07_hq_briefing.json") \
		or _current_scene_path.ends_with("failed_mission.json"):
		show_world_map()
		return

	# Во время пролога время не продвигается само (до получения задания в штабе)
	var is_briefed = int(Variables.get_variable("hq_briefed", 0))
	if is_briefed == 0:
		show_world_map()
		return

	# === Продвижение времени после завершения сцены (action-based, как в VN) ===
	# Никогда не перескакиваем ночь (3) в утро без сна — новый день начинается только после сна дома!
	var time_idx = clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	if time_idx < 3:
		time_idx += 1
	Variables.add_variable("current_time", time_idx)
	Variables.add_variable("is_night", 1 if time_idx == 3 else 0)
	
	# Возвращаемся в хаб (Карту)
	show_world_map()

func _on_ScenePlayer_restart_requested() -> void:
	if _current_scene_path != "":
		_play_scene_from_path(_current_scene_path)
