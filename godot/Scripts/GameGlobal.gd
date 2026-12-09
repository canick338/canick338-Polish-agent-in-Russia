extends Node

# Глобальный синглтон для состояния игры, мета-прогрессии, сохранений и настроек.
# Доступен везде как 'GameGlobal'.

signal card_unlocked(card_id)
signal money_changed(new_amount)
signal gallery_photo_unlocked(photo_id)
signal achievement_unlocked(achievement_id)
signal text_speed_changed(new_speed)
signal speaker_focus_mode_changed(new_mode)

const SAVE_VERSION: int = 2
const SETTINGS_PATH := "user://settings.cfg"
const META_SAVE_PATH := "user://meta_progress.dat"
const MAX_TRANSACTIONS: int = 30

# === БАЗА ДАННЫХ КАРТОЧЕК (ДОСЬЕ) ===
const CARD_DATABASE = {
	"card_danila": {
		"name": "CHAR_DANILA",
		"description": "Агент польской разведки под прикрытием. Прошёл жёсткую школу выживания на улицах Варшавы. Его цель — проникнуть на завод и выяснить правду.",
		"texture_path": "res://Characters/Danila/Danil_stands_serious_pose.png",
		"bio": "Данила вырос сиротой. Его детство прошло в интернатах и на улицах, где он научился драться, воровать и оставаться незамеченным. В 18 лет он был завербован разведкой, которая увидела в нём потенциал идеального «призрака». Обоянь — его первое крупное задание за границей.",
		"relationships": "Привык не доверять никому, кроме себя. В Обояни действует под легендой польского бизнесмена Марека Ковальского.",
		"gallery": [
			"res://Characters/Danila/Danil_stands_serious_pose.png",
			"res://Characters/Danila/danila_happy.png"
		],
		"unlock_type": "event"
	},
	"card_bronislav": {
		"name": "CHAR_BOSS",
		"description": "Начальник завода. Жёсткий, подозрительный и не терпящий ошибок. Ходят слухи, что он замешан в тёмных делах.",
		"texture_path": "res://Characters/boss_of_factory/boss_of_factory.png",
		"bio": "Бронислав управляет заводом железной рукой уже 15 лет. Никто не знает, откуда он приехал, но его боятся все работники. Говорят, что у него есть связи с криминалом.",
		"relationships": "Взаимодействие началось напряжённо. Он сразу заметил новичка и дал понять, кто здесь главный. Нужно быть осторожным с ним.",
		"gallery": [
			"res://Characters/boss_of_factory/boss_of_factory.png",
			"res://Characters/boss_of_factory/boss_of_factory_angry.png"
		],
		"unlock_type": "event"
	},
	"card_worker": {
		"name": "CHAR_WORKER",
		"description": "Типичный трудяга завода. Любит поиграть в карты после смены и пожаловаться на жизнь. Может знать больше, чем говорит.",
		"texture_path": "res://Characters/Worker/worker_neutral.png",
		"bio": "Работает на заводе всю жизнь. Знает каждый винтик и каждый слух. Простой мужик, которого легко разговорить за кружкой пива, но его лояльность переменчива.",
		"relationships": "Через него можно узнать много интересного о внутренней кухне завода и подозрительных поставках.",
		"gallery": [
			"res://Characters/Worker/worker_neutral.png"
		],
		"unlock_type": "event"
	}
}

# === БАЗА ДАННЫХ ГАЛЕРЕИ ===
const GALLERY_DATABASE = {
	"photo_orphanage": {
		"title": "Детский дом",
		"description": "Место, где закалился характер Данилы. Воспоминания, от которых не сбежать.",
		"texture_path": "res://Backgrounds/orphanhome.png",
		"category": "Варшава"
	},
	"photo_polish_home": {
		"title": "Съёмная квартира",
		"description": "Скромное убежище агента на окраине Варшавы.",
		"texture_path": "res://danilassets/location/PolishHomeDanillaAgent/Warsaw/DanilaHome/PolishHomeDanila.png",
		"category": "Варшава"
	},
	"photo_factory": {
		"title": "Завод Обломова",
		"description": "Конвейер повидла и не только. Место первой работы под прикрытием.",
		"texture_path": "res://Backgrounds/Factory/factory_inside_location.png",
		"category": "Задание"
	},
	"photo_intel_brochure": {
		"title": "Брошюра «Белый Орёл»",
		"description": "Секретная листовка вербовки польской разведки с кодовым словом «Орёл», полученная от бродяги в подворотне.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_intel_brochure.png",
		"category": "Задание"
	},
	"photo_shlomo_shop": {
		"title": "Антикварная лавка Шломо",
		"description": "Старинная лавка в кривом переулке Варшавы, где под видом часов продают «чистые» паспорта.",
		"texture_path": "res://danilassets/location/EvreyShop/evrey_shop_inside.jpg",
		"category": "Варшава"
	},
	"photo_hq_bunker": {
		"title": "Подземный штаб разведки",
		"description": "Глубоко под землёй, за двойными стальными дверями, решаются судьбы Восточной Европы.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/intelligence_hq_bunker.jpg",
		"category": "Задание"
	},
	"photo_chief_workout": {
		"title": "Сотня с тридцаткой",
		"description": "Генерал Джонни встречает нового агента, не прерывая подхода с 30-килограммовой гантелей.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_chief_workout.jpg",
		"category": "Персонажи"
	},
	"photo_chief_kebab": {
		"title": "Тактический польский кебаб",
		"description": "Первое правило Агента Ноль: еда — это оружие. Особенно если она летит прямо в лицо.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_chief_kebab_throw.jpg",
		"category": "Персонажи"
	},
	"photo_chief_smoke": {
		"title": "Дым в портреты",
		"description": "Генерал Джонни делится секретами разведки, выпуская едкий дым в лица исторических деятелей.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_chief_smoke_portraits.jpg",
		"category": "Персонажи"
	},
	"test_warsaw_1": {
		"title": "Данила обедает",
		"description": "Обед во время тяжёлой смены. Кебаб — лучшее изобретение человечества.",
		"texture_path": "res://Assets/Textures/Phone/PhoneGallery/Warsaw/warsaw_1.png",
		"category": "Персонажи"
	},
	"test_warsaw_2": {
		"title": "Улица Восточной Варшавы",
		"description": "Типичный пейзаж на окраине. Серые панельки и лужи.",
		"texture_path": "res://Assets/Textures/Phone/PhoneGallery/Warsaw/warsaw_2.png",
		"category": "Варшава"
	},
	"test_warsaw_3": {
		"title": "Пицца от Марио",
		"description": "Настоящее произведение искусства. Поэзия на тесте.",
		"texture_path": "res://Assets/Textures/Phone/PhoneGallery/Warsaw/warsaw_3.png",
		"category": "Еда"
	},
	"test_warsaw_4": {
		"title": "Встреча в баре",
		"description": "Тяжёлый разговор в баре «Три Короны».",
		"texture_path": "res://Assets/Textures/Phone/PhoneGallery/Warsaw/warsaw_4.png",
		"category": "Персонажи"
	},
	"test_warsaw_5": {
		"title": "Скрытое наблюдение",
		"description": "Объект зафиксирован камерой с безопасного расстояния.",
		"texture_path": "res://Assets/Textures/Phone/PhoneGallery/Warsaw/warsaw_5.png",
		"category": "Задание"
	},
	"test_warsaw_6": {
		"title": "Странные документы",
		"description": "То, что удалось найти в кабинете.",
		"texture_path": "res://Assets/Textures/Phone/PhoneGallery/Warsaw/warsaw_6.jpg",
		"category": "Задание"
	}
}

# === БАЗА ДОСТИЖЕНИЙ ===
const ACHIEVEMENT_DATABASE = {
	"warsaw_intro": {
		"title": "Дитя улиц",
		"description": "Выжили в прологе Варшавы."
	},
	"warsaw_achievement": {
		"title": "Билет в один конец",
		"description": "Завершён пролог в Варшаве и начат путь в Обоянь."
	}
}

# Баланс мини-игры «Варка» (динамичная смена ~17 секунд, без душного таймера)
const COOKING_BALANCE = {
	"heating_rate": 6.5,
	"cooling_rate": 20.0,
	"progress_rate": 5.8,
	"total_progress": 100.0,
	"ingredient_timeout": 10.0,
	"twist_fire_heat_mult": 3.5,
	"twist_ice_freeze_time": 2.0
}

# === ТЕКУЩИЕ НАСТРОЙКИ (доступны всем сценам) ===
var text_speed: float = 35.0
var auto_read_delay: float = 1.8
var speaker_focus_mode: String = "soft" # "soft" | "none" | "classic"

# === СОСТОЯНИЕ ТЕКУЩЕГО ПРОХОЖДЕНИЯ ===
var save_data: Dictionary = {
	"money": 30,
	"transactions": []
}

# === МЕТА-ПРОГРЕССИЯ (не сбрасывается при Новой игре) ===
var meta_data: Dictionary = {
	"unlocked_cards": [],
	"unlocked_photos": [],
	"unlocked_achievements": []
}

var _pending_screenshot: Image = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_settings()
	_load_meta_progress()


# === НАСТРОЙКИ ===

func apply_settings() -> void:
	var config = ConfigFile.new()
	config.load(SETTINGS_PATH)

	# 1. Language
	var locale = str(config.get_value("localization", "current_locale", "ru"))
	TranslationServer.set_locale(locale)

	# 2. Audio (per-bus)
	var master_vol = float(config.get_value("audio", "master_volume", 1.0))
	var music_vol = float(config.get_value("audio", "music_volume", 0.85))
	var sfx_vol = float(config.get_value("audio", "sfx_volume", 0.9))
	var ambience_vol = float(config.get_value("audio", "ambience_volume", 0.8))

	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		am.set_bus_volume_linear("Master", master_vol)
		am.set_bus_volume_linear("Music", music_vol)
		am.set_bus_volume_linear("SFX", sfx_vol)
		am.set_bus_volume_linear("Ambience", ambience_vol)
	else:
		var bus_idx = AudioServer.get_bus_index("Master")
		if bus_idx != -1:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(master_vol, 0.001)))

	# 3. Display
	var is_fullscreen = bool(config.get_value("display", "fullscreen", false))
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	# 4. Text Speed & Speaker Focus Mode
	text_speed = clampf(float(config.get_value("gameplay", "text_speed", 35.0)), 15.0, 120.0)
	text_speed_changed.emit(text_speed)

	var raw_focus := str(config.get_value("gameplay", "speaker_focus_mode", "soft"))
	if raw_focus in ["soft", "none", "classic"]:
		speaker_focus_mode = raw_focus
	else:
		speaker_focus_mode = "soft"
	speaker_focus_mode_changed.emit(speaker_focus_mode)


# === МЕТА-ПРОГРЕССИЯ ===

func _load_meta_progress() -> void:
	if FileAccess.file_exists(META_SAVE_PATH):
		var file = FileAccess.open(META_SAVE_PATH, FileAccess.READ)
		if file:
			var json = JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				var d: Dictionary = json.data
				if d.has("unlocked_cards") and d["unlocked_cards"] is Array:
					meta_data["unlocked_cards"] = d["unlocked_cards"]
				if d.has("unlocked_photos") and d["unlocked_photos"] is Array:
					meta_data["unlocked_photos"] = d["unlocked_photos"]
				if d.has("unlocked_achievements") and d["unlocked_achievements"] is Array:
					meta_data["unlocked_achievements"] = d["unlocked_achievements"]
			file.close()
			return

	# Migration fallback: pull unlocks from legacy slot 0 if meta_progress.dat doesn't exist yet
	var legacy_path = get_save_path(0)
	if FileAccess.file_exists(legacy_path):
		var file = FileAccess.open(legacy_path, FileAccess.READ)
		if file:
			var json = JSON.new()
			if json.parse(file.get_as_text()) == OK and json.data is Dictionary:
				var d: Dictionary = json.data
				if d.has("unlocked_cards") and d["unlocked_cards"] is Array:
					meta_data["unlocked_cards"] = d["unlocked_cards"]
				if d.has("unlocked_photos") and d["unlocked_photos"] is Array:
					meta_data["unlocked_photos"] = d["unlocked_photos"]
				_save_meta_progress()
			file.close()


func _save_meta_progress() -> void:
	var file = FileAccess.open(META_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(meta_data))
		file.close()


func reset_new_game() -> void:
	"""Resets playthrough state without wiping unlocked collection/gallery/achievements."""
	save_data.clear()
	save_data["money"] = 30
	save_data["transactions"] = [
		{"desc": "Стартовый капитал", "amount": 30}
	]
	if has_node("/root/Variables"):
		get_node("/root/Variables").clear_all_variables()


# === УПРАВЛЕНИЕ ДЕНЬГАМИ И ВАЛЮТОЙ ===

var player_money: int:
	get: return int(save_data.get("money", 0))
	set(value):
		save_data["money"] = value
		money_changed.emit(value)


func get_currency_symbol() -> String:
	if has_node("/root/Variables") and int(get_node("/root/Variables").get_variable("warsaw_prologue_done", 0)) == 1:
		return "₽"
	return "zł"


func format_money(amount: int) -> String:
	return "%d %s" % [amount, get_currency_symbol()]


func record_transaction(desc: String, amount: int) -> void:
	if not save_data.has("transactions") or not save_data["transactions"] is Array:
		save_data["transactions"] = []
	var txs: Array = save_data["transactions"]
	txs.push_front({"desc": desc, "amount": amount})
	while txs.size() > MAX_TRANSACTIONS:
		txs.pop_back()


func get_transactions() -> Array:
	if save_data.has("transactions") and save_data["transactions"] is Array:
		return save_data["transactions"]
	return []


func add_money(amount: int, reason: String = "Доход") -> void:
	player_money += amount
	if amount != 0:
		record_transaction(reason, amount)


func remove_money(amount: int, reason: String = "Покупка") -> bool:
	if player_money >= amount:
		player_money -= amount
		if amount != 0:
			record_transaction(reason, -amount)
		return true
	return false


func get_karma_price(base_price: int) -> int:
	return KarmaManager.apply_price(base_price)


func purchase_with_karma(base_price: int, reason: String = "Покупка") -> bool:
	var final_price = get_karma_price(base_price)
	return remove_money(final_price, reason)


# === КОЛЛЕКЦИЯ, ГАЛЕРЕЯ, ДОСТИЖЕНИЯ ===

func is_card_unlocked(card_id: String) -> bool:
	return card_id in meta_data["unlocked_cards"]


func unlock_card(card_id: String) -> void:
	if not CARD_DATABASE.has(card_id):
		push_warning("GameGlobal: Unknown card_id '%s'" % card_id)
		return
	if not is_card_unlocked(card_id):
		meta_data["unlocked_cards"].append(card_id)
		_save_meta_progress()
		card_unlocked.emit(card_id)


func is_photo_unlocked(photo_id: String) -> bool:
	return photo_id in meta_data["unlocked_photos"]


func unlock_photo(photo_id: String) -> void:
	if not GALLERY_DATABASE.has(photo_id):
		push_warning("GameGlobal: Unknown photo_id '%s'" % photo_id)
		return
	if not is_photo_unlocked(photo_id):
		meta_data["unlocked_photos"].append(photo_id)
		_save_meta_progress()
		gallery_photo_unlocked.emit(photo_id)
		if has_node("/root/NotificationLayer"):
			var notif = get_node("/root/NotificationLayer")
			if notif.has_method("show_notification"):
				var photo_data = GALLERY_DATABASE.get(photo_id, {})
				notif.show_notification(photo_data.get("title", photo_id), "НОВОЕ ФОТО В ГАЛЕРЕЕ")


func get_unlocked_photos() -> Array:
	return meta_data["unlocked_photos"]


func get_gallery_data() -> Dictionary:
	return GALLERY_DATABASE


func is_achievement_unlocked(ach_id: String) -> bool:
	return ach_id in meta_data["unlocked_achievements"]


func unlock_achievement(ach_id: String) -> void:
	if ach_id == "" or is_achievement_unlocked(ach_id):
		return
	meta_data["unlocked_achievements"].append(ach_id)
	_save_meta_progress()
	achievement_unlocked.emit(ach_id)
	var ach_info = ACHIEVEMENT_DATABASE.get(ach_id, {"title": ach_id})
	if has_node("/root/NotificationLayer"):
		var notif = get_node("/root/NotificationLayer")
		if notif.has_method("show_notification"):
			notif.show_notification(ach_info.get("title", ach_id), "ДОСТИЖЕНИЕ ПОЛУЧЕНО")


# === СИСТЕМА СОХРАНЕНИЙ ===

func get_save_path(slot_id: int) -> String:
	return "user://savegame_%d.dat" % slot_id


func capture_pending_screenshot() -> void:
	"""Captures a clean gameplay viewport image BEFORE pause/save menus appear."""
	var viewport = get_tree().root.get_viewport()
	if not viewport:
		return
	var tex = viewport.get_texture()
	if not tex:
		return
	var img = tex.get_image()
	if img and img.get_size() != Vector2i.ZERO:
		img.resize(320, 180, Image.INTERPOLATE_LANCZOS)
		_pending_screenshot = img


func save_game(slot_id: int = 0) -> void:
	var path = get_save_path(slot_id)
	var final_data = save_data.duplicate(true)
	final_data["save_version"] = SAVE_VERSION
	final_data["timestamp"] = Time.get_datetime_string_from_system(false, true)
	final_data["currency"] = get_currency_symbol()

	var main_node = get_tree().root.get_node_or_null("Main")
	if main_node and main_node.has_method("get_current_state"):
		var game_state = main_node.get_current_state()
		final_data["scene_path"] = game_state.get("scene_path", "")
		final_data["node_index"] = game_state.get("node_index", 0)
		final_data["background_id"] = game_state.get("background_id", "")

	if has_node("/root/Variables"):
		final_data["story_vars"] = get_node("/root/Variables").get_stored_variables_list()

	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(final_data))
		file.close()
	else:
		push_error("GameGlobal: Failed to write save file: " + path)

	_save_screenshot(slot_id)


func load_game(slot_id: int = 0) -> bool:
	var path = get_save_path(slot_id)
	if not FileAccess.file_exists(path):
		return false

	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return false

	var json = JSON.new()
	var parse_result = json.parse(file.get_as_text())
	file.close()

	if parse_result != OK or not json.data is Dictionary:
		push_error("GameGlobal: JSON Parse Error in save slot %d: %s" % [slot_id, json.get_error_message()])
		return false

	var loaded_data: Dictionary = json.data
	if "money" in loaded_data:
		save_data["money"] = int(loaded_data["money"])
	if "transactions" in loaded_data and loaded_data["transactions"] is Array:
		save_data["transactions"] = loaded_data["transactions"]
	else:
		save_data["transactions"] = []

	if "story_vars" in loaded_data and loaded_data["story_vars"] is Dictionary and has_node("/root/Variables"):
		get_node("/root/Variables").load_variables(loaded_data["story_vars"])

	var game_state = {
		"scene_path": str(loaded_data.get("scene_path", "")),
		"node_index": int(loaded_data.get("node_index", 0)),
		"background_id": str(loaded_data.get("background_id", ""))
	}

	var main_node = get_tree().root.get_node_or_null("Main")
	if main_node and main_node.has_method("load_from_state"):
		main_node.load_from_state(game_state)
	else:
		save_data["pending_load"] = game_state

	money_changed.emit(player_money)
	return true


func get_slot_info(slot_id: int) -> Dictionary:
	var path = get_save_path(slot_id)
	if not FileAccess.file_exists(path):
		return {"empty": true}

	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var parse_result = json.parse(file.get_as_text())
		file.close()
		if parse_result == OK and json.data is Dictionary:
			var data: Dictionary = json.data
			return {
				"empty": false,
				"timestamp": str(data.get("timestamp", "???")),
				"money": int(data.get("money", 0)),
				"currency": str(data.get("currency", "zł")),
				"scene_path": str(data.get("scene_path", ""))
			}

	return {"empty": true}


func _save_screenshot(slot_id: int) -> void:
	var screenshot_path = get_screenshot_path(slot_id)
	if _pending_screenshot != null:
		_pending_screenshot.save_png(screenshot_path)
		return
	# Fallback if save_game was called without pre-capture
	capture_pending_screenshot()
	if _pending_screenshot != null:
		_pending_screenshot.save_png(screenshot_path)


func get_screenshot_path(slot_id: int) -> String:
	return "user://screenshot_%d.png" % slot_id
