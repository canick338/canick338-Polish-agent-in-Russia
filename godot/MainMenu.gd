extends Control
## Persona 5 x Noir Detective Cut-Paper Main Menu
## Hand-crafted graphic collage with multi-layer mouse parallax, audio-reactive character aura,
## interactive ensemble cast, pinned evidence polaroids, live noir tape deck, rubber ink stamps,
## and classified surveillance Easter eggs.

signal start_game_requested
signal options_requested
signal exit_requested

const SETTINGS_SCENE := preload("res://SettingsMenu.tscn")
const COLLECTION_SCENE := preload("res://CollectionMenu.tscn")
const SAVE_LOAD_SCENE := preload("res://SaveLoadMenu.tscn")

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"
const BG_NOIR_WARSAW := "res://Assets/Textures/Menu/main_menu_noir_warsaw.jpg"
const BG_FALLBACK := "res://Backgrounds/WarsawStreetlocation.png"

# Palette: Muted-yet-vivid Detective Noir ("тускловато-яркий нуар")
const COL_INK := Color(0.045, 0.048, 0.062, 1.0)
const COL_CHARCOAL := Color(0.085, 0.090, 0.110, 1.0)
const COL_PAPER := Color(0.935, 0.895, 0.805, 1.0)
const COL_PAPER_AGED := Color(0.84, 0.79, 0.68, 1.0)
const COL_CRIMSON := Color(0.855, 0.125, 0.185, 1.0)
const COL_CRIMSON_DARK := Color(0.56, 0.07, 0.11, 1.0)
const COL_BRASS := Color(0.91, 0.72, 0.30, 1.0)
const COL_STEEL := Color(0.42, 0.60, 0.70, 1.0)

# ========================
# CUSTOM GLSL SHADERS (Razor-Sharp Vector/Print Aesthetics — Zero AI Slop)
# ========================

const SHADER_NOIR_BACKDROP := """
shader_type canvas_item;

uniform float bass_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;
uniform vec4 tint_accent : source_color = vec4(0.855, 0.125, 0.185, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Subtle print-paper grain (animated gently at film cadence ~12fps)
	float t_step = floor(time_sec * 12.0);
	float grain = (hash21(floor(UV * vec2(640.0, 360.0)) + t_step) - 0.5) * 0.045;

	// Gentle beat-reactive warm/accent rim warmth in highlights
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = tex.rgb + vec3(grain);
	col += tint_accent.rgb * (bass_pulse * 0.11 * smoothstep(0.25, 0.85, lum));
	col *= 1.0 + bass_pulse * 0.055;

	// Clean atmospheric vignette keeping right character stage crisp & luminous
	vec2 d = (UV - vec2(0.64, 0.50)) * vec2(1.15, 1.05);
	float vig = smoothstep(0.45, 1.15, length(d)) * 0.38;
	col *= (1.0 - vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), tex.a);
}
"""

const SHADER_HALFTONE_PANEL := """
shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.045, 0.048, 0.062, 1.0);
uniform vec4 dot_color : source_color = vec4(0.11, 0.115, 0.14, 1.0);
uniform float time_sec = 0.0;
uniform float bass_pulse : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 pos = FRAGCOORD.xy;
	// 32-degree rotated halftone print screen
	float cs = 0.848;
	float sn = 0.530;
	vec2 rot = vec2(pos.x * cs - pos.y * sn, pos.x * sn + pos.y * cs);
	vec2 cell = fract((rot + vec2(time_sec * 6.0, -time_sec * 4.0)) / 14.0) - 0.5;
	float dist = length(cell);
	float radius = 0.18 + 0.07 * bass_pulse;
	float dot_mask = 1.0 - smoothstep(radius - 0.04, radius + 0.04, dist);
	vec3 col = mix(base_color.rgb, dot_color.rgb, dot_mask * 0.85);
	COLOR = vec4(col, COLOR.a * base_color.a);
}
"""

const SHADER_GRAPHIC_SUNBURST := """
shader_type canvas_item;

uniform vec4 ray_color_a : source_color = vec4(0.855, 0.125, 0.185, 0.34);
uniform vec4 ray_color_b : source_color = vec4(0.935, 0.895, 0.805, 0.14);
uniform float time_sec = 0.0;
uniform float bass_pulse : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	// Crisp Persona-style rotating starburst rays
	float rays_a = sin(ang * 14.0 + time_sec * 0.32);
	float mask_a = smoothstep(0.12, 0.24, rays_a);

	float rays_b = sin(ang * 28.0 - time_sec * 0.18);
	float mask_b = smoothstep(0.58, 0.68, rays_b);

	// Soft radial falloff + subtle pulsing inner halo
	float radial = (1.0 - smoothstep(0.18, 0.96, r)) * smoothstep(0.02, 0.16, r);
	float halo = (1.0 - smoothstep(0.0, 0.62 + bass_pulse * 0.10, r)) * (0.28 + bass_pulse * 0.22);

	// Halftone print dots inside outer rays
	vec2 grid = fract(FRAGCOORD.xy / 9.0) - 0.5;
	float ht = 1.0 - smoothstep(0.20, 0.28, length(grid));
	float ht_fade = mix(1.0, 0.72 + 0.28 * ht, smoothstep(0.30, 0.82, r));

	vec4 col = vec4(0.0);
	col.rgb += ray_color_a.rgb * (mask_a * ray_color_a.a + halo);
	col.rgb += ray_color_b.rgb * (mask_b * ray_color_b.a);
	float alpha = clamp((mask_a * ray_color_a.a + mask_b * ray_color_b.a + halo) * radial * ht_fade, 0.0, 0.88);
	COLOR = vec4(col.rgb / max(alpha, 0.001) * alpha, alpha);
}
"""

const SHADER_SILHOUETTE_CUTOUT := """
shader_type canvas_item;

uniform vec4 fill_color : source_color = vec4(0.855, 0.125, 0.185, 0.95);
uniform float stripe_mix : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float mask = smoothstep(0.18, 0.48, tex.a);
	vec3 col = fill_color.rgb;
	if (stripe_mix > 0.01) {
		float diag = sin((FRAGCOORD.x + FRAGCOORD.y - time_sec * 22.0) * 0.55);
		float s = smoothstep(0.0, 0.25, diag);
		col = mix(col * 0.58, col * 1.15, mix(1.0, s, stripe_mix));
	}
	COLOR = vec4(col, mask * fill_color.a);
}
"""

# ========================
# INTERACTIVE CONTENT DATA
# ========================

const JUKEBOX_TRACKS := [
	{"label": "MENU THEME", "path": "res://Assets/Audio/Music/Menu/menu.ogg", "db": -14.0},
	{"label": "DETECTIVE PULSE", "path": "res://Assets/Audio/Music/Scenes/intro_detective_pulse.ogg", "db": -15.5},
	{"label": "SPY GROOVE", "path": "res://Assets/Audio/Music/Scenes/spy_groove.ogg", "db": -14.5},
	{"label": "WARSAW NOIR", "path": "res://Assets/Audio/Music/Scenes/warsaw_noir.ogg", "db": -14.0},
	{"label": "TARANTELLA", "path": "res://Assets/Audio/Music/Scenes/italian_tarantella.ogg", "db": -15.0},
]

const STAMP_POOL := [
	{"text": "СОВЕРШЕННО СЕКРЕТНО", "color": Color(0.85, 0.13, 0.18, 0.84)},
	{"text": "БЮДЖЕТ: 0 ЗЛОТЫХ", "color": Color(0.84, 0.56, 0.12, 0.86)},
	{"text": "ОСОБО ОПАСЕН", "color": Color(0.86, 0.11, 0.16, 0.86)},
	{"text": "ДЕЛО № 000", "color": Color(0.78, 0.16, 0.22, 0.84)},
	{"text": "ЛЮБИТЕЛЬ ЧАЯ", "color": Color(0.82, 0.26, 0.14, 0.84)},
	{"text": "НЕ ЖЕНАТ", "color": Color(0.88, 0.10, 0.15, 0.88)},
]

const POLAROID_DATA := [
	{
		"title": "ПРИЮТ СВ. ЛАВРЕНТИЯ",
		"code": "АРХИВ // 15 ЛЕТ НАЗАД",
		"tex": "res://Assets/Textures/Intro/intro_02_origin.jpg",
		"note": "Подброшен в картонной коробке без документов. Выработался иммунитет к холоду, пустому холодильнику и пафосным речам.",
		"pos": Vector2(724, 28),
		"rot": -6.5
	},
	{
		"title": "УЛИКИ // ВАРШАВА",
		"code": "ВЕЩДОК № 04-Б",
		"tex": "res://Assets/Textures/Intro/intro_03_evidence.jpg",
		"note": "Поддельный паспорт, билет в один конец и помятая брошюра разведки. Ни одного отпечатка пальцев.",
		"pos": Vector2(1688, 126),
		"rot": 5.8
	},
	{
		"title": "БУНКЕР // УРОВЕНЬ -4",
		"code": "ДОПУСК ОСОБОЙ ВАЖНОСТИ",
		"tex": "res://danilassets/location/PolishSecretOffice/cg_chief_smoke_portraits.jpg",
		"note": "Командир операции верит в гантели, кебаб и величие Польши. Главная цель — таинственный бизнесмен Карл Обломов.",
		"pos": Vector2(1704, 316),
		"rot": -4.6
	},
]

const CENSOR_ALERTS := [
	"[ КАМЕРА № 04 ]  ЛИЧНОСТЬ ФИГУРАНТА СКРЫТА ПО ПРИКАЗУ ШТАБА.",
	"[ ДОСЬЕ № 000 ]  ПРЕДУПРЕЖДЕНИЕ: КЕБАБ КЛАССИФИЦИРОВАН КАК СПЕЦСРЕДСТВО.",
	"[ ПРОСЛУШКА ]   ЗАФИКСИРОВАНА ПОПЫТКА НЕСАНКЦИОНИРОВАННОГО ДОСТУПА.",
	"[ АРХИВ WAWA ]   СЛЕЖКА ЗА ИГРОКОМ АКТИВИРОВАНА. ПРИЯТНОЙ ИГРЫ.",
]

# ========================
# STATE & NODE REFERENCES
# ========================

var _font_bold: Font = null
var _pulse_active: bool = false
var _intro_done: bool = false
var _is_exiting_menu: bool = false
var _elapsed: float = 0.0
var _smoothed_bass: float = 0.0
var _smoothed_mids: float = 0.0
var _mouse_norm: Vector2 = Vector2.ZERO
var _mouse_smooth: Vector2 = Vector2.ZERO
var _screen_shake: float = 0.0

# Visual layers (for multi-depth parallax)
var _root_shake: Control
var _backdrop_layer: Control
var _bg_rect: TextureRect
var _bg_mat: ShaderMaterial
var _watermark_lbl: Label
var _board_layer: Control
var _polaroids_layer: Control
var _stage_layer: Control
var _sunburst_rect: ColorRect
var _sunburst_mat: ShaderMaterial
var _sidebar_layer: Control
var _sidebar_mat: ShaderMaterial
var _stamp_layer: Control
var _ui_layer: Control
var _widgets_layer: Control
var _particles_layer: Control
var _lightbox_layer: Control
var _censor_bar: ColorRect
var _censor_banner: PanelContainer
var _censor_banner_lbl: Label

# Interactive menu buttons (Persona strips)
var _menu_rows: Array[Dictionary] = []
var _menu_container: Control
var _active_submenus: int = 0
var _title_root: Control
var _rec_dot: ColorRect
var _rec_badge_btn: Button
var _censor_clicks: int = 0

# Ensemble Cast State
var _cast_defs: Array[Dictionary] = []
var _cast_nodes: Array[Dictionary] = []
var _focused_idx: int = 0
var _danila_officer_mode: bool = false
var _aura_outer_tex: TextureRect
var _aura_outer_mat: ShaderMaterial
var _aura_inner_tex: TextureRect
var _aura_inner_mat: ShaderMaterial
var _dossier_card: PanelContainer
var _dossier_name_lbl: Label
var _dossier_role_lbl: Label
var _dossier_quote_lbl: Label
var _roster_tabs: Array[Button] = []
var _outfit_btn: Button
var _current_aura_a: Color = COL_CRIMSON
var _current_aura_b: Color = COL_PAPER

# Jukebox Widget State
var _jukebox_idx: int = 0
var _jukebox_muted: bool = false
var _jukebox_title_lbl: Label
var _jukebox_mute_btn: Button
var _eq_bars: Array[ColorRect] = []
var _reel_lbl: Label

# Stamps & Particles State
var _placed_stamps: Array[Control] = []
var _stamp_idx: int = 0
var _clear_stamps_btn: Button
var _ash_particles: Array[Dictionary] = []

# Polaroid Inspection State
var _polaroid_cards: Array[Control] = []
var _lightbox_tex: TextureRect
var _lightbox_title: Label
var _lightbox_code: Label
var _lightbox_note: Label


func _ready() -> void:
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_init_cast_definitions()
	_build_scene()
	_connect_exit_overlay()

	# Start music right away on open so entrance & equalizer come alive immediately!
	_start_menu_music()
	_run_persona_entrance()


func _exit_tree() -> void:
	if _is_exiting_menu and has_node("/root/AudioManager"):
		AudioManager.stop_bgm(0.25)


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


func _play_sfx(event_name: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event(event_name)


# ============================================================
# CAST DEFINITIONS (4 Playable/Clickable Noir Stars)
# ============================================================

func _init_cast_definitions() -> void:
	_cast_defs = [
		{
			"id": "danila",
			"name": "ДАНИЛА КОВАЛЬСКИЙ",
			"tab": "01 ДАНИЛА",
			"role": "ПОЗЫВНОЙ: АГЕНТ НОЛЬ  //  ПРИЮТ СВ. ЛАВРЕНТИЯ",
			"aura_a": COL_CRIMSON,
			"aura_b": COL_PAPER,
			"flip_h": false,
			"hero_pos": Vector2(970, 138),
			"hero_size": Vector2(620, 1020),
			"flank_pos": Vector2(685, 265),
			"flank_size": Vector2(500, 890),
			"eye_y_ratio": 0.25,
			"casual_textures": [
				"res://Characters/Danila/danila_casual_smirk.png",
				"res://Characters/Danila/danila_casual_serious.png",
				"res://Characters/Danila/danila_casual_skeptic.png",
				"res://Characters/Danila/danila_casual_determined.png",
				"res://Characters/Danila/danila_casual_facepalm.png",
			],
			"officer_textures": [
				"res://Characters/Danila/danila_serious.png",
				"res://Characters/Danila/malicioussmile.png",
				"res://Characters/Danila/danila_salutes.png",
				"res://Characters/danilastay.png",
				"res://Characters/Danila/danila_thinking.png",
			],
			"quotes": [
				"«Счета за коммуналку в Варшаве пугают сильнее любого допроса.»",
				"«Просроченный кебаб в кармане — не обед, а тактический резерв.»",
				"«Позывной Агент Ноль. Бюджет операции полностью соответствует.»",
				"«Не тыкай в оперативника на задании — прикрытие слетит.»",
				"«Из картонной коробки прямо в польскую разведку. Карьерный рост.»",
			],
		},
		{
			"id": "chief",
			"name": "ГЕНЕРАЛ ДЖОННИ",
			"tab": "02 ДЖОННИ",
			"locked_tab": "02 ???",
			"unlock_hint": "Встретьте персонажа в Академии Польской Разведки — и он появится в меню.",
			"role": "ГЛАВА ПОЛЬСКОЙ РАЗВЕДКИ  //  УРОВЕНЬ -4",
			"aura_a": COL_BRASS,
			"aura_b": COL_CRIMSON,
			"flip_h": false,
			"hero_pos": Vector2(960, 132),
			"hero_size": Vector2(640, 1025),
			"flank_pos": Vector2(684, 265),
			"flank_size": Vector2(505, 890),
			"eye_y_ratio": 0.24,
			"textures": [
				"res://danilassets/characters/Polishcompany/PolishGeneral/chief_pointing_smile.png",
				"res://danilassets/characters/Polishcompany/PolishGeneral/chief_smile.png",
				"res://danilassets/characters/Polishcompany/PolishGeneral/chief_crazy_pointing.png",
				"res://danilassets/characters/Polishcompany/PolishGeneral/chief_neutral.png",
				"res://danilassets/characters/Polishcompany/PolishGeneral/chief_shouting.png",
			],
			"quotes": [
				"«ОТСТАВИТЬ ТЫКАТЬ В ГЕНЕРАЛА! ПЯТЬДЕСЯТ ОТЖИМАНИЙ УПОРОМ ЛЁЖА!»",
				"«Весь бюджет разведки ушёл на лак для пуговиц — и оно того стоило!»",
				"«Увидишь любителя элитного чёрного чая — докладывай немедленно!»",
				"«Академия делает из сирот машины выживания. Гантели прилагаются!»",
				"«У нас лучшая конспирация в Европе: один курсант притворяется батареей!»",
			],
		},
		{
			"id": "boss",
			"name": "БОСС ЗАВОДА",
			"tab": "03 БОСС",
			"locked_tab": "03 ???",
			"unlock_hint": "Устройтесь на Фасовочный Завод Обломова — и фигурант появится в меню.",
			"role": "ФИГУРАНТ «ОБЪЕКТ Б»  //  ПРОМЗОНА ВАРШАВЫ",
			"aura_a": COL_STEEL,
			"aura_b": COL_CRIMSON,
			"flip_h": true,
			"hero_pos": Vector2(975, 142),
			"hero_size": Vector2(610, 1015),
			"flank_pos": Vector2(1290, 270),
			"flank_size": Vector2(490, 880),
			"eye_y_ratio": 0.23,
			"textures": [
				"res://Characters/boss_of_factory/boss_of_factory.png",
				"res://Characters/boss_of_factory/boss_of_factory_suspicious.png",
				"res://Characters/boss_of_factory/boss_of_factory_happy.png",
				"res://Characters/boss_of_factory/boss_of_factory_angry.png",
			],
			"quotes": [
				"«Сверхурочные не оплачиваются. Любопытство — тем более.»",
				"«Клубничный джем — тонкий бизнес. Не суй нос в закрытые ящики.»",
				"«Интересный взгляд для обычного грузчика. Зайди в мой кабинет.»",
				"«Запах пороха в цеху? Тебе показалось, парень. Фасуй банки.»",
			],
		},
		{
			"id": "mario",
			"name": "ШЕФ МАРИО",
			"tab": "04 МАРИО",
			"locked_tab": "04 ???",
			"unlock_hint": "Загляните в пиццерию «У Марио» в Варшаве — и шеф появится в меню.",
			"role": "ИТАЛЬЯНСКИЙ КВАРТАЛ  //  ПЕЧЬ НЕ ГАСНЕТ",
			"aura_a": Color(0.90, 0.36, 0.22, 1.0),
			"aura_b": COL_BRASS,
			"flip_h": true,
			"hero_pos": Vector2(965, 148),
			"hero_size": Vector2(630, 1010),
			"flank_pos": Vector2(1475, 345),
			"flank_size": Vector2(405, 810),
			"eye_y_ratio": 0.30,
			"textures": [
				"res://danilassets/characters/Mario/povar_happy.png",
				"res://danilassets/characters/Mario/povar_tells.png",
				"res://danilassets/characters/Mario/povar_angry.png",
				"res://danilassets/characters/Mario/povar_surprise_shock.png",
				"res://danilassets/characters/Mario/povar_neutral.png",
			],
			"quotes": [
				"«МАММА МИА! Не мешай маэстро — тесто для пиццы не ждёт!»",
				"«Все думают, что я маньяк с ножом... А это просто томатный соус!»",
				"«Работай честно, и Марио накормит тебя лучшей Маргаритой в Варшаве!»",
				"«Кебаб в кармане?! СВЯТОТАТСТВО НА МОЕЙ КУХНЕ!»",
			],
		},
	]


# ============================================================
# SCENE CONSTRUCTION (Clean Multi-Layer Graphic Collage)
# ============================================================

func _build_scene() -> void:
	var vp := _get_vp()

	# Root container for subtle screen-shake impacts (IGNORE so sibling/child clicks route cleanly!)
	_root_shake = Control.new()
	_root_shake.name = "RootShake"
	_root_shake.set_anchors_preset(PRESET_FULL_RECT)
	_root_shake.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_root_shake)
	move_child(_root_shake, 0)

	# 1. Layer 0: Parallax Noir Warsaw Graphic Backdrop + Scrolling Background Typography
	_build_backdrop_layer(vp)

	# 2. Layer 1: Crime-Board Red Investigation Yarn (behind characters)
	_build_board_layer(vp)

	# 3. Layer 2: Persona Graphic Sunburst + 4-Character Ensemble + Silhouette Cutout Aura
	_build_stage_layer(vp)

	# 3.2. Layer 2.5: Pinned Clickable Polaroids (above flank edges so clicks NEVER get blocked!)
	_build_polaroids_layer(vp)

	# 4. Layer 3: Persona 5 Jagged Cut-Paper Left Sidebar (Cream + Crimson + Halftone Noir Ink)
	_build_sidebar_layer(vp)

	# 5. Layer 3.5: Floating Paper Ash & Crimson Embers (behind UI text, over background)
	_build_particles_layer(vp)

	# 6. Layer 4: Persistent Slammed Rubber Ink Stamps Layer (user clicks "[ ШТАМП ]"!)
	_stamp_layer = Control.new()
	_stamp_layer.name = "StampLayer"
	_stamp_layer.set_anchors_preset(PRESET_FULL_RECT)
	_stamp_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_stamp_layer)

	# 7. Layer 5: Ransom-Note Cut-Paper Title + 5 Persona Menu Strips + Bottom Stamp Controls
	_build_menu_ui_layer(vp)

	# 8. Layer 6: Right-Side Interactive Widgets (Noir Tape Deck Jukebox + Character Tabs & Dossier Card)
	_build_widgets_layer(vp)

	# 9. Layer 7: Surveillance Censored Eye-Bar Flash & Polaroid Inspection Lightbox
	_build_overlays_layer(vp)

	# Apply initial hero focus (Danila front & center!)
	_select_character(0, false)


func _build_backdrop_layer(vp: Vector2) -> void:
	_backdrop_layer = Control.new()
	_backdrop_layer.name = "BackdropLayer"
	_backdrop_layer.set_anchors_preset(PRESET_FULL_RECT)
	_backdrop_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_backdrop_layer)

	_bg_rect = TextureRect.new()
	_bg_rect.position = Vector2(-60, -35)
	_bg_rect.size = vp + Vector2(120, 70)
	_bg_rect.pivot_offset = _bg_rect.size * 0.5
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(BG_NOIR_WARSAW):
		_bg_rect.texture = load(BG_NOIR_WARSAW)
	elif ResourceLoader.exists(BG_FALLBACK):
		_bg_rect.texture = load(BG_FALLBACK)

	var sh := Shader.new()
	sh.code = SHADER_NOIR_BACKDROP
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = sh
	_bg_rect.material = _bg_mat
	_backdrop_layer.add_child(_bg_rect)

	# Bold diagonal Persona-style kinetic background watermark text
	_watermark_lbl = Label.new()
	_watermark_lbl.text = "ДЕЛО № 000  //  ВАРШАВА  //  АГЕНТ НОЛЬ  //  СОВЕРШЕННО СЕКРЕТНО  //  ДЕЛО № 000  //  ВАРШАВА"
	_watermark_lbl.position = Vector2(560, 120)
	_watermark_lbl.rotation_degrees = -9.5
	_watermark_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_watermark_lbl, 88, Color(0.95, 0.90, 0.78, 0.065))
	_backdrop_layer.add_child(_watermark_lbl)


func _build_board_layer(_vp: Vector2) -> void:
	_board_layer = Control.new()
	_board_layer.name = "BoardLayer"
	_board_layer.set_anchors_preset(PRESET_FULL_RECT)
	_board_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_board_layer)

	# Red investigation yarn lines connecting the 3 polaroids across the noir sky!
	var yarn := Line2D.new()
	yarn.width = 2.5
	yarn.default_color = Color(0.86, 0.14, 0.20, 0.72)
	yarn.antialiased = true
	yarn.add_point(Vector2(665, 180))
	yarn.add_point(Vector2(826, 48))
	yarn.add_point(Vector2(1790, 144))
	yarn.add_point(Vector2(1796, 354))
	yarn.add_point(Vector2(1590, 740))
	_board_layer.add_child(yarn)

	var yarn2 := Line2D.new()
	yarn2.width = 1.8
	yarn2.default_color = Color(0.92, 0.74, 0.32, 0.45)
	yarn2.antialiased = true
	yarn2.add_point(Vector2(826, 48))
	yarn2.add_point(Vector2(1285, 290))
	yarn2.add_point(Vector2(1796, 354))
	_board_layer.add_child(yarn2)


func _build_polaroids_layer(_vp: Vector2) -> void:
	_polaroids_layer = Control.new()
	_polaroids_layer.name = "PolaroidsLayer"
	_polaroids_layer.set_anchors_preset(PRESET_FULL_RECT)
	_polaroids_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_polaroids_layer)

	for i in range(POLAROID_DATA.size()):
		var pdata: Dictionary = POLAROID_DATA[i]
		var card := _create_polaroid_card(i, pdata)
		_polaroids_layer.add_child(card)
		_polaroid_cards.append(card)


func _create_polaroid_card(idx: int, pdata: Dictionary) -> Control:
	var wrapper := Control.new()
	wrapper.position = pdata["pos"]
	wrapper.size = Vector2(216, 184)
	wrapper.pivot_offset = wrapper.size * 0.5
	wrapper.rotation_degrees = float(pdata["rot"])
	wrapper.mouse_filter = MOUSE_FILTER_IGNORE

	# Hard graphic drop shadow (offset charcoal cutout)
	var shadow := ColorRect.new()
	shadow.position = Vector2(8, 10)
	shadow.size = wrapper.size
	shadow.color = Color(0.02, 0.02, 0.03, 0.78)
	shadow.mouse_filter = MOUSE_FILTER_IGNORE
	wrapper.add_child(shadow)

	# Aged cream photo paper frame
	var frame := Panel.new()
	frame.size = wrapper.size
	var fst := StyleBoxFlat.new()
	fst.bg_color = COL_PAPER
	fst.border_width_left = 2; fst.border_width_top = 2; fst.border_width_right = 2; fst.border_width_bottom = 2
	fst.border_color = Color(0.14, 0.13, 0.12, 0.85)
	frame.add_theme_stylebox_override("panel", fst)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	wrapper.add_child(frame)

	# Photo artwork inside polaroid
	var tex_rect := TextureRect.new()
	tex_rect.position = Vector2(10, 10)
	tex_rect.size = Vector2(196, 128)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(str(pdata["tex"])):
		tex_rect.texture = load(str(pdata["tex"]))
	wrapper.add_child(tex_rect)

	# Bottom caption handwritten/stamped on polaroid margin
	var cap := Label.new()
	cap.text = str(pdata["title"])
	cap.position = Vector2(10, 145)
	cap.size = Vector2(196, 28)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(cap, 13, COL_INK)
	wrapper.add_child(cap)

	# Subtle translucent masking tape strip across top-left corner
	var tape := ColorRect.new()
	tape.position = Vector2(-12, 8)
	tape.size = Vector2(54, 15)
	tape.rotation_degrees = -28.0
	tape.color = Color(0.95, 0.89, 0.70, 0.52)
	tape.mouse_filter = MOUSE_FILTER_IGNORE
	wrapper.add_child(tape)

	# Crimson pushpin at top-center
	var pin := Panel.new()
	pin.position = Vector2(wrapper.size.x * 0.5 - 8, 2)
	pin.size = Vector2(16, 16)
	var pst := StyleBoxFlat.new()
	pst.bg_color = COL_CRIMSON
	pst.border_width_left = 2; pst.border_width_top = 2; pst.border_width_right = 2; pst.border_width_bottom = 2
	pst.border_color = COL_PAPER
	pst.corner_radius_top_left = 8; pst.corner_radius_top_right = 8
	pst.corner_radius_bottom_left = 8; pst.corner_radius_bottom_right = 8
	pin.add_theme_stylebox_override("panel", pst)
	pin.mouse_filter = MOUSE_FILTER_IGNORE
	wrapper.add_child(pin)

	# Invisible click button covering the polaroid
	var btn := Button.new()
	btn.set_anchors_preset(PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	wrapper.add_child(btn)

	var base_rot := float(pdata["rot"])
	btn.mouse_entered.connect(func():
		_play_sfx("ui_hover")
		fst.border_color = COL_CRIMSON
		var tw := create_tween().set_parallel(true)
		tw.tween_property(wrapper, "scale", Vector2(1.09, 1.09), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(wrapper, "rotation_degrees", base_rot * 0.3, 0.16).set_trans(Tween.TRANS_CUBIC)
	)
	btn.mouse_exited.connect(func():
		fst.border_color = Color(0.14, 0.13, 0.12, 0.85)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(wrapper, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(wrapper, "rotation_degrees", base_rot, 0.16).set_trans(Tween.TRANS_SINE)
	)
	btn.pressed.connect(func(): _open_polaroid_lightbox(idx))

	return wrapper


func _build_stage_layer(_vp: Vector2) -> void:
	_stage_layer = Control.new()
	_stage_layer.name = "StageLayer"
	_stage_layer.set_anchors_preset(PRESET_FULL_RECT)
	_stage_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_stage_layer)

	# Rotating Persona Graphic Sunburst AURA centered right behind the Hero!
	_sunburst_rect = ColorRect.new()
	_sunburst_rect.position = Vector2(755, 10)
	_sunburst_rect.size = Vector2(1060, 1060)
	_sunburst_rect.pivot_offset = _sunburst_rect.size * 0.5
	_sunburst_rect.mouse_filter = MOUSE_FILTER_IGNORE
	var s_sh := Shader.new()
	s_sh.code = SHADER_GRAPHIC_SUNBURST
	_sunburst_mat = ShaderMaterial.new()
	_sunburst_mat.shader = s_sh
	_sunburst_rect.material = _sunburst_mat
	_stage_layer.add_child(_sunburst_rect)

	# 2-Layer Cut-Paper Silhouette AURA directly behind the focused hero!
	_aura_outer_tex = TextureRect.new()
	_aura_outer_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aura_outer_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aura_outer_tex.mouse_filter = MOUSE_FILTER_IGNORE
	var ao_sh := Shader.new()
	ao_sh.code = SHADER_SILHOUETTE_CUTOUT
	_aura_outer_mat = ShaderMaterial.new()
	_aura_outer_mat.shader = ao_sh
	_aura_outer_mat.set_shader_parameter("fill_color", Color(COL_CRIMSON.r, COL_CRIMSON.g, COL_CRIMSON.b, 0.92))
	_aura_outer_mat.set_shader_parameter("stripe_mix", 0.72)
	_aura_outer_tex.material = _aura_outer_mat
	_stage_layer.add_child(_aura_outer_tex)

	_aura_inner_tex = TextureRect.new()
	_aura_inner_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aura_inner_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aura_inner_tex.mouse_filter = MOUSE_FILTER_IGNORE
	var ai_sh := Shader.new()
	ai_sh.code = SHADER_SILHOUETTE_CUTOUT
	_aura_inner_mat = ShaderMaterial.new()
	_aura_inner_mat.shader = ai_sh
	_aura_inner_mat.set_shader_parameter("fill_color", Color(COL_PAPER.r, COL_PAPER.g, COL_PAPER.b, 0.96))
	_aura_inner_mat.set_shader_parameter("stripe_mix", 0.0)
	_aura_inner_tex.material = _aura_inner_mat
	_stage_layer.add_child(_aura_inner_tex)

	# Instantiate all 4 ensemble characters!
	for i in range(_cast_defs.size()):
		var cdef: Dictionary = _cast_defs[i]
		var holder := Control.new()
		holder.position = cdef["flank_pos"]
		holder.size = cdef["flank_size"]
		holder.pivot_offset = Vector2(holder.size.x * 0.5, holder.size.y * 0.82)
		holder.mouse_filter = MOUSE_FILTER_IGNORE
		_stage_layer.add_child(holder)

		var tex_rect := TextureRect.new()
		tex_rect.set_anchors_preset(PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.flip_h = bool(cdef["flip_h"])
		tex_rect.mouse_filter = MOUSE_FILTER_IGNORE
		holder.add_child(tex_rect)

		# Clickable character body hitbox (centered 64% width so flanking characters don't steal each other's clicks)
		var hit_btn := Button.new()
		hit_btn.anchor_left = 0.18
		hit_btn.anchor_right = 0.82
		hit_btn.anchor_top = 0.06
		hit_btn.anchor_bottom = 0.96
		hit_btn.flat = true
		hit_btn.focus_mode = FOCUS_NONE
		hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		hit_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		hit_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		holder.add_child(hit_btn)

		var entry := {
			"idx": i,
			"holder": holder,
			"tex_rect": tex_rect,
			"hit_btn": hit_btn,
			"expr_idx": 0,
			"quote_idx": 0,
			"base_pos": cdef["flank_pos"],
			"hovering": false,
		}
		_cast_nodes.append(entry)
		_apply_cast_texture(i, 0)

		hit_btn.mouse_entered.connect(func():
			entry["hovering"] = true
			if _focused_idx != i:
				_play_sfx("ui_hover")
				var tw := create_tween()
				tw.tween_property(holder, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_SINE)
		)
		hit_btn.mouse_exited.connect(func():
			entry["hovering"] = false
			if _focused_idx != i:
				var tw := create_tween()
				tw.tween_property(holder, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
		)
		hit_btn.pressed.connect(func(): _on_character_clicked(i))


func _build_sidebar_layer(_vp: Vector2) -> void:
	_sidebar_layer = Control.new()
	_sidebar_layer.name = "SidebarLayer"
	_sidebar_layer.set_anchors_preset(PRESET_FULL_RECT)
	_sidebar_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_sidebar_layer)

	# Persona 5 x Cut-Paper Jagged Lightning Split along the left side (0..~710px)
	var base_edge: Array[Vector2] = [
		Vector2(690, -20),
		Vector2(628, 175),
		Vector2(676, 205),
		Vector2(578, 480),
		Vector2(636, 512),
		Vector2(548, 810),
		Vector2(612, 845),
		Vector2(550, 1110),
	]

	# Layer 1: Aged Newsprint Torn-Paper Outer Strip (+20px right)
	var paper_poly := Polygon2D.new()
	var pts_paper := PackedVector2Array([Vector2(-60, -20)])
	for pt in base_edge:
		pts_paper.append(pt + Vector2(24, 0))
	pts_paper.append(Vector2(-60, 1110))
	paper_poly.polygon = pts_paper
	paper_poly.color = COL_PAPER
	_sidebar_layer.add_child(paper_poly)

	# Layer 2: Vivid Crimson Slash Blade (+11px right)
	var red_poly := Polygon2D.new()
	var pts_red := PackedVector2Array([Vector2(-60, -20)])
	for pt in base_edge:
		pts_red.append(pt + Vector2(12, 0))
	pts_red.append(Vector2(-60, 1110))
	red_poly.polygon = pts_red
	red_poly.color = COL_CRIMSON
	_sidebar_layer.add_child(red_poly)

	# Layer 3: Main Matte Noir Charcoal Halftone Panel
	var ink_poly := Polygon2D.new()
	var pts_ink := PackedVector2Array([Vector2(-60, -20)])
	for pt in base_edge:
		pts_ink.append(pt)
	pts_ink.append(Vector2(-60, 1110))
	ink_poly.polygon = pts_ink
	ink_poly.color = Color.WHITE
	var h_sh := Shader.new()
	h_sh.code = SHADER_HALFTONE_PANEL
	_sidebar_mat = ShaderMaterial.new()
	_sidebar_mat.shader = h_sh
	ink_poly.material = _sidebar_mat
	_sidebar_layer.add_child(ink_poly)

	# Decorative sharp brass diagonal accent pin-stripe inside the sidebar
	var accent_line := Line2D.new()
	accent_line.width = 2.0
	accent_line.default_color = Color(COL_BRASS.r, COL_BRASS.g, COL_BRASS.b, 0.35)
	accent_line.antialiased = true
	for pt in base_edge:
		accent_line.add_point(pt - Vector2(18, 0))
	_sidebar_layer.add_child(accent_line)


func _build_particles_layer(vp: Vector2) -> void:
	_particles_layer = Control.new()
	_particles_layer.name = "ParticlesLayer"
	_particles_layer.set_anchors_preset(PRESET_FULL_RECT)
	_particles_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_particles_layer)

	# Stylish drifting torn-paper embers, noir ash specks & tiny crimson shards (NO RGB rainbow snow!)
	for i in range(28):
		var shard := ColorRect.new()
		var w := randf_range(3.0, 9.0)
		var h := randf_range(2.0, 5.0)
		shard.size = Vector2(w, h)
		shard.pivot_offset = shard.size * 0.5
		shard.position = Vector2(randf_range(0.0, vp.x), randf_range(0.0, vp.y))
		shard.rotation_degrees = randf_range(0.0, 360.0)
		shard.mouse_filter = MOUSE_FILTER_IGNORE
		var roll := randf()
		var col := COL_PAPER if roll < 0.52 else (COL_CRIMSON if roll < 0.80 else COL_BRASS)
		col.a = randf_range(0.18, 0.58)
		shard.color = col
		_particles_layer.add_child(shard)
		_ash_particles.append({
			"node": shard,
			"vx": randf_range(-24.0, -8.0),
			"vy": randf_range(-42.0, -14.0),
			"vr": randf_range(-70.0, 70.0),
			"base_a": col.a,
		})


func _build_menu_ui_layer(_vp: Vector2) -> void:
	_ui_layer = Control.new()
	_ui_layer.name = "MenuUILayer"
	_ui_layer.set_anchors_preset(PRESET_FULL_RECT)
	_ui_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_ui_layer)

	# 1. Top-Left Blinking Surveillance Archive Badge (Clickable Easter Egg!)
	var rec_wrap := Control.new()
	rec_wrap.position = Vector2(44, 28)
	rec_wrap.size = Vector2(460, 34)
	rec_wrap.mouse_filter = MOUSE_FILTER_IGNORE
	_ui_layer.add_child(rec_wrap)

	_rec_dot = ColorRect.new()
	_rec_dot.position = Vector2(0, 10)
	_rec_dot.size = Vector2(12, 12)
	_rec_dot.color = COL_CRIMSON
	_rec_dot.mouse_filter = MOUSE_FILTER_IGNORE
	rec_wrap.add_child(_rec_dot)

	_rec_badge_btn = Button.new()
	_rec_badge_btn.text = "ДЕЛО № 000  //  АРХИВ ВАРШАВА-04"
	_rec_badge_btn.position = Vector2(20, 0)
	_rec_badge_btn.size = Vector2(440, 32)
	_rec_badge_btn.flat = true
	_rec_badge_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rec_badge_btn.focus_mode = FOCUS_NONE
	_rec_badge_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_font(_rec_badge_btn, 16, Color(0.92, 0.85, 0.72, 0.90))
	_rec_badge_btn.add_theme_color_override("font_hover_color", COL_CRIMSON)
	_rec_badge_btn.pressed.connect(_on_secret_badge_clicked)
	rec_wrap.add_child(_rec_badge_btn)

	# 2. Hand-Crafted Cut-Paper Ransom-Note Logo!
	_build_ransom_title()

	# 3. 5 Persona-Style Cut-Paper Menu Strips
	_menu_container = Control.new()
	_menu_container.name = "MenuContainer"
	_menu_container.position = Vector2(42, 392)
	_menu_container.size = Vector2(540, 480)
	_menu_container.mouse_filter = MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_menu_container)

	var items := [
		{"key": "UI_MAIN_START", "fallback": "НАЧАТЬ ИГРУ", "sub": "ОТКРЫТЬ ДЕЛО № 000", "rot": -2.0, "x": 0.0, "cb": _on_start_pressed},
		{"key": "UI_MAIN_LOAD", "fallback": "ЗАГРУЗИТЬ", "sub": "ВОССТАНОВИТЬ АРХИВ", "rot": 1.3, "x": 18.0, "cb": _on_load_pressed},
		{"key": "UI_MAIN_COLLECTION", "fallback": "ДОСЬЕ", "sub": "ФИГУРАНТЫ И УЛИКИ", "rot": -1.4, "x": 6.0, "cb": _on_collection_pressed},
		{"key": "UI_MAIN_SETTINGS", "fallback": "НАСТРОЙКИ", "sub": "ЗВУК И ПАРАМЕТРЫ", "rot": 1.6, "x": 22.0, "cb": _on_options_pressed},
		{"key": "UI_MAIN_EXIT", "fallback": "ВЫХОД", "sub": "ЗАКРЫТЬ ПАПКУ", "rot": -1.1, "x": 4.0, "cb": _on_exit_pressed},
	]

	var y_cursor := 0.0
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var row := _create_persona_menu_strip(i, item, y_cursor)
		_menu_rows.append(row)
		y_cursor += 88.0

	# 4. Bottom-Left Interactive Rubber Stamp Desk Toy & Archive Tag
	var stamp_btn := _create_tactile_pill("ШТАМПОВАТЬ", Vector2(44, 968), Vector2(182, 42), COL_CRIMSON, COL_PAPER)
	stamp_btn.pressed.connect(_on_stamp_toy_pressed)
	_ui_layer.add_child(stamp_btn)

	_clear_stamps_btn = _create_tactile_pill("ОЧИСТИТЬ", Vector2(236, 968), Vector2(138, 42), COL_CHARCOAL, COL_PAPER_AGED)
	_clear_stamps_btn.visible = false
	_clear_stamps_btn.pressed.connect(_on_clear_stamps_pressed)
	_ui_layer.add_child(_clear_stamps_btn)

	var ver_lbl := Label.new()
	ver_lbl.text = "POLISH SPY INCIDENT  //  АРХИВНАЯ СБОРКА"
	ver_lbl.position = Vector2(46, 1022)
	ver_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(ver_lbl, 13, Color(0.68, 0.65, 0.58, 0.62))
	_ui_layer.add_child(ver_lbl)


func _build_ransom_title() -> void:
	_title_root = Control.new()
	_title_root.name = "RansomTitle"
	_title_root.position = Vector2(42, 74)
	_title_root.size = Vector2(560, 285)
	_title_root.pivot_offset = _title_root.size * 0.5
	_title_root.mouse_filter = MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_title_root)

	# Row 1: Individual tilted newspaper cutout letter tiles spelling "ПОЛЬСКИЙ"
	var word1 := "ПОЛЬСКИЙ"
	var angles1 := [-3.8, 2.5, -2.0, 3.2, -2.8, 1.8, -3.1, 2.4]
	var x_tile := 2.0
	for i in range(word1.length()):
		var ch := word1.substr(i, 1)
		var invert := (i % 2 == 1)
		var tile := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = COL_PAPER if not invert else COL_CHARCOAL
		st.border_width_left = 2; st.border_width_top = 2; st.border_width_right = 2; st.border_width_bottom = 2
		st.border_color = COL_INK if not invert else COL_PAPER
		st.content_margin_left = 6; st.content_margin_right = 6
		st.content_margin_top = 4; st.content_margin_bottom = 4
		st.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
		st.shadow_size = 4
		st.shadow_offset = Vector2(3, 4)
		tile.add_theme_stylebox_override("panel", st)
		tile.custom_minimum_size = Vector2(54, 60)
		tile.position = Vector2(x_tile, 8.0 + (3.0 if invert else 0.0))
		tile.rotation_degrees = angles1[i % angles1.size()]
		tile.mouse_filter = MOUSE_FILTER_IGNORE
		_title_root.add_child(tile)

		var lbl := Label.new()
		lbl.text = ch
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = MOUSE_FILTER_IGNORE
		_apply_font(lbl, 40, COL_INK if not invert else COL_PAPER)
		tile.add_child(lbl)
		x_tile += 59.0

	# Row 2: Giant explosive tilted crimson paper banner "ШПИОН"
	var banner := PanelContainer.new()
	var bst := StyleBoxFlat.new()
	bst.bg_color = COL_CRIMSON
	bst.border_width_left = 4; bst.border_width_top = 4; bst.border_width_right = 4; bst.border_width_bottom = 4
	bst.border_color = COL_PAPER
	bst.content_margin_left = 20; bst.content_margin_right = 24
	bst.content_margin_top = 4; bst.content_margin_bottom = 6
	bst.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	bst.shadow_size = 8
	bst.shadow_offset = Vector2(7, 8)
	banner.add_theme_stylebox_override("panel", bst)
	banner.position = Vector2(6, 78)
	banner.rotation_degrees = -2.4
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	_title_root.add_child(banner)

	var big_lbl := Label.new()
	big_lbl.text = "ШПИОН"
	big_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(big_lbl, 84, COL_PAPER, 4, COL_INK)
	banner.add_child(big_lbl)

	# Row 3: Stamped cut-paper sub-bar "В РОССИИ" + Brass Noir Tag
	var row3 := PanelContainer.new()
	var r3st := StyleBoxFlat.new()
	r3st.bg_color = COL_PAPER
	r3st.border_width_left = 3; r3st.border_width_top = 3; r3st.border_width_right = 3; r3st.border_width_bottom = 3
	r3st.border_color = COL_INK
	r3st.content_margin_left = 16; r3st.content_margin_right = 18
	r3st.content_margin_top = 4; r3st.content_margin_bottom = 4
	row3.add_theme_stylebox_override("panel", r3st)
	row3.position = Vector2(18, 198)
	row3.rotation_degrees = 1.6
	row3.mouse_filter = MOUSE_FILTER_IGNORE
	_title_root.add_child(row3)

	var r3_lbl := Label.new()
	r3_lbl.text = "В РОССИИ"
	r3_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(r3_lbl, 38, COL_INK)
	row3.add_child(r3_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "POLISH SPY INCIDENT  •  NOIR EDITION"
	sub_lbl.position = Vector2(20, 260)
	sub_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(sub_lbl, 14, COL_BRASS)
	_title_root.add_child(sub_lbl)

	# Clickable title jolt reaction!
	var title_btn := Button.new()
	title_btn.set_anchors_preset(PRESET_FULL_RECT)
	title_btn.flat = true
	title_btn.focus_mode = FOCUS_NONE
	title_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	title_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	title_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	title_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_title_root.add_child(title_btn)
	title_btn.pressed.connect(func():
		_play_sfx("intro_projector_click")
		_trigger_shake(6.0)
		var tw := create_tween()
		tw.tween_property(_title_root, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(_title_root, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	)


func _create_persona_menu_strip(idx: int, item: Dictionary, y_pos: float) -> Dictionary:
	var raw_tr := tr(str(item["key"]))
	var display_text := raw_tr if raw_tr != str(item["key"]) and raw_tr.strip_edges() != "" else str(item["fallback"])
	display_text = display_text.to_upper()
	var first_ch := display_text.substr(0, 1)
	var rest_txt := display_text.substr(1)

	var strip := Control.new()
	strip.position = Vector2(float(item["x"]), y_pos)
	strip.size = Vector2(480, 74)
	strip.pivot_offset = Vector2(36, 37)
	strip.rotation_degrees = float(item["rot"])
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	_menu_container.add_child(strip)

	# Shadow jagged polygon
	var sh_poly := Polygon2D.new()
	sh_poly.polygon = PackedVector2Array([
		Vector2(6, 10), Vector2(430, 6), Vector2(414, 72), Vector2(0, 76)
	])
	sh_poly.color = Color(0.0, 0.0, 0.0, 0.72)
	strip.add_child(sh_poly)

	# Main skewed paper strip polygon
	var bg_poly := Polygon2D.new()
	bg_poly.polygon = PackedVector2Array([
		Vector2(2, 4), Vector2(426, 0), Vector2(410, 66), Vector2(-4, 70)
	])
	bg_poly.color = Color(0.11, 0.115, 0.145, 0.96)
	strip.add_child(bg_poly)

	# Animated crimson slash sweep (expands X scale 0 -> 1 on hover!)
	var sweep := Polygon2D.new()
	sweep.polygon = PackedVector2Array([
		Vector2(2, 4), Vector2(436, -2), Vector2(418, 68), Vector2(-4, 70)
	])
	sweep.color = COL_CRIMSON
	sweep.scale = Vector2(0.0, 1.0)
	strip.add_child(sweep)

	# Ransom-note highlighted initial letter tile!
	var lead_box := Panel.new()
	lead_box.position = Vector2(14, 11)
	lead_box.size = Vector2(48, 48)
	lead_box.pivot_offset = Vector2(24, 24)
	lead_box.rotation_degrees = -4.5 if (idx % 2 == 0) else 4.2
	var lbst := StyleBoxFlat.new()
	lbst.bg_color = COL_CRIMSON
	lbst.border_width_left = 2; lbst.border_width_top = 2; lbst.border_width_right = 2; lbst.border_width_bottom = 2
	lbst.border_color = COL_PAPER
	lead_box.add_theme_stylebox_override("panel", lbst)
	lead_box.mouse_filter = MOUSE_FILTER_IGNORE
	strip.add_child(lead_box)

	var lead_lbl := Label.new()
	lead_lbl.text = first_ch
	lead_lbl.set_anchors_preset(PRESET_FULL_RECT)
	lead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lead_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lead_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(lead_lbl, 30, COL_PAPER)
	lead_box.add_child(lead_lbl)

	# Main rest of label
	var main_lbl := Label.new()
	main_lbl.text = rest_txt
	main_lbl.position = Vector2(72, 12)
	main_lbl.size = Vector2(340, 44)
	main_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(main_lbl, 30, COL_PAPER, 2, COL_INK)
	strip.add_child(main_lbl)

	# Sub-caption tag (slides & illuminates on hover)
	var sub_lbl := Label.new()
	sub_lbl.text = "// " + str(item["sub"])
	sub_lbl.position = Vector2(74, 48)
	sub_lbl.size = Vector2(330, 20)
	sub_lbl.modulate.a = 0.45
	sub_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(sub_lbl, 12, COL_BRASS)
	strip.add_child(sub_lbl)

	# Real Godot Button overlaid for clicks & keyboard navigation
	var btn := Button.new()
	btn.set_anchors_preset(PRESET_FULL_RECT)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	strip.add_child(btn)

	var row := {
		"idx": idx,
		"strip": strip,
		"bg_poly": bg_poly,
		"sweep": sweep,
		"lead_box": lead_box,
		"lead_style": lbst,
		"lead_lbl": lead_lbl,
		"main_lbl": main_lbl,
		"sub_lbl": sub_lbl,
		"btn": btn,
		"base_x": float(item["x"]),
		"base_rot": float(item["rot"]),
		"tween": null,
	}

	btn.mouse_entered.connect(func(): _set_menu_row_hover(row, true))
	btn.mouse_exited.connect(func(): _set_menu_row_hover(row, false))
	btn.focus_entered.connect(func(): _set_menu_row_hover(row, true))
	btn.focus_exited.connect(func(): _set_menu_row_hover(row, false))
	btn.pressed.connect(item["cb"])

	return row


func _set_menu_row_hover(row: Dictionary, hovered: bool) -> void:
	var btn: Button = row["btn"]
	if btn.disabled or _is_exiting_menu:
		return
	if hovered:
		_play_sfx("ui_hover")

	var old_tw: Tween = row["tween"]
	if old_tw and old_tw.is_valid():
		old_tw.kill()

	var strip: Control = row["strip"]
	var sweep: Polygon2D = row["sweep"]
	var lead_box: Panel = row["lead_box"]
	var lbst: StyleBoxFlat = row["lead_style"]
	var lead_lbl: Label = row["lead_lbl"]
	var main_lbl: Label = row["main_lbl"]
	var sub_lbl: Label = row["sub_lbl"]

	var tw := create_tween().set_parallel(true)
	row["tween"] = tw

	if hovered:
		lbst.bg_color = COL_PAPER
		lbst.border_color = COL_INK
		lead_lbl.add_theme_color_override("font_color", COL_CRIMSON)
		main_lbl.add_theme_color_override("font_color", Color.WHITE)
		sub_lbl.add_theme_color_override("font_color", COL_PAPER)
		tw.tween_property(strip, "position:x", float(row["base_x"]) + 28.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(strip, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(strip, "rotation_degrees", float(row["base_rot"]) * 0.25 - 1.2, 0.15).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(sweep, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(lead_box, "scale", Vector2(1.14, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sub_lbl, "modulate:a", 1.0, 0.14)
	else:
		lbst.bg_color = COL_CRIMSON
		lbst.border_color = COL_PAPER
		lead_lbl.add_theme_color_override("font_color", COL_PAPER)
		main_lbl.add_theme_color_override("font_color", COL_PAPER)
		sub_lbl.add_theme_color_override("font_color", COL_BRASS)
		tw.tween_property(strip, "position:x", float(row["base_x"]), 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(strip, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(strip, "rotation_degrees", float(row["base_rot"]), 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sweep, "scale:x", 0.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(lead_box, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sub_lbl, "modulate:a", 0.45, 0.14)


func _create_tactile_pill(label_text: String, pos: Vector2, sz: Vector2, bg_col: Color, txt_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.position = pos
	btn.size = sz
	btn.pivot_offset = sz * 0.5
	btn.focus_mode = FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var st_n := StyleBoxFlat.new()
	st_n.bg_color = bg_col
	st_n.border_width_left = 2; st_n.border_width_top = 2; st_n.border_width_right = 2; st_n.border_width_bottom = 2
	st_n.border_color = COL_PAPER
	st_n.shadow_color = Color(0, 0, 0, 0.65)
	st_n.shadow_size = 4
	st_n.shadow_offset = Vector2(3, 3)

	var st_h := st_n.duplicate()
	st_h.bg_color = COL_PAPER
	st_h.border_color = COL_CRIMSON

	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	_apply_font(btn, 15, txt_col)
	btn.add_theme_color_override("font_hover_color", COL_INK)
	btn.add_theme_color_override("font_pressed_color", COL_CRIMSON)
	btn.mouse_entered.connect(func(): _play_sfx("ui_hover"))
	return btn


func _build_widgets_layer(vp: Vector2) -> void:
	_widgets_layer = Control.new()
	_widgets_layer.name = "WidgetsLayer"
	_widgets_layer.set_anchors_preset(PRESET_FULL_RECT)
	_widgets_layer.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_widgets_layer)

	# Bottom-right noir grounding scrim so character tabs, hint & lower pants edges blend seamlessly!
	var scrim := TextureRect.new()
	scrim.position = Vector2(540, vp.y - 250)
	scrim.size = Vector2(vp.x - 540, 250)
	scrim.mouse_filter = MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.03, 0.032, 0.045, 0.0), Color(0.03, 0.032, 0.045, 0.86)])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	scrim.texture = gtex
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_widgets_layer.add_child(scrim)

	# 1. TOP-RIGHT: Interactive Noir Tape Deck / Radio Jukebox + Live 6-Band FFT Equalizer
	var jbox := Panel.new()
	jbox.position = Vector2(vp.x - 442, 26)
	jbox.size = Vector2(414, 72)
	var jst := StyleBoxFlat.new()
	jst.bg_color = Color(0.055, 0.06, 0.08, 0.92)
	jst.border_width_left = 4; jst.border_width_top = 2; jst.border_width_right = 2; jst.border_width_bottom = 2
	jst.border_color = COL_CRIMSON
	jst.shadow_color = Color(0, 0, 0, 0.72)
	jst.shadow_size = 6
	jst.shadow_offset = Vector2(4, 5)
	jbox.add_theme_stylebox_override("panel", jst)
	_widgets_layer.add_child(jbox)

	# Spinning reel glyph
	_reel_lbl = Label.new()
	_reel_lbl.text = "◎"
	_reel_lbl.position = Vector2(14, 14)
	_reel_lbl.size = Vector2(40, 42)
	_reel_lbl.pivot_offset = Vector2(20, 21)
	_reel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reel_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_reel_lbl, 28, COL_BRASS)
	jbox.add_child(_reel_lbl)

	# 6 Live Audio-Spectrum Equalizer Bars
	var eq_holder := Control.new()
	eq_holder.position = Vector2(60, 14)
	eq_holder.size = Vector2(58, 42)
	eq_holder.mouse_filter = MOUSE_FILTER_IGNORE
	jbox.add_child(eq_holder)
	for b in range(6):
		var bar := ColorRect.new()
		bar.position = Vector2(b * 9.0, 34)
		bar.size = Vector2(6, 8)
		bar.color = COL_CRIMSON if b < 2 else (COL_BRASS if b < 4 else COL_PAPER)
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		eq_holder.add_child(bar)
		_eq_bars.append(bar)

	# Track name & mini label
	var radio_tag := Label.new()
	radio_tag.text = "РАДИО // ПЛЁНКА"
	radio_tag.position = Vector2(126, 10)
	radio_tag.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(radio_tag, 11, COL_BRASS)
	jbox.add_child(radio_tag)

	_jukebox_title_lbl = Label.new()
	_jukebox_title_lbl.text = JUKEBOX_TRACKS[0]["label"]
	_jukebox_title_lbl.position = Vector2(126, 28)
	_jukebox_title_lbl.size = Vector2(170, 30)
	_jukebox_title_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_jukebox_title_lbl, 16, COL_PAPER)
	jbox.add_child(_jukebox_title_lbl)

	# Prev / Mute / Next buttons
	var prev_btn := _create_tactile_pill("◀", Vector2(298, 17), Vector2(32, 36), COL_CHARCOAL, COL_PAPER)
	prev_btn.pressed.connect(func(): _cycle_jukebox(-1))
	jbox.add_child(prev_btn)

	_jukebox_mute_btn = _create_tactile_pill("♪", Vector2(335, 17), Vector2(32, 36), COL_CRIMSON, COL_PAPER)
	_jukebox_mute_btn.pressed.connect(_toggle_jukebox_mute)
	jbox.add_child(_jukebox_mute_btn)

	var next_btn := _create_tactile_pill("▶", Vector2(372, 17), Vector2(32, 36), COL_CHARCOAL, COL_PAPER)
	next_btn.pressed.connect(func(): _cycle_jukebox(1))
	jbox.add_child(next_btn)

	# 2. BOTTOM-RIGHT: Torn-Paper "ФИГУРАНТ ДЕЛА" Quote & Dossier Card
	_dossier_card = PanelContainer.new()
	var dst := StyleBoxFlat.new()
	dst.bg_color = Color(0.055, 0.058, 0.075, 0.92)
	dst.border_width_left = 6; dst.border_width_top = 2; dst.border_width_right = 2; dst.border_width_bottom = 2
	dst.border_color = COL_CRIMSON
	dst.content_margin_left = 20; dst.content_margin_right = 20
	dst.content_margin_top = 12; dst.content_margin_bottom = 12
	dst.shadow_color = Color(0, 0, 0, 0.78)
	dst.shadow_size = 8
	dst.shadow_offset = Vector2(5, 6)
	_dossier_card.add_theme_stylebox_override("panel", dst)
	_dossier_card.position = Vector2(820, 818)
	_dossier_card.custom_minimum_size = Vector2(780, 110)
	_dossier_card.rotation_degrees = -0.8
	_dossier_card.mouse_filter = MOUSE_FILTER_IGNORE
	_widgets_layer.add_child(_dossier_card)

	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override("separation", 4)
	d_vb.mouse_filter = MOUSE_FILTER_IGNORE
	_dossier_card.add_child(d_vb)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 16)
	d_top.mouse_filter = MOUSE_FILTER_IGNORE
	d_vb.add_child(d_top)

	_dossier_name_lbl = Label.new()
	_dossier_name_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_dossier_name_lbl, 22, COL_PAPER)
	d_top.add_child(_dossier_name_lbl)

	_dossier_role_lbl = Label.new()
	_dossier_role_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_dossier_role_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_dossier_role_lbl, 13, COL_BRASS)
	d_top.add_child(_dossier_role_lbl)

	_dossier_quote_lbl = Label.new()
	_dossier_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dossier_quote_lbl.custom_minimum_size = Vector2(735, 0)
	_dossier_quote_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(_dossier_quote_lbl, 17, Color(0.92, 0.89, 0.82))
	d_vb.add_child(_dossier_quote_lbl)

	# 3. BOTTOM-RIGHT: 4 Persona Character Switcher Tabs + Outfit Toggle Pill
	var tx := 822.0
	for i in range(_cast_defs.size()):
		var tab_btn := _create_tactile_pill(str(_cast_defs[i]["tab"]), Vector2(tx, 962), Vector2(146, 40), COL_CHARCOAL, COL_PAPER)
		tab_btn.rotation_degrees = -1.2 if (i % 2 == 0) else 1.2
		tab_btn.pressed.connect(func(): _on_character_clicked(i))
		_widgets_layer.add_child(tab_btn)
		_roster_tabs.append(tab_btn)
		tx += 156.0

	_outfit_btn = _create_tactile_pill("ФОРМА: УЛИЦА", Vector2(tx + 8.0, 962), Vector2(182, 40), COL_BRASS, COL_INK)
	_outfit_btn.pressed.connect(_toggle_danila_outfit)
	_widgets_layer.add_child(_outfit_btn)

	var poke_hint := Label.new()
	poke_hint.text = "КЛИК ПО ПЕРСОНАЖУ — РЕАКЦИЯ   •   КЛИК ПО ПОЛАРОИДАМ — ОСМОТР УЛИК"
	poke_hint.position = Vector2(824, 1020)
	poke_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(poke_hint, 13, Color(0.95, 0.91, 0.82, 0.90), 3, Color(0, 0, 0, 0.95))
	_widgets_layer.add_child(poke_hint)


func _build_overlays_layer(vp: Vector2) -> void:
	# 1. Classified "CENSORED" Black Eye-Bar + Surveillance Alert (Easter Egg!)
	_censor_bar = ColorRect.new()
	_censor_bar.color = Color(0.02, 0.02, 0.03, 0.98)
	_censor_bar.size = Vector2(220, 46)
	_censor_bar.visible = false
	_censor_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_censor_bar)

	var cbar_lbl := Label.new()
	cbar_lbl.text = "CENSORED"
	cbar_lbl.set_anchors_preset(PRESET_FULL_RECT)
	cbar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cbar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(cbar_lbl, 20, COL_CRIMSON)
	_censor_bar.add_child(cbar_lbl)

	_censor_banner = PanelContainer.new()
	var cbst := StyleBoxFlat.new()
	cbst.bg_color = Color(0.06, 0.02, 0.03, 0.94)
	cbst.border_width_left = 4; cbst.border_width_top = 2; cbst.border_width_right = 2; cbst.border_width_bottom = 2
	cbst.border_color = COL_CRIMSON
	cbst.content_margin_left = 18; cbst.content_margin_right = 18
	cbst.content_margin_top = 8; cbst.content_margin_bottom = 8
	_censor_banner.add_theme_stylebox_override("panel", cbst)
	_censor_banner.position = Vector2(vp.x * 0.5 - 320, 34)
	_censor_banner.custom_minimum_size = Vector2(640, 0)
	_censor_banner.visible = false
	_censor_banner.mouse_filter = MOUSE_FILTER_IGNORE
	_root_shake.add_child(_censor_banner)

	_censor_banner_lbl = Label.new()
	_censor_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(_censor_banner_lbl, 16, COL_PAPER)
	_censor_banner.add_child(_censor_banner_lbl)

	# 2. Polaroid Inspection Lightbox Overlay
	_lightbox_layer = Control.new()
	_lightbox_layer.name = "PolaroidLightbox"
	_lightbox_layer.set_anchors_preset(PRESET_FULL_RECT)
	_lightbox_layer.visible = false
	_lightbox_layer.z_index = 50
	_root_shake.add_child(_lightbox_layer)

	var dim := ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.03, 0.80)
	_lightbox_layer.add_child(dim)

	var close_bg := Button.new()
	close_bg.set_anchors_preset(PRESET_FULL_RECT)
	close_bg.flat = true
	close_bg.focus_mode = FOCUS_NONE
	close_bg.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	close_bg.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	close_bg.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	close_bg.pressed.connect(_close_polaroid_lightbox)
	_lightbox_layer.add_child(close_bg)

	var card := Panel.new()
	card.name = "Card"
	card.size = Vector2(820, 680)
	card.position = (vp - card.size) * 0.5
	card.pivot_offset = card.size * 0.5
	card.rotation_degrees = -1.6
	var cst := StyleBoxFlat.new()
	cst.bg_color = COL_PAPER
	cst.border_width_left = 4; cst.border_width_top = 4; cst.border_width_right = 4; cst.border_width_bottom = 4
	cst.border_color = COL_INK
	cst.shadow_color = Color(0, 0, 0, 0.9)
	cst.shadow_size = 18
	cst.shadow_offset = Vector2(12, 14)
	card.add_theme_stylebox_override("panel", cst)
	card.mouse_filter = MOUSE_FILTER_STOP
	_lightbox_layer.add_child(card)

	_lightbox_tex = TextureRect.new()
	_lightbox_tex.position = Vector2(26, 26)
	_lightbox_tex.size = Vector2(768, 432)
	_lightbox_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lightbox_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card.add_child(_lightbox_tex)

	_lightbox_code = Label.new()
	_lightbox_code.position = Vector2(30, 474)
	_apply_font(_lightbox_code, 16, COL_CRIMSON)
	card.add_child(_lightbox_code)

	_lightbox_title = Label.new()
	_lightbox_title.position = Vector2(30, 500)
	_apply_font(_lightbox_title, 34, COL_INK)
	card.add_child(_lightbox_title)

	_lightbox_note = Label.new()
	_lightbox_note.position = Vector2(30, 548)
	_lightbox_note.size = Vector2(760, 88)
	_lightbox_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_lightbox_note, 20, Color(0.18, 0.16, 0.14))
	card.add_child(_lightbox_note)

	var hint_close := Label.new()
	hint_close.text = "[ НАЖМИТЕ В ЛЮБОЕ МЕСТО ИЛИ ESC, ЧТОБЫ ПРИКОЛОТЬ ОБРАТНО ]"
	hint_close.position = Vector2(30, 642)
	hint_close.size = Vector2(760, 26)
	hint_close.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(hint_close, 13, Color(0.45, 0.12, 0.14))
	card.add_child(hint_close)


func _connect_exit_overlay() -> void:
	var exit_overlay = get_node_or_null("ExitConfirmationOverlay")
	if exit_overlay:
		if exit_overlay.has_signal("confirmed"):
			exit_overlay.confirmed.connect(_on_confirm_exit_pressed)
		if exit_overlay.has_signal("cancelled"):
			exit_overlay.cancelled.connect(_on_cancel_exit_pressed)


# ============================================================
# KINETIC PERSONA 5 ENTRANCE CHOREOGRAPHY
# ============================================================

func _run_persona_entrance() -> void:
	modulate.a = 0.0
	_sidebar_layer.position.x = -760.0
	_title_root.position.x = -560.0
	_title_root.modulate.a = 0.0
	_widgets_layer.modulate.a = 0.0
	if _polaroids_layer:
		_polaroids_layer.modulate.a = 0.0
	if _sunburst_rect:
		_sunburst_rect.modulate.a = 0.0
	if _aura_outer_tex:
		_aura_outer_tex.modulate.a = 0.0
	if _aura_inner_tex:
		_aura_inner_tex.modulate.a = 0.0

	for row in _menu_rows:
		var strip: Control = row["strip"]
		var btn: Button = row["btn"]
		btn.disabled = true
		strip.position.x = float(row["base_x"]) - 420.0
		strip.modulate.a = 0.0

	for i in range(_cast_nodes.size()):
		var h: Control = _cast_nodes[i]["holder"]
		if _is_cast_unlocked(i):
			h.modulate.a = 0.0
			h.position.y += 90.0
		else:
			h.visible = false

	# Phase 1: Noir backdrop opens & jagged sidebar SLAMS in!
	var tw1 := create_tween().set_parallel(true)
	tw1.tween_property(self, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw1.tween_property(_sidebar_layer, "position:x", 0.0, 0.44).set_delay(0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw1.tween_property(_title_root, "position:x", 42.0, 0.42).set_delay(0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw1.tween_property(_title_root, "modulate:a", 1.0, 0.22).set_delay(0.18)

	# Characters rise into position with staggered swagger (only story-unlocked cast!)
	for i in range(_cast_nodes.size()):
		if not _is_cast_unlocked(i):
			continue
		var entry: Dictionary = _cast_nodes[i]
		var h: Control = entry["holder"]
		var target_pos: Vector2 = entry["base_pos"]
		var d := 0.22 + i * 0.08
		tw1.tween_property(h, "position:y", target_pos.y, 0.48).set_delay(d).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw1.tween_property(h, "modulate:a", 1.0 if i == _focused_idx else 0.92, 0.32).set_delay(d)

	# Menu strips cascade in rapidly with Persona snap!
	for i in range(_menu_rows.size()):
		var row: Dictionary = _menu_rows[i]
		var strip: Control = row["strip"]
		var btn: Button = row["btn"]
		var d := 0.30 + i * 0.065
		tw1.tween_property(strip, "position:x", float(row["base_x"]), 0.32).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw1.tween_property(strip, "modulate:a", 1.0, 0.18).set_delay(d)
		tw1.tween_callback(func():
			if is_instance_valid(btn):
				btn.disabled = false
		).set_delay(d + 0.18)

	tw1.tween_property(_widgets_layer, "modulate:a", 1.0, 0.38).set_delay(0.55).set_trans(Tween.TRANS_SINE)
	if _polaroids_layer:
		tw1.tween_property(_polaroids_layer, "modulate:a", 1.0, 0.36).set_delay(0.42).set_trans(Tween.TRANS_SINE)
	if _sunburst_rect:
		tw1.tween_property(_sunburst_rect, "modulate:a", 1.0, 0.45).set_delay(0.24).set_trans(Tween.TRANS_SINE)
	if _aura_outer_tex:
		tw1.tween_property(_aura_outer_tex, "modulate:a", 1.0, 0.34).set_delay(0.32).set_trans(Tween.TRANS_EXPO)
	if _aura_inner_tex:
		tw1.tween_property(_aura_inner_tex, "modulate:a", 1.0, 0.30).set_delay(0.28).set_trans(Tween.TRANS_EXPO)

	await tw1.finished
	if not is_inside_tree():
		return
	_intro_done = true
	_pulse_active = true


func _finish_intro_immediately() -> void:
	if _intro_done:
		return
	_intro_done = true
	_pulse_active = true
	modulate.a = 1.0
	_sidebar_layer.position = Vector2.ZERO
	_title_root.position = Vector2(42, 74)
	_title_root.modulate.a = 1.0
	_widgets_layer.modulate.a = 1.0
	if _polaroids_layer: _polaroids_layer.modulate.a = 1.0
	if _sunburst_rect: _sunburst_rect.modulate.a = 1.0
	if _aura_outer_tex: _aura_outer_tex.modulate.a = 1.0
	if _aura_inner_tex: _aura_inner_tex.modulate.a = 1.0
	for row in _menu_rows:
		var strip: Control = row["strip"]
		strip.position.x = float(row["base_x"])
		strip.modulate.a = 1.0
		(row["btn"] as Button).disabled = false
	for i in range(_cast_nodes.size()):
		var entry: Dictionary = _cast_nodes[i]
		var h: Control = entry["holder"]
		h.visible = _is_cast_unlocked(i)
		if h.visible:
			h.position = entry["base_pos"]
			h.modulate.a = 1.0 if i == _focused_idx else 0.92


# ============================================================
# LIVE FRAME UPDATE (Audio-Reactive Aura, Equalizer, Parallax, Ash)
# ============================================================

func _process(delta: float) -> void:
	_elapsed += delta
	var vp := _get_vp()

	# Screen micro-shake decay
	if _screen_shake > 0.05:
		_root_shake.position = Vector2(randf_range(-_screen_shake, _screen_shake), randf_range(-_screen_shake, _screen_shake))
		_screen_shake = lerpf(_screen_shake, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	else:
		_screen_shake = 0.0
		_root_shake.position = Vector2.ZERO

	# Smooth mouse parallax vector (-1..1)
	var mp := get_viewport().get_mouse_position()
	_mouse_norm = Vector2(
		clampf((mp.x / maxf(vp.x, 1.0)) * 2.0 - 1.0, -1.0, 1.0),
		clampf((mp.y / maxf(vp.y, 1.0)) * 2.0 - 1.0, -1.0, 1.0)
	)
	_mouse_smooth = _mouse_smooth.lerp(_mouse_norm, clampf(delta * 5.5, 0.0, 1.0))

	# Real-time FFT audio reactivity from AudioManager
	var bass := 0.0
	var mids := 0.0
	if has_node("/root/AudioManager") and not _jukebox_muted:
		bass = AudioManager.get_bass_intensity()
		mids = AudioManager.get_mid_intensity()
	_smoothed_bass = lerpf(_smoothed_bass, bass, clampf(delta * 18.0, 0.0, 1.0))
	_smoothed_mids = lerpf(_smoothed_mids, mids, clampf(delta * 14.0, 0.0, 1.0))

	# 1. Backdrop Parallax + Shader Pulse
	if _bg_rect and _bg_mat:
		_bg_rect.position = Vector2(-60, -35) - _mouse_smooth * Vector2(22.0, 12.0)
		var bg_s := 1.0 + _smoothed_bass * 0.018
		_bg_rect.scale = Vector2(bg_s, bg_s)
		_bg_mat.set_shader_parameter("time_sec", _elapsed)
		_bg_mat.set_shader_parameter("bass_pulse", _smoothed_bass)
		_bg_mat.set_shader_parameter("tint_accent", _current_aura_a)

	# Slow Persona background typography crawl
	if _watermark_lbl:
		_watermark_lbl.position.x = 540.0 - fmod(_elapsed * 18.0, 480.0) - _mouse_smooth.x * 16.0

	# 2. Crime-Board & Stage Multi-Depth Parallax
	if _board_layer:
		_board_layer.position = -_mouse_smooth * Vector2(14.0, 8.0)
	if _polaroids_layer:
		_polaroids_layer.position = -_mouse_smooth * Vector2(14.0, 8.0)
	if _stage_layer:
		_stage_layer.position = -_mouse_smooth * Vector2(26.0, 11.0)
	if _intro_done and _sidebar_layer:
		_sidebar_layer.position = _mouse_smooth * Vector2(5.0, 3.0)
		if _sidebar_mat:
			_sidebar_mat.set_shader_parameter("time_sec", _elapsed)
			_sidebar_mat.set_shader_parameter("bass_pulse", _smoothed_bass)

	# 3. Graphic Sunburst Aura + Triple-Layer Paper-Cut Hero Aura!
	if _sunburst_mat:
		_sunburst_mat.set_shader_parameter("time_sec", _elapsed)
		_sunburst_mat.set_shader_parameter("bass_pulse", _smoothed_bass)
		var ra := Color(_current_aura_a.r, _current_aura_a.g, _current_aura_a.b, 0.50 + _smoothed_bass * 0.16)
		var rb := Color(_current_aura_b.r, _current_aura_b.g, _current_aura_b.b, 0.24 + _smoothed_mids * 0.10)
		_sunburst_mat.set_shader_parameter("ray_color_a", ra)
		_sunburst_mat.set_shader_parameter("ray_color_b", rb)

	if _intro_done and _cast_nodes.size() > 0:
		for i in range(_cast_nodes.size()):
			var entry: Dictionary = _cast_nodes[i]
			var h: Control = entry["holder"]
			if not h.visible:
				continue
			var bp: Vector2 = entry["base_pos"]
			var is_hero := (i == _focused_idx)
			var bob := sin(_elapsed * (2.1 if is_hero else 1.55) + i * 1.4) * (5.0 if is_hero else 3.2)
			var beat_kick := (_smoothed_bass * 9.0) if is_hero else (_smoothed_mids * 3.5)
			h.position.y = lerpf(h.position.y, bp.y + bob - beat_kick, clampf(delta * 10.0, 0.0, 1.0))
			h.position.x = lerpf(h.position.x, bp.x, clampf(delta * 9.0, 0.0, 1.0))
			if is_hero:
				var rot := sin(_elapsed * 1.1) * 0.65 + _smoothed_bass * 0.85
				h.rotation_degrees = lerpf(h.rotation_degrees, rot, clampf(delta * 8.0, 0.0, 1.0))
				# Sync the 2 paper-cut silhouette aura layers right behind the active hero!
				_sync_hero_aura_cutouts(h)

	# 4. Blinking REC dot + Live Tape Deck Reel & 6-Band FFT Equalizer
	if _rec_dot:
		_rec_dot.modulate.a = 1.0 if fmod(_elapsed, 1.1) < 0.6 else 0.22
	if _reel_lbl and not _jukebox_muted:
		_reel_lbl.rotation_degrees = fmod(_elapsed * (95.0 + _smoothed_bass * 120.0), 360.0)
	_update_equalizer_bars(delta)

	# 5. Drifting Torn-Paper Ash & Crimson Embers
	for p in _ash_particles:
		var node: ColorRect = p["node"]
		var boost := 1.0 + _smoothed_bass * 2.2
		node.position.x += float(p["vx"]) * delta * boost
		node.position.y += float(p["vy"]) * delta * boost
		node.rotation_degrees += float(p["vr"]) * delta
		if node.position.y < -20.0:
			node.position.y = vp.y + 18.0
			node.position.x = randf_range(0.0, vp.x)
		if node.position.x < -20.0:
			node.position.x = vp.x + 18.0
		node.color.a = clampf(float(p["base_a"]) + _smoothed_bass * 0.35, 0.1, 0.92)


func _sync_hero_aura_cutouts(hero_holder: Control) -> void:
	if not _aura_outer_tex or not _aura_inner_tex:
		return
	var outer_off := Vector2(18.0 + _smoothed_bass * 12.0, 10.0 + _smoothed_bass * 6.0)
	var inner_off := Vector2(-7.0 - _smoothed_bass * 3.0, -4.0)
	_aura_outer_tex.position = hero_holder.position + outer_off
	_aura_outer_tex.size = hero_holder.size
	_aura_outer_tex.pivot_offset = hero_holder.pivot_offset
	_aura_outer_tex.scale = hero_holder.scale * (1.015 + _smoothed_bass * 0.025)
	_aura_outer_tex.rotation_degrees = hero_holder.rotation_degrees
	_aura_outer_mat.set_shader_parameter("time_sec", _elapsed)
	_aura_outer_mat.set_shader_parameter("fill_color", Color(_current_aura_a.r, _current_aura_a.g, _current_aura_a.b, 0.90))

	_aura_inner_tex.position = hero_holder.position + inner_off
	_aura_inner_tex.size = hero_holder.size
	_aura_inner_tex.pivot_offset = hero_holder.pivot_offset
	_aura_inner_tex.scale = hero_holder.scale * 1.006
	_aura_inner_tex.rotation_degrees = hero_holder.rotation_degrees
	_aura_inner_mat.set_shader_parameter("fill_color", Color(_current_aura_b.r, _current_aura_b.g, _current_aura_b.b, 0.96))


func _update_equalizer_bars(delta: float) -> void:
	if _eq_bars.is_empty():
		return
	var bands := [
		Vector2(35.0, 120.0),
		Vector2(120.0, 280.0),
		Vector2(280.0, 620.0),
		Vector2(620.0, 1400.0),
		Vector2(1400.0, 3200.0),
		Vector2(3200.0, 8000.0),
	]
	var gains := [5.5, 6.5, 7.5, 9.0, 11.5, 14.0]
	for i in range(mini(_eq_bars.size(), bands.size())):
		var bar: ColorRect = _eq_bars[i]
		var target_h := 5.0
		if not _jukebox_muted and has_node("/root/AudioManager"):
			var mag := AudioManager.get_spectrum_magnitude(bands[i].x, bands[i].y)
			var norm := clampf(mag * gains[i], 0.0, 1.0)
			# Add subtle organic floor when music is active
			var idle_wave := (0.14 + 0.10 * sin(_elapsed * 6.0 + i * 1.1)) if _pulse_active else 0.0
			target_h = 5.0 + maxf(norm, idle_wave) * 35.0
		var new_h := lerpf(bar.size.y, target_h, clampf(delta * 18.0, 0.0, 1.0))
		bar.size.y = new_h
		bar.position.y = 42.0 - new_h


# ============================================================
# INTERACTIVE CHARACTER ENSEMBLE & POKE REACTIONS
# ============================================================

func _get_cast_texture_list(idx: int) -> Array:
	var cdef: Dictionary = _cast_defs[idx]
	if str(cdef["id"]) == "danila":
		return cdef["officer_textures"] if _danila_officer_mode else cdef["casual_textures"]
	return cdef["textures"]


func _apply_cast_texture(idx: int, expr_idx: int) -> void:
	var list := _get_cast_texture_list(idx)
	if list.is_empty():
		return
	var safe_idx := posmod(expr_idx, list.size())
	var path := str(list[safe_idx])
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		var entry: Dictionary = _cast_nodes[idx]
		var tr_node: TextureRect = entry["tex_rect"]
		tr_node.texture = tex
		entry["expr_idx"] = safe_idx
		if idx == _focused_idx:
			_aura_outer_tex.texture = tex
			_aura_outer_tex.flip_h = tr_node.flip_h
			_aura_inner_tex.texture = tex
			_aura_inner_tex.flip_h = tr_node.flip_h


func _is_cast_unlocked(idx: int) -> bool:
	if idx == 0:
		return true
	if idx < 0 or idx >= _cast_defs.size():
		return false
	if has_node("/root/GameGlobal") and GameGlobal.has_method("is_character_met"):
		return GameGlobal.is_character_met(str(_cast_defs[idx]["id"]))
	return true


func _is_officer_outfit_unlocked() -> bool:
	if has_node("/root/GameGlobal") and GameGlobal.has_method("is_danila_officer_unlocked"):
		return GameGlobal.is_danila_officer_unlocked()
	return false


func _on_character_clicked(idx: int) -> void:
	if _is_exiting_menu or _active_submenus > 0:
		return
	if not _is_cast_unlocked(idx):
		# Locked story character -> play mechanical lock tick and show spoiler-free dossier hint!
		_play_sfx("intro_projector_click")
		_trigger_shake(4.0)
		var cdef: Dictionary = _cast_defs[idx]
		_dossier_name_lbl.text = "ФИГУРАНТ ЗАСЕКРЕЧЕН"
		_dossier_role_lbl.text = "ЛИЧНОСТЬ НЕ УСТАНОВЛЕНА  //  ДОСТУП ОГРАНИЧЕН"
		_dossier_quote_lbl.text = "«" + str(cdef.get("unlock_hint", "Встретьте персонажа по ходу сюжета.")) + "»"
		_pop_dossier_card()
		if idx < _roster_tabs.size():
			var tb: Button = _roster_tabs[idx]
			var bx := tb.position.x
			var tw := create_tween()
			tw.tween_property(tb, "position:x", bx - 6.0, 0.04)
			tw.tween_property(tb, "position:x", bx + 6.0, 0.04)
			tw.tween_property(tb, "position:x", bx, 0.05)
		return
	if idx == _focused_idx:
		# Already focused -> POKE! Cycle expression + witty quote + snappy spring pop!
		var entry: Dictionary = _cast_nodes[idx]
		_apply_cast_texture(idx, int(entry["expr_idx"]) + 1)
		var quotes: Array = _cast_defs[idx]["quotes"]
		entry["quote_idx"] = (int(entry["quote_idx"]) + 1) % quotes.size()
		_dossier_quote_lbl.text = str(quotes[int(entry["quote_idx"])])
		_play_sfx("paper_rustle")
		_trigger_shake(4.5)
		var h: Control = entry["holder"]
		var tw := create_tween()
		tw.tween_property(h, "scale", Vector2(1.07, 0.96), 0.08).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(h, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_pop_dossier_card()
	else:
		_play_sfx("intro_whip_pan")
		_select_character(idx, true)


func _select_character(idx: int, animate: bool = true) -> void:
	if not _is_cast_unlocked(idx):
		idx = 0
	_focused_idx = clampi(idx, 0, _cast_defs.size() - 1)
	var hero_def: Dictionary = _cast_defs[_focused_idx]

	# Smoothly morph Persona Aura palette
	if animate:
		var ctw := create_tween().set_parallel(true)
		ctw.tween_property(self, "_current_aura_a", hero_def["aura_a"], 0.35).set_trans(Tween.TRANS_CUBIC)
		ctw.tween_property(self, "_current_aura_b", hero_def["aura_b"], 0.35).set_trans(Tween.TRANS_CUBIC)
	else:
		_current_aura_a = hero_def["aura_a"]
		_current_aura_b = hero_def["aura_b"]

	# Assign crisp V-formation flank slots ONLY for unlocked non-focused characters
	var flank_slots := [
		{"pos": Vector2(684, 265), "size": Vector2(500, 890)},
		{"pos": Vector2(1290, 268), "size": Vector2(490, 880)},
		{"pos": Vector2(1475, 345), "size": Vector2(405, 810)},
	]
	var slot_cursor := 0

	# Move sunburst to index 0, unlocked flanks next, then silhouette aura cutouts, then hero on top!
	_stage_layer.move_child(_sunburst_rect, 0)

	for i in range(_cast_nodes.size()):
		var entry: Dictionary = _cast_nodes[i]
		var h: Control = entry["holder"]
		var hit_btn: Button = entry["hit_btn"]
		var cdef: Dictionary = _cast_defs[i]
		var unlocked := _is_cast_unlocked(i)

		h.visible = unlocked
		hit_btn.disabled = not unlocked
		if not unlocked:
			continue

		var is_hero := (i == _focused_idx)
		var target_pos: Vector2
		var target_size: Vector2
		var target_mod: Color

		if is_hero:
			target_pos = cdef["hero_pos"]
			target_size = cdef["hero_size"]
			target_mod = Color.WHITE
		else:
			var sl: Dictionary = flank_slots[slot_cursor % flank_slots.size()]
			slot_cursor += 1
			target_pos = sl["pos"]
			target_size = sl["size"]
			target_mod = Color(0.56, 0.58, 0.65, 0.90)

		entry["base_pos"] = target_pos
		if animate:
			var tw := create_tween().set_parallel(true)
			tw.tween_property(h, "position", target_pos, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw.tween_property(h, "size", target_size, 0.34).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			tw.tween_property(h, "modulate", target_mod, 0.28).set_trans(Tween.TRANS_SINE)
			if is_hero:
				h.scale = Vector2(0.92, 0.92)
				tw.tween_property(h, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				tw.tween_property(h, "scale", Vector2.ONE, 0.24)
				tw.tween_property(h, "rotation_degrees", 0.0, 0.24)
		else:
			h.position = target_pos
			h.size = target_size
			h.modulate = target_mod
		h.pivot_offset = Vector2(target_size.x * 0.5, target_size.y * 0.82)

	# Enforce exact z-order: Sunburst -> Flanks -> Aura Cutouts -> Hero!
	var hero_holder: Control = _cast_nodes[_focused_idx]["holder"]
	_stage_layer.move_child(_aura_outer_tex, _stage_layer.get_child_count() - 1)
	_stage_layer.move_child(_aura_inner_tex, _stage_layer.get_child_count() - 1)
	_stage_layer.move_child(hero_holder, _stage_layer.get_child_count() - 1)

	# Sync silhouette cutout textures
	_apply_cast_texture(_focused_idx, int(_cast_nodes[_focused_idx]["expr_idx"]))
	_sync_hero_aura_cutouts(hero_holder)

	# Update Dossier Card & Roster Tabs
	_dossier_name_lbl.text = str(hero_def["name"])
	_dossier_role_lbl.text = str(hero_def["role"])
	var quotes: Array = hero_def["quotes"]
	var q_idx := int(_cast_nodes[_focused_idx]["quote_idx"]) % quotes.size()
	_dossier_quote_lbl.text = str(quotes[q_idx])
	var dst := _dossier_card.get_theme_stylebox("panel") as StyleBoxFlat
	if dst:
		dst.border_color = hero_def["aura_a"]
	if animate:
		_pop_dossier_card()

	for i in range(_roster_tabs.size()):
		var tbtn: Button = _roster_tabs[i]
		var unlocked := _is_cast_unlocked(i)
		var st := tbtn.get_theme_stylebox("normal") as StyleBoxFlat
		if unlocked:
			tbtn.text = str(_cast_defs[i]["tab"])
			if st:
				st.bg_color = hero_def["aura_a"] if i == _focused_idx else COL_CHARCOAL
				st.border_color = COL_PAPER if i == _focused_idx else Color(0.55, 0.53, 0.48, 0.7)
			tbtn.add_theme_color_override("font_color", COL_INK if (i == _focused_idx and hero_def["aura_a"].get_luminance() > 0.5) else COL_PAPER)
		else:
			tbtn.text = str(_cast_defs[i].get("locked_tab", "???"))
			if st:
				st.bg_color = Color(0.05, 0.055, 0.07, 0.82)
				st.border_color = Color(0.35, 0.14, 0.16, 0.65)
			tbtn.add_theme_color_override("font_color", Color(0.52, 0.48, 0.46, 0.85))

	if _outfit_btn:
		var is_danila := (str(hero_def["id"]) == "danila")
		_outfit_btn.visible = is_danila
		if is_danila:
			var officer_ok := _is_officer_outfit_unlocked()
			var ost := _outfit_btn.get_theme_stylebox("normal") as StyleBoxFlat
			if officer_ok:
				_outfit_btn.text = "ФОРМА: ОФИЦЕР" if _danila_officer_mode else "ФОРМА: УЛИЦА"
				if ost:
					ost.bg_color = COL_BRASS
					ost.border_color = COL_PAPER
				_outfit_btn.add_theme_color_override("font_color", COL_INK)
			else:
				_outfit_btn.text = "ФОРМА: ЗАКРЫТО"
				if ost:
					ost.bg_color = Color(0.10, 0.10, 0.12, 0.90)
					ost.border_color = Color(0.45, 0.38, 0.24, 0.70)
				_outfit_btn.add_theme_color_override("font_color", Color(0.68, 0.62, 0.50, 0.9))


func _pop_dossier_card() -> void:
	if not _dossier_card:
		return
	_dossier_card.pivot_offset = _dossier_card.size * 0.5
	var tw := create_tween()
	tw.tween_property(_dossier_card, "scale", Vector2(1.03, 1.03), 0.08).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_dossier_card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE)


func _toggle_danila_outfit() -> void:
	if not _is_officer_outfit_unlocked():
		_play_sfx("intro_projector_click")
		_trigger_shake(4.0)
		_dossier_name_lbl.text = "ОФИЦЕРСКИЙ МУНДИР — ЗАКРЫТ"
		_dossier_role_lbl.text = "ТРЕБУЕТСЯ: ВЫПУСК ИЗ АКАДЕМИИ РАЗВЕДКИ"
		_dossier_quote_lbl.text = "«Офицерский мундир Агента Ноль откроется после сдачи финального экзамена в Академии.»"
		_pop_dossier_card()
		return
	_danila_officer_mode = not _danila_officer_mode
	_play_sfx("paper_rustle")
	_outfit_btn.text = "ФОРМА: ОФИЦЕР" if _danila_officer_mode else "ФОРМА: УЛИЦА"
	_apply_cast_texture(0, 0)
	_trigger_shake(4.0)
	var h: Control = _cast_nodes[0]["holder"]
	h.scale = Vector2(0.94, 1.04)
	var tw := create_tween()
	tw.tween_property(h, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ============================================================
# INTERACTIVE DETECTIVE PROPS (Polaroids, Stamps, Jukebox, Censor Easter Egg)
# ============================================================

func _open_polaroid_lightbox(idx: int) -> void:
	if _is_exiting_menu or _active_submenus > 0:
		return
	var pdata: Dictionary = POLAROID_DATA[idx]
	_play_sfx("intro_shutter")
	_play_sfx("paper_rustle")
	if ResourceLoader.exists(str(pdata["tex"])):
		_lightbox_tex.texture = load(str(pdata["tex"]))
	_lightbox_code.text = str(pdata["code"])
	_lightbox_title.text = str(pdata["title"])
	_lightbox_note.text = str(pdata["note"])

	_lightbox_layer.visible = true
	_lightbox_layer.modulate.a = 0.0
	var card: Control = _lightbox_layer.get_node("Card")
	card.scale = Vector2(0.84, 0.84)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_lightbox_layer, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_polaroid_lightbox() -> void:
	if not _lightbox_layer or not _lightbox_layer.visible:
		return
	_play_sfx("paper_rustle")
	var tw := create_tween()
	tw.tween_property(_lightbox_layer, "modulate:a", 0.0, 0.14)
	await tw.finished
	if is_inside_tree():
		_lightbox_layer.visible = false


func _on_stamp_toy_pressed() -> void:
	if _is_exiting_menu or _active_submenus > 0:
		return
	_play_sfx("intro_stamp_slam")
	_trigger_shake(10.0)

	var sdef: Dictionary = STAMP_POOL[_stamp_idx % STAMP_POOL.size()]
	_stamp_idx += 1

	var stamp := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.0, 0.0, 0.0, 0.08)
	st.border_width_left = 4; st.border_width_top = 4; st.border_width_right = 4; st.border_width_bottom = 4
	st.border_color = sdef["color"]
	st.content_margin_left = 14; st.content_margin_right = 14
	st.content_margin_top = 5; st.content_margin_bottom = 5
	stamp.add_theme_stylebox_override("panel", st)
	stamp.mouse_filter = MOUSE_FILTER_IGNORE

	var lbl := Label.new()
	lbl.text = str(sdef["text"])
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(lbl, 26, sdef["color"])
	stamp.add_child(lbl)

	# Place organically across the right crime-board & hero zone!
	var pos := Vector2(randf_range(700.0, 1460.0), randf_range(120.0, 730.0))
	stamp.position = pos
	stamp.rotation_degrees = randf_range(-16.0, 14.0)
	stamp.scale = Vector2(2.1, 2.1)
	stamp.modulate.a = 0.0
	_stamp_layer.add_child(stamp)
	_placed_stamps.append(stamp)
	_clear_stamps_btn.visible = true

	var tw := create_tween().set_parallel(true)
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(stamp, "modulate:a", 1.0, 0.08)

	# Keep at most 7 stamps on screen so it stays stylish, not cluttered
	while _placed_stamps.size() > 7:
		var oldest: Control = _placed_stamps.pop_front()
		if is_instance_valid(oldest):
			var ftw := create_tween()
			ftw.tween_property(oldest, "modulate:a", 0.0, 0.25)
			ftw.tween_callback(oldest.queue_free)


func _on_clear_stamps_pressed() -> void:
	_play_sfx("paper_rustle")
	for s in _placed_stamps:
		if is_instance_valid(s):
			var tw := create_tween()
			tw.tween_property(s, "modulate:a", 0.0, 0.18)
			tw.tween_callback(s.queue_free)
	_placed_stamps.clear()
	_clear_stamps_btn.visible = false


func _on_secret_badge_clicked() -> void:
	if _is_exiting_menu or _active_submenus > 0:
		return
	_play_sfx("intro_shutter")
	_trigger_shake(12.0)

	# Position solid black CENSORED bar right across the active hero's eyes!
	var hero_entry: Dictionary = _cast_nodes[_focused_idx]
	var h: Control = hero_entry["holder"]
	var eye_ratio := float(_cast_defs[_focused_idx]["eye_y_ratio"])
	var eye_center := _stage_layer.position + h.position + Vector2(h.size.x * 0.5, h.size.y * eye_ratio)
	_censor_bar.position = eye_center - _censor_bar.size * 0.5
	_censor_bar.rotation_degrees = randf_range(-4.0, 4.0)
	_censor_bar.visible = true
	_censor_bar.modulate.a = 1.0

	_censor_banner_lbl.text = CENSOR_ALERTS[_censor_clicks % CENSOR_ALERTS.size()]
	_censor_clicks += 1
	_censor_banner.visible = true
	_censor_banner.modulate.a = 1.0

	var tw := create_tween()
	tw.tween_interval(1.15)
	tw.tween_property(_censor_bar, "modulate:a", 0.0, 0.22)
	tw.parallel().tween_property(_censor_banner, "modulate:a", 0.0, 0.30)
	tw.tween_callback(func():
		_censor_bar.visible = false
		_censor_banner.visible = false
	)


func _cycle_jukebox(dir: int) -> void:
	_play_sfx("intro_projector_click")
	_jukebox_muted = false
	_jukebox_idx = posmod(_jukebox_idx + dir, JUKEBOX_TRACKS.size())
	_apply_jukebox_track()


func _toggle_jukebox_mute() -> void:
	_play_sfx("ui_click")
	_jukebox_muted = not _jukebox_muted
	if _jukebox_muted:
		_jukebox_mute_btn.text = "✕"
		if has_node("/root/AudioManager"):
			AudioManager.stop_bgm(0.35)
	else:
		_jukebox_mute_btn.text = "♪"
		_apply_jukebox_track()


func _apply_jukebox_track() -> void:
	var track: Dictionary = JUKEBOX_TRACKS[_jukebox_idx]
	_jukebox_title_lbl.text = str(track["label"])
	_jukebox_mute_btn.text = "♪"
	var p := str(track["path"])
	if has_node("/root/AudioManager") and ResourceLoader.exists(p):
		AudioManager.play_bgm(p, 0.75, float(track["db"]))


func _trigger_shake(amp: float) -> void:
	_screen_shake = maxf(_screen_shake, amp)


# ============================================================
# MUSIC START & CORE MENU NAVIGATION (100% Compatible with Main.gd)
# ============================================================

func _start_menu_music() -> void:
	if _is_exiting_menu or not is_inside_tree():
		return
	if has_node("/root/AudioManager"):
		var d = DirAccess.open("res://Assets/Audio/Music/Menu")
		if d:
			d.list_dir_begin()
			var file = d.get_next()
			while file != "":
				if not d.current_is_dir() and not file.begins_with(".") and not file.ends_with(".txt"):
					var clean = file.replace(".import", "").replace(".remap", "")
					if clean.ends_with(".ogg") or clean.ends_with(".mp3") or clean.ends_with(".wav"):
						var path = "res://Assets/Audio/Music/Menu/" + clean
						if ResourceLoader.exists(path):
							AudioManager.play_bgm(path)
							return
				file = d.get_next()


func _unhandled_input(event: InputEvent) -> void:
	if _lightbox_layer and _lightbox_layer.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			_close_polaroid_lightbox()
			get_viewport().set_input_as_handled()
		return

	if not _intro_done and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		_finish_intro_immediately()
		get_viewport().set_input_as_handled()
		return

	var exit_overlay = get_node_or_null("ExitConfirmationOverlay")
	if exit_overlay and exit_overlay.visible and event.is_action_pressed("ui_cancel"):
		_on_cancel_exit_pressed()
		get_viewport().set_input_as_handled()


func _set_main_ui_visible(vis: bool) -> void:
	if _ui_layer:
		_ui_layer.visible = vis
	if _widgets_layer:
		_widgets_layer.visible = vis
	if _board_layer:
		_board_layer.visible = vis
	if _polaroids_layer:
		_polaroids_layer.visible = vis


func _on_start_pressed() -> void:
	if _is_exiting_menu:
		return
	_is_exiting_menu = true
	_intro_done = true
	_pulse_active = false
	for row in _menu_rows:
		(row["btn"] as Button).disabled = true
	_play_sfx("intro_stamp_slam")
	if has_node("/root/AudioManager"):
		AudioManager.stop_bgm(0.35)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_sidebar_layer, "position:x", -140.0, 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await tw.finished
	start_game_requested.emit()


func start_game_from_load() -> void:
	_on_start_pressed()


func _on_options_pressed() -> void:
	_play_sfx("ui_click")
	options_requested.emit()
	_active_submenus += 1
	_set_main_ui_visible(false)
	var settings = SETTINGS_SCENE.instantiate()
	settings.z_index = 60
	add_child(settings)
	settings.back_requested.connect(_on_submenu_closed)


func _on_collection_pressed() -> void:
	_play_sfx("ui_click")
	_active_submenus += 1
	_set_main_ui_visible(false)
	var collection = COLLECTION_SCENE.instantiate()
	collection.z_index = 60
	add_child(collection)
	collection.back_requested.connect(_on_submenu_closed)


func _on_load_pressed() -> void:
	_play_sfx("ui_click")
	_active_submenus += 1
	_set_main_ui_visible(false)
	var menu = SAVE_LOAD_SCENE.instantiate()
	menu.set_mode("load")
	menu.z_index = 60
	add_child(menu)
	menu.tree_exited.connect(func():
		if is_inside_tree() and not _is_exiting_menu:
			_on_submenu_closed()
	)


func _on_submenu_closed() -> void:
	_active_submenus = maxi(0, _active_submenus - 1)
	if _active_submenus == 0:
		_set_main_ui_visible(true)


func _on_exit_pressed() -> void:
	_play_sfx("ui_click")
	var exit_overlay = get_node_or_null("ExitConfirmationOverlay")
	if exit_overlay:
		_active_submenus += 1
		exit_overlay.visible = true
		_set_main_ui_visible(false)
	else:
		exit_requested.emit()


func _on_confirm_exit_pressed() -> void:
	get_tree().quit()


func _on_cancel_exit_pressed() -> void:
	_play_sfx("ui_click")
	var exit_overlay = get_node_or_null("ExitConfirmationOverlay")
	if exit_overlay:
		exit_overlay.visible = false
	_on_submenu_closed()
