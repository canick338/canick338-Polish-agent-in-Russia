extends Node

# Глобальный синглтон для состояния игры, мета-прогрессии, сохранений и настроек.
# Доступен везде как 'GameGlobal'.

signal card_unlocked(card_id)
signal character_met(char_id)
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
		"codename": "АГЕНТ НОЛЬ // ДЕЛО № 000",
		"status": "АКТИВЕН",
		"accent": Color(0.855, 0.125, 0.185, 1.0),
		"hint": "Доступно с начала расследования.",
		"description": "Выпускник приюта Святого Лаврентия и новобранец Польской Разведки. Упрямый, язвительный и подозрительно живучий.",
		"texture_path": "res://Characters/Danila/danila_casual_smirk.png",
		"bio": "Пятнадцать лет назад Данилу подбросили в картонной коробке к воротам приюта Святого Лаврентия без имени и документов. Улицы Варшавы научили его выживать на пустом желудке и не верить красивым речам. Без родни и следов в реестрах он оказался идеальным «призраком» для операции против синдиката Обоянь.",
		"relationships": "Привык рассчитывать только на себя. Под прикрытием работает на заводе Обломова и готовится к выезду в Россию под именем Марека Ковальского.",
		"gallery": [
			"res://Characters/Danila/danila_casual_smirk.png",
			"res://Characters/Danila/danila_casual_serious.png",
			"res://Characters/Danila/danila_serious.png",
			"res://Characters/Danila/malicioussmile.png",
			"res://Characters/Danila/danila_salutes.png",
			"res://Characters/Danila/danila_casual_facepalm.png"
		],
		"unlock_type": "default"
	},
	"card_chief": {
		"name": "Генерал Джонни",
		"codename": "ОБЪЕКТ «ДЖ.» // УРОВЕНЬ -4",
		"status": "КОМАНДИР",
		"accent": Color(0.91, 0.72, 0.30, 1.0),
		"hint": "Встретьте в Академии Польской Разведки.",
		"description": "Глава Польской Разведки. Фанат 30-килограммовых гантелей, тактических кебабов и операций с нулевым бюджетом.",
		"texture_path": "res://danilassets/characters/Polishcompany/PolishGeneral/chief_pointing_smile.png",
		"bio": "Командует секретным подземным штабом глубоко под Варшавой. Искренне убеждён, что лучший отбор оперативников — это спарринг с громилой Пшемеком и метание вчерашней шаурмы. Люто ненавидит элитный чёрный чай и Карла Обломова.",
		"relationships": "Заметил Данилу ещё со времён приюта и лично присвоил ему позывной «Агент Ноль». Выдал секретный Huawei со скидкой из Бедронки.",
		"gallery": [
			"res://danilassets/characters/Polishcompany/PolishGeneral/chief_pointing_smile.png",
			"res://danilassets/characters/Polishcompany/PolishGeneral/chief_smile.png",
			"res://danilassets/characters/Polishcompany/PolishGeneral/chief_neutral.png",
			"res://danilassets/characters/Polishcompany/PolishGeneral/chief_crazy_pointing.png",
			"res://danilassets/characters/Polishcompany/PolishGeneral/chief_shouting.png"
		],
		"unlock_type": "event"
	},
	"card_bronislav": {
		"name": "CHAR_BOSS",
		"codename": "ОБЪЕКТ «Б» // ПРОМЗОНА",
		"status": "ПОДОЗРЕВАЕМЫЙ",
		"accent": Color(0.42, 0.60, 0.70, 1.0),
		"hint": "Устройтесь на Фасовочный Завод Обломова.",
		"description": "Хладнокровный управляющий завода по фасовке джема. Не прощает ошибок и слишком ревностно охраняет закрытый склад.",
		"texture_path": "res://Characters/boss_of_factory/boss_of_factory.png",
		"bio": "Управляет убыточной на бумаге фабрикой железной рукой. Носит дорогой костюм посреди ржавого цеха, презирает пустые разговоры и лично контролирует ночные отгрузки ящиков с красной маркировкой в сторону российской границы.",
		"relationships": "Сразу приметил в Даниле слишком цепкий взгляд для обычного грузчика. Держать дистанцию и не попадаться в его кабинете.",
		"gallery": [
			"res://Characters/boss_of_factory/boss_of_factory.png",
			"res://Characters/boss_of_factory/boss_of_factory_suspicious.png",
			"res://Characters/boss_of_factory/boss_of_factory_happy.png",
			"res://Characters/boss_of_factory/boss_of_factory_angry.png"
		],
		"unlock_type": "event"
	},
	"card_mario": {
		"name": "Шеф Марио",
		"codename": "ДЕЛО № 14 // ИТАЛЬЯНСКИЙ КВАРТАЛ",
		"status": "СОЮЗНИК",
		"accent": Color(0.90, 0.36, 0.22, 1.0),
		"hint": "Загляните в пиццерию «У Марио» в Варшаве.",
		"description": "Импульсивный сицилийский шеф-повар. В сводках полиции проходит как «ночной маньяк с печью», но на деле — добрейший фанат томатного соуса.",
		"texture_path": "res://danilassets/characters/Mario/povar_happy.png",
		"bio": "Приехал в Варшаву из Неаполя ради мечты о настоящей дровяной пиццерии. Соседи пугаются его ночных криков на итальянском и красных пятен на белом кителе — хотя это всего лишь санкции против подгоревшей «Маргариты».",
		"relationships": "Даёт Даниле честную подработку на кухне и не жалеет горячей пиццы для тех, кто уважает тесто.",
		"gallery": [
			"res://danilassets/characters/Mario/povar_happy.png",
			"res://danilassets/characters/Mario/povar_neutral.png",
			"res://danilassets/characters/Mario/povar_tells.png",
			"res://danilassets/characters/Mario/povar_angry.png",
			"res://danilassets/characters/Mario/povar_surprise_shock.png"
		],
		"unlock_type": "event"
	},
	"card_shlomo": {
		"name": "Шломо",
		"codename": "СВЯЗНОЙ // АНТИКВАРНАЯ ЛАВКА",
		"status": "ИНФОРМАТОР",
		"accent": Color(0.84, 0.68, 0.34, 1.0),
		"hint": "Найдите антикварную лавку в переулках Варшавы.",
		"description": "Старый антиквар и теневой поставщик документов. Может достать хоть царские часы, хоть «чистый» билет до Обояни — за ровно 60 злотых.",
		"texture_path": "res://danilassets/characters/Evrey/shlomo_neutral.png",
		"bio": "Держит крошечную лавку, заваленную пыльными часами, старинными подсвечниками и секретами половины Варшавы. Уважает тех, кто умеет торговаться с умом и держит язык за зубами.",
		"relationships": "Ключевой связной Польской Разведки. Именно через него проходит маршрут заброски Данилы в Россию.",
		"gallery": [
			"res://danilassets/characters/Evrey/shlomo_neutral.png",
			"res://danilassets/characters/Evrey/shlomo_smiling.png",
			"res://danilassets/characters/Evrey/shlomo_surprised.png",
			"res://danilassets/characters/Evrey/shlomo_angry.png",
			"res://danilassets/characters/Evrey/shlomo_worried.png"
		],
		"unlock_type": "event"
	},
	"card_hobo": {
		"name": "Варшавский Бродяга",
		"codename": "АГЕНТ ВЕРБОВКИ // АРКА № 3",
		"status": "ИНФОРМАТОР",
		"accent": Color(0.68, 0.72, 0.60, 1.0),
		"hint": "Поговорите со стариком в прологе на улицах Варшавы.",
		"description": "Загадочный философ из подворотни, который знает о Карле Обломове больше, чем половина полиции.",
		"texture_path": "res://Characters/Hobo/hobo_static.png",
		"bio": "На первый взгляд — обычный старик у кирпичной арки, просящий мелочь на жизнь. На деле именно он передал Даниле засекреченную брошюру с кодовым словом «Орёл» и запустил всю операцию.",
		"relationships": "Работает на Генерала Джонни под самым надёжным прикрытием в городе — на бездомных никто не смотрит дважды.",
		"gallery": [
			"res://Characters/Hobo/hobo_static.png",
			"res://Characters/Hobo/hobo_thoughtful.png",
			"res://Characters/Hobo/hobo_excited.png",
			"res://Characters/Hobo/hobo_asks_money.png"
		],
		"unlock_type": "event"
	},
	"card_worker": {
		"name": "CHAR_WORKER",
		"codename": "ИНСАЙДЕР // ФАСОВОЧНЫЙ ЦЕХ",
		"status": "СВИДЕТЕЛЬ",
		"accent": Color(0.60, 0.68, 0.76, 1.0),
		"hint": "Познакомьтесь с рабочими на заводе.",
		"description": "Обычный трудяга конвейера. Любит пожаловаться на начальство и сыграть в карты после смены — но видит больше, чем кажется.",
		"texture_path": "res://Characters/Worker/worker_neutral.png",
		"bio": "Работает в цеху много лет и знает каждую щёлку на заводе. Простой мужик, который легко делится слухами о странных ночных фурах и пропавших коллегах.",
		"relationships": "Полезный источник информации о внутренней кухне фабрики Обломова.",
		"gallery": [
			"res://Characters/Worker/worker_neutral.png",
			"res://Characters/Worker/worker_happy.png",
			"res://Characters/Worker/worker_smug.png",
			"res://Characters/Worker/worker_angry.png"
		],
		"unlock_type": "event"
	}
}

# Соответствие speaker_id -> card_id и меню-персонажей
const SPEAKER_TO_CARD_MAP = {
	"danila": "card_danila",
	"chief": "card_chief",
	"Командир": "card_chief",
	"boss_of_factory": "card_bronislav",
	"boss": "card_bronislav",
	"mario": "card_mario",
	"jew": "card_shlomo",
	"shlomo": "card_shlomo",
	"hobo": "card_hobo",
	"worker": "card_worker",
	"worker_1": "card_worker",
}

const SPEAKER_TO_MENU_ID = {
	"danila": "danila",
	"chief": "chief",
	"Командир": "chief",
	"boss_of_factory": "boss",
	"boss": "boss",
	"mario": "mario",
	"jew": "shlomo",
	"shlomo": "shlomo",
	"hobo": "hobo",
	"worker": "worker",
	"worker_1": "worker",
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
	"photo_academy_dummy_chair": {
		"title": "Шпионский Узник 3000",
		"description": "Радикальный метод допроса манекена железным стулом. Генерал Джонни в восторге.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_academy_dummy_chair.jpg",
		"category": "Задание"
	},
	"photo_academy_passports": {
		"title": "Глаз-алмаз",
		"description": "Шесть паспортов, одна подделка и тридцать секунд под лампой тира.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_academy_passports_inspect.jpg",
		"category": "Задание"
	},
	"photo_academy_sniff": {
		"title": "Метод нюхача",
		"description": "Нестандартная экспертиза типографской краски. Генерал не был к этому готов.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_academy_passport_sniff.jpg",
		"category": "Персонажи"
	},
	"photo_academy_disguise_yell": {
		"title": "Пожарная инспекция!",
		"description": "Социальная инженерия на максимальной громкости: паника растворяет критическое мышление.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_academy_disguise_yell.jpg",
		"category": "Задание"
	},
	"photo_academy_disguise_polite": {
		"title": "Павел Новицкий, проверка",
		"description": "Вежливый тон, планшет в руках и спокойный взгляд — классика тихого проникновения.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_academy_disguise_polite.jpg",
		"category": "Задание"
	},
	"photo_pizzeria_rat_kick": {
		"title": "За пармезан и двор!",
		"description": "Сокрушительный Райдер-Кик варшавской крысе-мутанту на глазах потрясённого шефа Марио.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_pizzeria_rat_kick.jpg",
		"category": "Персонажи"
	},
	"photo_hobo_alley_smoke": {
		"title": "Огонёк под аркой",
		"description": "Последняя сигарета под варшавским дождём — и первый взгляд в глаза человека, знающего слишком много.",
		"texture_path": "res://danilassets/location/PolishSecretOffice/cg_hobo_alley_smoke.jpg",
		"category": "Варшава"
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
		"description": "Выжили в прологе Варшавы и вышли на след разведки."
	},
	"agent_zero": {
		"title": "Позывной: Агент Ноль",
		"description": "Уложили Пшемека тактическим кебабом и окончили Академию Польской Разведки."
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
	"unlocked_cards": ["card_danila"],
	"unlocked_photos": [],
	"unlocked_achievements": [],
	"met_characters": ["danila"],
	"unlocked_outfits": []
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

	# 2b. Audio Output Device (safe fallback to Default if unplugged)
	var saved_dev := str(config.get_value("audio", "output_device", "Default"))
	var dev_list := AudioServer.get_output_device_list()
	if saved_dev == "Default" or saved_dev in dev_list:
		if AudioServer.output_device != saved_dev:
			AudioServer.output_device = saved_dev
	elif AudioServer.output_device != "Default":
		AudioServer.output_device = "Default"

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
				if d.has("met_characters") and d["met_characters"] is Array:
					meta_data["met_characters"] = d["met_characters"]
				if d.has("unlocked_outfits") and d["unlocked_outfits"] is Array:
					meta_data["unlocked_outfits"] = d["unlocked_outfits"]
			file.close()
			_ensure_default_meta_unlocks()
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
				_ensure_default_meta_unlocks()
				_save_meta_progress()
			file.close()
			return

	_ensure_default_meta_unlocks()


func _ensure_default_meta_unlocks() -> void:
	"""Guarantees Danila is always unlocked and backfills met cast from any previously unlocked cards/photos."""
	var changed := false
	if not meta_data.has("met_characters") or not meta_data["met_characters"] is Array:
		meta_data["met_characters"] = []
		changed = true
	if not meta_data.has("unlocked_outfits") or not meta_data["unlocked_outfits"] is Array:
		meta_data["unlocked_outfits"] = []
		changed = true
	if not ("danila" in meta_data["met_characters"]):
		meta_data["met_characters"].append("danila")
		changed = true
	if not ("card_danila" in meta_data["unlocked_cards"]):
		meta_data["unlocked_cards"].append("card_danila")
		changed = true

	# Sync existing unlocked cards / photos -> met_characters so existing players don't lose progress
	var card_to_menu := {
		"card_chief": "chief",
		"card_bronislav": "boss",
		"card_mario": "mario",
		"card_shlomo": "shlomo",
		"card_hobo": "hobo",
		"card_worker": "worker",
	}
	for cid in card_to_menu:
		if cid in meta_data["unlocked_cards"] and not (card_to_menu[cid] in meta_data["met_characters"]):
			meta_data["met_characters"].append(card_to_menu[cid])
			changed = true

	var photo_to_menu := {
		"photo_chief_kebab": ["chief", "card_chief"],
		"photo_chief_workout": ["chief", "card_chief"],
		"photo_chief_smoke": ["chief", "card_chief"],
		"photo_hq_bunker": ["chief", "card_chief"],
		"photo_factory": ["boss", "card_bronislav"],
		"photo_shlomo_shop": ["shlomo", "card_shlomo"],
	}
	for pid in photo_to_menu:
		if pid in meta_data["unlocked_photos"]:
			var pair: Array = photo_to_menu[pid]
			if not (pair[0] in meta_data["met_characters"]):
				meta_data["met_characters"].append(pair[0])
				changed = true
			if not (pair[1] in meta_data["unlocked_cards"]):
				meta_data["unlocked_cards"].append(pair[1])
				changed = true
	if "photo_hq_bunker" in meta_data["unlocked_photos"] and not ("danila_officer" in meta_data["unlocked_outfits"]):
		meta_data["unlocked_outfits"].append("danila_officer")
		changed = true

	if changed:
		_save_meta_progress()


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
	if card_id == "card_danila":
		return true
	return card_id in meta_data["unlocked_cards"]


func unlock_card(card_id: String) -> void:
	if not CARD_DATABASE.has(card_id):
		push_warning("GameGlobal: Unknown card_id '%s'" % card_id)
		return
	if not (card_id in meta_data["unlocked_cards"]):
		meta_data["unlocked_cards"].append(card_id)
		_ensure_default_meta_unlocks()
		_save_meta_progress()
		card_unlocked.emit(card_id)


func is_character_met(char_id: String) -> bool:
	var norm: String = SPEAKER_TO_MENU_ID.get(char_id, char_id)
	if norm == "danila":
		return true
	return norm in meta_data.get("met_characters", [])


func register_met_character(speaker_id: String) -> void:
	"""Permanently registers a story encounter so the character appears in the Main Menu & Dossier."""
	if speaker_id == "" or speaker_id == "narrator":
		return
	var menu_id: String = SPEAKER_TO_MENU_ID.get(speaker_id, "")
	var card_id: String = SPEAKER_TO_CARD_MAP.get(speaker_id, "")
	var changed := false
	var newly_unlocked_card := false

	if menu_id != "" and not (menu_id in meta_data["met_characters"]):
		meta_data["met_characters"].append(menu_id)
		changed = true
		character_met.emit(menu_id)

	if card_id != "" and CARD_DATABASE.has(card_id) and not (card_id in meta_data["unlocked_cards"]):
		meta_data["unlocked_cards"].append(card_id)
		changed = true
		newly_unlocked_card = true
		card_unlocked.emit(card_id)

	if changed:
		_save_meta_progress()
		if newly_unlocked_card and card_id != "card_danila" and has_node("/root/NotificationLayer"):
			var notif = get_node("/root/NotificationLayer")
			if notif.has_method("show_notification"):
				var cinfo: Dictionary = CARD_DATABASE.get(card_id, {})
				notif.show_notification(tr(str(cinfo.get("name", card_id))), "НОВОЕ ДОСЬЕ ОТКРЫТО")


func unlock_danila_officer_outfit() -> void:
	if not meta_data.has("unlocked_outfits") or not meta_data["unlocked_outfits"] is Array:
		meta_data["unlocked_outfits"] = []
	if not ("danila_officer" in meta_data["unlocked_outfits"]):
		meta_data["unlocked_outfits"].append("danila_officer")
		_save_meta_progress()


func is_danila_officer_unlocked() -> bool:
	if "danila_officer" in meta_data.get("unlocked_outfits", []):
		return true
	if has_node("/root/Variables") and int(get_node("/root/Variables").get_variable("academy_done", 0)) == 1:
		unlock_danila_officer_outfit()
		return true
	return false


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
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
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


const SCENE_TITLE_MAP := {
	"00_intro.json": "Пролог // Воспоминания",
	"00_intro_memories.json": "Приют Святого Лаврентия",
	"00_map_tutorial.json": "Инструктаж по карте",
	"01_briefing.json": "Брифинг операции",
	"01_intro_streets.json": "Улицы Варшавы",
	"02_factory_shift.json": "Фасовочный завод Обломова",
	"03_casino_night.json": "Ночное казино",
	"04_shop_poland.json": "Ночной магазин",
	"05_agent_awakening.json": "Пробуждение агента",
	"05_train_to_oboyan.json": "Ночной поезд на Обоянь",
	"06_academy.json": "Академия Польской Разведки",
	"07_hq_briefing.json": "Бункер // Уровень −4",
	"08_home.json": "Квартира Данилы",
	"09_pizzeria.json": "Пиццерия «У Марио»",
	"10_jewish_shop.json": "Антикварная лавка Шломо",
	"jewish_shop_menu.json": "Антикварная лавка Шломо",
	"evening_bar.json": "Вечерний бар",
	"morning_cafe.json": "Утреннее кафе",
	"random_event.json": "Случайная встреча",
	"system_sleep.json": "Отдых до утра",
	"failed_mission.json": "Провал операции",
	"factory_death_ending.json": "Инцидент на заводе",
	"01_arrival.json": "Прибытие в Обоянь",
	"01_casino_night.json": "Казино «Три Топора»",
	"act1_arrival.json": "Обоянь // Прибытие",
	"act2_infiltration.json": "Обоянь // Внедрение",
	"act3_danger.json": "Опасность раскрытия",
}

const SAVE_TIME_NAMES := ["Утро", "День", "Вечер", "Ночь"]


func get_scene_display_name(scene_path: String, is_oboyan: bool = false) -> String:
	if scene_path.is_empty():
		return "Карта Обояни" if is_oboyan else "Карта Варшавы"
	var fname := scene_path.get_file()
	if SCENE_TITLE_MAP.has(fname):
		return str(SCENE_TITLE_MAP[fname])
	return fname.get_basename().replace("_", " ").capitalize()


func format_save_timestamp(raw_ts: String) -> String:
	var clean := raw_ts.strip_edges().replace("T", " ")
	var parts := clean.split(" ")
	if parts.size() >= 2:
		var d := parts[0].split("-")
		var t := parts[1].substr(0, 5)
		if d.size() == 3:
			return "%s.%s.%s  •  %s" % [d[2], d[1], d[0], t]
	return clean


func delete_save(slot_id: int) -> bool:
	var save_path := get_save_path(slot_id)
	var shot_path := get_screenshot_path(slot_id)
	var removed := false
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		removed = true
	if FileAccess.file_exists(shot_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(shot_path))
	return removed


func get_slot_info(slot_id: int) -> Dictionary:
	var path = get_save_path(slot_id)
	if not FileAccess.file_exists(path):
		return {"empty": true, "slot_id": slot_id}

	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var parse_result = json.parse(file.get_as_text())
		file.close()
		if parse_result == OK and json.data is Dictionary:
			var data: Dictionary = json.data
			var sv: Dictionary = data.get("story_vars", {}) if data.get("story_vars", {}) is Dictionary else {}
			var scene_path := str(data.get("scene_path", ""))
			var currency := str(data.get("currency", "zł"))
			var is_oboyan := int(sv.get("warsaw_prologue_done", 0)) == 1 or currency == "₽" or ("01_Oboyan" in scene_path)
			var day := maxi(1, int(sv.get("current_day", 1)))
			var time_idx := clampi(int(sv.get("current_time", 0)), 0, 3)
			var hunger := clampi(int(sv.get("hunger", 100)), 0, 100)
			var energy := clampi(int(sv.get("energy", 100)), 0, 100)
			var raw_ts := str(data.get("timestamp", "???"))
			return {
				"empty": false,
				"slot_id": slot_id,
				"is_quicksave": slot_id == 0,
				"timestamp": raw_ts,
				"formatted_date": format_save_timestamp(raw_ts),
				"money": int(data.get("money", 0)),
				"currency": currency,
				"scene_path": scene_path,
				"location_title": get_scene_display_name(scene_path, is_oboyan),
				"city": "ОБОЯНЬ" if is_oboyan else "ВАРШАВА",
				"is_oboyan": is_oboyan,
				"day": day,
				"time_idx": time_idx,
				"time_name": SAVE_TIME_NAMES[time_idx],
				"hunger": hunger,
				"energy": energy,
			}

	return {"empty": true, "slot_id": slot_id}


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
