extends Control
## Кинематографическая детективная заставка (mode = "opening", ~46 сек, 11 динамичных кадров)
## и карточка посвящения в Агента Ноль (mode = "agent_reveal", после выпуска из Академии).
##
## Готово к будущей озвучке диктора!
## Положите файлы res://Assets/Audio/VO/Intro/intro_01.ogg .. intro_11.ogg (и agent_reveal.ogg),
## и заставка автоматически проиграет диктора и синхронизирует длительность каждого кадра.

signal intro_finished

@export var mode: String = "opening"  # "opening" | "agent_reveal"

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"
const VO_DIR := "res://Assets/Audio/VO/Intro/"

const TEX_BOARD := "res://Assets/Textures/Intro/intro_01_board.jpg"
const TEX_ORIGIN := "res://Assets/Textures/Intro/intro_02_origin.jpg"
const TEX_EP1_YARD := "res://Assets/Textures/Intro/intro_03a_yard.jpg"
const TEX_EP2_CANTEEN := "res://Assets/Textures/Intro/intro_03b_canteen.jpg"
const TEX_EP3_DISCIPLINE := "res://Assets/Textures/Intro/intro_03c_discipline.jpg"
const TEX_SHOP_CAM := "res://Assets/Textures/Intro/intro_04b_shop_cam.jpg"
const TEX_CCTV := "res://Assets/Textures/Intro/intro_04_cctv.jpg"
const TEX_POLICE_WALL := "res://Assets/Textures/Intro/intro_04c_police_wall.jpg"
const TEX_MUGSHOT := "res://Assets/Textures/Intro/intro_05_mugshot.jpg"
const TEX_MARIO_MANIAC := "res://Assets/Textures/Intro/intro_05a_mario_menacing.jpg"
const TEX_BOSS_SHADOW := "res://Assets/Textures/Intro/intro_05b_boss_shadow.jpg"
const TEX_CHIEF_SHADOW := "res://Assets/Textures/Intro/intro_05c_chief_shadow.jpg"
const TEX_TF2_CARD := "res://Assets/Textures/Intro/intro_06_tf2_card.jpg"

# Clean, silky-smooth radial cinema vignette ONLY (ZERO hash banding, ZERO scanlines, ZERO background stripes!)
const VIGNETTE_SHADER := """
shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 0.9) = 0.34;
uniform float cctv_tint : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.18, 1.0);
	float vig = smoothstep(0.42, 1.05, length(d) * 1.28) * vignette_strength;
	float tint_a = cctv_tint * 0.08;
	vec3 col = mix(vec3(0.01, 0.01, 0.02), vec3(0.04, 0.16, 0.10), cctv_tint * 0.6);
	COLOR = vec4(col, clamp(vig + tint_a, 0.0, 0.78));
}
"""

var _font_bold: Font = null
var _skip_all: bool = false
var _skip_shot: bool = false
var _continue_pressed: bool = false
var _finishing: bool = false
var _input_lock_timer: float = 0.0

var _bg_fill: ColorRect
var _cam_rig: Control
var _shot_art: TextureRect
var _world_layer: Control
var _hud_layer: Control
var _vignette_overlay: ColorRect
var _vignette_mat: ShaderMaterial
var _flash_rect: ColorRect
var _rec_badge: Label
var _sub_panel: PanelContainer
var _sub_label: Label
var _hint_label: Label
var _skip_btn: Button
var _fade_curtain: ColorRect
var _vo_player: AudioStreamPlayer

var _base_cam_pos: Vector2 = Vector2.ZERO
var _shake_amp: float = 0.0
var _handheld_amp: float = 0.0
var _elapsed: float = 0.0
var _active_tweens: Array[Tween] = []


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_build_ui()
	_setup_vo_player()

	if has_node("/root/AudioManager"):
		AudioManager.stop_all_gameplay_audio(0.15)

	if mode == "agent_reveal":
		call_deferred("_run_agent_reveal_sequence")
	else:
		call_deferred("_run_opening_sequence")


func _process(delta: float) -> void:
	_elapsed += delta
	if _input_lock_timer > 0.0:
		_input_lock_timer = maxf(0.0, _input_lock_timer - delta)
	var shake_vec := Vector2.ZERO
	if _shake_amp > 0.05:
		shake_vec = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
		_shake_amp = lerpf(_shake_amp, 0.0, clampf(delta * 11.5, 0.0, 1.0))
	else:
		_shake_amp = 0.0

	if _cam_rig:
		var hh := Vector2.ZERO
		if _handheld_amp > 0.01:
			hh = Vector2(
				sin(_elapsed * 2.1) * _handheld_amp + cos(_elapsed * 4.5) * (_handheld_amp * 0.35),
				cos(_elapsed * 2.5) * _handheld_amp + sin(_elapsed * 3.9) * (_handheld_amp * 0.35)
			)
		_cam_rig.position = _base_cam_pos + hh + shake_vec

	if _hud_layer:
		_hud_layer.position = shake_vec * 0.55

	if _rec_badge and _rec_badge.visible:
		_rec_badge.modulate.a = 0.94 if fmod(_elapsed, 0.9) < 0.52 else 0.28


func _unhandled_input(event: InputEvent) -> void:
	if _finishing:
		return
	# Protect important cutscene reveals from accidental leftover clicks/keypresses
	if _input_lock_timer > 0.0:
		if event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed:
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_trigger_skip_all()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_skip_shot = true
			_continue_pressed = true
		elif event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_trigger_skip_all()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_skip_shot = true
		_continue_pressed = true


func _trigger_skip_all() -> void:
	if _input_lock_timer > 0.0:
		return
	_skip_all = true
	_skip_shot = true
	_continue_pressed = true
	_stop_vo()


# ========================
# UI CONSTRUCTION (Full-Bleed 16:9 — Zero Extra Bars, Zero Stripes!)
# ========================

func _build_ui() -> void:
	var vp := _get_vp()

	_bg_fill = ColorRect.new()
	_bg_fill.set_anchors_preset(PRESET_FULL_RECT)
	_bg_fill.color = Color(0.02, 0.02, 0.03)
	_bg_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_fill)

	# 1. World-space Camera Rig
	_cam_rig = Control.new()
	_cam_rig.size = vp
	_cam_rig.pivot_offset = vp * 0.5
	_cam_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cam_rig)

	_shot_art = TextureRect.new()
	_shot_art.size = vp
	_shot_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_shot_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_rig.add_child(_shot_art)

	_world_layer = Control.new()
	_world_layer.size = vp
	_world_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_rig.add_child(_world_layer)

	# 2. Screen-space HUD Layer (stamps, viewfinder, evidence tags — never clipped by zoom!)
	_hud_layer = Control.new()
	_hud_layer.size = vp
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_layer)

	# 3. Clean silky-smooth radial vignette (ZERO stripes / ZERO noise banding!)
	_vignette_overlay = ColorRect.new()
	_vignette_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_vignette_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = sh
	_vignette_overlay.material = _vignette_mat
	add_child(_vignette_overlay)

	# 4. Flashbulb / Film-burn overlay
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.97, 0.90, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	# 5. Top-left blinking Archive / CCTV indicator
	_rec_badge = Label.new()
	_rec_badge.text = "● REC   АРХИВ ВАРШАВА-04  //  ДЕЛО № 000"
	_rec_badge.position = Vector2(44, 34)
	_rec_badge.visible = false
	_rec_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_rec_badge, 20, Color(0.95, 0.22, 0.22), 3, Color(0.0, 0.0, 0.0, 0.85))
	add_child(_rec_badge)

	# 6. Narrator Subtitle Bar (clean bottom-center strip)
	_sub_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.86)
	sb.border_width_left = 4
	sb.border_color = Color(0.88, 0.16, 0.18)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_sub_panel.add_theme_stylebox_override("panel", sb)
	_sub_panel.position = Vector2(vp.x * 0.11, vp.y - 165)
	_sub_panel.custom_minimum_size = Vector2(vp.x * 0.78, 0)
	_sub_panel.modulate.a = 0.0
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sub_panel)

	_sub_label = Label.new()
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.custom_minimum_size = Vector2(vp.x * 0.74, 0)
	_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_sub_label, 25, Color(0.96, 0.94, 0.89))
	_sub_panel.add_child(_sub_label)

	# 7. Discreet corner controls (no thick letterbox bars!)
	_hint_label = Label.new()
	_hint_label.text = "ЛКМ / ПРОБЕЛ — следующий кадр"
	_hint_label.position = Vector2(44, vp.y - 44)
	_hint_label.modulate.a = 0.0
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_hint_label, 15, Color(0.75, 0.74, 0.70), 3, Color(0, 0, 0, 0.8))
	add_child(_hint_label)

	_skip_btn = Button.new()
	_skip_btn.text = "ПРОПУСТИТЬ [ESC]  >>"
	_skip_btn.flat = true
	_skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_btn.position = Vector2(vp.x - 275, vp.y - 52)
	_skip_btn.size = Vector2(240, 40)
	_skip_btn.modulate.a = 0.0
	_apply_font(_skip_btn, 17, Color(0.90, 0.84, 0.68), 3, Color(0, 0, 0, 0.85))
	_skip_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.35))
	_skip_btn.pressed.connect(func():
		_play_event("ui_click")
		_trigger_skip_all()
	)
	add_child(_skip_btn)

	# 8. Opening/Ending fade curtain
	_fade_curtain = ColorRect.new()
	_fade_curtain.set_anchors_preset(PRESET_FULL_RECT)
	_fade_curtain.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_curtain)


func _setup_vo_player() -> void:
	_vo_player = AudioStreamPlayer.new()
	_vo_player.bus = AudioManager.BUS_SFX if has_node("/root/AudioManager") else "Master"
	_vo_player.volume_db = -1.0
	add_child(_vo_player)


func _get_vp() -> Vector2:
	var sz := get_viewport_rect().size
	if sz.x < 100.0 or sz.y < 100.0:
		return Vector2(1920.0, 1080.0)
	return sz


func _apply_font(ctrl: Control, font_size: int, color: Color, outline_px: int = 0, outline_col: Color = Color.BLACK) -> void:
	if _font_bold:
		ctrl.add_theme_font_override("font", _font_bold)
	ctrl.add_theme_font_size_override("font_size", font_size)
	ctrl.add_theme_color_override("font_color", color)
	if outline_px > 0:
		ctrl.add_theme_constant_override("outline_size", outline_px)
		ctrl.add_theme_color_override("font_outline_color", outline_col)


# ========================
# AUDIO & VOICE-OVER HELPERS
# ========================

func _play_event(ev_name: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event(ev_name)


func _try_play_vo(shot_id: String, fallback_duration: float) -> float:
	"""Auto-plays future narrator VO if res://Assets/Audio/VO/Intro/<shot_id>.ogg exists."""
	_stop_vo()
	var exts: Array[String] = [".ogg", ".wav", ".mp3"]
	for ext: String in exts:
		var p: String = VO_DIR + shot_id + ext
		if ResourceLoader.exists(p):
			var stream: Resource = load(p)
			if stream is AudioStream:
				var audio_stream := stream as AudioStream
				_vo_player.stream = audio_stream
				_vo_player.play()
				var clip_len: float = audio_stream.get_length()
				if clip_len > 0.4:
					return maxf(fallback_duration, clip_len + 0.50)
	return fallback_duration


func _stop_vo() -> void:
	if _vo_player and _vo_player.playing:
		_vo_player.stop()


# ========================
# CAMERA, TRANSITIONS & HUD FX HELPERS
# ========================

func _track_tween(tw: Tween) -> Tween:
	_active_tweens.append(tw)
	return tw


func _clear_shot() -> void:
	for tw in _active_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_active_tweens.clear()
	for c in _world_layer.get_children():
		c.queue_free()
	for c in _hud_layer.get_children():
		c.queue_free()
	_base_cam_pos = Vector2.ZERO
	_cam_rig.position = Vector2.ZERO
	_cam_rig.scale = Vector2.ONE
	_cam_rig.rotation_degrees = 0.0
	_handheld_amp = 0.0
	_vignette_mat.set_shader_parameter("cctv_tint", 0.0)
	_vignette_mat.set_shader_parameter("vignette_strength", 0.34)
	_shot_art.visible = true
	_shot_art.modulate = Color.WHITE


func _load_art(path: String) -> void:
	if ResourceLoader.exists(path):
		_shot_art.texture = load(path)
	else:
		_shot_art.texture = null


func _flash(peak_alpha: float = 0.85, decay_s: float = 0.20, col: Color = Color(1.0, 0.97, 0.90)) -> void:
	_flash_rect.color = Color(col.r, col.g, col.b, peak_alpha)
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, decay_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _shake(amp: float = 16.0) -> void:
	_shake_amp = maxf(_shake_amp, amp)


func _set_subtitle(text: String) -> void:
	if text == "":
		var tw := create_tween()
		tw.tween_property(_sub_panel, "modulate:a", 0.0, 0.18)
		return
	_sub_label.text = text
	var tw := create_tween()
	tw.tween_property(_sub_panel, "modulate:a", 1.0, 0.22)


func _wait_skippable(seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if _skip_all or _skip_shot:
			return false
		await get_tree().create_timer(0.035).timeout
		if not is_inside_tree():
			return false
		t += 0.035
	return true


func _transition_whip_pan(dir_x: float = -1.0) -> void:
	if _skip_all:
		return
	_play_event("intro_whip_pan")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_base_cam_pos:x", _base_cam_pos.x + dir_x * 460.0, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(_fade_curtain, "color:a", 0.82, 0.11)
	await tw.finished
	if not is_inside_tree():
		return
	var tw2 := create_tween()
	tw2.tween_property(_fade_curtain, "color:a", 0.0, 0.14)


func _transition_film_burn() -> void:
	if _skip_all:
		return
	_play_event("intro_projector_click")
	_flash(0.88, 0.22, Color(1.0, 0.42, 0.10))


func _make_hud_stamp(text: String, pos: Vector2, rot_deg: float, font_size: int, color: Color = Color(0.88, 0.11, 0.14)) -> PanelContainer:
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.01, 0.01, 0.56)
	st.border_width_left = 7
	st.border_width_top = 7
	st.border_width_right = 7
	st.border_width_bottom = 7
	st.border_color = color
	st.corner_radius_top_left = 6
	st.corner_radius_top_right = 6
	st.corner_radius_bottom_left = 6
	st.corner_radius_bottom_right = 6
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", st)
	box.position = pos
	box.rotation_degrees = rot_deg
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(lbl, font_size, color, 3, Color(0.05, 0.0, 0.0, 0.85))
	box.add_child(lbl)

	_hud_layer.add_child(box)
	box.scale = Vector2(2.2, 2.2)
	box.modulate.a = 0.0
	var tw := _track_tween(create_tween().set_parallel(true))
	tw.tween_property(box, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 0.98, 0.08)
	return box


func _make_hud_tag(text: String, pos: Vector2, accent: Color = Color(0.95, 0.76, 0.22)) -> PanelContainer:
	var tag := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.04, 0.06, 0.88)
	st.border_width_left = 5
	st.border_color = accent
	st.content_margin_left = 18; st.content_margin_right = 18; st.content_margin_top = 8; st.content_margin_bottom = 8
	tag.add_theme_stylebox_override("panel", st)
	tag.position = pos
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(lbl, 21, accent)
	tag.add_child(lbl)
	_hud_layer.add_child(tag)
	tag.modulate.a = 0.0
	var tw := _track_tween(create_tween())
	tw.tween_property(tag, "modulate:a", 1.0, 0.18)
	return tag


# ============================================================
# SEQUENCE A: OPENING DETECTIVE THRILLER (~46 SECONDS, 11 SNAPPY SHOTS)
# ============================================================

func _run_opening_sequence() -> void:
	var open_tw := create_tween().set_parallel(true)
	open_tw.tween_property(_fade_curtain, "color:a", 0.0, 0.35)
	open_tw.tween_property(_skip_btn, "modulate:a", 0.82, 0.5).set_delay(0.5)
	open_tw.tween_property(_hint_label, "modulate:a", 0.72, 0.5).set_delay(0.6)

	if has_node("/root/AudioManager"):
		AudioManager.play_bgm(AudioManager.BGM_INTRO_PULSE, 0.5, -13.0)

	if not _skip_all:
		await _shot_1_conspiracy_board()
	if not _skip_all:
		await _transition_film_burn()
		await _shot_2_orphanage_box_origin()
	if not _skip_all:
		await _transition_whip_pan(-1.0)
		await _shot_3_evidence_montage()
	if not _skip_all:
		await _shot_4_night_shop_cctv()
	if not _skip_all:
		await _transition_whip_pan(1.0)
		await _shot_5_wanted_alley_cctv()
	if not _skip_all:
		await _shot_6_police_photoshoot()
	if not _skip_all:
		await _shot_7_treasure_island_dossier()
	if not _skip_all:
		await _transition_whip_pan(-1.0)
		await _shot_8_mario_maniac_fakeout()
	if not _skip_all:
		await _transition_film_burn()
		await _shot_9_shadow_boss_teaser()
	if not _skip_all:
		await _transition_whip_pan(1.0)
		await _shot_10_shadow_chief_teaser()
	if not _skip_all:
		await _shot_11_chapter_card()

	await _finish()


# ---------------------------------------------------------
# SHOT 1 (3.8s): WARSAW DETECTIVE CORKBOARD COLD OPEN
# ---------------------------------------------------------
func _shot_1_conspiracy_board() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_BOARD)
	_rec_badge.text = "● REC   АРХИВ ОСОБОГО ОТДЕЛА  //  ДЕЛО № 000"
	_rec_badge.visible = true

	_play_event("intro_bass_drop")
	_play_event("intro_projector_click")
	_flash(0.65, 0.22)
	_shake(12.0)

	_cam_rig.scale = Vector2(1.58, 1.58)
	_cam_rig.rotation_degrees = -5.0
	_handheld_amp = 4.5
	var tw := _track_tween(create_tween())
	tw.tween_property(_cam_rig, "scale", Vector2(1.04, 1.04), 2.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cam_rig, "rotation_degrees", 1.2, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam_rig, "scale", Vector2(1.12, 1.12), 1.6).set_trans(Tween.TRANS_SINE)

	_make_hud_tag("ВАРШАВА  //  ЗАКРЫТЫЙ АРХИВ", Vector2(44, 78), Color(0.95, 0.78, 0.28))
	_set_subtitle("Варшава. Город, где секретные службы экономят на отоплении, но не скупятся на красные нитки для досок расследования.")
	var dur := _try_play_vo("intro_01", 3.9)
	await _wait_skippable(dur)


# ---------------------------------------------------------
# SHOT 2 (4.2s): PRE-ORPHANAGE ORIGIN (CARDBOARD BOX IN RAIN)
# ---------------------------------------------------------
func _shot_2_orphanage_box_origin() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_ORIGIN)
	_rec_badge.text = "● АРХИВ  //  15 ЛЕТ НАЗАД — ПРИЮТ СВ. ЛАВРЕНТИЯ"
	_rec_badge.visible = true

	_play_event("intro_shutter")
	_shake(10.0)

	_cam_rig.scale = Vector2(1.03, 1.03)
	_base_cam_pos = Vector2(20.0, 20.0)
	_cam_rig.rotation_degrees = 3.0
	_handheld_amp = 3.2
	var tw := _track_tween(create_tween())
	tw.tween_property(_cam_rig, "scale", Vector2(1.48, 1.48), 3.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(self, "_base_cam_pos", Vector2(-215.0, -175.0), 3.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_cam_rig, "rotation_degrees", -2.2, 3.9)

	_make_hud_tag("15 ЛЕТ НАЗАД  //  БЕЗ СВИДЕТЕЛЕЙ", Vector2(44, 78), Color(0.98, 0.80, 0.30))
	_set_subtitle("Всё началось пятнадцать лет назад на мокром пороге. Ни записки, ни фамилии — только картонная коробка и ребёнок, который уже тогда не доверял государству.")
	var dur := _try_play_vo("intro_02", 4.3)
	await _wait_skippable(dur)


# ---------------------------------------------------------
# SHOT 3 (5.4s): THREE FULL-BLEED ANIME-NOIR ORPHANAGE MEMORY CUTS!
# ---------------------------------------------------------
func _shot_3_evidence_montage() -> void:
	_skip_shot = false
	_clear_shot()
	_rec_badge.text = "● МАТЕРИАЛЫ ДЕЛА  //  ПРИЮТ СВЯТОГО ЛАВРЕНТИЯ"
	_rec_badge.visible = true
	_handheld_amp = 2.2

	var dur_total := _try_play_vo("intro_03", 5.4)
	_set_subtitle("Три вещи, сформировавшие личность объекта: чужая обувь, столовая, в которой никто не выжил морально, и тяжёлая педагогика старой школы.")

	var clues := [
		{
			"tex": TEX_EP1_YARD,
			"num": "ЭПИЗОД I",
			"title": "ДВОРОВАЯ ДИПЛОМАТИЯ",
			"pos_start": Vector2(22.0, 8.0),
			"pos_end": Vector2(-14.0, -6.0),
			"scale_start": 1.05,
			"scale_end": 1.13,
			"rot_start": -1.2,
			"rot_end": 0.3,
			"t": dur_total * 0.33,
		},
		{
			"tex": TEX_EP2_CANTEEN,
			"num": "ЭПИЗОД II",
			"title": "ГОСУДАРСТВЕННЫЙ РАЦИОН",
			"pos_start": Vector2(-18.0, 10.0),
			"pos_end": Vector2(12.0, -8.0),
			"scale_start": 1.06,
			"scale_end": 1.14,
			"rot_start": 1.0,
			"rot_end": -0.3,
			"t": dur_total * 0.33,
		},
		{
			"tex": TEX_EP3_DISCIPLINE,
			"num": "ЭПИЗОД III",
			"title": "МЕТОДЫ ВОСПИТАНИЯ",
			"pos_start": Vector2(16.0, 6.0),
			"pos_end": Vector2(-18.0, -8.0),
			"scale_start": 1.04,
			"scale_end": 1.15,
			"rot_start": -0.8,
			"rot_end": 0.6,
			"t": dur_total * 0.34,
		},
	]

	# Sleek Persona-Noir Episode Tag (clean obsidian + crimson tag + cream title — zero clipart!)
	var tag_row := HBoxContainer.new()
	tag_row.position = Vector2(44, 78)
	tag_row.add_theme_constant_override("separation", 0)
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(tag_row)

	var num_box := PanelContainer.new()
	var nst := StyleBoxFlat.new()
	nst.bg_color = Color(0.855, 0.125, 0.185, 0.96)
	nst.content_margin_left = 14; nst.content_margin_right = 14; nst.content_margin_top = 7; nst.content_margin_bottom = 7
	num_box.add_theme_stylebox_override("panel", nst)
	num_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.add_child(num_box)

	var num_lbl := Label.new()
	_apply_font(num_lbl, 19, Color(0.96, 0.93, 0.86))
	num_box.add_child(num_lbl)

	var title_box := PanelContainer.new()
	var tst := StyleBoxFlat.new()
	tst.bg_color = Color(0.045, 0.048, 0.064, 0.92)
	tst.border_width_top = 1; tst.border_width_right = 1; tst.border_width_bottom = 1
	tst.border_color = Color(0.935, 0.895, 0.805, 0.28)
	tst.content_margin_left = 18; tst.content_margin_right = 20; tst.content_margin_top = 7; tst.content_margin_bottom = 7
	title_box.add_theme_stylebox_override("panel", tst)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.add_child(title_box)

	var title_lbl := Label.new()
	_apply_font(title_lbl, 19, Color(0.94, 0.90, 0.81))
	title_box.add_child(title_lbl)

	for clue in clues:
		if _skip_all or _skip_shot:
			break
		_load_art(str(clue["tex"]))
		_play_event("intro_shutter")
		_flash(0.72, 0.16)
		_shake(12.0)

		num_lbl.text = str(clue["num"])
		title_lbl.text = str(clue["title"])
		tag_row.modulate.a = 0.0
		tag_row.position.x = 26.0
		var btw := _track_tween(create_tween().set_parallel(true))
		btw.tween_property(tag_row, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC)
		btw.tween_property(tag_row, "position:x", 44.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		var s0: float = float(clue["scale_start"])
		var s1: float = float(clue["scale_end"])
		var dur_c: float = float(clue["t"])
		_base_cam_pos = clue["pos_start"]
		_cam_rig.scale = Vector2(s0, s0)
		_cam_rig.rotation_degrees = float(clue["rot_start"])

		var ctw := _track_tween(create_tween().set_parallel(true))
		ctw.tween_property(self, "_base_cam_pos", clue["pos_end"], dur_c).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ctw.tween_property(_cam_rig, "scale", Vector2(s1, s1), dur_c).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ctw.tween_property(_cam_rig, "rotation_degrees", float(clue["rot_end"]), dur_c).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		await _wait_skippable(dur_c)


# ---------------------------------------------------------
# SHOT 4 (3.8s): NIGHT CONVENIENCE STORE CCTV (SOLID BLACK EYE BAR!)
# ---------------------------------------------------------
func _shot_4_night_shop_cctv() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_SHOP_CAM)
	_rec_badge.text = "● CAM-04   ПРАГА-ПОЛУДНЕ  //  02:14:09  //  ЛИЦО СКРЫТО"
	_rec_badge.visible = true
	_vignette_mat.set_shader_parameter("cctv_tint", 0.50)
	_vignette_mat.set_shader_parameter("vignette_strength", 0.48)

	_play_event("intro_cctv_glitch")
	_flash(0.50, 0.15, Color(0.7, 1.0, 0.85))
	_shake(12.0)

	_cam_rig.scale = Vector2(1.26, 1.26)
	_cam_rig.rotation_degrees = 3.0
	_base_cam_pos = Vector2(-55.0, 35.0)
	_handheld_amp = 2.8
	var tw := _track_tween(create_tween())
	tw.tween_property(_cam_rig, "scale", Vector2(1.04, 1.04), 1.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_cam_rig, "rotation_degrees", -0.6, 1.8)
	tw.parallel().tween_property(self, "_base_cam_pos", Vector2(0.0, 0.0), 1.8)
	tw.tween_callback(func():
		_play_event("intro_focus_lock")
		_shake(9.0)
	)
	tw.tween_property(_cam_rig, "scale", Vector2(1.34, 1.34), 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_base_cam_pos", Vector2(-125.0, 80.0), 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_cam_rig, "rotation_degrees", -2.5, 0.28)

	_make_hud_tag("НАРУЖНОЕ НАБЛЮДЕНИЕ  //  СОВПАДЕНИЙ В БАЗЕ: 0", Vector2(44, 78), Color(0.45, 0.96, 0.65))
	_set_subtitle("В восемнадцать его выпустили во взрослую жизнь. Улицы встретили нового гражданина сдержанно. Гражданин ответил взаимностью — и унёс последний батон по уценке.")
	var dur := _try_play_vo("intro_04", 4.0)
	await _wait_skippable(dur)


# ---------------------------------------------------------
# SHOT 5 (4.3s): WANTED ORIENTATION (DEAD-SERIOUS STAMPS IN SAFE HUD!)
# ---------------------------------------------------------
func _shot_5_wanted_alley_cctv() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_CCTV)
	_rec_badge.text = "● CAM-09   ВАРШАВА-ЦЕНТР  //  ОРИЕНТИРОВКА № 404"
	_rec_badge.visible = true
	_vignette_mat.set_shader_parameter("vignette_strength", 0.48)

	_play_event("intro_shutter")
	_play_event("intro_bass_drop")
	_flash(0.85, 0.18)
	_shake(16.0)

	_cam_rig.scale = Vector2(1.04, 1.04)
	_cam_rig.rotation_degrees = -3.2
	_handheld_amp = 4.2
	var tw := _track_tween(create_tween().set_parallel(true))
	tw.tween_property(_cam_rig, "scale", Vector2(1.24, 1.24), 4.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_base_cam_pos", Vector2(-48.0, 18.0), 4.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam_rig, "rotation_degrees", 1.4, 4.0)

	var reticle := Panel.new()
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0, 0, 0, 0)
	rst.border_width_left = 3; rst.border_width_top = 3; rst.border_width_right = 3; rst.border_width_bottom = 3
	rst.border_color = Color(0.95, 0.16, 0.16, 0.85)
	reticle.add_theme_stylebox_override("panel", rst)
	reticle.position = Vector2(1145, 92)
	reticle.size = Vector2(285, 290)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_layer.add_child(reticle)

	var id_lbl := Label.new()
	id_lbl.text = "ОБЪЕКТ: НЕ УСТАНОВЛЕН"
	id_lbl.position = Vector2(1140, 56)
	_apply_font(id_lbl, 20, Color(0.98, 0.25, 0.22), 3)
	_world_layer.add_child(id_lbl)

	_set_subtitle("В сводках он значится как «неустановленное лицо повышенной опасности». Сам объект пока не в курсе: он просто ищет, где платят наличкой.")
	var dur := _try_play_vo("intro_05", 4.3)

	if await _wait_skippable(0.55):
		_play_event("intro_stamp_slam")
		_shake(22.0)
		_flash(0.28, 0.14, Color(1.0, 0.25, 0.25))
		_make_hud_stamp("РАЗЫСКИВАЕТСЯ", Vector2(110, 220), -5.5, 62, Color(0.94, 0.14, 0.16))

	if await _wait_skippable(0.85):
		_play_event("intro_stamp_slam")
		_shake(24.0)
		_flash(0.28, 0.14, Color(1.0, 0.25, 0.25))
		_make_hud_stamp("ОСОБО ОПАСЕН", Vector2(145, 385), -2.5, 54, Color(0.98, 0.20, 0.18))

	await _wait_skippable(maxf(dur - 1.40, 1.8))


# ---------------------------------------------------------
# SHOT 6 (4.5s): RAPID LIVE POLICE PHOTOSHOOT! (3 FLASH BURSTS!)
# ---------------------------------------------------------
func _shot_6_police_photoshoot() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_POLICE_WALL)
	_rec_badge.text = "● ФОТОФИКСАЦИЯ   ОТДЕЛ № 4  //  РОСТ: 178 СМ"
	_rec_badge.visible = true
	_vignette_mat.set_shader_parameter("vignette_strength", 0.44)

	var vp := _get_vp()
	var vf := Control.new()
	vf.size = vp
	vf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(vf)

	var corners := [
		[Vector2(130, 105), Vector2(75, 4)], [Vector2(130, 105), Vector2(4, 75)],
		[Vector2(vp.x - 205, 105), Vector2(75, 4)], [Vector2(vp.x - 134, 105), Vector2(4, 75)],
		[Vector2(130, vp.y - 210), Vector2(75, 4)], [Vector2(130, vp.y - 281), Vector2(4, 75)],
		[Vector2(vp.x - 205, vp.y - 210), Vector2(75, 4)], [Vector2(vp.x - 134, vp.y - 281), Vector2(4, 75)],
	]
	for pair in corners:
		var bar := ColorRect.new()
		bar.position = pair[0]
		bar.size = pair[1]
		bar.color = Color(0.95, 0.95, 0.92, 0.80)
		vf.add_child(bar)

	var af_box := Panel.new()
	var af_st := StyleBoxFlat.new()
	af_st.bg_color = Color(0, 0, 0, 0)
	af_st.border_width_left = 3; af_st.border_width_top = 3; af_st.border_width_right = 3; af_st.border_width_bottom = 3
	af_st.border_color = Color(0.95, 0.95, 0.95, 0.80)
	af_box.add_theme_stylebox_override("panel", af_st)
	af_box.position = Vector2(vp.x * 0.5 - 220, 145)
	af_box.size = Vector2(440, 320)
	vf.add_child(af_box)

	var cam_info := Label.new()
	cam_info.text = "AF-S   1/125   F/2.8   ISO 1600   [RAW]   КАДР 01 / 03 — АНФАС"
	cam_info.position = Vector2(160, vp.y - 248)
	_apply_font(cam_info, 20, Color(0.96, 0.96, 0.90), 3)
	vf.add_child(cam_info)

	_set_subtitle("Биометрия не найдена. Свидетели путаются в показаниях. На снимках — человек, готовый на любую работу, кроме честной.")
	var dur := _try_play_vo("intro_06", 4.6)

	_cam_rig.scale = Vector2(1.06, 1.06)
	_cam_rig.rotation_degrees = 1.8
	_handheld_amp = 4.5
	_play_event("intro_focus_lock")
	var hunt_tw := _track_tween(create_tween())
	hunt_tw.tween_property(af_box, "scale", Vector2(0.86, 0.86), 0.25).set_trans(Tween.TRANS_BACK)
	hunt_tw.parallel().tween_property(af_box, "position", Vector2(vp.x * 0.5 - 190, 165), 0.25)

	# SNAP #1: Front
	if not await _wait_skippable(0.45):
		return
	af_st.border_color = Color(0.98, 0.18, 0.18, 0.95)
	_play_event("intro_camera_burst")
	_flash(1.0, 0.26, Color(1.0, 0.99, 0.96))
	_shake(18.0)
	_cam_rig.scale = Vector2(1.12, 1.12)
	_cam_rig.rotation_degrees = -2.4
	var t1 := _track_tween(create_tween())
	t1.tween_property(_cam_rig, "scale", Vector2(1.05, 1.05), 1.1).set_trans(Tween.TRANS_SINE)

	# SNAP #2: Aggressive Dutch-angle close-up on solid black eye bar!
	if not await _wait_skippable(1.25):
		return
	cam_info.text = "AF-LOCK   1/250   F/2.0   ISO 3200   [RAW]   КАДР 02 / 03 — КРУПНЫЙ ПЛАН"
	_play_event("intro_camera_burst")
	_flash(1.0, 0.26, Color(1.0, 0.99, 0.96))
	_shake(22.0)
	_cam_rig.scale = Vector2(1.44, 1.44)
	_base_cam_pos = Vector2(0.0, 145.0)
	_cam_rig.rotation_degrees = 4.0
	var t2 := _track_tween(create_tween().set_parallel(true))
	t2.tween_property(_cam_rig, "scale", Vector2(1.36, 1.36), 1.2).set_trans(Tween.TRANS_SINE)
	t2.tween_property(_cam_rig, "rotation_degrees", 1.8, 1.2)

	# SNAP #3: Profile mugshot (now with baked solid black eye bar!)
	if not await _wait_skippable(1.30):
		return
	cam_info.text = "AF-LOCK   1/125   F/2.8   ISO 1600   [RAW]   КАДР 03 / 03 — ПРОФИЛЬ"
	_load_art(TEX_MUGSHOT)
	_play_event("intro_camera_burst")
	_flash(1.0, 0.26, Color(1.0, 0.98, 0.92))
	_shake(20.0)
	_cam_rig.scale = Vector2(1.62, 1.62)
	_base_cam_pos = Vector2(-430.0, 80.0)
	_cam_rig.rotation_degrees = -2.6
	var t3 := _track_tween(create_tween())
	t3.tween_property(_cam_rig, "scale", Vector2(1.52, 1.52), 1.2).set_trans(Tween.TRANS_SINE)

	await _wait_skippable(maxf(dur - 3.00, 1.35))


# ---------------------------------------------------------
# SHOT 7 (5.8s): ICONIC "ОСТРОВ СОКРОВИЩ" DOSSIER CARD!
# ---------------------------------------------------------
func _shot_7_treasure_island_dossier() -> void:
	_skip_shot = false
	_clear_shot()
	_shot_art.visible = false
	_rec_badge.visible = false
	_set_subtitle("")
	_vignette_mat.set_shader_parameter("vignette_strength", 0.24)

	_play_event("intro_projector_click")
	_flash(0.85, 0.18, Color(0.98, 0.94, 0.84))
	_shake(8.0)

	var vp := _get_vp()
	var dur := _try_play_vo("intro_07", 5.8)

	var paper := ColorRect.new()
	paper.size = vp
	paper.color = Color(0.92, 0.89, 0.82)
	_world_layer.add_child(paper)

	var frame := Panel.new()
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color(0, 0, 0, 0)
	fst.border_width_left = 6; fst.border_width_top = 6; fst.border_width_right = 6; fst.border_width_bottom = 6
	fst.border_color = Color(0.12, 0.11, 0.10, 0.82)
	frame.add_theme_stylebox_override("panel", fst)
	frame.position = Vector2(90, 72)
	frame.size = Vector2(vp.x - 180, vp.y - 144)
	_world_layer.add_child(frame)

	# Double mugshot with baked solid black eye censor bars!
	var mug_bg := PanelContainer.new()
	var mst := StyleBoxFlat.new()
	mst.bg_color = Color(0.08, 0.08, 0.08)
	mst.border_width_left = 6; mst.border_width_top = 6; mst.border_width_right = 6; mst.border_width_bottom = 6
	mst.border_color = Color(0.10, 0.09, 0.09)
	mug_bg.add_theme_stylebox_override("panel", mst)
	mug_bg.position = Vector2(160, 120)
	mug_bg.size = Vector2(580, 435)
	_world_layer.add_child(mug_bg)

	var mug_tex := TextureRect.new()
	if ResourceLoader.exists(TEX_MUGSHOT):
		mug_tex.texture = load(TEX_MUGSHOT)
	mug_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mug_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mug_bg.add_child(mug_tex)

	var slate_lbl := Label.new()
	slate_lbl.text = "№ 000 // WAWA"
	slate_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slate_lbl.position = Vector2(224, 448)
	slate_lbl.size = Vector2(170, 32)
	_apply_font(slate_lbl, 18, Color(0.90, 0.88, 0.82))
	_world_layer.add_child(slate_lbl)

	var name_lbl := Label.new()
	name_lbl.text = "ДАНИЛА\nКОВАЛЬСКИЙ"
	name_lbl.position = Vector2(825, 175)
	_apply_font(name_lbl, 88, Color(0.07, 0.07, 0.07))
	_world_layer.add_child(name_lbl)

	var alias_lbl := Label.new()
	alias_lbl.text = "ЛИЧНОЕ ДЕЛО № 000  //  ОСОБЫЙ НАДЗОР"
	alias_lbl.position = Vector2(830, 412)
	_apply_font(alias_lbl, 23, Color(0.50, 0.14, 0.14))
	_world_layer.add_child(alias_lbl)

	_cam_rig.scale = Vector2(1.03, 1.03)
	var drift := _track_tween(create_tween())
	drift.tween_property(_cam_rig, "scale", Vector2(1.0, 1.0), 5.4).set_trans(Tween.TRANS_SINE)

	var lines := [
		{"t": "ВЫПУСКНИК ПРИЮТА СВЯТОГО ЛАВРЕНТИЯ.", "col": Color(0.08, 0.08, 0.08), "size": 36, "delay": 0.35, "slam": false},
		{"t": "КАПИТАЛА НЕ ИМЕЕТ. ИЛЛЮЗИЙ — ТОЖЕ.", "col": Color(0.08, 0.08, 0.08), "size": 34, "delay": 0.82, "slam": false},
		{"t": "МОЛЧАЛИВ. ПОДОЗРИТЕЛЬНО ЖИВУЧ.", "col": Color(0.08, 0.08, 0.08), "size": 34, "delay": 0.88, "slam": false},
		{"t": "ХАРАКТЕР — СКВЕРНЫЙ.", "col": Color(0.08, 0.08, 0.08), "size": 40, "delay": 0.92, "slam": false},
		{"t": "НЕ ЖЕНАТ.", "col": Color(0.84, 0.09, 0.11), "size": 60, "delay": 0.85, "slam": true},
	]

	var y_cursor := 605.0
	var spent := 0.0
	for item in lines:
		if not await _wait_skippable(float(item["delay"])):
			return
		spent += float(item["delay"])
		var lbl := Label.new()
		lbl.text = str(item["t"])
		lbl.position = Vector2(205, y_cursor)
		_apply_font(lbl, int(item["size"]), item["col"])
		_world_layer.add_child(lbl)

		if bool(item["slam"]):
			_play_event("intro_stamp_slam")
			_shake(22.0)
			lbl.scale = Vector2(1.9, 1.9)
			var stw := _track_tween(create_tween())
			stw.tween_property(lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_make_hud_stamp("ВЗЯТ В РАЗРАБОТКУ", Vector2(1140, 785), -6.5, 34, Color(0.84, 0.10, 0.12))
		else:
			_play_event("intro_typewriter")
			lbl.modulate.a = 0.0
			var ltw := _track_tween(create_tween())
			ltw.tween_property(lbl, "modulate:a", 1.0, 0.12)
		y_cursor += 58.0

	await _wait_skippable(maxf(dur - spent, 1.65))


# ---------------------------------------------------------
# SHOT 8 (4.2s): MENACING MARIO JOJO-STYLE FAKE-OUT!
# (Looks like a terrifying Italian serial-killer butcher — actually a sweet pizza chef in-game!)
# ---------------------------------------------------------
func _shot_8_mario_maniac_fakeout() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_MARIO_MANIAC)
	_rec_badge.text = "● ДЕЛО № 14   ИТАЛЬЯНСКИЙ КВАРТАЛ  //  ПЕЧЬ НЕ ГАСНЕТ"
	_rec_badge.visible = true
	_vignette_mat.set_shader_parameter("vignette_strength", 0.52)

	_play_event("intro_bass_drop")
	_play_event("intro_shutter")
	_flash(0.75, 0.18, Color(1.0, 0.45, 0.25))
	_shake(16.0)

	# Intense horror-thriller push-in with tilted Dutch angle onto Mario's clenched fists & blazing oven!
	_cam_rig.scale = Vector2(1.04, 1.04)
	_cam_rig.rotation_degrees = -3.2
	_handheld_amp = 4.2
	var tw := _track_tween(create_tween().set_parallel(true))
	tw.tween_property(_cam_rig, "scale", Vector2(1.30, 1.30), 3.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_base_cam_pos", Vector2(-60.0, 55.0), 3.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam_rig, "rotation_degrees", 1.6, 3.8)

	_make_hud_tag("ФИГУРАНТ № 1  //  ИТАЛЬЯНСКИЙ КВАРТАЛ", Vector2(44, 78), Color(0.96, 0.34, 0.20))
	_set_subtitle("Но в этой игре он не один. На окраине по ночам гудит печь: соседи слышат яростный итальянский и багровые капли на белом кителе. Следствие уверено — здесь работает маньяк.")
	var dur := _try_play_vo("intro_08", 4.3)

	if await _wait_skippable(0.85):
		_play_event("intro_stamp_slam")
		_shake(18.0)
		_make_hud_stamp("ОПАСНЫЙ РЕЦИДИВИСТ", Vector2(85, 290), -6.0, 40, Color(0.94, 0.16, 0.16))

	await _wait_skippable(maxf(dur - 0.85, 1.6))


# ---------------------------------------------------------
# SHOT 9 (4.1s): SHADOWED BOSS OF FACTORY (SILVER THERMOS + RED-TAPED CRATES!)
# ---------------------------------------------------------
func _shot_9_shadow_boss_teaser() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_BOSS_SHADOW)
	_rec_badge.text = "● НАРУЖНОЕ НАБЛЮДЕНИЕ   ПРОМЗОНА  //  ОБЪЕКТ «Б»"
	_rec_badge.visible = true
	_vignette_mat.set_shader_parameter("vignette_strength", 0.50)

	_play_event("intro_shutter")
	_shake(14.0)

	_cam_rig.scale = Vector2(1.38, 1.38)
	_base_cam_pos = Vector2(-135.0, 95.0)
	_cam_rig.rotation_degrees = 3.6
	_handheld_amp = 3.8
	var tw := _track_tween(create_tween().set_parallel(true))
	tw.tween_property(_cam_rig, "scale", Vector2(1.05, 1.05), 3.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_base_cam_pos", Vector2(0.0, 0.0), 3.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam_rig, "rotation_degrees", -1.4, 3.7)

	_make_hud_tag("ФИГУРАНТ № 2  //  ЛИЧНОСТЬ НЕ УСТАНОВЛЕНА", Vector2(44, 78), Color(0.95, 0.45, 0.24))
	_set_subtitle("В другом конце города человек без улыбки скупает убыточные фабрики. Алкоголь презирает, носит итальянскую шерсть и пьёт крепкий чай там, где пахнет чужими похоронами.")
	var dur := _try_play_vo("intro_09", 4.2)

	if await _wait_skippable(0.85):
		_play_event("intro_stamp_slam")
		_shake(16.0)
		_make_hud_stamp("ДОСТУП ЗАКРЫТ", Vector2(110, 310), -5.5, 46, Color(0.92, 0.16, 0.18))

	await _wait_skippable(maxf(dur - 0.85, 1.6))


# ---------------------------------------------------------
# SHOT 10 (4.1s): SHADOWED POLISH GENERAL IN UNDERGROUND BUNKER
# ---------------------------------------------------------
func _shot_10_shadow_chief_teaser() -> void:
	_skip_shot = false
	_clear_shot()
	_load_art(TEX_CHIEF_SHADOW)
	_rec_badge.text = "● ПОДЗЕМНЫЙ ОБЪЕКТ   УРОВЕНЬ -4  //  ОБЪЕКТ «ДЖ.»"
	_rec_badge.visible = true
	_vignette_mat.set_shader_parameter("vignette_strength", 0.54)

	_play_event("intro_shutter")
	_shake(16.0)

	_cam_rig.scale = Vector2(1.03, 1.03)
	_cam_rig.rotation_degrees = -4.0
	_handheld_amp = 4.2
	var tw := _track_tween(create_tween().set_parallel(true))
	tw.tween_property(_cam_rig, "scale", Vector2(1.32, 1.32), 3.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam_rig, "rotation_degrees", 1.2, 3.7).set_trans(Tween.TRANS_SINE)

	_make_hud_tag("ФИГУРАНТ № 3  //  ГРИФ «ОСОБОЙ ВАЖНОСТИ»", Vector2(44, 78), Color(0.98, 0.80, 0.25))
	_set_subtitle("А под самой Варшавой офицер с урезанным бюджетом и непомерными амбициями уже тычет пальцем в новую папку. Операция на грани безумия — и ему нужен доброволец без права на отказ.")
	var dur := _try_play_vo("intro_10", 4.2)

	if await _wait_skippable(0.85):
		_play_event("intro_stamp_slam")
		_shake(20.0)
		_flash(0.25, 0.14, Color(1.0, 0.35, 0.25))
		_make_hud_stamp("СОВЕРШЕННО СЕКРЕТНО", Vector2(95, 620), -4.0, 38, Color(0.95, 0.16, 0.16))

	await _wait_skippable(maxf(dur - 0.85, 1.6))


# ---------------------------------------------------------
# SHOT 11 (2.8s): CASE OPENED — BRIDGE INTO ST. LAWRENCE ORPHANAGE
# ---------------------------------------------------------
func _shot_11_chapter_card() -> void:
	_skip_shot = false
	_clear_shot()
	_shot_art.visible = false
	_rec_badge.visible = false
	_set_subtitle("")

	var vp := _get_vp()
	var dark := ColorRect.new()
	dark.size = vp
	dark.color = Color(0.02, 0.02, 0.03)
	_world_layer.add_child(dark)

	var k_lbl := Label.new()
	k_lbl.text = "ДЕЛО № 000 — ОТКРЫТО"
	k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k_lbl.size = Vector2(vp.x, 44)
	k_lbl.position = Vector2(0, vp.y * 0.5 - 115)
	_apply_font(k_lbl, 26, Color(0.90, 0.20, 0.20))
	_world_layer.add_child(k_lbl)

	var game_lbl := Label.new()
	game_lbl.text = "ПОЛЬСКИЙ АГЕНТ В РОССИИ"
	game_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_lbl.size = Vector2(vp.x, 82)
	game_lbl.position = Vector2(0, vp.y * 0.5 - 52)
	_apply_font(game_lbl, 64, Color(0.98, 0.94, 0.85))
	_world_layer.add_child(game_lbl)

	var ch_lbl := Label.new()
	ch_lbl.text = "ГЛАВА I:  ПРИЮТ СВЯТОГО ЛАВРЕНТИЯ"
	ch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_lbl.size = Vector2(vp.x, 54)
	ch_lbl.position = Vector2(0, vp.y * 0.5 + 48)
	_apply_font(ch_lbl, 30, Color(0.76, 0.72, 0.64))
	_world_layer.add_child(ch_lbl)

	k_lbl.modulate.a = 0.0
	game_lbl.modulate.a = 0.0
	ch_lbl.modulate.a = 0.0
	var tw := _track_tween(create_tween().set_parallel(true))
	tw.tween_property(k_lbl, "modulate:a", 1.0, 0.30)
	tw.tween_property(game_lbl, "modulate:a", 1.0, 0.42).set_delay(0.20)
	tw.tween_property(ch_lbl, "modulate:a", 1.0, 0.42).set_delay(0.55)

	_play_event("intro_bass_drop")
	var dur := _try_play_vo("intro_11", 2.8)
	await _wait_skippable(dur)


# ============================================================
# SEQUENCE B: TEAM FORTRESS 2 "MEET THE AGENT" CEREMONY & CARD
# (Triggered AFTER Academy graduation when Danila officially becomes Agent Zero!)
# ============================================================

func _run_agent_reveal_sequence() -> void:
	var vp := _get_vp()
	# Lock input immediately so the final click from Academy dialogue can NEVER skip this reveal!
	_input_lock_timer = 1.65
	_skip_all = false
	_skip_shot = false
	_continue_pressed = false

	# Hide skip controls during the dramatic build-up
	_skip_btn.visible = false
	_hint_label.visible = false

	# ---------------------------------------------------------
	# BEAT 1 (~3.8s): CLASSIFIED CLEARANCE BUILD-UP ON DARK DOSSIER SCREEN
	# ---------------------------------------------------------
	_clear_shot()
	_shot_art.visible = false
	_set_subtitle("")
	_vignette_mat.set_shader_parameter("vignette_strength", 0.52)

	var dark_bg := ColorRect.new()
	dark_bg.size = vp
	dark_bg.color = Color(0.03, 0.035, 0.045)
	_world_layer.add_child(dark_bg)

	var border_frame := Panel.new()
	var bf_style := StyleBoxFlat.new()
	bf_style.bg_color = Color(0, 0, 0, 0)
	bf_style.border_width_left = 3
	bf_style.border_width_top = 3
	bf_style.border_width_right = 3
	bf_style.border_width_bottom = 3
	bf_style.border_color = Color(0.75, 0.16, 0.18, 0.45)
	border_frame.add_theme_stylebox_override("panel", bf_style)
	border_frame.position = Vector2(72, 64)
	border_frame.size = Vector2(vp.x - 144, vp.y - 128)
	_world_layer.add_child(border_frame)

	_rec_badge.text = "● ШТАБ ПОЛЬСКОЙ РАЗВЕДКИ  //  ПРИКАЗ № 000-А"
	_rec_badge.visible = true

	# Smooth fade in from Academy's black transition
	var open_tw := create_tween()
	open_tw.tween_property(_fade_curtain, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)

	var header_lbl := Label.new()
	header_lbl.text = "АКАДЕМИЯ ПОЛЬСКОЙ РАЗВЕДКИ  //  ЭКЗАМЕН СДАН"
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_lbl.size = Vector2(vp.x, 48)
	header_lbl.position = Vector2(0, vp.y * 0.5 - 180)
	header_lbl.modulate.a = 0.0
	_apply_font(header_lbl, 28, Color(0.94, 0.84, 0.56))
	_world_layer.add_child(header_lbl)

	var cand_lbl := Label.new()
	cand_lbl.text = "КУРСАНТ:  ДАНИЛА КОВАЛЬСКИЙ  —  ЗАЧИСЛЕН В ШТАТ"
	cand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cand_lbl.size = Vector2(vp.x, 60)
	cand_lbl.position = Vector2(0, vp.y * 0.5 - 108)
	cand_lbl.modulate.a = 0.0
	_apply_font(cand_lbl, 40, Color(0.96, 0.95, 0.91))
	_world_layer.add_child(cand_lbl)

	var file_lbl := Label.new()
	file_lbl.text = "ЛИЧНОЕ ДЕЛО ПЕРЕВЕДЕНО ПОД ГРИФ «СОВЕРШЕННО СЕКРЕТНО»"
	file_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	file_lbl.size = Vector2(vp.x, 42)
	file_lbl.position = Vector2(0, vp.y * 0.5 - 32)
	file_lbl.modulate.a = 0.0
	_apply_font(file_lbl, 24, Color(0.72, 0.74, 0.78))
	_world_layer.add_child(file_lbl)

	var status_lbl := Label.new()
	status_lbl.text = "ПРИСВОЕН СТАТУС:  АГЕНТ НОЛЬ"
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.size = Vector2(vp.x, 76)
	status_lbl.position = Vector2(0, vp.y * 0.5 + 54)
	status_lbl.pivot_offset = Vector2(vp.x * 0.5, 38)
	status_lbl.modulate.a = 0.0
	_apply_font(status_lbl, 52, Color(0.95, 0.22, 0.22), 3, Color(0.0, 0.0, 0.0, 0.8))
	_world_layer.add_child(status_lbl)

	if await _wait_skippable(0.38):
		_play_event("intro_projector_click")
		var tw1 := _track_tween(create_tween())
		tw1.tween_property(header_lbl, "modulate:a", 1.0, 0.28)
	if not _skip_all and await _wait_skippable(0.78):
		_play_event("intro_typewriter")
		var tw2 := _track_tween(create_tween())
		tw2.tween_property(cand_lbl, "modulate:a", 1.0, 0.26)
	if not _skip_all and await _wait_skippable(0.78):
		_play_event("intro_typewriter")
		var tw3 := _track_tween(create_tween())
		tw3.tween_property(file_lbl, "modulate:a", 1.0, 0.28)
	if not _skip_all and await _wait_skippable(0.82):
		_play_event("intro_bass_drop")
		_play_event("intro_stamp_slam")
		_shake(18.0)
		_flash(0.28, 0.22, Color(1.0, 0.26, 0.22))
		status_lbl.modulate.a = 1.0
		status_lbl.scale = Vector2(1.45, 1.45)
		var tw4 := _track_tween(create_tween())
		tw4.tween_property(status_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		await _wait_skippable(1.15)

	if _skip_all or not is_inside_tree():
		await _finish()
		return

	# ---------------------------------------------------------
	# BEAT 2: HEROIC TF2 "MEET THE POLISH SPY" CARD REVEAL
	# (Stays on screen until player clicks LMB / Space so they can savor the moment!)
	# ---------------------------------------------------------
	_skip_shot = false
	_continue_pressed = false
	_input_lock_timer = 2.85  # Guarantees the full reveal choreography plays cleanly!
	_clear_shot()
	_load_art(TEX_TF2_CARD)
	_rec_badge.visible = false
	_set_subtitle("")
	_vignette_mat.set_shader_parameter("vignette_strength", 0.20)

	_play_event("intro_tf2_fanfare")
	_flash(0.95, 0.34, Color(1.0, 0.96, 0.86))
	_shake(26.0)

	# Heroic camera slam into gentle alive cinema breathing
	_cam_rig.scale = Vector2(1.22, 1.22)
	_handheld_amp = 2.0
	var cam_tw := _track_tween(create_tween())
	cam_tw.tween_property(_cam_rig, "scale", Vector2(1.01, 1.01), 0.44).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	cam_tw.tween_callback(func():
		var breathe := _track_tween(create_tween().set_loops())
		breathe.set_trans(Tween.TRANS_SINE)
		breathe.set_ease(Tween.EASE_IN_OUT)
		breathe.tween_property(_cam_rig, "scale", Vector2(1.048, 1.048), 4.5)
		breathe.tween_property(_cam_rig, "scale", Vector2(1.01, 1.01), 4.5)
	)

	# Diagonal TF2 title assembly aligned to the center black stripe of intro_06_tf2_card.jpg
	var title_box := Control.new()
	title_box.position = Vector2(700, 382)
	title_box.rotation_degrees = 8.2
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_layer.add_child(title_box)

	var pre_lbl := Label.new()
	pre_lbl.text = "ПРЕДСТАВЛЯЕМ КЛАСС"
	pre_lbl.position = Vector2(360, 0)
	pre_lbl.modulate.a = 0.0
	_apply_font(pre_lbl, 38, Color(0.94, 0.89, 0.78))
	title_box.add_child(pre_lbl)

	var big_lbl := Label.new()
	big_lbl.text = "ПОЛЬСКИЙ ШПИОН"
	big_lbl.position = Vector2(420, 48)
	big_lbl.modulate.a = 0.0
	_apply_font(big_lbl, 92, Color(0.99, 0.95, 0.85), 4, Color(0.02, 0.02, 0.03, 0.88))
	title_box.add_child(big_lbl)

	var callsign_lbl := Label.new()
	callsign_lbl.text = "ПОЗЫВНОЙ: АГЕНТ НОЛЬ   //   ОПЕРАЦИЯ «БЕЛЫЙ ОРЁЛ»"
	callsign_lbl.position = Vector2(12, 168)
	callsign_lbl.modulate.a = 0.0
	_apply_font(callsign_lbl, 24, Color(0.96, 0.80, 0.36), 2, Color(0.02, 0.02, 0.03, 0.85))
	title_box.add_child(callsign_lbl)

	var credit_lbl := Label.new()
	credit_lbl.text = "БЮДЖЕТ: 0 ЗЛОТЫХ   //   ПОЛНОМОЧИЯ: НЕОГРАНИЧЕННЫЕ   //   КОПИРАЙТ ГЫ-ГЫ-ГЫ"
	credit_lbl.position = Vector2(12, 206)
	credit_lbl.modulate.a = 0.0
	_apply_font(credit_lbl, 17, Color(0.78, 0.81, 0.79))
	title_box.add_child(credit_lbl)

	# Staggered animated slam choreography
	var ttw := _track_tween(create_tween().set_parallel(true))
	ttw.tween_callback(func(): _play_event("intro_whip_pan")).set_delay(0.32)
	ttw.tween_property(pre_lbl, "position:x", 12.0, 0.28).set_delay(0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ttw.tween_property(pre_lbl, "modulate:a", 1.0, 0.14).set_delay(0.34)

	ttw.tween_property(big_lbl, "position:x", 0.0, 0.30).set_delay(0.64).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ttw.tween_property(big_lbl, "modulate:a", 1.0, 0.14).set_delay(0.64)
	ttw.tween_callback(func():
		_play_event("intro_stamp_slam")
		_shake(22.0)
		_flash(0.24, 0.16, Color(1.0, 0.96, 0.86))
	).set_delay(0.70)

	ttw.tween_property(callsign_lbl, "modulate:a", 1.0, 0.35).set_delay(1.30)
	ttw.tween_property(credit_lbl, "modulate:a", 1.0, 0.38).set_delay(1.55)

	# Optional VO support for future narrator clip
	_try_play_vo("agent_reveal", 6.0)

	# Top-left clearance stamp slam (cleanly inside upper-left blue corner)
	await get_tree().create_timer(2.10).timeout
	if not is_inside_tree():
		return
	_play_event("intro_stamp_slam")
	_shake(14.0)
	_make_hud_stamp("ДОПУСК К ШТАБУ ОТКРЫТ", Vector2(78, 76), -4.5, 34, Color(0.92, 0.18, 0.18))

	# Wait until input lockout finishes, then show unmistakable pulsing continue prompt
	await get_tree().create_timer(0.80).timeout
	if not is_inside_tree():
		return

	# Bring in subtle spy detective groove after the fanfare chord tail so the card sits with swagger!
	if has_node("/root/AudioManager"):
		AudioManager.play_bgm(AudioManager.BGM_INTRO_PULSE, 1.3, -17.0)

	var prompt_panel := PanelContainer.new()
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.04, 0.05, 0.07, 0.82)
	pst.border_width_left = 2
	pst.border_width_top = 2
	pst.border_width_right = 2
	pst.border_width_bottom = 2
	pst.border_color = Color(0.95, 0.82, 0.42, 0.85)
	pst.corner_radius_top_left = 6
	pst.corner_radius_top_right = 6
	pst.corner_radius_bottom_left = 6
	pst.corner_radius_bottom_right = 6
	pst.content_margin_left = 28
	pst.content_margin_right = 28
	pst.content_margin_top = 12
	pst.content_margin_bottom = 12
	prompt_panel.add_theme_stylebox_override("panel", pst)
	prompt_panel.custom_minimum_size = Vector2(560, 0)
	prompt_panel.position = Vector2(vp.x * 0.5 - 280.0, vp.y - 98.0)
	prompt_panel.modulate.a = 0.0
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(prompt_panel)

	var prompt_lbl := Label.new()
	prompt_lbl.text = "НАЖМИТЕ ЛКМ ИЛИ ПРОБЕЛ, ЧТОБЫ ПРОДОЛЖИТЬ"
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(prompt_lbl, 20, Color(0.98, 0.93, 0.76))
	prompt_panel.add_child(prompt_lbl)

	var ptw := _track_tween(create_tween())
	ptw.tween_property(prompt_panel, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	ptw.tween_callback(func():
		var pulse := _track_tween(create_tween().set_loops())
		pulse.tween_property(prompt_panel, "modulate:a", 0.55, 0.9).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(prompt_panel, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	)

	# Hold proudly until the player clicks LMB / Space / Enter / ESC!
	_continue_pressed = false
	while not _continue_pressed and not _skip_all:
		await get_tree().create_timer(0.04).timeout
		if not is_inside_tree():
			return

	_play_event("ui_click")
	await _finish()


# ========================
# FINISH & CLEANUP
# ========================

func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	_stop_vo()
	if has_node("/root/AudioManager"):
		AudioManager.stop_bgm(0.35)

	var fade_s := 0.22 if _skip_all else 0.55
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_fade_curtain, "color:a", 1.0, fade_s)
	tw.tween_property(_skip_btn, "modulate:a", 0.0, 0.12)
	tw.tween_property(_hint_label, "modulate:a", 0.0, 0.12)
	tw.tween_property(_sub_panel, "modulate:a", 0.0, 0.12)
	await tw.finished

	intro_finished.emit()
	queue_free()
