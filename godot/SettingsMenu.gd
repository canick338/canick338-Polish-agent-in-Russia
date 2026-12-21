extends Control
## Persona 5 x Noir Detective Console — Settings Menu
## Exact signature deep charcoal + crimson + cream halftone backdrop with:
## - Clean uniform panel borders (NO thick AI left-border stripes!)
## - Classic emerald phosphor green CRT oscilloscope & green radio/auto-save LEDs
## - Audio Output Device selector (AudioServer.get_output_device_list() + live switch + rescan)
## - Dual spinning magnetic tape reels, 4 clean noir channels, 3 check switches
## - Interactive Chibi Danila & Chibi General Johnny with live megaphone typewriter
## - Real-character Danila + General Johnny Speaker Focus preview cards & silky pause-proof transitions

signal back_requested

const SETTINGS_FILE := "user://settings.cfg"
const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"
const TEX_CHIBI_DANILA := "res://Assets/Textures/Settings/chibi_danila_headphones.png"
const TEX_CHIBI_JOHNNY := "res://Assets/Textures/Settings/chibi_johnny_megaphone.png"
const TEX_DANILA_PORTRAIT := "res://Characters/Danila/danila_neutral.png"
const TEX_CHIEF_PORTRAIT := "res://danilassets/characters/Polishcompany/PolishGeneral/chief_neutral.png"

# Exact Deep Noir Palette (from reference screenshot + authentic emerald CRT wave)
const COL_INK := Color(0.045, 0.048, 0.064, 1.0)
const COL_PANEL := Color(0.072, 0.076, 0.098, 0.96)
const COL_PANEL_ELEV := Color(0.112, 0.118, 0.148, 1.0)
const COL_BORDER := Color(0.24, 0.25, 0.30, 0.88)
const COL_PAPER := Color(0.935, 0.895, 0.805, 1.0)
const COL_PAPER_DARK := Color(0.81, 0.76, 0.66, 1.0)
const COL_CRIMSON := Color(0.855, 0.125, 0.185, 1.0)
const COL_BRASS := Color(0.91, 0.72, 0.30, 1.0)
const COL_SAND := Color(0.73, 0.69, 0.62, 1.0)
const COL_PHOSPHOR := Color(0.28, 0.95, 0.56, 1.0)
const COL_PHOSPHOR_DIM := Color(0.14, 0.48, 0.28, 1.0)

const SHADER_NOIR_HALFTONE := """
shader_type canvas_item;

uniform vec4 center_col : source_color = vec4(0.088, 0.092, 0.120, 1.0);
uniform vec4 edge_col : source_color = vec4(0.036, 0.039, 0.052, 1.0);
uniform vec4 dot_col : source_color = vec4(0.145, 0.148, 0.180, 1.0);
uniform float time_sec = 0.0;

void fragment() {
	vec2 uv = UV;
	float dist = length((uv - vec2(0.52, 0.46)) * vec2(1.15, 1.35));
	vec3 bg = mix(center_col.rgb, edge_col.rgb, smoothstep(0.08, 0.96, dist));

	vec2 pos = FRAGCOORD.xy;
	float cs = 0.848;
	float sn = 0.530;
	vec2 rot = vec2(pos.x * cs - pos.y * sn, pos.x * sn + pos.y * cs);
	vec2 cell = fract((rot + vec2(time_sec * 3.2, -time_sec * 2.4)) / 16.0) - 0.5;
	float dot_mask = 1.0 - smoothstep(0.13, 0.20, length(cell));
	vec3 col = mix(bg, dot_col.rgb, dot_mask * 0.45);
	COLOR = vec4(col, 1.0);
}
"""

const FOCUS_HINTS := {
	"soft": "Говорящий оперативник мягко выделяется светом и акцентом, собеседник слегка приглушён.",
	"none": "Оба персонажа в кадре всегда остаются на 100% яркости без затемнения.",
	"classic": "Классика визуальных новелл: неактивный собеседник заметно уходит в глубокую тень.",
}

const DANILA_POKE_LINES := [
	"Не тыкай в техника на смене — собьёшь частоту, поймаем польское радио с рецептами бигоса.",
	"Наушники трофейные, 1978 года. Жмут виски, зато ловят даже шёпот завхоза за стеной.",
	"Да, я тоже считаю, что у шефа мегафон слишком громкий. Нет, ползунок на него не влияет.",
	"Если нажмёшь «ZIPPO» — это не я курю на посту, это штатная калибровка канала.",
	"Катушки крутятся, осциллограф зелёный — впервые в бункере всё работает без удара кулаком.",
	"Помни: тихий агент живёт дольше. Громкий — становится легендой отдела кадров.",
]

const JOHNNY_MEGAPHONE_LINES := [
	"Агент Ноль! От скорости чтения зависит судьба Польши — и мой обеденный перерыв!",
	"Если читаешь слишком медленно, противник успеет доесть твой кебаб и переписать отчёт!",
	"Проверка телеграфа! Настоящий разведчик вчитывается даже в самый мелкий шрифт!",
	"Мегафон казённый, батарейки польские! Настрой темп так, чтобы уши не завяли!",
	"Так точно, стажёр! Безупречный темп — половина успешной легенды в Варшаве!",
]

var _config := ConfigFile.new()
var _font_bold: Font = null
var _elapsed: float = 0.0
var _is_loading: bool = false
var _is_closing: bool = false

# Animated Layout Roots
var _bg_mat: ShaderMaterial
var _backdrop_slants: Node2D
var _header_group: Control
var _left_group: Control
var _right_group: Control

# Top Hardware Auto-Save LED (green phosphor matching oscilloscope)
var _led_dot: ColorRect
var _led_label: Label
var _led_tween: Tween

# Left Audio Console
var _tape_deck: TapeDeckCanvas
var _oscilloscope: OscilloscopeCanvas
var _crt_db_lbl: Label
var _device_option: OptionButton
var _device_ids: Array[String] = []
var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _ambience_slider: HSlider
var _slider_val_labels: Dictionary = {}
var _sfx_test_idx: int = 0
var _test_leds: Dictionary = {}

# Interactive Chibi Danila
var _danila_btn: Button
var _danila_base_y: float = 804.0
var _danila_note_lbl: Label
var _danila_note_tw: Tween
var _danila_poke_idx: int = 0
var _danila_bounce_tw: Tween

# Interactive Chibi General Johnny + Megaphone Bubble
var _johnny_btn: Button
var _johnny_base_y: float = 142.0
var _johnny_line_idx: int = 0
var _johnny_bounce_tw: Tween
var _sound_waves: Array[Control] = []
var _is_typing_preview: bool = false

# Text Speed & Megaphone Typewriter
var _text_speed_slider: HSlider
var _text_speed_val_lbl: Label
var _preview_lbl: Label
var _preview_tween: Tween

# Display, Language & Real-Sprite Speaker Focus Cards
var _fullscreen_btns: Array[Button] = []
var _lang_btns: Array[Button] = []
var _lang_status_lbl: Label
var _focus_cards: Array[Dictionary] = []
var _focus_hint_lbl: Label
var _focus_hint_tw: Tween
var _current_fullscreen: bool = false
var _current_locale: String = "ru"
var _current_focus_mode: String = "soft"


# ============================================================
# INNER GRAPHIC & HARDWARE RENDERERS
# ============================================================

class BlueprintOverlay extends Control:
	func _draw() -> void:
		var col_line := Color(0.935, 0.895, 0.805, 0.045)
		var col_red := Color(0.855, 0.125, 0.185, 0.08)

		var c1 := Vector2(size.x - 180.0, 220.0)
		for rad in [140.0, 230.0, 320.0]:
			draw_arc(c1, rad, 0.0, TAU, 64, col_line, 1.5, true)
		draw_line(c1 + Vector2(-360, 0), c1 + Vector2(180, 0), col_line, 1.0)
		draw_line(c1 + Vector2(0, -180), c1 + Vector2(0, 360), col_line, 1.0)

		var y_r := size.y - 26.0
		draw_line(Vector2(56, y_r), Vector2(size.x - 56, y_r), col_line, 1.5)
		for x in range(60, int(size.x) - 56, 36):
			var h := 10.0 if (x % 180 == 0) else 5.0
			draw_line(Vector2(x, y_r - h), Vector2(x, y_r), col_red if (x % 360 == 0) else col_line, 1.5)


class TapeDeckCanvas extends Control:
	var reel_angle: float = 0.0
	var boost_speed: float = 0.0
	var tape_speed: float = 1.6
	var is_active: bool = true

	func _process(delta: float) -> void:
		if boost_speed > 0.01:
			boost_speed = lerpf(boost_speed, 0.0, clampf(delta * 4.5, 0.0, 1.0))
		else:
			boost_speed = 0.0
		var spd := (tape_speed if is_active else 0.0) + boost_speed
		reel_angle += delta * spd
		queue_redraw()

	func _draw() -> void:
		var r1 := Vector2(88.0, 72.0)
		var r2 := Vector2(262.0, 72.0)
		var outer_r := 51.0

		draw_rect(Rect2(4, 6, size.x - 8, size.y - 12), Color(0.038, 0.041, 0.054, 1.0), true)
		draw_rect(Rect2(4, 6, size.x - 8, size.y - 12), Color(0.24, 0.25, 0.30, 0.85), false, 1.5)

		var c1 := Vector2(56.0, 126.0)
		var c2 := Vector2(175.0, 130.0)
		var c3 := Vector2(294.0, 126.0)
		var tape_col := Color(0.22, 0.14, 0.13, 0.95)
		draw_line(r1 + Vector2(-32, 22), c1, tape_col, 2.8, true)
		draw_line(c1, c2, tape_col, 2.8, true)
		draw_line(c2, c3, tape_col, 2.8, true)
		draw_line(c3, r2 + Vector2(32, 22), tape_col, 2.8, true)

		draw_rect(Rect2(154, 118, 42, 18), Color(0.14, 0.15, 0.19, 1.0), true)
		draw_rect(Rect2(154, 118, 42, 18), Color(0.91, 0.72, 0.30, 0.8), false, 1.5)
		for pt in [c1, c3]:
			draw_circle(pt, 5.5, Color(0.91, 0.72, 0.30, 0.95))
			draw_circle(pt, 2.2, Color(0.05, 0.05, 0.07, 1.0))

		_draw_reel(r1, outer_r, 38.0, reel_angle)
		_draw_reel(r2, outer_r, 29.0, reel_angle * 1.18 + 0.7)

	func _draw_reel(center: Vector2, outer_r: float, tape_r: float, ang: float) -> void:
		draw_circle(center + Vector2(3, 4), outer_r + 1.0, Color(0, 0, 0, 0.50))
		draw_circle(center, tape_r, Color(0.14, 0.09, 0.10, 1.0))
		draw_arc(center, tape_r - 3.5, 0.0, TAU, 32, Color(0.28, 0.20, 0.18, 0.50), 1.5, true)
		draw_arc(center, outer_r, 0.0, TAU, 42, Color(0.90, 0.86, 0.78, 0.90), 4.0, true)
		draw_arc(center, outer_r - 3.5, 0.0, TAU, 42, Color(0.28, 0.28, 0.33, 0.9), 1.5, true)
		for k in range(3):
			var a := ang + float(k) * (TAU / 3.0)
			var dir := Vector2(cos(a), sin(a))
			draw_line(center + dir * 14.0, center + dir * (outer_r - 3.0), Color(0.88, 0.84, 0.76, 0.88), 7.5, true)
			draw_circle(center + Vector2(cos(a + 1.04), sin(a + 1.04)) * 21.0, 2.2, Color(0.91, 0.72, 0.30, 0.9))
		draw_circle(center, 14.0, Color(0.12, 0.13, 0.16, 1.0))
		draw_arc(center, 14.0, 0.0, TAU, 24, Color(0.91, 0.72, 0.30, 0.95), 2.0, true)
		draw_circle(center, 5.2, Color(0.28, 0.95, 0.56, 1.0) if is_active else Color(0.32, 0.33, 0.38, 1.0))


class OscilloscopeCanvas extends Control:
	var samples: PackedFloat32Array = PackedFloat32Array()
	var is_muted: bool = false
	var spike_boost: float = 0.0
	var t_sec: float = 0.0

	func _init() -> void:
		samples.resize(44)
		for i in range(44):
			samples[i] = 0.0

	func trigger_spike() -> void:
		spike_boost = 1.0

	func update_wave(delta: float, master_val: float, live_mags: PackedFloat32Array) -> void:
		t_sec += delta
		is_muted = master_val <= 0.005
		if spike_boost > 0.01:
			spike_boost = lerpf(spike_boost, 0.0, clampf(delta * 4.2, 0.0, 1.0))
		else:
			spike_boost = 0.0

		var n := samples.size()
		var vis_gain := sqrt(clampf(master_val, 0.0, 1.0))
		for i in range(n):
			var u := float(i) / float(n - 1)
			var env := sin(u * PI)
			var raw_m := live_mags[i] if i < live_mags.size() else 0.0
			var carrier := sin(u * 15.0 - t_sec * 8.0) * 0.24 + sin(u * 29.0 + t_sec * 12.0) * 0.13
			var spike := sin(u * 22.0 - t_sec * 24.0) * spike_boost * 0.65
			var amp := (carrier + raw_m * 1.45 * sin(u * 19.0 - t_sec * 11.0) + spike) * env * vis_gain
			if is_muted:
				amp = 0.0
			samples[i] = lerpf(samples[i], clampf(amp, -0.90, 0.90), clampf(delta * 20.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		# Classic Analog Radio Emerald-Green Phosphor CRT Screen!
		draw_rect(rect, Color(0.028, 0.072, 0.050, 1.0), true)

		var grid_col := Color(0.22, 0.64, 0.40, 0.19)
		for gx in range(1, 8):
			var x := size.x * (float(gx) / 8.0)
			draw_line(Vector2(x, 4), Vector2(x, size.y - 4), grid_col, 1.0)
		for gy in range(1, 4):
			var y := size.y * (float(gy) / 4.0)
			draw_line(Vector2(4, y), Vector2(size.x - 4, y), grid_col, 1.0)
		var mid_y := size.y * 0.52
		draw_line(Vector2(6, mid_y), Vector2(size.x - 6, mid_y), Color(0.30, 0.82, 0.52, 0.30), 1.0)

		for sy in range(4, int(size.y) - 4, 4):
			draw_line(Vector2(2, sy), Vector2(size.x - 2, sy), Color(0.0, 0.0, 0.0, 0.17), 1.0)

		var pts := PackedVector2Array()
		var n := samples.size()
		var max_h := size.y * 0.38
		for i in range(n):
			var x := 10.0 + (size.x - 20.0) * (float(i) / float(n - 1))
			var y := mid_y - samples[i] * max_h
			pts.append(Vector2(x, y))

		if is_muted:
			draw_polyline(pts, Color(0.855, 0.18, 0.22, 0.60), 2.0, true)
		else:
			# Authentic Glowing Green Phosphor Radio Wave!
			draw_polyline(pts, Color(0.20, 0.90, 0.50, 0.28), 8.5, true)
			draw_polyline(pts, Color(0.32, 0.96, 0.58, 0.56), 4.2, true)
			draw_polyline(pts, Color(0.78, 1.0, 0.86, 0.98), 2.0, true)

		draw_rect(rect, Color(0.015, 0.028, 0.022, 0.95), false, 3.0)
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(0.28, 0.42, 0.35, 0.55), false, 1.5)


# ============================================================
# LIFECYCLE
# ============================================================

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_STOP
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_build_ui()
	_load_settings()
	_run_preview_typing(false)
	_play_enter_animation()


func _play_enter_animation() -> void:
	modulate.a = 0.0
	var tw := _make_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)

	if _header_group:
		_header_group.position.y = -28.0
		tw.tween_property(_header_group, "position:y", 0.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	if _left_group:
		_left_group.position.x = -32.0
		_left_group.modulate.a = 0.0
		tw.tween_property(_left_group, "position:x", 0.0, 0.34).set_delay(0.04).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(_left_group, "modulate:a", 1.0, 0.26).set_delay(0.04).set_trans(Tween.TRANS_SINE)

	if _right_group:
		_right_group.position.x = 32.0
		_right_group.modulate.a = 0.0
		tw.tween_property(_right_group, "position:x", 0.0, 0.34).set_delay(0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(_right_group, "modulate:a", 1.0, 0.26).set_delay(0.06).set_trans(Tween.TRANS_SINE)

	if _danila_btn:
		_danila_btn.scale = Vector2(0.82, 0.82)
		tw.tween_property(_danila_btn, "scale", Vector2.ONE, 0.38).set_delay(0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _johnny_btn:
		_johnny_btn.scale = Vector2(0.82, 0.82)
		tw.tween_property(_johnny_btn, "scale", Vector2.ONE, 0.38).set_delay(0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_elapsed += delta
	if _bg_mat:
		_bg_mat.set_shader_parameter("time_sec", _elapsed)

	var vp := _get_vp()
	if _backdrop_slants:
		var m := get_viewport().get_mouse_position()
		var nx := clampf((m.x / maxf(vp.x, 1.0)) - 0.5, -0.5, 0.5)
		var ny := clampf((m.y / maxf(vp.y, 1.0)) - 0.5, -0.5, 0.5)
		_backdrop_slants.position = _backdrop_slants.position.lerp(Vector2(-nx * 14.0, -ny * 8.0), clampf(delta * 5.0, 0.0, 1.0))

	var master_v := _master_slider.value if _master_slider else 1.0
	var music_v := _music_slider.value if _music_slider else 0.85
	var bass := 0.0
	if has_node("/root/AudioManager"):
		bass = AudioManager.get_bass_intensity()

	if _tape_deck:
		_tape_deck.is_active = master_v > 0.005
		_tape_deck.tape_speed = 0.45 + master_v * maxf(music_v, 0.25) * 2.35

	if _oscilloscope:
		var mags := PackedFloat32Array()
		mags.resize(44)
		var has_am := has_node("/root/AudioManager")
		for i in range(44):
			if has_am:
				var f_lo := 35.0 * pow(1.13, float(i))
				var f_hi := f_lo * 1.28
				mags[i] = clampf(AudioManager.get_spectrum_magnitude(f_lo, f_hi) * (5.5 + float(i) * 0.25), 0.0, 1.0)
			else:
				mags[i] = 0.0
		_oscilloscope.update_wave(delta, master_v, mags)
		if _crt_db_lbl:
			if master_v <= 0.005:
				_crt_db_lbl.text = "ТИШИНА // MUTE"
				_crt_db_lbl.add_theme_color_override("font_color", COL_CRIMSON)
			else:
				var db := linear_to_db(maxf(master_v, 0.001))
				_crt_db_lbl.text = "УРОВЕНЬ: %+.1f dB" % db
				_crt_db_lbl.add_theme_color_override("font_color", COL_PHOSPHOR)

	if _danila_btn:
		var groove_amp := (3.0 + bass * 9.0) if master_v > 0.01 else 0.8
		var bob := sin(_elapsed * (5.2 if master_v > 0.01 else 1.6)) * groove_amp
		_danila_btn.position.y = lerpf(_danila_btn.position.y, _danila_base_y + bob, clampf(delta * 12.0, 0.0, 1.0))
		var target_rot := (-2.6 + sin(_elapsed * 2.6) * (1.8 + bass * 3.5)) if master_v > 0.01 else -5.8
		_danila_btn.rotation_degrees = lerpf(_danila_btn.rotation_degrees, target_rot, clampf(delta * 10.0, 0.0, 1.0))

	if _johnny_btn:
		var talk_bob := sin(_elapsed * 15.0) * 4.0 if _is_typing_preview else sin(_elapsed * 2.2) * 1.8
		_johnny_btn.position.y = lerpf(_johnny_btn.position.y, _johnny_base_y + talk_bob, clampf(delta * 14.0, 0.0, 1.0))
		var j_rot := (1.4 + sin(_elapsed * 13.0) * 2.2) if _is_typing_preview else 1.4
		_johnny_btn.rotation_degrees = lerpf(_johnny_btn.rotation_degrees, j_rot, clampf(delta * 12.0, 0.0, 1.0))

	for idx in range(_sound_waves.size()):
		var w := _sound_waves[idx]
		if _is_typing_preview:
			var wave := 0.5 + 0.5 * sin(_elapsed * 17.0 - float(idx) * 1.05)
			w.modulate.a = 0.25 + wave * 0.75
			w.scale = Vector2.ONE * (0.90 + wave * 0.22)
		else:
			w.modulate.a = lerpf(w.modulate.a, 0.14, clampf(delta * 7.0, 0.0, 1.0))
			w.scale = w.scale.lerp(Vector2.ONE, clampf(delta * 7.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()


func _make_tween() -> Tween:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return tw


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


func _play_sfx(evt: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event(evt)


# ============================================================
# UI CONSTRUCTION (Exact Reference Background + Clean Borders + Green CRT)
# ============================================================

func _build_ui() -> void:
	var vp := _get_vp()

	# 1. Exact Deep Noir Halftone Graphic Backdrop (matching user's screenshot 1:1!)
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_STOP
	var bg_sh := Shader.new()
	bg_sh.code = SHADER_NOIR_HALFTONE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = bg_sh
	bg.material = _bg_mat
	add_child(bg)

	# 2. Exact Persona Diagonal Crimson/Cream Slashes & Chibi Auras (matching user's screenshot 1:1!)
	_backdrop_slants = Node2D.new()
	add_child(_backdrop_slants)
	_build_graphic_backdrop(vp)

	var bp := BlueprintOverlay.new()
	bp.set_anchors_preset(PRESET_FULL_RECT)
	bp.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bp)

	var wm := Label.new()
	wm.text = "АРХИВ ВАРШАВА-04  //  ПУЛЬТ СВЯЗИ"
	wm.position = Vector2(210, 520)
	wm.rotation_degrees = -9.0
	wm.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(wm, 92, Color(0.935, 0.895, 0.805, 0.028))
	add_child(wm)

	# 3. Left & Right Choreographed Workspace Groups
	_left_group = Control.new()
	_left_group.set_anchors_preset(PRESET_FULL_RECT)
	_left_group.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_left_group)

	_right_group = Control.new()
	_right_group.set_anchors_preset(PRESET_FULL_RECT)
	_right_group.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_right_group)

	_build_audio_workspace()
	_build_system_workspace()

	# 4. Top Beloved Jagged Cut-Paper Header
	_header_group = Control.new()
	_header_group.set_anchors_preset(PRESET_FULL_RECT)
	_header_group.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_header_group)
	_build_top_header(vp)


func _build_graphic_backdrop(vp: Vector2) -> void:
	var wedge := Polygon2D.new()
	wedge.polygon = PackedVector2Array([
		Vector2(-40, 680), Vector2(vp.x + 40, 290),
		Vector2(vp.x + 40, vp.y + 40), Vector2(-40, vp.y + 40)
	])
	wedge.color = Color(0.032, 0.035, 0.048, 0.62)
	_backdrop_slants.add_child(wedge)

	var red_ribbon := Polygon2D.new()
	red_ribbon.polygon = PackedVector2Array([
		Vector2(980, 96), Vector2(1175, 96),
		Vector2(860, vp.y + 30), Vector2(720, vp.y + 30)
	])
	red_ribbon.color = Color(0.855, 0.125, 0.185, 0.17)
	_backdrop_slants.add_child(red_ribbon)

	var cream_stripe := Polygon2D.new()
	cream_stripe.polygon = PackedVector2Array([
		Vector2(1182, 96), Vector2(1194, 96),
		Vector2(876, vp.y + 30), Vector2(864, vp.y + 30)
	])
	cream_stripe.color = Color(0.935, 0.895, 0.805, 0.10)
	_backdrop_slants.add_child(cream_stripe)

	var j_aura := Polygon2D.new()
	j_aura.polygon = PackedVector2Array([
		Vector2(960, 148), Vector2(1168, 176), Vector2(1124, 344),
		Vector2(1176, 442), Vector2(936, 466), Vector2(906, 286)
	])
	j_aura.color = Color(0.855, 0.125, 0.185, 0.20)
	_backdrop_slants.add_child(j_aura)

	var d_aura := Polygon2D.new()
	d_aura.polygon = PackedVector2Array([
		Vector2(44, 830), Vector2(234, 804), Vector2(218, 1054), Vector2(36, 1068)
	])
	d_aura.color = Color(0.855, 0.125, 0.185, 0.22)
	_backdrop_slants.add_child(d_aura)


func _build_top_header(vp: Vector2) -> void:
	var hdr_paper := Polygon2D.new()
	hdr_paper.polygon = PackedVector2Array([
		Vector2(-20, -10), Vector2(vp.x + 20, -10),
		Vector2(vp.x + 20, 124), Vector2(1320, 114),
		Vector2(1280, 130), Vector2(580, 118),
		Vector2(540, 134), Vector2(-20, 122)
	])
	hdr_paper.color = COL_PAPER
	_header_group.add_child(hdr_paper)

	var hdr_red := Polygon2D.new()
	hdr_red.polygon = PackedVector2Array([
		Vector2(-20, -10), Vector2(vp.x + 20, -10),
		Vector2(vp.x + 20, 116), Vector2(1320, 106),
		Vector2(1280, 122), Vector2(580, 110),
		Vector2(540, 126), Vector2(-20, 114)
	])
	hdr_red.color = COL_CRIMSON
	_header_group.add_child(hdr_red)

	var hdr_ink := Polygon2D.new()
	hdr_ink.polygon = PackedVector2Array([
		Vector2(-20, -10), Vector2(vp.x + 20, -10),
		Vector2(vp.x + 20, 108), Vector2(1320, 98),
		Vector2(1280, 114), Vector2(580, 102),
		Vector2(540, 118), Vector2(-20, 106)
	])
	hdr_ink.color = COL_INK
	_header_group.add_child(hdr_ink)

	var tag1 := PanelContainer.new()
	var t1st := StyleBoxFlat.new()
	t1st.bg_color = COL_PAPER
	t1st.border_width_left = 2; t1st.border_width_top = 2; t1st.border_width_right = 2; t1st.border_width_bottom = 2
	t1st.border_color = COL_INK
	t1st.content_margin_left = 14; t1st.content_margin_right = 14
	t1st.content_margin_top = 4; t1st.content_margin_bottom = 4
	tag1.add_theme_stylebox_override("panel", t1st)
	tag1.position = Vector2(46, 22)
	tag1.rotation_degrees = -2.2
	tag1.mouse_filter = MOUSE_FILTER_IGNORE
	_header_group.add_child(tag1)
	var t1_lbl := Label.new()
	t1_lbl.text = "ПУЛЬТ"
	_apply_font(t1_lbl, 34, COL_INK)
	tag1.add_child(t1_lbl)

	var tag2 := PanelContainer.new()
	var t2st := StyleBoxFlat.new()
	t2st.bg_color = COL_CRIMSON
	t2st.border_width_left = 3; t2st.border_width_top = 3; t2st.border_width_right = 3; t2st.border_width_bottom = 3
	t2st.border_color = COL_PAPER
	t2st.content_margin_left = 18; t2st.content_margin_right = 18
	t2st.content_margin_top = 4; t2st.content_margin_bottom = 4
	tag2.add_theme_stylebox_override("panel", t2st)
	tag2.position = Vector2(214, 16)
	tag2.rotation_degrees = 1.4
	tag2.mouse_filter = MOUSE_FILTER_IGNORE
	_header_group.add_child(tag2)
	var t2_lbl := Label.new()
	t2_lbl.text = "НАСТРОЙКИ"
	_apply_font(t2_lbl, 42, COL_PAPER, 3, COL_INK)
	tag2.add_child(t2_lbl)

	var sub_hdr := Label.new()
	sub_hdr.text = "// УЗЕЛ ПРОСЛУШКИ №04 • ВАРШАВА"
	sub_hdr.position = Vector2(560, 42)
	sub_hdr.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(sub_hdr, 16, COL_BRASS)
	_header_group.add_child(sub_hdr)

	# Clean Hardware Auto-Save LED (green phosphor matching oscilloscope, uniform border)
	var led_box := Panel.new()
	led_box.position = Vector2(1088, 34)
	led_box.size = Vector2(322, 38)
	led_box.mouse_filter = MOUSE_FILTER_IGNORE
	var lbst := StyleBoxFlat.new()
	lbst.bg_color = Color(0.08, 0.085, 0.11, 0.95)
	lbst.border_width_left = 2; lbst.border_width_top = 2; lbst.border_width_right = 2; lbst.border_width_bottom = 2
	lbst.border_color = COL_BORDER
	led_box.add_theme_stylebox_override("panel", lbst)
	_header_group.add_child(led_box)

	_led_dot = ColorRect.new()
	_led_dot.position = Vector2(14, 13)
	_led_dot.size = Vector2(11, 11)
	_led_dot.color = COL_PHOSPHOR_DIM
	_led_dot.mouse_filter = MOUSE_FILTER_IGNORE
	led_box.add_child(_led_dot)

	_led_label = Label.new()
	_led_label.text = "АВТОЗАПИСЬ КОНФИГА: АКТИВНА"
	_led_label.position = Vector2(35, 9)
	_led_label.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_led_label, 13, Color(0.75, 0.77, 0.75))
	led_box.add_child(_led_label)

	var reset_btn := _make_pill("СБРОСИТЬ", Vector2(vp.x - 458, 28), Vector2(186, 48), COL_PANEL_ELEV, COL_PAPER_DARK)
	reset_btn.rotation_degrees = 1.1
	reset_btn.pressed.connect(_on_reset_defaults)
	_header_group.add_child(reset_btn)

	var back_btn := _make_pill("← НАЗАД [ESC]", Vector2(vp.x - 252, 28), Vector2(212, 48), COL_CRIMSON, COL_PAPER)
	back_btn.rotation_degrees = -1.2
	back_btn.pressed.connect(_on_back_pressed)
	_header_group.add_child(back_btn)


# ============================================================
# LEFT WORKSPACE: TAPE REELS + GREEN CRT OSCILLOSCOPE + MIXER + CHIBI DANILA
# ============================================================

func _build_audio_workspace() -> void:
	# --- MODULE A: DUAL TAPE REELS + GREEN PHOSPHOR RADIO OSCILLOSCOPE ---
	var mod_a := _make_clean_module(Vector2(56, 152), Vector2(828, 166))
	_left_group.add_child(mod_a)

	_tape_deck = TapeDeckCanvas.new()
	_tape_deck.position = Vector2(16, 10)
	_tape_deck.size = Vector2(350, 146)
	_tape_deck.mouse_filter = MOUSE_FILTER_IGNORE
	mod_a.add_child(_tape_deck)

	var reel_hint := Label.new()
	reel_hint.text = "БОБИНА-04 • КЛИК"
	reel_hint.position = Vector2(26, 14)
	reel_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(reel_hint, 11, Color(0.91, 0.72, 0.30, 0.80))
	mod_a.add_child(reel_hint)

	var reel_hit := Button.new()
	reel_hit.position = _tape_deck.position
	reel_hit.size = _tape_deck.size
	reel_hit.flat = true
	reel_hit.focus_mode = FOCUS_NONE
	reel_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reel_hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	reel_hit.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	reel_hit.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	reel_hit.pressed.connect(_on_tape_reels_clicked)
	mod_a.add_child(reel_hit)

	_oscilloscope = OscilloscopeCanvas.new()
	_oscilloscope.position = Vector2(382, 12)
	_oscilloscope.size = Vector2(430, 142)
	_oscilloscope.mouse_filter = MOUSE_FILTER_IGNORE
	mod_a.add_child(_oscilloscope)

	var crt_tag := Label.new()
	crt_tag.text = "ОСЦИЛЛОГРАФ // ШИНА MASTER"
	crt_tag.position = Vector2(394, 18)
	crt_tag.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(crt_tag, 11, Color(0.45, 0.92, 0.64, 0.88))
	mod_a.add_child(crt_tag)

	_crt_db_lbl = Label.new()
	_crt_db_lbl.text = "УРОВЕНЬ: 0.0 dB"
	_crt_db_lbl.position = Vector2(634, 132)
	_crt_db_lbl.size = Vector2(166, 20)
	_crt_db_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_crt_db_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_crt_db_lbl, 11, COL_PHOSPHOR)
	mod_a.add_child(_crt_db_lbl)

	# --- MODULE B: AUDIO DEVICE + 4 NOIR CHANNELS + TEST BUTTONS ---
	var mod_b := _make_clean_module(Vector2(56, 334), Vector2(828, 468))
	_left_group.add_child(mod_b)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "01  //  АУДИОУСТРОЙСТВО И КАНАЛЫ ПРОСЛУШКИ"
	hdr_lbl.position = Vector2(24, 16)
	hdr_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(hdr_lbl, 16, COL_BRASS)
	mod_b.add_child(hdr_lbl)

	# Recessed Audio Output Device Selector Row (clean uniform border, no thick left bar)
	var dev_row := Panel.new()
	dev_row.position = Vector2(24, 48)
	dev_row.size = Vector2(mod_b.size.x - 48, 52)
	dev_row.mouse_filter = MOUSE_FILTER_IGNORE
	var drst := StyleBoxFlat.new()
	drst.bg_color = Color(0.042, 0.045, 0.060, 0.96)
	drst.border_width_left = 1; drst.border_width_top = 1; drst.border_width_right = 1; drst.border_width_bottom = 1
	drst.border_color = COL_BORDER
	dev_row.add_theme_stylebox_override("panel", drst)
	mod_b.add_child(dev_row)

	var dev_lbl := Label.new()
	dev_lbl.text = "ВЫВОД ЗВУКА:"
	dev_lbl.position = Vector2(14, 15)
	dev_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(dev_lbl, 14, COL_PAPER_DARK)
	dev_row.add_child(dev_lbl)

	_device_option = _create_styled_device_option(Vector2(154, 7), Vector2(564, 38))
	_device_option.item_selected.connect(_on_audio_device_selected)
	dev_row.add_child(_device_option)

	var rescan_btn := _make_pill("↻", Vector2(728, 7), Vector2(44, 38), COL_PANEL_ELEV, COL_BRASS)
	rescan_btn.tooltip_text = "Обновить список звуковых устройств"
	_apply_font(rescan_btn, 18, COL_BRASS)
	rescan_btn.pressed.connect(_on_rescan_audio_devices)
	dev_row.add_child(rescan_btn)

	# Exact 4 Clean Noir Channels (Crimson / Brass / Cream / Sand — matching reference!)
	_master_slider = _create_console_fader(mod_b, "CH1", "ОБЩАЯ ГРОМКОСТЬ (MASTER)", "master_volume", "Master", COL_CRIMSON, 114.0)
	_music_slider = _create_console_fader(mod_b, "CH2", "МУЗЫКА (BGM)", "music_volume", "Music", COL_BRASS, 182.0)
	_sfx_slider = _create_console_fader(mod_b, "CH3", "ЗВУКОВЫЕ ЭФФЕКТЫ (SFX)", "sfx_volume", "SFX", COL_PAPER, 250.0)
	_ambience_slider = _create_console_fader(mod_b, "CH4", "АТМОСФЕРА И ОКРУЖЕНИЕ", "ambience_volume", "Ambience", COL_SAND, 318.0)

	var sep := ColorRect.new()
	sep.position = Vector2(24, 392)
	sep.size = Vector2(mod_b.size.x - 48, 2)
	sep.color = Color(0.935, 0.895, 0.805, 0.12)
	sep.mouse_filter = MOUSE_FILTER_IGNORE
	mod_b.add_child(sep)

	var test_cap := Label.new()
	test_cap.text = "ПРОВЕРКА:"
	test_cap.position = Vector2(24, 418)
	test_cap.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(test_cap, 14, COL_BRASS)
	mod_b.add_child(test_cap)

	_add_console_test_switch(mod_b, "sfx", "ТЕСТ SFX", Vector2(142, 406), Vector2(210, 44), COL_CRIMSON, _on_test_sfx_pressed)
	_add_console_test_switch(mod_b, "radio", "РАЦИЯ", Vector2(368, 406), Vector2(204, 44), COL_PHOSPHOR, func():
		_play_sfx("radio_open")
		_pulse_test_led("radio")
		if _oscilloscope: _oscilloscope.trigger_spike()
		_set_danila_note("Приём-приём! Рация работает как часы — даже помехи благородные.")
		_bounce_danila()
	)
	_add_console_test_switch(mod_b, "zippo", "ZIPPO", Vector2(588, 406), Vector2(216, 44), COL_BRASS, func():
		_play_sfx("lighter_smoke")
		_pulse_test_led("zippo")
		if _oscilloscope: _oscilloscope.trigger_spike()
		_set_danila_note("Щёлк зажигалки в норме. Главное — чтобы шеф не учуял дым в бункере.")
		_bounce_danila()
	)

	# --- CHIBI DANILA INTERACTIVE AUDIO TECH CORNER ---
	_build_chibi_danila_corner()


func _create_styled_device_option(pos: Vector2, sz: Vector2) -> OptionButton:
	var opt := OptionButton.new()
	opt.position = pos
	opt.size = sz
	opt.clip_text = true
	opt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	opt.focus_mode = FOCUS_NONE
	opt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var st_n := StyleBoxFlat.new()
	st_n.bg_color = COL_PANEL_ELEV
	st_n.border_width_left = 1; st_n.border_width_top = 1; st_n.border_width_right = 1; st_n.border_width_bottom = 2
	st_n.border_color = COL_BORDER
	st_n.content_margin_left = 12; st_n.content_margin_right = 12
	var st_h := st_n.duplicate()
	st_h.bg_color = Color(0.16, 0.17, 0.21, 1.0)
	st_h.border_color = COL_CRIMSON

	opt.add_theme_stylebox_override("normal", st_n)
	opt.add_theme_stylebox_override("hover", st_h)
	opt.add_theme_stylebox_override("pressed", st_h)
	_apply_font(opt, 15, COL_PAPER)
	opt.add_theme_color_override("font_hover_color", COL_PAPER)
	opt.add_theme_color_override("font_pressed_color", COL_BRASS)
	opt.mouse_entered.connect(func(): _play_sfx("ui_hover"))

	var popup := opt.get_popup()
	if popup:
		var pst := StyleBoxFlat.new()
		pst.bg_color = COL_INK
		pst.border_width_left = 2; pst.border_width_top = 2; pst.border_width_right = 2; pst.border_width_bottom = 2
		pst.border_color = COL_CRIMSON
		pst.content_margin_left = 6; pst.content_margin_right = 6
		pst.content_margin_top = 6; pst.content_margin_bottom = 6
		var ph := StyleBoxFlat.new()
		ph.bg_color = COL_CRIMSON
		popup.add_theme_stylebox_override("panel", pst)
		popup.add_theme_stylebox_override("hover", ph)
		if _font_bold:
			popup.add_theme_font_override("font", _font_bold)
		popup.add_theme_font_size_override("font_size", 15)
		popup.add_theme_color_override("font_color", COL_PAPER)
		popup.add_theme_color_override("font_hover_color", COL_PAPER)
	return opt


func _populate_audio_devices(preferred_device: String) -> void:
	if not _device_option:
		return
	_device_option.clear()
	_device_ids.clear()

	var raw_list := AudioServer.get_output_device_list()
	if not ("Default" in raw_list):
		_device_ids.append("Default")
		_device_option.add_item("По умолчанию (системное устройство)")

	for dev_name in raw_list:
		var d_str := str(dev_name)
		if d_str in _device_ids:
			continue
		_device_ids.append(d_str)
		if d_str == "Default":
			_device_option.add_item("По умолчанию (системное устройство)")
		else:
			_device_option.add_item(d_str)

	var sel_idx := _device_ids.find(preferred_device)
	if sel_idx < 0:
		sel_idx = _device_ids.find(AudioServer.output_device)
	if sel_idx < 0:
		sel_idx = 0
	_device_option.select(sel_idx)


func _create_console_fader(parent: Control, ch_code: String, title: String, config_key: String, bus_name: String, accent: Color, y_pos: float) -> HSlider:
	var row := Control.new()
	row.position = Vector2(24, y_pos)
	row.size = Vector2(parent.size.x - 48, 66)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(row)

	var ch_bg := ColorRect.new()
	ch_bg.position = Vector2(0, 3)
	ch_bg.size = Vector2(46, 22)
	ch_bg.color = accent
	ch_bg.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(ch_bg)

	var ch_lbl := Label.new()
	ch_lbl.text = ch_code
	ch_lbl.position = Vector2(0, 4)
	ch_lbl.size = Vector2(46, 20)
	ch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(ch_lbl, 12, COL_INK if accent != COL_CRIMSON else COL_PAPER)
	row.add_child(ch_lbl)

	var lbl := Label.new()
	lbl.text = title
	lbl.position = Vector2(58, 2)
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(lbl, 16, COL_PAPER)
	row.add_child(lbl)

	var num_box := Panel.new()
	num_box.position = Vector2(row.size.x - 84, 0)
	num_box.size = Vector2(84, 26)
	num_box.mouse_filter = MOUSE_FILTER_IGNORE
	var nst := StyleBoxFlat.new()
	nst.bg_color = COL_INK
	nst.border_width_left = 1; nst.border_width_top = 1; nst.border_width_right = 1; nst.border_width_bottom = 1
	nst.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	num_box.add_theme_stylebox_override("panel", nst)
	row.add_child(num_box)

	var val_lbl := Label.new()
	val_lbl.text = "100%"
	val_lbl.position = Vector2(0, 3)
	val_lbl.size = Vector2(84, 20)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(val_lbl, 14, COL_PAPER)
	num_box.add_child(val_lbl)
	_slider_val_labels[config_key] = val_lbl

	var slider := _create_metal_slider(0.0, 1.0, 0.02, 1.0, Vector2(0, 29), Vector2(row.size.x, 28), accent)
	slider.value_changed.connect(func(v: float):
		_update_volume_readout(config_key, v)
		if not _is_loading:
			_on_bus_volume_changed(v, bus_name, config_key)
	)
	row.add_child(slider)

	for t in range(5):
		var tx := (row.size.x - 16.0) * (float(t) / 4.0) + 8.0
		var tick := ColorRect.new()
		tick.position = Vector2(tx, 58)
		tick.size = Vector2(2, 4 if t % 2 == 0 else 2)
		tick.color = Color(0.935, 0.895, 0.805, 0.20)
		tick.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(tick)

	return slider


func _add_console_test_switch(parent: Control, key: String, text_val: String, pos: Vector2, sz: Vector2, led_col: Color, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = "    " + text_val
	btn.position = pos
	btn.size = sz
	btn.pivot_offset = sz * 0.5
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var st_n := StyleBoxFlat.new()
	st_n.bg_color = COL_PANEL_ELEV
	st_n.border_width_left = 2; st_n.border_width_top = 2; st_n.border_width_right = 2; st_n.border_width_bottom = 3
	st_n.border_color = COL_BORDER
	var st_h := st_n.duplicate()
	st_h.bg_color = Color(0.17, 0.18, 0.22, 1.0)
	st_h.border_color = led_col
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	_apply_font(btn, 14, COL_PAPER)
	btn.add_theme_color_override("font_hover_color", COL_PAPER)
	btn.add_theme_color_override("font_pressed_color", led_col)
	_attach_smooth_hover(btn, 1.03)
	btn.pressed.connect(callback)
	parent.add_child(btn)

	var pip_bg := ColorRect.new()
	pip_bg.position = Vector2(13, sz.y * 0.5 - 6)
	pip_bg.size = Vector2(12, 12)
	pip_bg.color = COL_INK
	pip_bg.mouse_filter = MOUSE_FILTER_IGNORE
	btn.add_child(pip_bg)

	var pip := ColorRect.new()
	pip.position = Vector2(14, sz.y * 0.5 - 5)
	pip.size = Vector2(10, 10)
	pip.color = Color(led_col.r * 0.78, led_col.g * 0.78, led_col.b * 0.78, 1.0)
	pip.mouse_filter = MOUSE_FILTER_IGNORE
	btn.add_child(pip)
	_test_leds[key] = {"pip": pip, "col": led_col}


func _pulse_test_led(key: String) -> void:
	if not _test_leds.has(key):
		return
	var pip: ColorRect = _test_leds[key]["pip"]
	var col: Color = _test_leds[key]["col"]
	pip.color = col.lightened(0.35)
	var tw := _make_tween()
	tw.tween_property(pip, "color", Color(col.r * 0.78, col.g * 0.78, col.b * 0.78, 1.0), 0.45)


func _build_chibi_danila_corner() -> void:
	# Clean uniform dark-ink speech box (NO thick 7px AI left bar!)
	var note_shadow := ColorRect.new()
	note_shadow.position = Vector2(246, 840)
	note_shadow.size = Vector2(644, 166)
	note_shadow.color = Color(0, 0, 0, 0.58)
	note_shadow.mouse_filter = MOUSE_FILTER_IGNORE
	_left_group.add_child(note_shadow)

	var note := Panel.new()
	note.position = Vector2(238, 832)
	note.size = Vector2(646, 166)
	note.clip_contents = true
	note.mouse_filter = MOUSE_FILTER_IGNORE
	var nst := StyleBoxFlat.new()
	nst.bg_color = COL_PANEL
	nst.border_width_left = 2; nst.border_width_top = 2; nst.border_width_right = 2; nst.border_width_bottom = 2
	nst.border_color = COL_CRIMSON
	note.add_theme_stylebox_override("panel", nst)
	_left_group.add_child(note)

	# Seamless dark comic speech tail pointing to Danila
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([
		Vector2(242, 888), Vector2(204, 904), Vector2(242, 922)
	])
	tail.color = COL_PANEL
	_left_group.add_child(tail)

	var tail_line := Line2D.new()
	tail_line.width = 2.5
	tail_line.default_color = COL_CRIMSON
	tail_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	tail_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	tail_line.points = PackedVector2Array([
		Vector2(239, 888), Vector2(204, 904), Vector2(239, 922)
	])
	_left_group.add_child(tail_line)

	var d_tag := PanelContainer.new()
	var dtst := StyleBoxFlat.new()
	dtst.bg_color = COL_PAPER
	dtst.content_margin_left = 10; dtst.content_margin_right = 10
	dtst.content_margin_top = 2; dtst.content_margin_bottom = 2
	d_tag.add_theme_stylebox_override("panel", dtst)
	d_tag.position = Vector2(18, 14)
	d_tag.mouse_filter = MOUSE_FILTER_IGNORE
	note.add_child(d_tag)
	var d_tag_lbl := Label.new()
	d_tag_lbl.text = "ДАНИЛА // ТЕХНИК ПРОСЛУШКИ"
	_apply_font(d_tag_lbl, 13, COL_INK)
	d_tag.add_child(d_tag_lbl)

	var poke_hint := Label.new()
	poke_hint.text = "КЛИК ПО ЧИБИКУ"
	poke_hint.position = Vector2(496, 17)
	poke_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(poke_hint, 11, Color(0.91, 0.72, 0.30, 0.78))
	note.add_child(poke_hint)

	_danila_note_lbl = Label.new()
	_danila_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_danila_note_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_danila_note_lbl, 18, COL_PAPER)
	_danila_note_lbl.position = Vector2(20, 54)
	_danila_note_lbl.size = Vector2(604, 100)
	_danila_note_lbl.text = "На линии чисто. Выбери устройство вывода и покрути каналы — проверю в наушниках."
	note.add_child(_danila_note_lbl)

	_danila_btn = Button.new()
	_danila_btn.position = Vector2(64, _danila_base_y)
	_danila_btn.size = Vector2(146, 272)
	_danila_btn.pivot_offset = Vector2(73, 136)
	_danila_btn.rotation_degrees = -2.6
	_danila_btn.flat = true
	_danila_btn.focus_mode = FOCUS_NONE
	_danila_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_danila_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_danila_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_danila_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_attach_smooth_hover(_danila_btn, 1.06)
	_danila_btn.pressed.connect(_on_danila_clicked)
	_left_group.add_child(_danila_btn)

	var sh := TextureRect.new()
	sh.position = Vector2(5, 7)
	sh.size = _danila_btn.size
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh.modulate = Color(0, 0, 0, 0.50)
	sh.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX_CHIBI_DANILA):
		sh.texture = load(TEX_CHIBI_DANILA)
	_danila_btn.add_child(sh)

	var d_tex := TextureRect.new()
	d_tex.set_anchors_preset(PRESET_FULL_RECT)
	d_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d_tex.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX_CHIBI_DANILA):
		d_tex.texture = load(TEX_CHIBI_DANILA)
	_danila_btn.add_child(d_tex)


# ============================================================
# RIGHT WORKSPACE: CHIBI JOHNNY + SYSTEM CONTROLS + REAL-SPRITE FOCUS CARDS
# ============================================================

func _build_system_workspace() -> void:
	# --- OBJECT 1: CHIBI JOHNNY + MEGAPHONE COMIC SPEECH BUBBLE ---
	var bub_sh := ColorRect.new()
	bub_sh.position = Vector2(1224, 160)
	bub_sh.size = Vector2(640, 188)
	bub_sh.color = Color(0, 0, 0, 0.58)
	bub_sh.mouse_filter = MOUSE_FILTER_IGNORE
	_right_group.add_child(bub_sh)

	var bubble := Panel.new()
	bubble.position = Vector2(1216, 152)
	bubble.size = Vector2(640, 188)
	bubble.clip_contents = true
	bubble.mouse_filter = MOUSE_FILTER_IGNORE
	var bst := StyleBoxFlat.new()
	bst.bg_color = COL_PAPER
	bst.border_width_left = 4; bst.border_width_top = 4; bst.border_width_right = 4; bst.border_width_bottom = 4
	bst.border_color = COL_INK
	bubble.add_theme_stylebox_override("panel", bst)
	_right_group.add_child(bubble)

	var bub_tail := Polygon2D.new()
	bub_tail.polygon = PackedVector2Array([
		Vector2(1222, 232), Vector2(1174, 250), Vector2(1222, 274)
	])
	bub_tail.color = COL_PAPER
	_right_group.add_child(bub_tail)

	var bub_tail_line := Line2D.new()
	bub_tail_line.width = 4.0
	bub_tail_line.default_color = COL_INK
	bub_tail_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	bub_tail_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	bub_tail_line.points = PackedVector2Array([
		Vector2(1218, 233), Vector2(1174, 250), Vector2(1218, 273)
	])
	_right_group.add_child(bub_tail_line)

	for r_y in [92.0, 124.0, 156.0]:
		var ln := ColorRect.new()
		ln.position = Vector2(22, r_y)
		ln.size = Vector2(bubble.size.x - 44, 1)
		ln.color = Color(0.08, 0.08, 0.12, 0.12)
		ln.mouse_filter = MOUSE_FILTER_IGNORE
		bubble.add_child(ln)

	var j_tag := PanelContainer.new()
	var jtst := StyleBoxFlat.new()
	jtst.bg_color = COL_CRIMSON
	jtst.border_width_left = 2; jtst.border_width_top = 2; jtst.border_width_right = 2; jtst.border_width_bottom = 2
	jtst.border_color = COL_INK
	jtst.content_margin_left = 10; jtst.content_margin_right = 10
	jtst.content_margin_top = 2; jtst.content_margin_bottom = 2
	j_tag.add_theme_stylebox_override("panel", jtst)
	j_tag.position = Vector2(20, 14)
	j_tag.rotation_degrees = -1.0
	j_tag.mouse_filter = MOUSE_FILTER_IGNORE
	bubble.add_child(j_tag)
	var j_tag_lbl := Label.new()
	j_tag_lbl.text = "ГЕНЕРАЛ ДЖОННИ // МЕГАФОН"
	_apply_font(j_tag_lbl, 13, COL_PAPER)
	j_tag.add_child(j_tag_lbl)

	var replay_btn := _make_pill("▶ ПОВТОР", Vector2(bubble.size.x - 134, 12), Vector2(116, 32), COL_INK, COL_PAPER)
	_apply_font(replay_btn, 12, COL_PAPER)
	replay_btn.pressed.connect(func():
		_play_sfx("intro_typewriter")
		_bounce_johnny()
		_run_preview_typing(false)
	)
	bubble.add_child(replay_btn)

	_preview_lbl = Label.new()
	_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_preview_lbl, 21, COL_INK)
	_preview_lbl.position = Vector2(22, 54)
	_preview_lbl.size = Vector2(bubble.size.x - 44, 100)
	_preview_lbl.text = JOHNNY_MEGAPHONE_LINES[0]
	bubble.add_child(_preview_lbl)

	var bub_hint := Label.new()
	bub_hint.text = "КЛИК ПО ГЕНЕРАЛУ — СЛЕДУЮЩАЯ КОМАНДА  //  ЖИВОЙ ТЕСТ СКОРОСТИ"
	bub_hint.position = Vector2(22, 162)
	bub_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(bub_hint, 11, Color(0.28, 0.24, 0.20, 0.72))
	bubble.add_child(bub_hint)

	# Telegraph Text-Speed Strip (uniform clean border, NO thick left stripe!)
	var spd_bar := _make_clean_module(Vector2(1216, 356), Vector2(640, 94))
	_right_group.add_child(spd_bar)

	var spd_lbl := Label.new()
	spd_lbl.text = "СКОРОСТЬ ПЕЧАТИ ТЕКСТА"
	spd_lbl.position = Vector2(20, 12)
	spd_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(spd_lbl, 15, COL_BRASS)
	spd_bar.add_child(spd_lbl)

	var spd_badge := Panel.new()
	spd_badge.position = Vector2(spd_bar.size.x - 146, 10)
	spd_badge.size = Vector2(126, 28)
	spd_badge.mouse_filter = MOUSE_FILTER_IGNORE
	var spbst := StyleBoxFlat.new()
	spbst.bg_color = COL_INK
	spbst.border_width_left = 1; spbst.border_width_top = 1; spbst.border_width_right = 1; spbst.border_width_bottom = 1
	spbst.border_color = COL_CRIMSON
	spd_badge.add_theme_stylebox_override("panel", spbst)
	spd_bar.add_child(spd_badge)

	_text_speed_val_lbl = Label.new()
	_text_speed_val_lbl.text = "35 симв/с"
	_text_speed_val_lbl.position = Vector2(0, 4)
	_text_speed_val_lbl.size = Vector2(126, 22)
	_text_speed_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_speed_val_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_text_speed_val_lbl, 14, COL_PAPER)
	spd_badge.add_child(_text_speed_val_lbl)

	_text_speed_slider = _create_metal_slider(15.0, 100.0, 5.0, 35.0, Vector2(20, 44), Vector2(spd_bar.size.x - 40, 28), COL_CRIMSON)
	_text_speed_slider.value_changed.connect(func(v: float):
		_text_speed_val_lbl.text = "%d симв/с" % int(round(v))
		if not _is_loading:
			_on_text_speed_changed(v)
	)
	spd_bar.add_child(_text_speed_slider)

	var marks := ["МЕДЛЕННО", "НОРМА", "БЛИЦ"]
	var mark_xs := [22.0, spd_bar.size.x * 0.45, spd_bar.size.x - 74.0]
	for m_i in range(3):
		var ml := Label.new()
		ml.text = marks[m_i]
		ml.position = Vector2(mark_xs[m_i], 72)
		ml.mouse_filter = MOUSE_FILTER_IGNORE
		_apply_font(ml, 10, Color(0.85, 0.82, 0.76, 0.55))
		spd_bar.add_child(ml)

	# Interactive Chibi General Johnny Sticker
	_johnny_btn = Button.new()
	_johnny_btn.position = Vector2(922, _johnny_base_y)
	_johnny_btn.size = Vector2(248, 318)
	_johnny_btn.pivot_offset = Vector2(124, 159)
	_johnny_btn.rotation_degrees = 1.4
	_johnny_btn.flat = true
	_johnny_btn.focus_mode = FOCUS_NONE
	_johnny_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_johnny_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_johnny_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_johnny_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_attach_smooth_hover(_johnny_btn, 1.06)
	_johnny_btn.pressed.connect(_on_johnny_clicked)
	_right_group.add_child(_johnny_btn)

	var j_sh := TextureRect.new()
	j_sh.position = Vector2(6, 8)
	j_sh.size = _johnny_btn.size
	j_sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	j_sh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	j_sh.modulate = Color(0, 0, 0, 0.50)
	j_sh.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX_CHIBI_JOHNNY):
		j_sh.texture = load(TEX_CHIBI_JOHNNY)
	_johnny_btn.add_child(j_sh)

	var j_tex := TextureRect.new()
	j_tex.set_anchors_preset(PRESET_FULL_RECT)
	j_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	j_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	j_tex.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEX_CHIBI_JOHNNY):
		j_tex.texture = load(TEX_CHIBI_JOHNNY)
	_johnny_btn.add_child(j_tex)

	var ray_defs := [
		{"pos": Vector2(1158, 206), "sz": Vector2(24, 5), "rot": -28.0, "col": COL_BRASS},
		{"pos": Vector2(1170, 222), "sz": Vector2(18, 4), "rot": -14.0, "col": COL_CRIMSON},
		{"pos": Vector2(1168, 284), "sz": Vector2(22, 5), "rot": 24.0, "col": COL_BRASS},
	]
	for rd in ray_defs:
		var w := ColorRect.new()
		w.position = rd["pos"]
		w.size = rd["sz"]
		w.pivot_offset = rd["sz"] * 0.5
		w.rotation_degrees = float(rd["rot"])
		w.color = rd["col"]
		w.mouse_filter = MOUSE_FILTER_IGNORE
		_right_group.add_child(w)
		_sound_waves.append(w)

	# --- OBJECT 2 & 3: DISPLAY MODE + LANGUAGE (Clean Uniform Borders, NO thick left stripes!) ---
	var disp_plate := _make_clean_module(Vector2(934, 474), Vector2(452, 144))
	_right_group.add_child(disp_plate)

	var disp_lbl := Label.new()
	disp_lbl.text = "02  //  РЕЖИМ ЭКРАНА"
	disp_lbl.position = Vector2(20, 14)
	disp_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(disp_lbl, 15, COL_BRASS)
	disp_plate.add_child(disp_lbl)

	var fs_labels := ["ОКОННЫЙ", "ПОЛНЫЙ ЭКРАН"]
	for i in range(2):
		var b := _make_hardware_toggle(fs_labels[i], Vector2(20 + i * 212, 50), Vector2(200, 72))
		b.pressed.connect(func(): _set_fullscreen(i == 1))
		disp_plate.add_child(b)
		_fullscreen_btns.append(b)

	var lang_plate := _make_clean_module(Vector2(1406, 474), Vector2(450, 144))
	_right_group.add_child(lang_plate)

	var lang_lbl := Label.new()
	lang_lbl.text = "03  //  ЯЗЫК АРХИВА"
	lang_lbl.position = Vector2(20, 14)
	lang_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(lang_lbl, 15, COL_BRASS)
	lang_plate.add_child(lang_lbl)

	_lang_status_lbl = Label.new()
	_lang_status_lbl.text = "Основной"
	_lang_status_lbl.position = Vector2(228, 16)
	_lang_status_lbl.size = Vector2(202, 22)
	_lang_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lang_status_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_lang_status_lbl, 12, COL_PAPER_DARK)
	lang_plate.add_child(_lang_status_lbl)

	var langs := [
		{"code": "ru", "label": "РУС\nRU"},
		{"code": "en", "label": "ENG\nWIP"},
		{"code": "pl", "label": "POL\nWIP"},
	]
	for i in range(langs.size()):
		var b := _make_hardware_toggle(str(langs[i]["label"]), Vector2(20 + i * 140, 50), Vector2(130, 72))
		var code := str(langs[i]["code"])
		b.pressed.connect(func(): _set_language(code))
		lang_plate.add_child(b)
		_lang_btns.append(b)

	# --- OBJECT 4: REAL-CHARACTER SPEAKER FOCUS PREVIEW SHOWCASE (Clean Uniform Border!) ---
	var focus_tray := _make_clean_module(Vector2(934, 636), Vector2(922, 384))
	_right_group.add_child(focus_tray)

	var foc_lbl := Label.new()
	foc_lbl.text = "04  //  ФОКУС СПИКЕРА В ДИАЛОГАХ"
	foc_lbl.position = Vector2(22, 16)
	foc_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(foc_lbl, 16, COL_BRASS)
	focus_tray.add_child(foc_lbl)

	var foc_sub := Label.new()
	foc_sub.text = "ЖИВОЙ ПРЕДПРОСМОТР КАДРА"
	foc_sub.position = Vector2(654, 18)
	foc_sub.size = Vector2(246, 22)
	foc_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foc_sub.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(foc_sub, 12, Color(0.84, 0.80, 0.72, 0.68))
	focus_tray.add_child(foc_sub)

	var focus_defs := [
		{"mode": "soft", "label": "ЖИВОЙ ФОКУС", "tag": "РЕКОМЕНДУЕТСЯ"},
		{"mode": "none", "label": "БЕЗ ЗАТЕМНЕНИЯ", "tag": "ОБА НА 100%"},
		{"mode": "classic", "label": "КЛАССИКА VN", "tag": "ГЛУБОКАЯ ТЕНЬ"},
	]
	var tex_danila: Texture2D = load(TEX_DANILA_PORTRAIT) if ResourceLoader.exists(TEX_DANILA_PORTRAIT) else null
	var tex_chief: Texture2D = load(TEX_CHIEF_PORTRAIT) if ResourceLoader.exists(TEX_CHIEF_PORTRAIT) else null

	for i in range(focus_defs.size()):
		var card := _make_real_focus_card(focus_defs[i], Vector2(22 + i * 298, 52), Vector2(282, 258), tex_danila, tex_chief)
		focus_tray.add_child(card["btn"])
		_focus_cards.append(card)

	_focus_hint_lbl = Label.new()
	_focus_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_focus_hint_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_focus_hint_lbl, 16, COL_PAPER)
	_focus_hint_lbl.position = Vector2(24, 324)
	_focus_hint_lbl.size = Vector2(focus_tray.size.x - 48, 48)
	focus_tray.add_child(_focus_hint_lbl)


func _make_real_focus_card(def: Dictionary, pos: Vector2, sz: Vector2, tex_danila: Texture2D, tex_chief: Texture2D) -> Dictionary:
	var mode_id := str(def["mode"])
	var btn := Button.new()
	btn.position = pos
	btn.size = sz
	btn.pivot_offset = sz * 0.5
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var st_n := StyleBoxFlat.new()
	st_n.bg_color = Color(0.088, 0.092, 0.118, 1.0)
	st_n.border_width_left = 2; st_n.border_width_top = 2; st_n.border_width_right = 2; st_n.border_width_bottom = 2
	st_n.border_color = COL_BORDER
	var st_h := st_n.duplicate()
	st_h.bg_color = Color(0.125, 0.130, 0.165, 1.0)
	st_h.border_color = COL_BRASS
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	_attach_smooth_hover(btn, 1.02)
	btn.pressed.connect(func(): _set_speaker_focus(mode_id))

	var stage := Panel.new()
	stage.position = Vector2(12, 12)
	stage.size = Vector2(sz.x - 24, 168)
	stage.clip_contents = true
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	var sbst := StyleBoxFlat.new()
	sbst.bg_color = Color(0.052, 0.056, 0.076, 1.0)
	sbst.border_width_left = 2; sbst.border_width_top = 2; sbst.border_width_right = 2; sbst.border_width_bottom = 2
	sbst.border_color = COL_BORDER
	stage.add_theme_stylebox_override("panel", sbst)
	btn.add_child(stage)

	var stg_slash := Polygon2D.new()
	stg_slash.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(stage.size.x * 0.52, 0),
		Vector2(stage.size.x * 0.34, stage.size.y), Vector2(0, stage.size.y)
	])
	stg_slash.color = Color(0.855, 0.125, 0.185, 0.20 if mode_id == "soft" else 0.10)
	stage.add_child(stg_slash)

	var chief_tr := TextureRect.new()
	chief_tr.position = Vector2(stage.size.x * 0.45, 8)
	chief_tr.size = Vector2(142, 212)
	chief_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chief_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chief_tr.mouse_filter = MOUSE_FILTER_IGNORE
	chief_tr.texture = tex_chief
	if mode_id == "soft":
		chief_tr.modulate = Color(0.64, 0.64, 0.68, 0.94)
	elif mode_id == "none":
		chief_tr.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		chief_tr.modulate = Color(0.32, 0.33, 0.38, 0.95)
	stage.add_child(chief_tr)

	var danila_tr := TextureRect.new()
	var is_soft := (mode_id == "soft")
	danila_tr.position = Vector2(4 if is_soft else 10, 2 if is_soft else 8)
	danila_tr.size = Vector2(150, 224) if is_soft else Vector2(142, 212)
	danila_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	danila_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	danila_tr.mouse_filter = MOUSE_FILTER_IGNORE
	danila_tr.texture = tex_danila
	danila_tr.modulate = Color(1.06, 1.05, 1.02, 1.0) if is_soft else Color(1.0, 1.0, 1.0, 1.0)
	stage.add_child(danila_tr)

	var mini_dlg := Panel.new()
	mini_dlg.position = Vector2(6, stage.size.y - 34)
	mini_dlg.size = Vector2(stage.size.x - 12, 28)
	mini_dlg.mouse_filter = MOUSE_FILTER_IGNORE
	var mdst := StyleBoxFlat.new()
	mdst.bg_color = Color(0.03, 0.034, 0.046, 0.92)
	mdst.border_width_left = 1; mdst.border_width_top = 1; mdst.border_width_right = 1; mdst.border_width_bottom = 1
	mdst.border_color = COL_BORDER
	mini_dlg.add_theme_stylebox_override("panel", mdst)
	stage.add_child(mini_dlg)

	var md_lbl := Label.new()
	md_lbl.text = "ДАНИЛА: «Приём, шеф...»"
	md_lbl.position = Vector2(10, 5)
	md_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(md_lbl, 11, COL_PAPER)
	mini_dlg.add_child(md_lbl)

	var title := Label.new()
	title.text = str(def["label"])
	title.position = Vector2(12, 190)
	title.size = Vector2(sz.x - 24, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(title, 18, COL_PAPER)
	btn.add_child(title)

	var tag := Label.new()
	tag.text = str(def["tag"])
	tag.position = Vector2(12, 222)
	tag.size = Vector2(sz.x - 24, 22)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(tag, 12, Color(0.84, 0.80, 0.72, 0.70))
	btn.add_child(tag)

	return {
		"mode": mode_id, "btn": btn, "stage": stage, "stage_style": sbst,
		"title": title, "tag": tag, "base_y": pos.y
	}


# ============================================================
# CLEAN MODULE FACTORY (Uniform Bezel — NO AI Left Stripe!)
# ============================================================

func _make_clean_module(pos: Vector2, sz: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	p.mouse_filter = MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = COL_PANEL
	st.border_width_left = 2; st.border_width_top = 2; st.border_width_right = 2; st.border_width_bottom = 2
	st.border_color = COL_BORDER
	st.shadow_color = Color(0, 0, 0, 0.56)
	st.shadow_size = 10
	st.shadow_offset = Vector2(5, 7)
	p.add_theme_stylebox_override("panel", st)

	# Subtle thin metallic top edge + 4 symmetrical corner brass rivets
	var top_line := ColorRect.new()
	top_line.position = Vector2(2, 2)
	top_line.size = Vector2(sz.x - 4, 1)
	top_line.color = Color(0.935, 0.895, 0.805, 0.12)
	top_line.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(top_line)

	for rv in [Vector2(8, 8), Vector2(sz.x - 13, 8), Vector2(8, sz.y - 13), Vector2(sz.x - 13, sz.y - 13)]:
		var r := ColorRect.new()
		r.position = rv
		r.size = Vector2(5, 5)
		r.color = Color(0.91, 0.72, 0.30, 0.48)
		r.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(r)
	return p


func _attach_smooth_hover(ctrl: Control, hover_scale: float = 1.03) -> void:
	ctrl.mouse_entered.connect(func():
		_play_sfx("ui_hover")
		var tw := _make_tween()
		tw.tween_property(ctrl, "scale", Vector2(hover_scale, hover_scale), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	ctrl.mouse_exited.connect(func():
		var tw := _make_tween()
		tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)


func _create_metal_slider(min_v: float, max_v: float, step_v: float, default_v: float, pos: Vector2, sz: Vector2, accent: Color) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = default_v
	slider.position = pos
	slider.size = sz
	slider.focus_mode = FOCUS_NONE
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var track_bg := StyleBoxFlat.new()
	track_bg.bg_color = COL_INK
	track_bg.border_width_left = 2; track_bg.border_width_top = 2; track_bg.border_width_right = 2; track_bg.border_width_bottom = 2
	track_bg.border_color = COL_BORDER
	track_bg.content_margin_top = 5
	track_bg.content_margin_bottom = 5

	var fill_area := StyleBoxFlat.new()
	fill_area.bg_color = accent
	fill_area.content_margin_top = 5
	fill_area.content_margin_bottom = 5

	var fill_hl := fill_area.duplicate()
	fill_hl.bg_color = accent.lightened(0.16)

	slider.add_theme_stylebox_override("slider", track_bg)
	slider.add_theme_stylebox_override("grabber_area", fill_area)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl)

	var g_norm := _make_fader_cap_tex(Color(0.22, 0.23, 0.28, 1.0), accent)
	var g_hl := _make_fader_cap_tex(Color(0.32, 0.34, 0.40, 1.0), COL_PAPER)
	slider.add_theme_icon_override("grabber", g_norm)
	slider.add_theme_icon_override("grabber_highlight", g_hl)
	return slider


func _make_fader_cap_tex(body: Color, stripe: Color) -> ImageTexture:
	var img := Image.create(20, 26, false, Image.FORMAT_RGBA8)
	img.fill(COL_INK)
	for y in range(2, 24):
		for x in range(2, 18):
			var c := body
			if y <= 4:
				c = body.lightened(0.24)
			elif y >= 21:
				c = body.darkened(0.32)
			if x >= 8 and x <= 11:
				c = stripe
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _make_pill(text_val: String, pos: Vector2, sz: Vector2, bg_col: Color, txt_col: Color) -> Button:
	var btn := Button.new()
	btn.text = text_val
	btn.position = pos
	btn.size = sz
	btn.pivot_offset = sz * 0.5
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var st_n := StyleBoxFlat.new()
	st_n.bg_color = bg_col
	st_n.border_width_left = 2; st_n.border_width_top = 2; st_n.border_width_right = 2; st_n.border_width_bottom = 2
	st_n.border_color = COL_PAPER
	st_n.shadow_color = Color(0, 0, 0, 0.55)
	st_n.shadow_size = 4
	st_n.shadow_offset = Vector2(3, 3)
	var st_h := st_n.duplicate()
	st_h.bg_color = COL_PAPER
	st_h.border_color = COL_CRIMSON
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	_apply_font(btn, 16, txt_col)
	btn.add_theme_color_override("font_hover_color", COL_INK)
	btn.add_theme_color_override("font_pressed_color", COL_CRIMSON)
	_attach_smooth_hover(btn, 1.03)
	return btn


func _make_hardware_toggle(text_val: String, pos: Vector2, sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text_val
	btn.position = pos
	btn.size = sz
	btn.pivot_offset = sz * 0.5
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var st_n := StyleBoxFlat.new()
	st_n.bg_color = COL_PANEL_ELEV
	st_n.border_width_left = 2; st_n.border_width_top = 2; st_n.border_width_right = 2; st_n.border_width_bottom = 3
	st_n.border_color = COL_BORDER
	var st_h := st_n.duplicate()
	st_h.bg_color = Color(0.17, 0.18, 0.22, 1.0)
	st_h.border_color = COL_BRASS
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	_apply_font(btn, 16, Color(0.80, 0.80, 0.82))
	btn.add_theme_color_override("font_hover_color", COL_PAPER)
	btn.add_theme_color_override("font_pressed_color", COL_BRASS)
	_attach_smooth_hover(btn, 1.02)
	return btn


func _style_toggle_group(btns: Array[Button], active_idx: int) -> void:
	for i in range(btns.size()):
		var b: Button = btns[i]
		var st := b.get_theme_stylebox("normal") as StyleBoxFlat
		var st_h := b.get_theme_stylebox("hover") as StyleBoxFlat
		var active := (i == active_idx)
		if st:
			var target_bg := COL_CRIMSON if active else COL_PANEL_ELEV
			var target_bd := COL_PAPER if active else COL_BORDER
			var tw := _make_tween().set_parallel(true)
			tw.tween_property(st, "bg_color", target_bg, 0.18).set_trans(Tween.TRANS_SINE)
			tw.tween_property(st, "border_color", target_bd, 0.18).set_trans(Tween.TRANS_SINE)
		if st_h:
			st_h.bg_color = COL_CRIMSON.lightened(0.08) if active else Color(0.17, 0.18, 0.22, 1.0)
			st_h.border_color = COL_PAPER if active else COL_BRASS
		b.add_theme_color_override("font_color", COL_PAPER if active else Color(0.76, 0.76, 0.78))


# ============================================================
# INTERACTIVE FEEDBACK & SMOOTH CROSS-FADES
# ============================================================

func _set_danila_note(text_val: String) -> void:
	if not _danila_note_lbl or _danila_note_lbl.text == text_val:
		return
	if _danila_note_tw and _danila_note_tw.is_valid():
		_danila_note_tw.kill()
	_danila_note_lbl.text = text_val
	_danila_note_lbl.modulate.a = 0.0
	_danila_note_lbl.position.y = 60.0
	_danila_note_tw = _make_tween().set_parallel(true)
	_danila_note_tw.tween_property(_danila_note_lbl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	_danila_note_tw.tween_property(_danila_note_lbl, "position:y", 54.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _bounce_danila() -> void:
	if not _danila_btn:
		return
	if _danila_bounce_tw and _danila_bounce_tw.is_valid():
		_danila_bounce_tw.kill()
	_danila_btn.scale = Vector2(1.14, 0.91)
	_danila_bounce_tw = _make_tween()
	_danila_bounce_tw.tween_property(_danila_btn, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _bounce_johnny() -> void:
	if not _johnny_btn:
		return
	if _johnny_bounce_tw and _johnny_bounce_tw.is_valid():
		_johnny_bounce_tw.kill()
	_johnny_btn.scale = Vector2(1.13, 0.92)
	_johnny_bounce_tw = _make_tween()
	_johnny_bounce_tw.tween_property(_johnny_btn, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_danila_clicked() -> void:
	_play_sfx("radio_open" if _danila_poke_idx % 2 == 0 else "ui_click")
	_bounce_danila()
	if _oscilloscope:
		_oscilloscope.trigger_spike()
	_set_danila_note(DANILA_POKE_LINES[_danila_poke_idx % DANILA_POKE_LINES.size()])
	_danila_poke_idx += 1


func _on_johnny_clicked() -> void:
	_play_sfx("intro_typewriter")
	_bounce_johnny()
	_johnny_line_idx = (_johnny_line_idx + 1) % JOHNNY_MEGAPHONE_LINES.size()
	_run_preview_typing(true)


func _on_tape_reels_clicked() -> void:
	_play_sfx("intro_projector_click")
	if _tape_deck:
		_tape_deck.boost_speed = 11.0
	if _oscilloscope:
		_oscilloscope.trigger_spike()
	_bounce_danila()
	_set_danila_note("Эй, бобину не дёргай! Плёнка казённая — порвём, шеф с обоих три шкуры сдерёт.")


func _run_preview_typing(cycle_text: bool = false) -> void:
	if not _preview_lbl:
		return
	if cycle_text or _preview_lbl.text.is_empty():
		_preview_lbl.text = JOHNNY_MEGAPHONE_LINES[_johnny_line_idx % JOHNNY_MEGAPHONE_LINES.size()]
	if _preview_tween and _preview_tween.is_valid():
		_preview_tween.kill()
	var total := _preview_lbl.text.length()
	var spd := maxf(_text_speed_slider.value if _text_speed_slider else 35.0, 15.0)
	_preview_lbl.visible_characters = 0
	_is_typing_preview = true
	_preview_tween = _make_tween()
	_preview_tween.tween_property(_preview_lbl, "visible_characters", total, float(total) / spd)
	_preview_tween.tween_callback(func(): _is_typing_preview = false)


func _pulse_save_led(status_text: String = "АВТОЗАПИСЬ: ОБНОВЛЕНО", glow_col: Color = COL_PHOSPHOR) -> void:
	if not _led_dot or not _led_label:
		return
	if _led_tween and _led_tween.is_valid():
		_led_tween.kill()
	_led_dot.color = glow_col
	_led_label.text = status_text
	_led_label.add_theme_color_override("font_color", COL_PAPER)
	_led_tween = _make_tween()
	_led_tween.tween_interval(0.80)
	_led_tween.tween_property(_led_dot, "color", COL_PHOSPHOR_DIM, 0.45)
	_led_tween.tween_callback(func():
		_led_label.text = "АВТОЗАПИСЬ КОНФИГА: АКТИВНА"
		_led_label.add_theme_color_override("font_color", Color(0.75, 0.77, 0.75))
	)


func _update_volume_readout(config_key: String, v: float) -> void:
	if not _slider_val_labels.has(config_key):
		return
	var lbl: Label = _slider_val_labels[config_key]
	if v <= 0.005:
		lbl.text = "MUTE"
		lbl.add_theme_color_override("font_color", COL_CRIMSON)
	else:
		lbl.text = "%d%%" % int(round(v * 100.0))
		lbl.add_theme_color_override("font_color", COL_PAPER)


# ============================================================
# LOAD / SAVE / SIGNAL HANDLERS
# ============================================================

func _load_settings() -> void:
	_is_loading = true
	_config.load(SETTINGS_FILE)

	var saved_dev := str(_config.get_value("audio", "output_device", "Default"))
	_populate_audio_devices(saved_dev)

	var master_vol := float(_config.get_value("audio", "master_volume", 1.0))
	var music_vol := float(_config.get_value("audio", "music_volume", 0.85))
	var sfx_vol := float(_config.get_value("audio", "sfx_volume", 0.9))
	var ambience_vol := float(_config.get_value("audio", "ambience_volume", 0.8))

	_master_slider.value = master_vol
	_music_slider.value = music_vol
	_sfx_slider.value = sfx_vol
	_ambience_slider.value = ambience_vol
	_update_volume_readout("master_volume", master_vol)
	_update_volume_readout("music_volume", music_vol)
	_update_volume_readout("sfx_volume", sfx_vol)
	_update_volume_readout("ambience_volume", ambience_vol)

	var speed := float(_config.get_value("gameplay", "text_speed", 35.0))
	_text_speed_slider.value = speed
	_text_speed_val_lbl.text = "%d симв/с" % int(round(speed))

	_current_focus_mode = str(_config.get_value("gameplay", "speaker_focus_mode", "soft"))
	_refresh_focus_ui(false)

	_current_fullscreen = bool(_config.get_value("display", "fullscreen", false))
	_style_toggle_group(_fullscreen_btns, 1 if _current_fullscreen else 0)

	_current_locale = str(_config.get_value("localization", "current_locale", "ru"))
	_refresh_language_ui()

	_is_loading = false
	GameGlobal.apply_settings()


func _refresh_language_ui() -> void:
	var l_idx := 0
	var st_txt := "Основной архив"
	if _current_locale == "en":
		l_idx = 1
		st_txt = "English (WIP)"
	elif _current_locale == "pl":
		l_idx = 2
		st_txt = "Polski (WIP)"
	_style_toggle_group(_lang_btns, l_idx)
	if _lang_status_lbl:
		_lang_status_lbl.text = st_txt


func _refresh_focus_ui(animated: bool = true) -> void:
	for card in _focus_cards:
		var active: bool = (str(card["mode"]) == _current_focus_mode)
		var btn: Button = card["btn"]
		var st := btn.get_theme_stylebox("normal") as StyleBoxFlat
		var st_h := btn.get_theme_stylebox("hover") as StyleBoxFlat
		var stg_st: StyleBoxFlat = card["stage_style"]
		var title: Label = card["title"]
		var tag: Label = card["tag"]
		var target_y := float(card["base_y"]) - (5.0 if active else 0.0)
		var target_bg := Color(0.145, 0.062, 0.078, 1.0) if active else Color(0.088, 0.092, 0.118, 1.0)
		var target_h_bg := Color(0.185, 0.080, 0.098, 1.0) if active else Color(0.125, 0.130, 0.165, 1.0)
		var target_bd := COL_CRIMSON if active else COL_BORDER
		var target_stg_bd := COL_CRIMSON if active else COL_BORDER

		title.add_theme_color_override("font_color", COL_PAPER if active else Color(0.76, 0.76, 0.78))
		tag.add_theme_color_override("font_color", COL_BRASS if active else Color(0.68, 0.66, 0.62, 0.65))
		if st_h:
			st_h.bg_color = target_h_bg
			st_h.border_color = COL_CRIMSON if active else COL_BRASS

		if animated:
			var tw := _make_tween().set_parallel(true)
			tw.tween_property(btn, "position:y", target_y, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			if st:
				tw.tween_property(st, "bg_color", target_bg, 0.20).set_trans(Tween.TRANS_SINE)
				tw.tween_property(st, "border_color", target_bd, 0.20).set_trans(Tween.TRANS_SINE)
			if stg_st:
				tw.tween_property(stg_st, "border_color", target_stg_bd, 0.20).set_trans(Tween.TRANS_SINE)
		else:
			btn.position.y = target_y
			if st:
				st.bg_color = target_bg
				st.border_color = target_bd
			if stg_st:
				stg_st.border_color = target_stg_bd

	var new_hint := str(FOCUS_HINTS.get(_current_focus_mode, FOCUS_HINTS["soft"]))
	if animated and _focus_hint_lbl.text != new_hint:
		if _focus_hint_tw and _focus_hint_tw.is_valid():
			_focus_hint_tw.kill()
		_focus_hint_lbl.text = new_hint
		_focus_hint_lbl.modulate.a = 0.0
		_focus_hint_tw = _make_tween()
		_focus_hint_tw.tween_property(_focus_hint_lbl, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	else:
		_focus_hint_lbl.text = new_hint


func _on_audio_device_selected(idx: int) -> void:
	if _is_loading or idx < 0 or idx >= _device_ids.size():
		return
	var dev_id: String = _device_ids[idx]
	AudioServer.output_device = dev_id
	_config.set_value("audio", "output_device", dev_id)
	_save_settings()
	_play_sfx("radio_open")
	if _oscilloscope:
		_oscilloscope.trigger_spike()
	_bounce_danila()
	var nice_name := "системный вывод" if dev_id == "Default" else dev_id
	_set_danila_note("Переключил штекер на «%s». Слышишь щелчок? Значит, линия живая!" % nice_name)
	_pulse_save_led("ВЫВОД ЗВУКА ОБНОВЛЁН", COL_PHOSPHOR)


func _on_rescan_audio_devices() -> void:
	_play_sfx("ui_click")
	var current_dev := AudioServer.output_device
	_populate_audio_devices(current_dev)
	_bounce_danila()
	_set_danila_note("Просканировал выходы: найдено устройств — %d. Выбирай нужное." % _device_ids.size())
	_pulse_save_led("СПИСОК УСТРОЙСТВ ОБНОВЛЁН", COL_BRASS)


func _on_bus_volume_changed(value: float, bus_name: String, config_key: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.set_bus_volume_linear(bus_name, value)
	_config.set_value("audio", config_key, value)
	_save_settings()
	_pulse_save_led()

	if config_key == "master_volume":
		if value <= 0.005:
			_set_danila_note("Тишина как в подвале приюта. Подожди… это ты звук вырубил или у меня шнур вылетел?")
		elif value >= 0.94:
			_set_danila_note("Потише, ради всего святого! От такой громкости даже катушки дребезжат.")
		else:
			_set_danila_note("Общая шина на %d%%. Сигнал ровный, уши целы." % int(round(value * 100.0)))
	elif config_key == "music_volume":
		if value <= 0.005:
			_set_danila_note("Музыку снял. Остались только чистая тишина и нервное тиканье часов.")
		else:
			_set_danila_note("Фоновая плёнка на %d%% — под такой трек и шифровки идут бодрее." % int(round(value * 100.0)))
	elif config_key == "sfx_volume":
		_set_danila_note("Эффекты на %d%%. Затворы, рация и бумага читаются чётко." % int(round(value * 100.0)))
	elif config_key == "ambience_volume":
		_set_danila_note("Окружение на %d%%. Дождь и гул Варшавы выставлены по уровню." % int(round(value * 100.0)))


func _on_text_speed_changed(value: float) -> void:
	_config.set_value("gameplay", "text_speed", value)
	_save_settings()
	GameGlobal.text_speed = value
	GameGlobal.text_speed_changed.emit(value)
	_bounce_johnny()
	_run_preview_typing(false)
	_pulse_save_led()


func _set_speaker_focus(mode: String) -> void:
	_play_sfx("ui_click")
	_current_focus_mode = mode
	_refresh_focus_ui(true)
	_config.set_value("gameplay", "speaker_focus_mode", mode)
	_save_settings()
	GameGlobal.speaker_focus_mode = mode
	GameGlobal.speaker_focus_mode_changed.emit(mode)
	_pulse_save_led()


func _set_fullscreen(enabled: bool) -> void:
	_play_sfx("ui_click")
	_current_fullscreen = enabled
	_style_toggle_group(_fullscreen_btns, 1 if enabled else 0)
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_config.set_value("display", "fullscreen", enabled)
	_save_settings()
	_pulse_save_led()


func _set_language(locale: String) -> void:
	_play_sfx("ui_click")
	_current_locale = locale
	_refresh_language_ui()
	_config.set_value("localization", "current_locale", locale)
	_save_settings()
	GameGlobal.apply_settings()
	_pulse_save_led()


func _on_test_sfx_pressed() -> void:
	var pool := ["pistol_cock", "paper_rustle", "safe_unlock", "intro_shutter"]
	_play_sfx(pool[_sfx_test_idx % pool.size()])
	_sfx_test_idx += 1
	_pulse_test_led("sfx")
	if _oscilloscope:
		_oscilloscope.trigger_spike()
	_bounce_danila()
	_set_danila_note("Канал SFX прошёл чисто — без треска и перегруза.")


func _on_reset_defaults() -> void:
	_play_sfx("safe_unlock")
	_config.set_value("audio", "output_device", "Default")
	_config.set_value("audio", "master_volume", 1.0)
	_config.set_value("audio", "music_volume", 0.85)
	_config.set_value("audio", "sfx_volume", 0.9)
	_config.set_value("audio", "ambience_volume", 0.8)
	_config.set_value("gameplay", "text_speed", 35.0)
	_config.set_value("gameplay", "speaker_focus_mode", "soft")
	_config.set_value("display", "fullscreen", false)
	_config.set_value("localization", "current_locale", "ru")
	_save_settings()
	_load_settings()
	_run_preview_typing(false)
	_bounce_danila()
	_bounce_johnny()
	_set_danila_note("Сбросил все тумблеры и вывод звука на заводские метки. Работаем с чистого листа.")
	_pulse_save_led("СБРОШЕНО К СТАНДАРТУ", COL_BRASS)


func _save_settings() -> void:
	_config.save(SETTINGS_FILE)


func _on_back_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_play_sfx("ui_click")
	var tw := _make_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_SINE)
	if _left_group:
		tw.tween_property(_left_group, "position:x", -24.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _right_group:
		tw.tween_property(_right_group, "position:x", 24.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	back_requested.emit()
	queue_free()
