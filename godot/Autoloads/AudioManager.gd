## AudioManager — Modern Centralized Sound Engine (Godot 4.7)
## Features:
## - Dedicated bus routing (Master + Limiter + Spectrum, Music, SFX, Ambience)
## - Race-free dual-player A/B crossfading for both BGM and Ambience
## - Organic Foley SFX pools with variation selection, subtle pitch jitter, and cooldown throttling
## - Context-aware scene BGM and per-background ambient soundscape routing
## - Radio ducking with exact resume position and strict menu-music isolation
extends Node

# ========================
# CONFIGURATION
# ========================
const CROSSFADE_TIME: float = 1.8
const AMBIENCE_CROSSFADE_TIME: float = 2.0
const BGM_DEFAULT_DB: float = -14.0
const AMBIENCE_DEFAULT_DB: float = -20.5
const RADIO_DEFAULT_DB: float = -8.0
const SFX_POOL_SIZE: int = 12

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"

const BGM_WARSAW_CALM := "res://Assets/Audio/Music/WorldMap/Beauty_chosic.com_.ogg"
const BGM_WARSAW_NOIR := "res://Assets/Audio/Music/Scenes/warsaw_noir.ogg"
const BGM_SPY_GROOVE := "res://Assets/Audio/Music/Scenes/spy_groove.ogg"
const BGM_PIZZERIA := "res://Assets/Audio/Music/Scenes/italian_tarantella.ogg"
const BGM_INTRO_PULSE := "res://Assets/Audio/Music/Scenes/intro_detective_pulse.ogg"
const BGM_MENU := "res://Assets/Audio/Music/Menu/menu.ogg"

const AMB_SUNNY_COURTYARD := "res://Assets/Audio/Ambience/amb_sunny_courtyard.ogg"
const AMB_WARSAW_RAIN := "res://Assets/Audio/Ambience/amb_warsaw_rain.ogg"
const AMB_APARTMENT := "res://Assets/Audio/Ambience/amb_apartment.ogg"
const AMB_ANTIQUE_SHOP := "res://Assets/Audio/Ambience/amb_antique_shop.ogg"
const AMB_FACTORY := "res://Assets/Audio/Ambience/amb_factory.ogg"
const AMB_BAR_CAFE := "res://Assets/Audio/Ambience/amb_bar_cafe.ogg"
const AMB_HQ_OFFICE := "res://Assets/Audio/Ambience/amb_hq_office.ogg"
const AMB_TRAIN := "res://Assets/Audio/Ambience/amb_train.ogg"

# Curated scene-to-BGM routing (custom per-scene folders in Music/Scenes/<name>/ still override this)
# Empty string "" means: silence BGM deliberately so ambient soundscapes carry the mood.
const SCENE_BGM_MAP := {
	# Emotional / Nostalgic (Piano + Strings)
	"01_intro_streets": BGM_WARSAW_CALM, # Starts at sunny St. Lawrence Orphanage; shifts to Noir in flat & Spy Groove on Hobo reveal
	"00_intro_memories": BGM_WARSAW_CALM,
	"00_intro": BGM_WARSAW_CALM,
	"00_map_tutorial": BGM_WARSAW_CALM,
	"evening_bar": BGM_WARSAW_CALM,
	"morning_cafe": BGM_WARSAW_CALM,
	"04_shop_poland": BGM_WARSAW_CALM,
	# Atmospheric Slavic Noir (Felt Piano + Cello)
	"08_home": BGM_WARSAW_NOIR,
	"07_hq_briefing": "", # Directed dynamically per beat (silent bunker, dumbbell comedy, epic smoking pulse, noir/spy shifts)
	"10_jewish_shop": BGM_WARSAW_NOIR,
	"jewish_shop_menu": BGM_WARSAW_NOIR,
	"02_factory_shift": "", # Directed dynamically per shift (radio pulse, factory silence, noir truths, comedic groove)
	"05_train_to_oboyan": BGM_WARSAW_NOIR,
	"factory_death_ending": BGM_WARSAW_NOIR,
	"failed_mission": BGM_WARSAW_NOIR,
	"prequel_danila": BGM_WARSAW_NOIR,
	# Comedic / Energetic Spy Groove (Instrumental Minus — zero vocal clash!)
	"06_academy": BGM_SPY_GROOVE,
	"09_pizzeria": BGM_PIZZERIA, # Authentic Italian Tarantella for Mario's Pizzeria
	"03_casino_night": BGM_SPY_GROOVE,
	"05_agent_awakening": BGM_SPY_GROOVE,
	"01_briefing": BGM_SPY_GROOVE,
	"random_event": BGM_SPY_GROOVE,
	# Quiet sleep transition (apartment ambience only)
	"system_sleep": "",
}

# Weather-accurate per-background seamless stereo ambience mapping
const BACKGROUND_AMBIENCE_MAP := {
	# Sunny / Daytime Warsaw exteriors (gentle birds & warm air — NO rain!)
	"orphanhome": AMB_SUNNY_COURTYARD,
	"warsaw_street": AMB_SUNNY_COURTYARD,
	"officer_school": AMB_SUNNY_COURTYARD,
	"street_shop": AMB_SUNNY_COURTYARD,
	"factory_exterior": AMB_SUNNY_COURTYARD,
	"factory_street": AMB_SUNNY_COURTYARD,
	"oboyan_square": AMB_SUNNY_COURTYARD,
	# Wet dusk alleyway with puddles ONLY (gentle drizzle, NO heavy wind)
	"polish_gateway": AMB_WARSAW_RAIN,
	# Indoor environments
	"polish_home": AMB_APARTMENT,
	"oboyan_hotel": AMB_APARTMENT,
	"polish_shop": AMB_ANTIQUE_SHOP,
	"factory_inside": AMB_FACTORY,
	"factory_line": AMB_FACTORY,
	"factory_boilers": AMB_FACTORY,
	"bar_inside": AMB_BAR_CAFE,
	"pizzeria_inside": AMB_BAR_CAFE,
	"cafe_interior": AMB_BAR_CAFE,
	"intelligence_hq": AMB_HQ_OFFICE,
	"office": AMB_HQ_OFFICE,
	"PolishSecretOffice": AMB_HQ_OFFICE,
	"academy_range": AMB_HQ_OFFICE,
	"academy_disguise": AMB_HQ_OFFICE,
	"warsaw_metro": AMB_HQ_OFFICE,
	# Railway & Night Train
	"train_station": AMB_TRAIN,
	"train_walking": AMB_TRAIN,
	"train_sad": AMB_TRAIN,
}

# Acoustic Foley & UI SFX event bank (variation pools + volume + pitch jitter + cooldown_ms)
const SFX_EVENTS := {
	# Dialogue & UI
	"text_appear": {
		"paths": [
			"res://Assets/Audio/SFX/UI/text_appear_1.ogg",
			"res://Assets/Audio/SFX/UI/text_appear_2.ogg",
			"res://Assets/Audio/SFX/UI/text_appear_3.ogg",
		],
		"vol": -15.0, "pitch_min": 0.94, "pitch_max": 1.07, "cooldown": 65
	},
	"ui_hover": {
		"paths": ["res://Assets/Audio/SFX/UI/ui_hover.ogg"],
		"vol": -15.0, "pitch_min": 0.96, "pitch_max": 1.06, "cooldown": 45
	},
	"ui_click": {
		"paths": ["res://Assets/Audio/SFX/UI/ui_click.ogg"],
		"vol": -7.5, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 45
	},
	"choice_appear": {
		"paths": ["res://Assets/Audio/SFX/UI/choice_appear.ogg"],
		"vol": -9.0, "pitch_min": 0.97, "pitch_max": 1.03, "cooldown": 80
	},
	"choice_select": {
		"paths": ["res://Assets/Audio/SFX/UI/ui_click.ogg"],
		"vol": -6.5, "pitch_min": 0.98, "pitch_max": 1.05, "cooldown": 50
	},
	"transition_fade": {
		"paths": ["res://Assets/Audio/SFX/UI/transition_fade.ogg"],
		"vol": -9.5, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 200
	},
	"map_open": {
		"paths": ["res://Assets/Audio/SFX/UI/map_open.ogg"],
		"vol": -7.5, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 200
	},
	"map_node_hover": {
		"paths": ["res://Assets/Audio/SFX/UI/ui_hover.ogg"],
		"vol": -15.5, "pitch_min": 0.97, "pitch_max": 1.07, "cooldown": 45
	},
	"map_node_click": {
		"paths": ["res://Assets/Audio/SFX/UI/ui_click.ogg"],
		"vol": -6.5, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 50
	},
	"phone_open": {
		"paths": ["res://Assets/Audio/SFX/UI/phone_open.ogg"],
		"vol": -8.0, "pitch_min": 0.98, "pitch_max": 1.03, "cooldown": 100
	},
	"phone_close": {
		"paths": ["res://Assets/Audio/SFX/UI/phone_close.ogg"],
		"vol": -9.0, "pitch_min": 0.98, "pitch_max": 1.03, "cooldown": 100
	},
	"notification": {
		"paths": ["res://Assets/Audio/SFX/UI/notification.ogg"],
		"vol": -7.5, "pitch_min": 0.99, "pitch_max": 1.02, "cooldown": 180
	},
	"unlock": {
		"paths": ["res://Assets/Audio/SFX/UI/stamp_unlock.ogg"],
		"vol": -5.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 150
	},
	"quest_update": {
		"paths": ["res://Assets/Audio/SFX/UI/stamp_unlock.ogg"],
		"vol": -7.5, "pitch_min": 1.02, "pitch_max": 1.06, "cooldown": 150
	},
	"time_pass": {
		"paths": ["res://Assets/Audio/SFX/UI/time_pass.ogg"],
		"vol": -8.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 300
	},
	"sleep": {
		"paths": ["res://Assets/Audio/SFX/UI/sleep.ogg"],
		"vol": -9.0, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 300
	},
	# Story Foley
	"paper_rustle": {
		"paths": ["res://Assets/Audio/SFX/Foley/paper_rustle.ogg"],
		"vol": -5.5, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 120
	},
	"door_close": {
		"paths": ["res://Assets/Audio/SFX/Foley/door_close.ogg"],
		"vol": -4.5, "pitch_min": 0.95, "pitch_max": 1.04, "cooldown": 150
	},
	"apartment_enter": {
		"paths": ["res://Assets/Audio/SFX/Foley/apartment_enter.ogg"],
		"vol": -3.5, "pitch_min": 0.97, "pitch_max": 1.03, "cooldown": 200
	},
	"apartment_neighbors": {
		"paths": ["res://Assets/Audio/SFX/Foley/apartment_neighbors.ogg"],
		"vol": -4.5, "pitch_min": 0.97, "pitch_max": 1.03, "cooldown": 250
	},
	"stomach_growl": {
		"paths": ["res://Assets/Audio/SFX/Foley/stomach_growl.ogg"],
		"vol": -6.0, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 250
	},
	"hobo_cough": {
		"paths": ["res://Assets/Audio/SFX/Foley/hobo_cough.ogg"],
		"vol": -4.5, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 250
	},
	"foil_thwap": {
		"paths": ["res://Assets/Audio/SFX/Foley/foil_thwap.ogg"],
		"vol": -3.0, "pitch_min": 0.96, "pitch_max": 1.05, "cooldown": 150
	},
	"chair_smash": {
		"paths": ["res://Assets/Audio/SFX/Foley/chair_smash.ogg"],
		"vol": -2.5, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 150
	},
	"metal_door_open": {
		"paths": ["res://Assets/Audio/SFX/Foley/metal_door_open.ogg"],
		"vol": -4.5, "pitch_min": 0.97, "pitch_max": 1.03, "cooldown": 250
	},
	"heavy_thud": {
		"paths": ["res://Assets/Audio/SFX/Foley/heavy_thud.ogg"],
		"vol": -2.0, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 180
	},
	"shop_bell": {
		"paths": ["res://Assets/Audio/SFX/Foley/shop_bell.ogg"],
		"vol": -6.0, "pitch_min": 0.97, "pitch_max": 1.03, "cooldown": 250
	},
	"glass_pour": {
		"paths": ["res://Assets/Audio/SFX/Foley/glass_pour.ogg"],
		"vol": -5.0, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 200
	},
	"cup_clink": {
		"paths": ["res://Assets/Audio/SFX/Foley/cup_clink.ogg"],
		"vol": -6.0, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 180
	},
	"train_horn": {
		"paths": ["res://Assets/Audio/SFX/Foley/train_horn.ogg"],
		"vol": -6.0, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 400
	},
	"logo_hit": {
		"paths": ["res://Assets/Audio/SFX/Splash/logo_hit.ogg"],
		"vol": -4.0, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 150
	},
	# Analog Military Walkie-Talkie (S.T.A.L.K.E.R. / MDC-1200) & Factory Spy Foley
	"radio_open": {
		"paths": [
			"res://Assets/Audio/SFX/Factory/radio_open.ogg",
			"res://Assets/Audio/SFX/Factory/radio_open_2.ogg",
		],
		"vol": -1.5, "pitch_min": 0.98, "pitch_max": 1.03, "cooldown": 160
	},
	"radio_close": {
		"paths": ["res://Assets/Audio/SFX/Factory/radio_close.ogg"],
		"vol": -2.0, "pitch_min": 0.98, "pitch_max": 1.03, "cooldown": 160
	},
	"radio_disconnect": {
		"paths": ["res://Assets/Audio/SFX/Factory/radio_disconnect.ogg"],
		"vol": -2.0, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 180
	},
	"glass_shatter": {
		"paths": ["res://Assets/Audio/SFX/Factory/glass_shatter.ogg"],
		"vol": -3.0, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 200
	},
	"safe_unlock": {
		"paths": ["res://Assets/Audio/SFX/Factory/safe_unlock.ogg"],
		"vol": -3.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 250
	},
	"pistol_cock": {
		"paths": ["res://Assets/Audio/SFX/Factory/pistol_cock.ogg"],
		"vol": -2.5, "pitch_min": 0.98, "pitch_max": 1.03, "cooldown": 200
	},
	"extinguisher_blast": {
		"paths": ["res://Assets/Audio/SFX/Factory/extinguisher_blast.ogg"],
		"vol": -1.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 250
	},
	"lighter_smoke": {
		"paths": ["res://Assets/Audio/SFX/Factory/lighter_smoke.ogg"],
		"vol": -1.0, "pitch_min": 0.99, "pitch_max": 1.01, "cooldown": 300
	},
	# Cinematic Detective Intro Foley & Brass Stingers
	"intro_shutter": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_shutter.ogg"],
		"vol": -3.5, "pitch_min": 0.96, "pitch_max": 1.05, "cooldown": 60
	},
	"intro_projector_click": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_projector_click.ogg"],
		"vol": -4.0, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 80
	},
	"intro_stamp_slam": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_stamp_slam.ogg"],
		"vol": -2.0, "pitch_min": 0.96, "pitch_max": 1.04, "cooldown": 80
	},
	"intro_bass_drop": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_bass_drop.ogg"],
		"vol": -3.0, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 150
	},
	"intro_typewriter": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_typewriter.ogg"],
		"vol": -7.5, "pitch_min": 0.92, "pitch_max": 1.10, "cooldown": 30
	},
	"intro_tf2_fanfare": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_tf2_fanfare.ogg"],
		"vol": -2.0, "pitch_min": 1.0, "pitch_max": 1.0, "cooldown": 250
	},
	"intro_camera_burst": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_camera_burst.ogg"],
		"vol": -2.5, "pitch_min": 0.96, "pitch_max": 1.05, "cooldown": 60
	},
	"intro_cctv_glitch": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_cctv_glitch.ogg"],
		"vol": -4.5, "pitch_min": 0.95, "pitch_max": 1.06, "cooldown": 80
	},
	"intro_whip_pan": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_whip_pan.ogg"],
		"vol": -4.0, "pitch_min": 0.95, "pitch_max": 1.06, "cooldown": 80
	},
	"intro_focus_lock": {
		"paths": ["res://Assets/Audio/SFX/Intro/intro_focus_lock.ogg"],
		"vol": -5.5, "pitch_min": 0.98, "pitch_max": 1.03, "cooldown": 80
	},
	# Card Game & Money (reuses real recorded Kenney boardgame Foley!)
	"card_deal": {
		"paths": [
			"res://boardgamePackAsset/Bonus/cardSlide1.ogg",
			"res://boardgamePackAsset/Bonus/cardSlide2.ogg",
			"res://boardgamePackAsset/Bonus/cardSlide3.ogg",
		],
		"vol": -6.0, "pitch_min": 0.94, "pitch_max": 1.06, "cooldown": 45
	},
	"card_flip": {
		"paths": [
			"res://boardgamePackAsset/Bonus/cardPlace1.ogg",
			"res://boardgamePackAsset/Bonus/cardPlace2.ogg",
			"res://boardgamePackAsset/Bonus/cardPlace3.ogg",
		],
		"vol": -6.0, "pitch_min": 0.95, "pitch_max": 1.06, "cooldown": 45
	},
	"bet_placed": {
		"paths": [
			"res://boardgamePackAsset/Bonus/chipsCollide1.ogg",
			"res://boardgamePackAsset/Bonus/chipsCollide2.ogg",
			"res://boardgamePackAsset/Bonus/chipsCollide3.ogg",
		],
		"vol": -5.5, "pitch_min": 0.95, "pitch_max": 1.05, "cooldown": 45
	},
	"coin_clink": {
		"paths": [
			"res://boardgamePackAsset/Bonus/chipsCollide1.ogg",
			"res://boardgamePackAsset/Bonus/chipsCollide2.ogg",
			"res://boardgamePackAsset/Bonus/chipsCollide3.ogg",
		],
		"vol": -6.5, "pitch_min": 1.12, "pitch_max": 1.24, "cooldown": 45
	},
	"card_bust": {
		"paths": ["res://Assets/Audio/SFX/Minigame/round_lose.ogg"],
		"vol": -5.5, "pitch_min": 0.95, "pitch_max": 1.02, "cooldown": 150
	},
	"round_win": {
		"paths": ["res://Assets/Audio/SFX/Minigame/round_win.ogg"],
		"vol": -5.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 150
	},
	"round_lose": {
		"paths": ["res://Assets/Audio/SFX/Minigame/round_lose.ogg"],
		"vol": -6.0, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 150
	},
	"match_victory": {
		"paths": ["res://Assets/Audio/SFX/Minigame/match_victory.ogg"],
		"vol": -4.5, "pitch_min": 1.0, "pitch_max": 1.0, "cooldown": 250
	},
	"match_defeat": {
		"paths": ["res://Assets/Audio/SFX/Minigame/match_defeat.ogg"],
		"vol": -5.5, "pitch_min": 1.0, "pitch_max": 1.0, "cooldown": 250
	},
	# Cooking & Factory Minigames
	"ingredient_drop": {
		"paths": ["res://Assets/Audio/SFX/Minigame/ingredient_drop.ogg"],
		"vol": -5.5, "pitch_min": 0.93, "pitch_max": 1.08, "cooldown": 45
	},
	"ingredient_wrong": {
		"paths": ["res://Assets/Audio/SFX/Minigame/ingredient_wrong.ogg"],
		"vol": -5.5, "pitch_min": 0.94, "pitch_max": 1.04, "cooldown": 70
	},
	"cook_stir": {
		"paths": ["res://Assets/Audio/SFX/Minigame/cook_stir.ogg"],
		"vol": -9.0, "pitch_min": 0.92, "pitch_max": 1.08, "cooldown": 90
	},
	"cook_win": {
		"paths": ["res://Assets/Audio/SFX/Minigame/match_victory.ogg"],
		"vol": -5.0, "pitch_min": 1.0, "pitch_max": 1.0, "cooldown": 200
	},
	"cook_fail": {
		"paths": ["res://Assets/Audio/SFX/Minigame/match_defeat.ogg"],
		"vol": -5.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 200
	},
	"temp_warning": {
		"paths": ["res://Assets/Audio/SFX/Minigame/temp_warning.ogg"],
		"vol": -7.5, "pitch_min": 0.95, "pitch_max": 1.06, "cooldown": 280
	},
	"ingredient_request": {
		"paths": ["res://Assets/Audio/SFX/Minigame/ingredient_request.ogg"],
		"vol": -7.5, "pitch_min": 0.96, "pitch_max": 1.05, "cooldown": 100
	},
	"minigame_start": {
		"paths": ["res://Assets/Audio/SFX/Minigame/minigame_start.ogg"],
		"vol": -5.5, "pitch_min": 1.0, "pitch_max": 1.0, "cooldown": 200
	},
	"minigame_countdown": {
		"paths": ["res://Assets/Audio/SFX/Minigame/minigame_countdown.ogg"],
		"vol": -7.5, "pitch_min": 0.98, "pitch_max": 1.02, "cooldown": 80
	},
}

# ========================
# INTERNAL STATE
# ========================
var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _bgm_active: AudioStreamPlayer
var _bgm_current_path: String = ""
var _bgm_target_db: float = BGM_DEFAULT_DB
var _bgm_ducked: bool = false
var _bgm_pause_position: float = 0.0
var _bgm_tween: Tween = null
var _bgm_req_id: int = 0

var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _amb_active: AudioStreamPlayer
var _amb_current_path: String = ""
var _amb_target_db: float = AMBIENCE_DEFAULT_DB
var _amb_tween: Tween = null
var _amb_req_id: int = 0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _stream_cache: Dictionary = {}
var _last_event_ms: Dictionary = {}
var _last_variation_idx: Dictionary = {}

var _radio: AudioStreamPlayer
var _radio_current_path: String = ""
var _radio_tween: Tween = null
var _radio_req_id: int = 0

var _spectrum_analyzer: AudioEffectSpectrumAnalyzer
var _spectrum_instance: AudioEffectSpectrumAnalyzerInstance


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_setup_master_effects()

	# Dual BGM players (A/B seamless crossfade)
	_bgm_a = _create_player(BUS_MUSIC, -80.0)
	_bgm_b = _create_player(BUS_MUSIC, -80.0)
	_bgm_active = _bgm_a

	# Dual Ambience players (A/B seamless crossfade)
	_amb_a = _create_player(BUS_AMBIENCE, -80.0)
	_amb_b = _create_player(BUS_AMBIENCE, -80.0)
	_amb_active = _amb_a

	# Pooled SFX players
	for i in SFX_POOL_SIZE:
		_sfx_pool.append(_create_player(BUS_SFX, -6.0))

	# Radio player (routed to Music bus so music volume controls it)
	_radio = _create_player(BUS_MUSIC, RADIO_DEFAULT_DB)


func _create_player(bus_name: String, initial_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	p.volume_db = initial_db
	add_child(p)
	return p


func _ensure_audio_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)


func _setup_master_effects() -> void:
	var bus_idx := AudioServer.get_bus_index(BUS_MASTER)
	if bus_idx == -1:
		return

	# Clean brickwall limiter prevents distortion when BGM + Ambience + SFX stack
	var limiter := AudioEffectLimiter.new()
	limiter.ceiling_db = -0.5
	limiter.threshold_db = -2.0
	AudioServer.add_bus_effect(bus_idx, limiter)

	# Spectrum analyzer for MainMenu beat-reactive visuals
	_spectrum_analyzer = AudioEffectSpectrumAnalyzer.new()
	AudioServer.add_bus_effect(bus_idx, _spectrum_analyzer)
	_spectrum_instance = AudioServer.get_bus_effect_instance(
		bus_idx,
		AudioServer.get_bus_effect_count(bus_idx) - 1
	)


func set_bus_volume_linear(bus_name: String, linear_vol: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))


func _load_stream(path: String, enable_loop: bool = false) -> AudioStream:
	if _stream_cache.has(path):
		var cached: AudioStream = _stream_cache[path]
		if enable_loop:
			_apply_loop(cached, true)
		return cached

	if not ResourceLoader.exists(path):
		return null

	var stream = load(path)
	if stream is AudioStream:
		if enable_loop:
			_apply_loop(stream, true)
		_stream_cache[path] = stream
		return stream
	return null


func _apply_loop(stream: AudioStream, should_loop: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = should_loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = should_loop
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED


# ========================
# BGM (Dual-Player Crossfade)
# ========================

func play_bgm(path: String, fade_time: float = CROSSFADE_TIME, target_db: float = BGM_DEFAULT_DB) -> void:
	if path == "":
		stop_bgm(fade_time)
		return

	if path == _bgm_current_path and _bgm_active.playing:
		# Smoothly adjust target volume if track is already playing
		if not _bgm_ducked and absf(_bgm_target_db - target_db) > 0.5:
			_bgm_target_db = target_db
			if _bgm_tween and _bgm_tween.is_valid():
				_bgm_tween.kill()
			_bgm_tween = create_tween()
			_bgm_tween.tween_property(_bgm_active, "volume_db", target_db, maxf(fade_time * 0.6, 0.25)).set_trans(Tween.TRANS_SINE)
		return

	var stream := _load_stream(path, true)
	if not stream:
		push_warning("AudioManager: BGM not found: " + path)
		return

	_bgm_req_id += 1
	var req_id := _bgm_req_id
	_bgm_current_path = path
	_bgm_target_db = target_db

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var new_player := _bgm_b if _bgm_active == _bgm_a else _bgm_a
	var old_player := _bgm_active
	_bgm_active = new_player

	new_player.stream = stream
	if _bgm_ducked:
		_bgm_pause_position = 0.0
		old_player.stop()
		new_player.stop()
		return

	new_player.volume_db = -80.0
	new_player.play()

	if fade_time <= 0.02:
		new_player.volume_db = target_db
		old_player.stop()
		_refresh_ambience_ducking(0.6)
		return

	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(new_player, "volume_db", target_db, fade_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if old_player.playing:
		_bgm_tween.tween_property(old_player, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_refresh_ambience_ducking(maxf(fade_time * 0.8, 0.5))

	await _bgm_tween.finished
	if req_id != _bgm_req_id:
		return
	old_player.stop()


func stop_bgm(fade_time: float = CROSSFADE_TIME) -> void:
	"""Stops BOTH BGM crossfade players cleanly so no ghost track can ever linger."""
	_bgm_req_id += 1
	var req_id := _bgm_req_id
	_bgm_current_path = ""
	_bgm_pause_position = 0.0

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var any_playing := _bgm_a.playing or _bgm_b.playing
	if not any_playing:
		return

	if fade_time <= 0.02:
		_bgm_a.stop()
		_bgm_b.stop()
		_refresh_ambience_ducking(0.8)
		return

	_bgm_tween = create_tween().set_parallel(true)
	if _bgm_a.playing:
		_bgm_tween.tween_property(_bgm_a, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)
	if _bgm_b.playing:
		_bgm_tween.tween_property(_bgm_b, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)
	_refresh_ambience_ducking(maxf(fade_time, 0.8))

	await _bgm_tween.finished
	if req_id != _bgm_req_id:
		return
	_bgm_a.stop()
	_bgm_b.stop()


func stop_menu_music_if_playing(fade_time: float = 0.35) -> void:
	if _bgm_current_path.contains("/Menu/"):
		stop_bgm(fade_time)


func stop_all_gameplay_audio(fade_time: float = 0.35) -> void:
	stop_radio(0.0)
	stop_ambience(fade_time)
	stop_bgm(fade_time)


func duck_bgm() -> void:
	_bgm_ducked = true
	_bgm_req_id += 1
	var req_id := _bgm_req_id

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var player := _bgm_active
	if player.playing:
		_bgm_pause_position = player.get_playback_position()
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(player, "volume_db", -80.0, 0.5).set_trans(Tween.TRANS_SINE)
		await _bgm_tween.finished
		if req_id != _bgm_req_id:
			return
		_bgm_a.stop()
		_bgm_b.stop()


func unduck_bgm() -> void:
	_bgm_ducked = false
	_bgm_req_id += 1

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	if _bgm_current_path != "" and not _bgm_active.playing:
		var stream := _load_stream(_bgm_current_path, true)
		if stream:
			_bgm_active.stream = stream
			_bgm_active.volume_db = -80.0
			_bgm_active.play(_bgm_pause_position)
			_bgm_tween = create_tween()
			_bgm_tween.tween_property(_bgm_active, "volume_db", _bgm_target_db, 0.9).set_trans(Tween.TRANS_SINE)


func is_bgm_playing() -> bool:
	return (_bgm_a != null and _bgm_a.playing) or (_bgm_b != null and _bgm_b.playing)


func get_current_bgm() -> String:
	return _bgm_current_path


# ========================
# AMBIENCE (Dual-Player Crossfade)
# ========================

func play_ambience(path: String, fade_time: float = AMBIENCE_CROSSFADE_TIME, target_db: float = AMBIENCE_DEFAULT_DB) -> void:
	if path == "":
		stop_ambience(fade_time)
		return

	if path == _amb_current_path and _amb_active.playing:
		_amb_target_db = target_db
		var eff_db := _get_effective_ambience_db(target_db)
		if absf(_amb_active.volume_db - eff_db) > 0.5:
			if _amb_tween and _amb_tween.is_valid():
				_amb_tween.kill()
			_amb_tween = create_tween()
			_amb_tween.tween_property(_amb_active, "volume_db", eff_db, maxf(fade_time * 0.5, 0.3)).set_trans(Tween.TRANS_SINE)
		return

	var stream := _load_stream(path, true)
	if not stream:
		push_warning("AudioManager: Ambience not found: " + path)
		return

	_amb_req_id += 1
	var req_id := _amb_req_id
	_amb_current_path = path
	_amb_target_db = target_db
	var effective_db := _get_effective_ambience_db(target_db)

	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()

	var new_player := _amb_b if _amb_active == _amb_a else _amb_a
	var old_player := _amb_active
	_amb_active = new_player

	new_player.stream = stream
	new_player.volume_db = -80.0
	new_player.play()

	if fade_time <= 0.02:
		new_player.volume_db = effective_db
		old_player.stop()
		return

	_amb_tween = create_tween().set_parallel(true)
	_amb_tween.tween_property(new_player, "volume_db", effective_db, fade_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if old_player.playing:
		_amb_tween.tween_property(old_player, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	await _amb_tween.finished
	if req_id != _amb_req_id:
		return
	old_player.stop()


func stop_ambience(fade_time: float = 1.5) -> void:
	_amb_req_id += 1
	var req_id := _amb_req_id
	_amb_current_path = ""

	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()

	if not _amb_a.playing and not _amb_b.playing:
		return

	if fade_time <= 0.02:
		_amb_a.stop()
		_amb_b.stop()
		return

	_amb_tween = create_tween().set_parallel(true)
	if _amb_a.playing:
		_amb_tween.tween_property(_amb_a, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)
	if _amb_b.playing:
		_amb_tween.tween_property(_amb_b, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)

	await _amb_tween.finished
	if req_id != _amb_req_id:
		return
	_amb_a.stop()
	_amb_b.stop()


func _get_effective_ambience_db(base_db: float) -> float:
	# Gently duck ambient bed by -6 dB whenever music is active so background noise never fights BGM
	var music_active := (_bgm_current_path != "" and not _bgm_ducked)
	return base_db - (6.0 if music_active else 0.0)


func _refresh_ambience_ducking(fade_time: float = 0.8) -> void:
	if _amb_current_path == "" or _amb_active == null or not _amb_active.playing:
		return
	var effective_db := _get_effective_ambience_db(_amb_target_db)
	if absf(_amb_active.volume_db - effective_db) < 0.5:
		return
	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_active, "volume_db", effective_db, fade_time).set_trans(Tween.TRANS_SINE)


func play_ambience_for_background(bg_id: String) -> void:
	"""Automatically crossfades to the matching weather-accurate environmental soundscape."""
	if bg_id == "" or bg_id.begins_with("cg_"):
		return
	if BACKGROUND_AMBIENCE_MAP.has(bg_id):
		var target_amb: String = BACKGROUND_AMBIENCE_MAP[bg_id]
		var vol := AMBIENCE_DEFAULT_DB
		match target_amb:
			AMB_SUNNY_COURTYARD:
				vol = -26.5
			AMB_WARSAW_RAIN:
				vol = -22.0
			AMB_APARTMENT:
				vol = -23.5
			AMB_ANTIQUE_SHOP:
				vol = -22.5
			AMB_BAR_CAFE:
				vol = -26.5
			AMB_HQ_OFFICE:
				vol = -25.5
			AMB_FACTORY:
				vol = -23.0
			AMB_TRAIN:
				vol = -19.0
		play_ambience(target_amb, AMBIENCE_CROSSFADE_TIME, vol)


# ========================
# SCENE BGM ROUTING
# ========================

func get_recommended_bgm_db(path: String) -> float:
	if path == BGM_WARSAW_NOIR:
		return -12.0
	if path == BGM_INTRO_PULSE:
		return -15.5
	if path == BGM_SPY_GROOVE:
		return -16.5
	if path == BGM_PIZZERIA:
		return -16.5
	if path == BGM_WARSAW_CALM:
		return -14.5
	return BGM_DEFAULT_DB


func play_scene_bgm(scene_path: String) -> void:
	"""Selects per-scene custom BGM folder first, then curated scene mood, and ALWAYS kills menu music."""
	stop_menu_music_if_playing(0.35)

	var scene_name := scene_path.get_file().get_basename()
	var custom_folder := "res://Assets/Audio/Music/Scenes/" + scene_name

	var d := DirAccess.open(custom_folder)
	if d:
		d.list_dir_begin()
		var file := d.get_next()
		while file != "":
			if not d.current_is_dir() and not file.begins_with("."):
				var clean := file.replace(".import", "").replace(".remap", "")
				if clean.ends_with(".ogg") or clean.ends_with(".mp3") or clean.ends_with(".wav"):
					var full_path := custom_folder + "/" + clean
					if ResourceLoader.exists(full_path):
						play_bgm(full_path, 1.5, get_recommended_bgm_db(full_path))
						return
			file = d.get_next()

	if SCENE_BGM_MAP.has(scene_name):
		var mapped: String = SCENE_BGM_MAP[scene_name]
		if mapped == "":
			stop_bgm(1.0)
		elif ResourceLoader.exists(mapped):
			play_bgm(mapped, 1.8, get_recommended_bgm_db(mapped))
		return

	# Oboyan chapter fallback (moody noir atmosphere — never meme vocals!)
	if "01_Oboyan" in scene_path and ResourceLoader.exists(BGM_WARSAW_NOIR):
		play_bgm(BGM_WARSAW_NOIR, 1.8, get_recommended_bgm_db(BGM_WARSAW_NOIR))


# ========================
# SFX (Organic Pooled Foley — Zero 8-bit!)
# ========================

func play_sfx(path: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	var stream := _load_stream(path, false)
	if not stream:
		push_warning("AudioManager: SFX not found: " + path)
		return

	var player := _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % SFX_POOL_SIZE

	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func play_event(event_name: String) -> void:
	if not SFX_EVENTS.has(event_name):
		return

	var cfg: Dictionary = SFX_EVENTS[event_name]
	var cooldown_ms: int = int(cfg.get("cooldown", 40))
	var now_ms := Time.get_ticks_msec()
	if cooldown_ms > 0 and _last_event_ms.has(event_name):
		if now_ms - int(_last_event_ms[event_name]) < cooldown_ms:
			return
	_last_event_ms[event_name] = now_ms

	var paths: Array = cfg.get("paths", [])
	if paths.is_empty():
		return

	# Variation pool selection without immediate repeat
	var pick_idx := 0
	if paths.size() > 1:
		var last_idx: int = int(_last_variation_idx.get(event_name, -1))
		pick_idx = randi() % paths.size()
		if pick_idx == last_idx:
			pick_idx = (pick_idx + 1) % paths.size()
		_last_variation_idx[event_name] = pick_idx

	var chosen_path: String = str(paths[pick_idx])
	var vol_db: float = float(cfg.get("vol", -6.0))
	var p_min: float = float(cfg.get("pitch_min", 1.0))
	var p_max: float = float(cfg.get("pitch_max", 1.0))
	var pitch := randf_range(p_min, p_max) if p_max > p_min else p_min

	play_sfx(chosen_path, vol_db, pitch)


# ========================
# RADIO
# ========================

func play_radio(path: String) -> void:
	var stream := _load_stream(path, false)
	if not stream:
		push_warning("AudioManager: Radio track not found: " + path)
		return

	_radio_req_id += 1
	_radio_current_path = path

	if _radio_tween and _radio_tween.is_valid():
		_radio_tween.kill()

	duck_bgm()

	_radio.stream = stream
	_radio.volume_db = -80.0
	_radio.play()
	_radio_tween = create_tween()
	_radio_tween.tween_property(_radio, "volume_db", RADIO_DEFAULT_DB, 0.45).set_trans(Tween.TRANS_SINE)


func stop_radio(fade_time: float = 0.45) -> void:
	_radio_req_id += 1
	var req_id := _radio_req_id
	_radio_current_path = ""

	if _radio_tween and _radio_tween.is_valid():
		_radio_tween.kill()

	if not _radio.playing:
		if _bgm_ducked:
			unduck_bgm()
		return

	if fade_time <= 0.02:
		_radio.stop()
		unduck_bgm()
		return

	_radio_tween = create_tween()
	_radio_tween.tween_property(_radio, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)
	await _radio_tween.finished
	if req_id != _radio_req_id:
		return
	_radio.stop()
	unduck_bgm()


func is_radio_playing() -> bool:
	return _radio != null and _radio.playing


func get_radio_player() -> AudioStreamPlayer:
	return _radio


# ========================
# REAL-TIME AUDIO ANALYSIS
# ========================

func get_spectrum_magnitude(from_hz: float, to_hz: float) -> float:
	if _spectrum_instance:
		var mag: Vector2 = _spectrum_instance.get_magnitude_for_frequency_range(
			from_hz, to_hz, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE
		)
		return mag.length()
	return 0.0


func get_bass_intensity() -> float:
	var raw_mag := get_spectrum_magnitude(20.0, 200.0)
	return clampf(raw_mag * 5.0, 0.0, 1.0)


func get_mid_intensity() -> float:
	var raw_mag := get_spectrum_magnitude(200.0, 2000.0)
	return clampf(raw_mag * 8.0, 0.0, 1.0)
