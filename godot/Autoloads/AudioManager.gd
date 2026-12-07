# AudioManager — Centralized Sound Design System
# Supports dedicated buses (Master, Music, SFX, Ambience), race-free crossfades,
# radio ducking, scene BGM lookup, cached procedural fallback SFX, and FFT spectrum analysis.

extends Node

# ========================
# CONFIGURATION
# ========================
const CROSSFADE_TIME: float = 2.0
const DUCK_VOLUME_DB: float = -20.0
const NORMAL_VOLUME_DB: float = -10.0
const SFX_POOL_SIZE: int = 8

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"

# ========================
# INTERNAL STATE
# ========================
var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _bgm_active: AudioStreamPlayer
var _bgm_current_path: String = ""
var _bgm_ducked: bool = false
var _bgm_pause_position: float = 0.0
var _bgm_tween: Tween = null
var _bgm_req_id: int = 0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _synth_cache: Dictionary = {}

var _ambience: AudioStreamPlayer
var _ambience_current_path: String = ""
var _ambience_tween: Tween = null
var _ambience_req_id: int = 0

var _radio: AudioStreamPlayer
var _radio_current_path: String = ""
var _radio_tween: Tween = null
var _radio_req_id: int = 0

# Spectrum Analysis
var _spectrum_analyzer: AudioEffectSpectrumAnalyzer
var _spectrum_instance: AudioEffectSpectrumAnalyzerInstance


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()

	# --- Setup Spectrum Analyzer on Master Bus ---
	var bus_idx = AudioServer.get_bus_index(BUS_MASTER)
	if bus_idx != -1:
		_spectrum_analyzer = AudioEffectSpectrumAnalyzer.new()
		AudioServer.add_bus_effect(bus_idx, _spectrum_analyzer)
		_spectrum_instance = AudioServer.get_bus_effect_instance(
			bus_idx,
			AudioServer.get_bus_effect_count(bus_idx) - 1
		)

	# --- BGM: Two players for crossfade ---
	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.bus = BUS_MUSIC
	_bgm_a.volume_db = NORMAL_VOLUME_DB
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.bus = BUS_MUSIC
	_bgm_b.volume_db = -80.0
	add_child(_bgm_b)

	_bgm_active = _bgm_a

	# --- SFX: Pool of players ---
	for i in SFX_POOL_SIZE:
		var sfx = AudioStreamPlayer.new()
		sfx.bus = BUS_SFX
		sfx.volume_db = -5.0
		add_child(sfx)
		_sfx_pool.append(sfx)

	# --- Ambience ---
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = BUS_AMBIENCE
	_ambience.volume_db = -15.0
	add_child(_ambience)

	# --- Radio ---
	_radio = AudioStreamPlayer.new()
	_radio.bus = BUS_MUSIC
	_radio.volume_db = -8.0
	add_child(_radio)


func _ensure_audio_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, BUS_MASTER)


func set_bus_volume_linear(bus_name: String, linear_vol: float) -> void:
	var idx = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped = clampf(linear_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))


# ========================
# BGM (Background Music)
# ========================

func play_bgm(path: String, fade_time: float = CROSSFADE_TIME) -> void:
	if path == _bgm_current_path and _bgm_active.playing:
		return

	if not ResourceLoader.exists(path):
		push_warning("AudioManager: BGM not found: " + path)
		return

	var stream = load(path)
	if not stream:
		return

	_bgm_req_id += 1
	var req_id := _bgm_req_id
	_bgm_current_path = path

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var new_player = _bgm_b if _bgm_active == _bgm_a else _bgm_a
	var old_player = _bgm_active
	_bgm_active = new_player

	new_player.stream = stream
	var target_vol = DUCK_VOLUME_DB if _bgm_ducked else NORMAL_VOLUME_DB
	if _bgm_ducked:
		# Remember path without blasting over active radio
		_bgm_pause_position = 0.0
		if old_player.playing:
			old_player.stop()
		return

	new_player.volume_db = -80.0
	new_player.play()

	if fade_time <= 0.01:
		new_player.volume_db = target_vol
		if old_player != new_player:
			old_player.stop()
		return

	_bgm_tween = create_tween()
	_bgm_tween.set_parallel(true)
	_bgm_tween.tween_property(new_player, "volume_db", target_vol, fade_time).set_trans(Tween.TRANS_SINE)
	if old_player.playing:
		_bgm_tween.tween_property(old_player, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)

	await _bgm_tween.finished
	if req_id != _bgm_req_id:
		return
	if old_player != new_player:
		old_player.stop()


func stop_bgm(fade_time: float = CROSSFADE_TIME) -> void:
	_bgm_req_id += 1
	var req_id := _bgm_req_id
	_bgm_current_path = ""

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var player_to_stop = _bgm_active
	if not player_to_stop.playing:
		return

	if fade_time <= 0.01:
		player_to_stop.stop()
		return

	_bgm_tween = create_tween()
	_bgm_tween.tween_property(player_to_stop, "volume_db", -80.0, fade_time).set_trans(Tween.TRANS_SINE)
	await _bgm_tween.finished
	if req_id != _bgm_req_id:
		return
	player_to_stop.stop()


func duck_bgm() -> void:
	_bgm_ducked = true
	_bgm_req_id += 1
	var req_id := _bgm_req_id

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var player = _bgm_active
	if player.playing:
		_bgm_pause_position = player.get_playback_position()
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(player, "volume_db", -80.0, 0.6).set_trans(Tween.TRANS_SINE)
		await _bgm_tween.finished
		if req_id != _bgm_req_id:
			return
		player.stop()


func unduck_bgm() -> void:
	_bgm_ducked = false
	_bgm_req_id += 1

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	if _bgm_current_path != "" and not _bgm_active.playing:
		if not _bgm_active.stream:
			var stream = load(_bgm_current_path)
			if stream:
				_bgm_active.stream = stream
		if _bgm_active.stream:
			_bgm_active.volume_db = -80.0
			_bgm_active.play(_bgm_pause_position)
			_bgm_tween = create_tween()
			_bgm_tween.tween_property(_bgm_active, "volume_db", NORMAL_VOLUME_DB, 1.0).set_trans(Tween.TRANS_SINE)


func is_bgm_playing() -> bool:
	return _bgm_active != null and _bgm_active.playing


func get_current_bgm() -> String:
	return _bgm_current_path


# ========================
# SFX (Sound Effects)
# ========================

func play_sfx(path: String, volume_db: float = -5.0) -> void:
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: SFX not found: " + path)
		return

	var stream = load(path)
	if not stream:
		return

	var player = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % SFX_POOL_SIZE

	player.stream = stream
	player.volume_db = volume_db
	player.play()


# ========================
# AMBIENCE
# ========================

func play_ambience(path: String, fade_time: float = 3.0) -> void:
	if path == _ambience_current_path and _ambience.playing:
		return

	if not ResourceLoader.exists(path):
		push_warning("AudioManager: Ambience not found: " + path)
		return

	var stream = load(path)
	if not stream:
		return

	_ambience_req_id += 1
	var req_id := _ambience_req_id
	_ambience_current_path = path

	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

	if _ambience.playing:
		_ambience_tween = create_tween()
		_ambience_tween.tween_property(_ambience, "volume_db", -80.0, fade_time * 0.5)
		await _ambience_tween.finished
		if req_id != _ambience_req_id:
			return

	_ambience.stream = stream
	_ambience.volume_db = -80.0
	_ambience.play()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience, "volume_db", -15.0, fade_time)


func stop_ambience(fade_time: float = 2.0) -> void:
	_ambience_req_id += 1
	var req_id := _ambience_req_id
	_ambience_current_path = ""

	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

	if not _ambience.playing:
		return

	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience, "volume_db", -80.0, fade_time)
	await _ambience_tween.finished
	if req_id != _ambience_req_id:
		return
	_ambience.stop()


# ========================
# RADIO
# ========================

func play_radio(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: Radio track not found: " + path)
		return

	var stream = load(path)
	if not stream:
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
	_radio_tween.tween_property(_radio, "volume_db", -8.0, 0.5)


func stop_radio(fade_time: float = 0.5) -> void:
	_radio_req_id += 1
	var req_id := _radio_req_id
	_radio_current_path = ""

	if _radio_tween and _radio_tween.is_valid():
		_radio_tween.kill()

	if not _radio.playing:
		unduck_bgm()
		return

	if fade_time <= 0.01:
		_radio.stop()
		unduck_bgm()
		return

	_radio_tween = create_tween()
	_radio_tween.tween_property(_radio, "volume_db", -80.0, fade_time)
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
# QUEST / SCENE SOUND EVENTS
# ========================

const SFX_PATHS = {
	# UI / Quest
	"text_appear": "res://Assets/Audio/SFX/UI/text_appear.ogg",
	"choice_appear": "res://Assets/Audio/SFX/UI/choice_appear.ogg",
	"choice_select": "res://Assets/Audio/SFX/UI/choice_select.ogg",
	"transition_fade": "res://Assets/Audio/SFX/UI/transition_fade.ogg",
	"time_pass": "res://Assets/Audio/SFX/UI/time_pass.ogg",
	"sleep": "res://Assets/Audio/SFX/UI/sleep.ogg",
	"unlock": "res://Assets/Audio/SFX/UI/unlock.ogg",
	"quest_update": "res://Assets/Audio/SFX/UI/quest_update.ogg",
	"notification": "res://Assets/Audio/SFX/UI/notification.ogg",
	"map_open": "res://Assets/Audio/SFX/UI/map_open.ogg",
	"map_node_hover": "res://Assets/Audio/SFX/UI/map_hover.ogg",
	"map_node_click": "res://Assets/Audio/SFX/UI/map_click.ogg",
	"phone_open": "res://Assets/Audio/SFX/UI/phone_open.ogg",
	"phone_close": "res://Assets/Audio/SFX/UI/phone_close.ogg",
	# Card Game
	"card_deal": "res://Assets/Audio/SFX/Minigame/card_deal.ogg",
	"card_flip": "res://Assets/Audio/SFX/Minigame/card_flip.ogg",
	"card_bust": "res://Assets/Audio/SFX/Minigame/card_bust.ogg",
	"round_win": "res://Assets/Audio/SFX/Minigame/round_win.ogg",
	"round_lose": "res://Assets/Audio/SFX/Minigame/round_lose.ogg",
	"match_victory": "res://Assets/Audio/SFX/Minigame/match_victory.ogg",
	"match_defeat": "res://Assets/Audio/SFX/Minigame/match_defeat.ogg",
	"bet_placed": "res://Assets/Audio/SFX/Minigame/bet_placed.ogg",
	"coin_clink": "res://Assets/Audio/SFX/Minigame/coin_clink.ogg",
	# Cooking
	"ingredient_drop": "res://Assets/Audio/SFX/Minigame/ingredient_drop.ogg",
	"ingredient_wrong": "res://Assets/Audio/SFX/Minigame/ingredient_wrong.ogg",
	"cook_stir": "res://Assets/Audio/SFX/Minigame/cook_stir.ogg",
	"cook_win": "res://Assets/Audio/SFX/Minigame/cook_win.ogg",
	"cook_fail": "res://Assets/Audio/SFX/Minigame/cook_fail.ogg",
	"temp_warning": "res://Assets/Audio/SFX/Minigame/temp_warning.ogg",
	"ingredient_request": "res://Assets/Audio/SFX/Minigame/ingredient_request.ogg",
	# General Minigame
	"minigame_start": "res://Assets/Audio/SFX/Minigame/minigame_start.ogg",
	"minigame_countdown": "res://Assets/Audio/SFX/Minigame/minigame_countdown.ogg",
}


func play_event(event_name: String) -> void:
	var path = SFX_PATHS.get(event_name, "")
	if path != "" and ResourceLoader.exists(path):
		play_sfx(path)
		return

	_play_synth_event(event_name)


func _get_synth_params(event_name: String) -> Dictionary:
	match event_name:
		"text_appear": return {"freq": 800.0, "dur": 0.04, "vol": -22.0, "wave": 0}
		"choice_appear": return {"freq": 600.0, "dur": 0.12, "vol": -12.0, "wave": 0}
		"choice_select": return {"freq": 900.0, "dur": 0.08, "vol": -10.0, "wave": 0}
		"transition_fade": return {"freq": 300.0, "dur": 0.3, "vol": -15.0, "wave": 0}
		"map_open": return {"freq": 150.0, "dur": 0.4, "vol": -10.0, "wave": 1}
		"time_pass": return {"freq": 500.0, "dur": 0.35, "vol": -10.0, "wave": 0}
		"sleep": return {"freq": 250.0, "dur": 0.45, "vol": -15.0, "wave": 0}
		"unlock": return {"freq": 1200.0, "dur": 0.15, "vol": -8.0, "wave": 1}
		"quest_update": return {"freq": 700.0, "dur": 0.2, "vol": -8.0, "wave": 0}
		"notification": return {"freq": 1000.0, "dur": 0.1, "vol": -10.0, "wave": 0}
		"map_node_hover": return {"freq": 650.0, "dur": 0.05, "vol": -18.0, "wave": 0}
		"map_node_click": return {"freq": 850.0, "dur": 0.1, "vol": -10.0, "wave": 0}
		"phone_open": return {"freq": 400.0, "dur": 0.15, "vol": -12.0, "wave": 0}
		"phone_close": return {"freq": 350.0, "dur": 0.12, "vol": -14.0, "wave": 0}
		# Card Game
		"card_deal": return {"freq": 1200.0, "dur": 0.06, "vol": -12.0, "wave": 0}
		"card_flip": return {"freq": 1400.0, "dur": 0.05, "vol": -14.0, "wave": 0}
		"card_bust": return {"freq": 150.0, "dur": 0.4, "vol": -8.0, "wave": 1}
		"round_win": return {"freq": 880.0, "dur": 0.25, "vol": -6.0, "wave": 0}
		"round_lose": return {"freq": 220.0, "dur": 0.35, "vol": -10.0, "wave": 0}
		"match_victory": return {"freq": 1100.0, "dur": 0.5, "vol": -4.0, "wave": 0}
		"match_defeat": return {"freq": 130.0, "dur": 0.6, "vol": -8.0, "wave": 0}
		"bet_placed": return {"freq": 700.0, "dur": 0.1, "vol": -10.0, "wave": 0}
		"coin_clink": return {"freq": 2000.0, "dur": 0.04, "vol": -12.0, "wave": 0}
		# Cooking
		"ingredient_drop": return {"freq": 500.0, "dur": 0.15, "vol": -6.0, "wave": 0}
		"ingredient_wrong": return {"freq": 180.0, "dur": 0.25, "vol": -8.0, "wave": 1}
		"cook_stir": return {"freq": 350.0, "dur": 0.08, "vol": -18.0, "wave": 0}
		"cook_win": return {"freq": 1000.0, "dur": 0.4, "vol": -4.0, "wave": 0}
		"cook_fail": return {"freq": 100.0, "dur": 0.5, "vol": -6.0, "wave": 1}
		"temp_warning": return {"freq": 1500.0, "dur": 0.08, "vol": -10.0, "wave": 1}
		"ingredient_request": return {"freq": 660.0, "dur": 0.15, "vol": -8.0, "wave": 0}
		# General Minigame
		"minigame_start": return {"freq": 750.0, "dur": 0.3, "vol": -6.0, "wave": 0}
		"minigame_countdown": return {"freq": 550.0, "dur": 0.1, "vol": -10.0, "wave": 0}
		_: return {"freq": 440.0, "dur": 0.1, "vol": -15.0, "wave": 0}


func _play_synth_event(event_name: String) -> void:
	var params: Dictionary = _get_synth_params(event_name)
	var audio: AudioStreamWAV

	if _synth_cache.has(event_name):
		audio = _synth_cache[event_name]
	else:
		var freq: float = params["freq"]
		var duration: float = params["dur"]
		var wave_type: int = params["wave"]

		var sample_rate := 22050
		var num_samples := int(sample_rate * duration)
		audio = AudioStreamWAV.new()
		audio.format = AudioStreamWAV.FORMAT_16_BITS
		audio.mix_rate = sample_rate
		audio.stereo = false

		var data := PackedByteArray()
		data.resize(num_samples * 2)

		for i in num_samples:
			var t := float(i) / sample_rate
			var envelope := 1.0 - (float(i) / num_samples)
			envelope = envelope * envelope
			var sample_val := 0.0
			if wave_type == 0:
				sample_val = sin(t * freq * TAU) * envelope
			else:
				sample_val = (1.0 if sin(t * freq * TAU) > 0 else -1.0) * envelope * 0.3
			var int_val := int(clampf(sample_val, -1.0, 1.0) * 32767.0)
			data[i * 2] = int_val & 0xFF
			data[i * 2 + 1] = (int_val >> 8) & 0xFF

		audio.data = data
		_synth_cache[event_name] = audio

	var player = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % SFX_POOL_SIZE
	player.stream = audio
	player.volume_db = params["vol"]
	player.play()


# ========================
# SCENE BGM SUPPORT
# ========================

func play_scene_bgm(scene_path: String) -> void:
	var scene_name = scene_path.get_file().get_basename()
	var scene_music_folder = "res://Assets/Audio/Music/Scenes/" + scene_name

	var d = DirAccess.open(scene_music_folder)
	if d:
		d.list_dir_begin()
		var file = d.get_next()
		while file != "":
			if not d.current_is_dir() and not file.begins_with("."):
				var clean = file.replace(".import", "").replace(".remap", "")
				if clean.ends_with(".ogg") or clean.ends_with(".mp3") or clean.ends_with(".wav"):
					var full_path = scene_music_folder + "/" + clean
					if ResourceLoader.exists(full_path):
						play_bgm(full_path)
						return
			file = d.get_next()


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
	var raw_mag = get_spectrum_magnitude(20.0, 200.0)
	return clampf(raw_mag * 5.0, 0.0, 1.0)


func get_mid_intensity() -> float:
	var raw_mag = get_spectrum_magnitude(200.0, 2000.0)
	return clampf(raw_mag * 8.0, 0.0, 1.0)
