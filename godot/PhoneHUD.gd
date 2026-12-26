extends CanvasLayer
## КАНОНИЧНЫЙ СМАРТФОН АГЕНТА НОЛЬ (секретный Huawei из Бедронки с наклейкой -50%)
## - Живые рисованные обои Варшавы / Обояни и 8 авторских иллюстрированных иконок приложений
## - Каждое приложение со своим уникальным характером и палитрой:
##   Связь (изумрудный мессенджер) | Задачи (крафтовая папка дела) | Досье (полароид-карточки) | Галерея (фотоархив)
##   Банк (светлый финтех PKO/МИР) | ePUAP (польский паспорт mObywatel) | Бедронка (яркая доставка с артами еды) | Радио (аналоговый FM-тюнер)
## - Ноль эмодзи, полная живая связка с миссиями, чатами, деньгами, кармой, сытостью, энергией и музыкой.

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"

const WP_WARSAW := "res://Assets/Textures/Phone/wp_warsaw.png"
const WP_OBOYAN := "res://Assets/Textures/Phone/wp_oboyan.png"

const ICON_COMMS := "res://Assets/Textures/Phone/v2_icon_comms.png"
const ICON_CASE := "res://Assets/Textures/Phone/v2_icon_case.png"
const ICON_DOSSIER := "res://Assets/Textures/Phone/v2_icon_dossier.png"
const ICON_GALLERY := "res://Assets/Textures/Phone/v2_icon_gallery.png"
const ICON_BANK := "res://Assets/Textures/Phone/v2_icon_bank.png"
const ICON_EPUAP := "res://Assets/Textures/Phone/v2_icon_epuap.png"
const ICON_SHOP := "res://Assets/Textures/Phone/v2_icon_biedronka.png"
const ICON_RADIO := "res://Assets/Textures/Phone/v2_icon_radio.png"

const FOOD_ESPRESSO := "res://Assets/Textures/Phone/food_espresso.png"
const FOOD_KEBAB := "res://Assets/Textures/Phone/food_kebab.png"
const FOOD_ENERGY := "res://Assets/Textures/Phone/food_energy.png"
const FOOD_PIZZA := "res://Assets/Textures/Phone/food_pizza.png"

const PHONE_W := 468.0
const PHONE_H := 872.0
const TARGET_Y := 104.0

const TIME_NAMES := ["Утро", "День", "Вечер", "Ночь"]
const TIME_HOURS := ["07:30", "13:00", "19:30", "23:30"]

const RADIO_STATIONS := [
	{
		"id": 0,
		"freq": "104.2",
		"mhz": 104.2,
		"band": "FM",
		"name": "Ночная Варшава",
		"desc": "Нуар-пианино и дождь",
		"color": Color(0.92, 0.56, 0.24, 1.0),
		"folder": "res://Assets/Audio/Radio/Retro",
		"fallback": [
			"res://Assets/Audio/Music/Scenes/warsaw_noir.ogg",
			"res://Assets/Audio/Music/WorldMap/Beauty_chosic.com_.ogg",
		],
	},
	{
		"id": 1,
		"freq": "98.6",
		"mhz": 98.6,
		"band": "FM",
		"name": "Шпионский грув",
		"desc": "Секретная частота Отдела-4",
		"color": Color(0.24, 0.86, 0.56, 1.0),
		"folder": "res://Assets/Audio/Radio/Podcast",
		"fallback": [
			"res://Assets/Audio/Music/Scenes/spy_groove.ogg",
			"res://Assets/Audio/Music/Scenes/intro_detective_pulse.ogg",
			"res://Assets/Audio/Music/Intro/Latvian-Spy.ogg",
		],
	},
	{
		"id": 2,
		"freq": "88.5",
		"mhz": 88.5,
		"band": "FM",
		"name": "Двор и классика",
		"desc": "Радио с кухни шефа Марио",
		"color": Color(0.95, 0.76, 0.28, 1.0),
		"folder": "res://Assets/Audio/Radio/Classic",
		"fallback": [
			"res://Assets/Audio/Music/Scenes/italian_tarantella.ogg",
			"res://Assets/Audio/Music/WorldMap/Beauty_chosic.com_.ogg",
		],
	},
	{
		"id": 3,
		"freq": "107.1",
		"mhz": 107.1,
		"band": "FM",
		"name": "Штабная волна",
		"desc": "Эфир генерала Джонни",
		"color": Color(0.92, 0.32, 0.30, 1.0),
		"folder": "res://Assets/Audio/Radio/News",
		"fallback": [
			"res://Assets/Audio/Music/Menu/menu.ogg",
			"res://Assets/Audio/Music/Scenes/intro_detective_pulse.ogg",
		],
	},
]


# ============================================================
# КАСТОМНЫЕ ГРАФИЧЕСКИЕ ЭЛЕМЕНТЫ ТЕЛЕФОНА
# ============================================================

class StatusSignalBattery extends Control:
	var is_signal: bool = true
	var energy_pct: int = 100
	var dark_ink: bool = false

	func _draw() -> void:
		var fg := Color(0.10, 0.14, 0.20, 0.92) if dark_ink else Color(0.97, 0.96, 0.94, 0.95)
		if is_signal:
			for i in range(4):
				var bh := 4.0 + float(i) * 3.0
				draw_rect(Rect2(float(i) * 4.8, 14.0 - bh, 3.0, bh), fg, true)
		else:
			var bx := 1.0; var by := 2.0; var bw := 23.0; var bh := 12.0
			var fill_col := Color(0.88, 0.18, 0.22, 1.0) if energy_pct <= 25 else (Color(0.92, 0.68, 0.14, 1.0) if energy_pct <= 50 else Color(0.18, 0.78, 0.46, 1.0))
			draw_rect(Rect2(bx, by, bw, bh), fg, false, 1.6)
			draw_rect(Rect2(bx + bw, by + 3.0, 2.8, 6.0), fg, true)
			var fw := clampf(float(energy_pct) / 100.0, 0.0, 1.0) * (bw - 4.0)
			if fw > 1.0:
				draw_rect(Rect2(bx + 2.0, by + 2.0, fw, bh - 4.0), fill_col, true)


class BankCardArt extends Control:
	var in_oboyan: bool = false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Глубокий металлический градиент банковской карты (PKO Navy / Мир Emerald)
		var c0 := Color(0.08, 0.28, 0.22, 1.0) if in_oboyan else Color(0.06, 0.15, 0.34, 1.0)
		var c1 := Color(0.04, 0.16, 0.14, 1.0) if in_oboyan else Color(0.04, 0.09, 0.22, 1.0)
		draw_rect(Rect2(0, 0, w, h), c0, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.38, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(w * 0.16, h)
		]), c1)
		# Шёлковые декоративные дуги безопасности
		var arc_c := Color(0.95, 0.78, 0.32, 0.14) if not in_oboyan else Color(0.32, 0.92, 0.62, 0.14)
		draw_arc(Vector2(w - 30.0, h * 0.25), 95.0, 0.0, TAU, 48, arc_c, 2.0)
		draw_arc(Vector2(w - 30.0, h * 0.25), 132.0, 0.0, TAU, 48, arc_c, 1.5)
		# Золотой EMV-чип
		var cx := w - 58.0; var cy := 22.0
		draw_rect(Rect2(cx, cy, 36.0, 26.0), Color(0.92, 0.76, 0.34, 1.0), true)
		draw_rect(Rect2(cx + 1.0, cy + 1.0, 34.0, 24.0), Color(0.62, 0.48, 0.16, 0.75), false, 1.2)
		draw_line(Vector2(cx, cy + 9.0), Vector2(cx + 36.0, cy + 9.0), Color(0.55, 0.42, 0.14, 0.6), 1.2)
		draw_line(Vector2(cx, cy + 17.0), Vector2(cx + 36.0, cy + 17.0), Color(0.55, 0.42, 0.14, 0.6), 1.2)
		draw_line(Vector2(cx + 12.0, cy), Vector2(cx + 12.0, cy + 26.0), Color(0.55, 0.42, 0.14, 0.6), 1.2)
		draw_line(Vector2(cx + 24.0, cy), Vector2(cx + 24.0, cy + 26.0), Color(0.55, 0.42, 0.14, 0.6), 1.2)
		# Фирменные кольца MasterCart / МИР в правом нижнем углу
		if not in_oboyan:
			draw_circle(Vector2(w - 44.0, h - 24.0), 11.0, Color(0.90, 0.16, 0.18, 0.92))
			draw_circle(Vector2(w - 30.0, h - 24.0), 11.0, Color(0.96, 0.70, 0.14, 0.90))
		else:
			draw_rect(Rect2(w - 64.0, h - 32.0, 44.0, 16.0), Color(0.16, 0.74, 0.44, 0.92), true)


class AnalogRadioDial extends Control:
	var target_mhz: float = 98.6
	var cur_mhz: float = 98.6
	var playing: bool = false
	var accent: Color = Color(0.24, 0.86, 0.56, 1.0)
	var _t: float = 0.0
	var _bars: Array[float] = []

	func _ready() -> void:
		for _i in range(18):
			_bars.append(0.1)

	func _process(delta: float) -> void:
		_t += delta
		cur_mhz = lerpf(cur_mhz, target_mhz, clampf(delta * 8.0, 0.0, 1.0))
		var has_am := has_node("/root/AudioManager")
		for i in range(_bars.size()):
			var tgt := 0.06
			if playing:
				var spec := 0.0
				if has_am:
					var f0 := 60.0 + float(i) * 210.0
					spec = clampf(AudioManager.get_spectrum_magnitude(f0, f0 + 210.0) * 14.0, 0.0, 1.0)
				var wave := 0.25 + 0.55 * absf(sin(_t * (3.2 + float(i) * 0.42) + float(i) * 0.75))
				tgt = maxf(spec, wave * 0.68)
			_bars[i] = lerpf(_bars[i], tgt, clampf(delta * 12.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 40.0:
			return
		# Тёплое подсвеченное стекло аналоговой шкалы 88..108 MHz
		draw_rect(Rect2(0, 0, w, h), Color(0.08, 0.07, 0.06, 1.0), true)
		var dial_r := Rect2(10.0, 10.0, w - 20.0, 44.0)
		draw_rect(dial_r, Color(0.14, 0.11, 0.07, 1.0) if playing else Color(0.09, 0.09, 0.09, 1.0), true)
		draw_rect(dial_r, Color(0.86, 0.64, 0.30, 0.45 if playing else 0.18), false, 1.5)

		# Деления шкалы частот 88 — 108 MHz
		for step in range(41):
			var frac := float(step) / 40.0
			var x := lerpf(dial_r.position.x + 12.0, dial_r.end.x - 12.0, frac)
			var major := (step % 4 == 0)
			var y0 := dial_r.end.y - (18.0 if major else 10.0)
			var tick_c := Color(0.96, 0.84, 0.54, 0.85 if playing else 0.32) if major else Color(0.86, 0.72, 0.44, 0.38)
			draw_line(Vector2(x, y0), Vector2(x, dial_r.end.y - 3.0), tick_c, 1.6 if major else 1.0)

		# Живая красная стрелка тюнера!
		var needle_frac := clampf((cur_mhz - 88.0) / 20.0, 0.0, 1.0)
		var nx := lerpf(dial_r.position.x + 12.0, dial_r.end.x - 12.0, needle_frac)
		draw_line(Vector2(nx, dial_r.position.y + 3.0), Vector2(nx, dial_r.end.y - 2.0), Color(0.96, 0.22, 0.18, 1.0), 2.8)
		draw_circle(Vector2(nx, dial_r.position.y + 6.0), 3.5, Color(1.0, 0.45, 0.35, 1.0))

		# Живой 18-полосный светодиодный эквалайзер ниже шкалы
		var eq_top := 64.0
		var eq_h := h - eq_top - 10.0
		var n := _bars.size()
		var gap := 4.0
		var bw := (w - 20.0 - gap * float(n - 1)) / float(n)
		for i in range(n):
			var bh := maxf(3.0, _bars[i] * eq_h)
			var bx := 10.0 + float(i) * (bw + gap)
			var col := accent if playing else Color(0.32, 0.28, 0.24, 0.45)
			draw_rect(Rect2(bx, eq_top + eq_h - bh, bw, bh), col, true)
			if playing and bh > 10.0:
				draw_rect(Rect2(bx, eq_top + eq_h - bh, bw, 2.5), Color(1.0, 0.96, 0.86, 0.95), true)


class HardwareButtonsOverlay extends Control:
	func _draw() -> void:
		var w := size.x
		# Физические титановые кнопки на правой грани смартфона
		draw_rect(Rect2(w - 1.0, 152.0, 5.0, 52.0), Color(0.32, 0.34, 0.38, 1.0), true)
		draw_rect(Rect2(w - 1.0, 224.0, 5.0, 88.0), Color(0.28, 0.30, 0.34, 1.0), true)


# ============================================================
# СОСТОЯНИЕ И УЗЛЫ
# ============================================================

var _font_bold: Font = null
var _backdrop: ColorRect = null
var _phone_root: Control = null
var _screen_clip: Panel = null
var _wallpaper: TextureRect = null
var _app_surface: ColorRect = null
var _status_bar: HBoxContainer = null
var _sig_glyph: StatusSignalBattery = null
var _carrier_lbl: Label = null
var _time_lbl: Label = null
var _batt_lbl: Label = null
var _batt_glyph: StatusSignalBattery = null
var _app_bar: PanelContainer = null
var _app_bar_title: Label = null
var _app_back_btn: Button = null
var _content_box: VBoxContainer = null
var _home_gesture_btn: Button = null
var _slide_tween: Tween = null

var _current_app: String = "home"
var _active_chat_id: String = ""
var _case_tab: String = "tasks"
var _gallery_cat: String = "Все"

static var current_station: int = -1
static var radio_playlist: Array[String] = []
static var radio_track_idx: int = 0
static var radio_track_title: String = ""
var _radio_player: AudioStreamPlayer = null


func _ready() -> void:
	layer = 55
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)
	_build_chassis()
	_sync_radio_connection()
	_open_home()
	_animate_open()


func _make_style(bg: Color, radius: int = 14, border_w: int = 0, border_c: Color = Color.TRANSPARENT, pad_x: int = 12, pad_y: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_width_left = border_w
	s.border_width_right = border_w
	s.border_width_top = border_w
	s.border_width_bottom = border_w
	s.border_color = border_c
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _set_bold(ctrl: Control, sz: int, col: Color, shadow: bool = false) -> void:
	if _font_bold:
		ctrl.add_theme_font_override("font", _font_bold)
	ctrl.add_theme_font_size_override("font_size", sz)
	ctrl.add_theme_color_override("font_color", col)
	if shadow:
		ctrl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
		ctrl.add_theme_constant_override("shadow_offset_y", 2)


func _set_reg(ctrl: Control, sz: int, col: Color) -> void:
	ctrl.add_theme_font_size_override("font_size", sz)
	ctrl.add_theme_color_override("font_color", col)


func _build_chassis() -> void:
	# Мягкое затемнение карты за смартфоном (клик снаружи закрывает)
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.015, 0.02, 0.035, 0.52)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hide_phone()
	)
	add_child(_backdrop)

	_phone_root = Control.new()
	_phone_root.name = "AgentPhoneRoot"
	_phone_root.size = Vector2(PHONE_W, PHONE_H)
	_phone_root.position = Vector2((1920.0 - PHONE_W) * 0.5, 1080.0)
	_phone_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_phone_root)

	# 1. Глубокая реалистичная тень корпуса
	var drop_sh := Panel.new()
	drop_sh.position = Vector2(10.0, 14.0)
	drop_sh.size = Vector2(PHONE_W, PHONE_H)
	drop_sh.add_theme_stylebox_override("panel", _make_style(Color(0.0, 0.0, 0.01, 0.58), 44))
	drop_sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_root.add_child(drop_sh)

	# 2. Физические боковые кнопки
	var hw := HardwareButtonsOverlay.new()
	hw.size = Vector2(PHONE_W, PHONE_H)
	hw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_root.add_child(hw)

	# 3. Корпус смартфона (матовый тёмный титан, тонкая стальная кромка)
	var bezel := Panel.new()
	bezel.size = Vector2(PHONE_W, PHONE_H)
	var bz_s := _make_style(Color(0.075, 0.08, 0.095, 1.0), 42, 3, Color(0.28, 0.30, 0.35, 1.0), 0, 0)
	bezel.add_theme_stylebox_override("panel", bz_s)
	bezel.mouse_filter = Control.MOUSE_FILTER_STOP
	_phone_root.add_child(bezel)

	# 4. Внутренний стеклянный дисплей с обрезкой по скруглённым углам
	_screen_clip = Panel.new()
	_screen_clip.position = Vector2(11.0, 11.0)
	_screen_clip.size = Vector2(PHONE_W - 22.0, PHONE_H - 22.0)
	_screen_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_screen_clip.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.07, 0.10, 1.0), 33, 0, Color.TRANSPARENT, 0, 0))
	_phone_root.add_child(_screen_clip)

	# Живые рисованные обои Варшавы / Обояни!
	_wallpaper = TextureRect.new()
	_wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_clip.add_child(_wallpaper)

	# Подложка открытого приложения (прозрачная на главном экране, уникального цвета в каждом приложении!)
	_app_surface = ColorRect.new()
	_app_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_app_surface.color = Color(0, 0, 0, 0)
	_app_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_clip.add_child(_app_surface)

	# Камера-глазок вверху экрана (аккуратная капсула Huawei/Android)
	var cam_pill := Panel.new()
	cam_pill.position = Vector2((PHONE_W - 22.0) * 0.5 - 42.0, 8.0)
	cam_pill.size = Vector2(84.0, 18.0)
	cam_pill.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.035, 0.045, 0.96), 9, 0, Color.TRANSPARENT, 0, 0))
	cam_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_clip.add_child(cam_pill)

	# Строка состояния (Оператор + Сигнал / Время / Батарея = Энергия)
	_status_bar = HBoxContainer.new()
	_status_bar.position = Vector2(20.0, 10.0)
	_status_bar.size = Vector2(PHONE_W - 62.0, 22.0)
	_status_bar.add_theme_constant_override("separation", 6)
	_status_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_clip.add_child(_status_bar)

	_sig_glyph = StatusSignalBattery.new()
	_sig_glyph.is_signal = true
	_sig_glyph.custom_minimum_size = Vector2(19.0, 16.0)
	_sig_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_bar.add_child(_sig_glyph)

	_carrier_lbl = Label.new()
	_carrier_lbl.text = "ORZEŁ-5G"
	_set_bold(_carrier_lbl, 11, Color(0.97, 0.96, 0.94))
	_status_bar.add_child(_carrier_lbl)

	var mid_sp := Control.new()
	mid_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_bar.add_child(mid_sp)

	_time_lbl = Label.new()
	_time_lbl.text = "23:30"
	_set_bold(_time_lbl, 11, Color(0.97, 0.96, 0.94))
	_status_bar.add_child(_time_lbl)

	_batt_lbl = Label.new()
	_batt_lbl.text = "100%"
	_set_bold(_batt_lbl, 10, Color(0.97, 0.96, 0.94))
	_status_bar.add_child(_batt_lbl)

	_batt_glyph = StatusSignalBattery.new()
	_batt_glyph.is_signal = false
	_batt_glyph.custom_minimum_size = Vector2(28.0, 16.0)
	_batt_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_bar.add_child(_batt_glyph)

	# Шапка открытого приложения (перекрашивается под стиль каждого приложения!)
	_app_bar = PanelContainer.new()
	_app_bar.position = Vector2(0.0, 34.0)
	_app_bar.size = Vector2(PHONE_W - 22.0, 52.0)
	_app_bar.visible = false
	_screen_clip.add_child(_app_bar)

	var ab_h := HBoxContainer.new()
	ab_h.add_theme_constant_override("separation", 10)
	_app_bar.add_child(ab_h)

	_app_back_btn = Button.new()
	_app_back_btn.text = "Назад"
	_app_back_btn.custom_minimum_size = Vector2(74.0, 32.0)
	_app_back_btn.focus_mode = Control.FOCUS_NONE
	_app_back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_app_back_btn.pressed.connect(_on_back_pressed)
	ab_h.add_child(_app_back_btn)

	_app_bar_title = Label.new()
	_app_bar_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_app_bar_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ab_h.add_child(_app_bar_title)

	# Контент экрана
	_content_box = VBoxContainer.new()
	_content_box.position = Vector2(16.0, 42.0)
	_content_box.size = Vector2(PHONE_W - 54.0, PHONE_H - 96.0)
	_content_box.add_theme_constant_override("separation", 10)
	_screen_clip.add_child(_content_box)

	# Нижняя полоска-жест («Домой» / «Закрыть» — как на современном смартфоне, никогда ничего не перекрывает!)
	_home_gesture_btn = Button.new()
	_home_gesture_btn.position = Vector2((PHONE_W - 22.0) * 0.5 - 78.0, PHONE_H - 42.0)
	_home_gesture_btn.size = Vector2(156.0, 20.0)
	_home_gesture_btn.flat = true
	_home_gesture_btn.focus_mode = Control.FOCUS_NONE
	_home_gesture_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_home_gesture_btn.pressed.connect(func():
		_play_click()
		if _current_app != "home":
			_open_home()
		else:
			hide_phone()
	)
	var pill := Panel.new()
	pill.position = Vector2(18.0, 7.0)
	pill.size = Vector2(120.0, 5.0)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _make_style(Color(0.95, 0.95, 0.96, 0.72), 3, 0, Color.TRANSPARENT, 0, 0))
	_home_gesture_btn.add_child(pill)
	_screen_clip.add_child(_home_gesture_btn)

	# Каноничная бумажная наклейка из Бедронки — аккуратно приклеена СНАРУЖИ на нижнем правом краю рамки (ничего не перекрывает!)
	var sticker := PanelContainer.new()
	sticker.position = Vector2(PHONE_W - 122.0, PHONE_H - 14.0)
	sticker.rotation_degrees = -6.5
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sts := _make_style(Color(0.96, 0.78, 0.14, 1.0), 4, 2, Color(0.78, 0.14, 0.16, 1.0), 8, 2)
	sticker.add_theme_stylebox_override("panel", sts)
	var stl := Label.new()
	stl.text = "-50% BIEDRONKA"
	_set_bold(stl, 10, Color(0.14, 0.06, 0.04, 1.0))
	sticker.add_child(stl)
	_phone_root.add_child(sticker)


func _play_click() -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event("ui_click")


func _animate_open() -> void:
	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
	if has_node("/root/AudioManager"):
		AudioManager.play_event("phone_open")
	_backdrop.modulate.a = 0.0
	_phone_root.position.y = 1080.0
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(_backdrop, "modulate:a", 1.0, 0.24).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(_phone_root, "position:y", TARGET_Y, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func toggle() -> void:
	if visible:
		hide_phone()
	else:
		show()
		_sync_radio_connection()
		_open_home()
		_animate_open()


func hide_phone() -> void:
	if not visible:
		return
	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
	if has_node("/root/AudioManager"):
		AudioManager.play_event("phone_close")
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.tween_property(_backdrop, "modulate:a", 0.0, 0.22)
	_slide_tween.tween_property(_phone_root, "position:y", 1080.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_slide_tween.chain().tween_callback(hide)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _current_app != "home":
			_on_back_pressed()
		else:
			hide_phone()
		get_viewport().set_input_as_handled()


func _on_back_pressed() -> void:
	_play_click()
	if _current_app == "chat_thread":
		_open_comms()
	elif _current_app == "photo_view":
		_open_gallery()
	else:
		_open_home()


func _setup_screen(surface_col: Color, dark_status_ink: bool, show_bar: bool, title_txt: String = "", bar_bg: Color = Color(0.1, 0.1, 0.14), bar_fg: Color = Color.WHITE, back_bg: Color = Color(1, 1, 1, 0.15)) -> void:
	for c in _content_box.get_children():
		c.queue_free()

	var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
	var wp_path := WP_OBOYAN if in_oboyan else WP_WARSAW
	if ResourceLoader.exists(wp_path):
		_wallpaper.texture = load(wp_path)

	_app_surface.color = surface_col

	var time_idx := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	var energy := clampi(int(Variables.get_variable("energy", 100)), 0, 100)
	var ink := Color(0.10, 0.14, 0.20, 0.94) if dark_status_ink else Color(0.97, 0.96, 0.94, 0.96)
	_sig_glyph.dark_ink = dark_status_ink
	_sig_glyph.queue_redraw()
	_batt_glyph.dark_ink = dark_status_ink
	_batt_glyph.energy_pct = energy
	_batt_glyph.queue_redraw()
	_carrier_lbl.text = "МТС-РОУМИНГ" if in_oboyan else "ORZEŁ-5G"
	_set_bold(_carrier_lbl, 10, ink)
	_time_lbl.text = TIME_HOURS[time_idx]
	_set_bold(_time_lbl, 10, ink)
	_batt_lbl.text = "%d%%" % energy
	_set_bold(_batt_lbl, 10, ink)

	# Перекрашиваем нижнюю полоску-жест под светлую/тёмную тему экрана
	var pill_node := _home_gesture_btn.get_child(0) as Panel
	if pill_node:
		pill_node.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.14, 0.20, 0.45) if dark_status_ink else Color(0.96, 0.96, 0.98, 0.72), 3, 0, Color.TRANSPARENT, 0, 0))

	_app_bar.visible = show_bar
	if show_bar:
		_app_bar.add_theme_stylebox_override("panel", _make_style(bar_bg, 0, 0, Color.TRANSPARENT, 14, 8))
		_app_bar_title.text = title_txt
		_set_bold(_app_bar_title, 16, bar_fg)
		_app_back_btn.add_theme_stylebox_override("normal", _make_style(back_bg, 10, 0, Color.TRANSPARENT, 10, 4))
		_app_back_btn.add_theme_stylebox_override("hover", _make_style(back_bg.lightened(0.14), 10, 0, Color.TRANSPARENT, 10, 4))
		_app_back_btn.add_theme_stylebox_override("pressed", _make_style(back_bg.darkened(0.1), 10, 0, Color.TRANSPARENT, 10, 4))
		_set_bold(_app_back_btn, 12, bar_fg)
		_content_box.position = Vector2(14.0, 96.0)
		_content_box.size = Vector2(PHONE_W - 50.0, PHONE_H - 144.0)
	else:
		_content_box.position = Vector2(18.0, 44.0)
		_content_box.size = Vector2(PHONE_W - 58.0, PHONE_H - 92.0)


func _make_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return sc


func _refresh_worldmap_hud() -> void:
	var p := get_parent()
	if p:
		if p.has_method("_update_time_hud"):
			p._update_time_hud()
		if p.has_method("_update_quest_banner"):
			p._update_quest_banner()


# ============================================================
# ИГРОВЫЕ ДАННЫЕ (ЦЕЛИ, ЧАТЫ, КОЛЛЕКЦИЯ, КУПОН)
# ============================================================

func _is_coupon_ready() -> bool:
	var day := maxi(int(Variables.get_variable("current_day", 1)), 1)
	return int(Variables.get_variable("biedronka_coupon_day", 0)) != day


func _count_valid_unlocked_photos() -> int:
	var gdata := GameGlobal.get_gallery_data()
	var unlocked := GameGlobal.get_unlocked_photos()
	var cnt := 0
	for pid in gdata:
		if pid in unlocked:
			cnt += 1
	return cnt


func _get_active_objective_summary() -> Dictionary:
	var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
	var is_night := int(Variables.get_variable("current_time", 0)) == 3
	if not in_oboyan:
		var ac := int(Variables.get_variable("academy_stage", 0))
		var hq := int(Variables.get_variable("hq_briefed", 0))
		var fv := int(Variables.get_variable("factory_visit_count", 0))
		var heist := int(Variables.get_variable("factory_heist_done", 0)) == 1
		var ticket := int(Variables.get_variable("warsaw_ticket_bought", 0)) == 1
		var dl := int(Variables.get_variable("days_left", 7))
		if int(Variables.get_variable("warsaw_prologue_stage", 0)) != 1:
			return {"tag": "ПРОЛОГ", "title": "Выйти на след в Варшаве", "sub": "Изучи переулки и поговори со связным."}
		elif ac < 5:
			return {"tag": "АКАДЕМИЯ %d/5" % ac, "title": "Отбор у генерала Джонни", "sub": "Ночью выспись дома, днём — в Академию." if is_night else "Явись в Академию Разведки — этап %d." % (ac + 1)}
		elif hq == 0:
			return {"tag": "ШТАБ", "title": "Получить задание у генерала", "sub": "Подземный бункер открыт днём."}
		elif heist and ticket:
			return {"tag": "ЭВАКУАЦИЯ", "title": "Срочно на Вокзал — в Обоянь!", "sub": "Паспорт и компромат готовы. Осталось дн.: %d" % maxi(dl, 0)}
		else:
			var s1 := "Компромат добыт" if heist else ("Завод Обломова: %d/4 смен" % fv)
			var s2 := "Билет куплен" if ticket else ("Билет у Шломо: %d / 60 zł" % GameGlobal.player_money)
			return {"tag": "ОСТ. %d ДН." % maxi(dl, 0), "title": "Операция «Варшава»", "sub": "%s · %s" % [s1, s2]}
	else:
		var susp := int(Variables.get_variable("suspicion_level", 0))
		if int(Variables.get_variable("oboyan_act1_done", 0)) == 0:
			return {"tag": "ОБОЯНЬ · АКТ I", "title": "Зарегистрироваться в городе", "sub": "Встреться с Анной и закрепи легенду Марека."}
		elif int(Variables.get_variable("oboyan_act2_done", 0)) == 0:
			return {"tag": "РИСК %d%%" % susp, "title": "Войти в доверие к местным", "sub": "Выясни правду о заводе и связях Обломова."}
		elif int(Variables.get_variable("oboyan_act3_done", 0)) == 0:
			return {"tag": "ПРОВЕРКА %d%%" % susp, "title": "Выдержать допрос Волкова", "sub": "Любая оговорка раскроет прикрытие."}
		return {"tag": "ФИНАЛ", "title": "Операция завершена", "sub": "Доклад отправлен в центр."}


func _get_chat_threads() -> Array[Dictionary]:
	var threads: Array[Dictionary] = []
	var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
	var ac := int(Variables.get_variable("academy_stage", 0))
	var hq := int(Variables.get_variable("hq_briefed", 0)) == 1
	var fv := int(Variables.get_variable("factory_visit_count", 0))
	var heist := int(Variables.get_variable("factory_heist_done", 0)) == 1
	var ticket := int(Variables.get_variable("warsaw_ticket_bought", 0)) == 1

	# 1. ГЕНЕРАЛ ДЖОННИ
	var j_msgs: Array[Dictionary] = []
	if ac < 5:
		j_msgs.append({"from": "them", "time": "09:12", "text": "Связь проверена. Не сломай казённый аппарат, боец — он на балансе отдела."})
	else:
		j_msgs.append({"from": "them", "time": "10:40", "text": "Поздравляю с выпуском, Агент Ноль. Жду в бункере — есть дело на миллион злотых (бюджет: ноль)."})
	if hq:
		j_msgs.append({"from": "them", "time": "13:15", "text": "Напоминаю: 60 zł Шломо за чистый паспорт, компромат с завода Обломова и на поезд. У тебя ровно неделя."})
	if heist:
		j_msgs.append({"from": "them", "time": "21:05", "text": "Чёрная бухгалтерия у тебя? Красавец! Хватай билет у Шломо и рви на вокзал, пока охрана не перекрыла квартал."})
	if in_oboyan:
		j_msgs.append({"from": "them", "time": "08:00", "text": "Марек, в Обояни работает ФСБ — держи канал тихим и не свети наклейкой Бедронки на людях."})

	var j_var := "phone_reply_johnny_stipend"
	var j_replies: Array[Dictionary] = []
	if hq and int(Variables.get_variable(j_var, 0)) == 0:
		j_replies = [
			{"label": "Выбить суточные у штаба (+15 zł)", "var_key": j_var, "money": 15, "money_reason": "Суточные от генерала Джонни", "karma": 0},
			{"label": "Отчитаться по уставу (+Карма)", "var_key": j_var, "money": 0, "karma": 10},
		]
	elif int(Variables.get_variable(j_var, 0)) == 1:
		j_msgs.append({"from": "you", "time": "14:02", "text": "Товарищ генерал, на одном энтузиазме не уеду. Скиньте хоть на кебаб!"})
		j_msgs.append({"from": "them", "time": "14:03", "text": "Ладно, перевёл 15 zł из фонда на гантели. Больше не проси!"})
	elif int(Variables.get_variable(j_var, 0)) == 2:
		j_msgs.append({"from": "you", "time": "14:02", "text": "Принял, сэр. Выполню задачу в срок, расходов не требуется."})
		j_msgs.append({"from": "them", "time": "14:03", "text": "Вот это хватка! Внёс благодарность в личное дело."})

	threads.append({
		"id": "johnny", "name": "Генерал Джонни", "role": "Штаб разведки · В сети",
		"portrait": "res://danilassets/characters/Polishcompany/PolishGeneral/chief_neutral.png",
		"accent": Color(0.92, 0.72, 0.22), "messages": j_msgs, "replies": j_replies, "unread": not j_replies.is_empty(),
	})

	# 2. ШЛОМО
	if hq or int(Variables.get_variable("shlomo_intro_done", 0)) == 1:
		var s_msgs: Array[Dictionary] = [
			{"from": "them", "time": "11:20", "text": "Молодой человек, часы тикают, а билеты до Обояни сами себя не купят."},
		]
		if ticket:
			s_msgs.append({"from": "them", "time": "16:10", "text": "Документы на имя Марека Ковальского оформлены чисто. Берегите себя на границе."})
		else:
			var need := maxi(60 - GameGlobal.player_money, 0)
			if need == 0:
				s_msgs.append({"from": "them", "time": "15:40", "text": "У вас уже хватает на пакет документов (60 zł). Жду днём в антикварной лавке."})
			else:
				s_msgs.append({"from": "them", "time": "15:40", "text": "Цена вопроса — ровно 60 zł. Вам осталось добрать ещё %d zł." % need})

		var s_var := "phone_reply_shlomo_tip"
		var s_replies: Array[Dictionary] = []
		if not ticket and int(Variables.get_variable(s_var, 0)) == 0:
			s_replies = [{"label": "Спросить, где быстро заработать", "var_key": s_var, "karma": 5}]
		elif int(Variables.get_variable(s_var, 0)) > 0:
			s_msgs.append({"from": "you", "time": "16:05", "text": "Шломо, где в квартале быстро поднять злотых?"})
			s_msgs.append({"from": "them", "time": "16:06", "text": "У Марио на кухне, на сменах у Обломова или вечером в «21» в подсобке."})

		threads.append({
			"id": "shlomo", "name": "Шломо", "role": "Антикварная лавка",
			"portrait": "res://danilassets/characters/Evrey/shlomo_neutral.png",
			"accent": Color(0.86, 0.24, 0.28), "messages": s_msgs, "replies": s_replies, "unread": not s_replies.is_empty(),
		})

	# 3. ШЕФ МАРИО
	if hq or GameGlobal.is_character_met("mario"):
		var m_msgs: Array[Dictionary] = [
			{"from": "them", "time": "12:15", "text": "Эй, Данила! Печь горит, тесто поднялось! Забегай в пиццерию — и подработаешь, и поешь по-человечески."},
		]
		var m_var := "phone_reply_mario_snack"
		var m_replies: Array[Dictionary] = []
		if int(Variables.get_variable(m_var, 0)) == 0:
			m_replies = [{"label": "Похвалить соус (+Карма, +15 Сытость)", "var_key": m_var, "karma": 8, "hunger_delta": 15}]
		else:
			m_msgs.append({"from": "you", "time": "12:30", "text": "Шеф, ваша «Маргарита» спасает лучше любого пайка!"})
			m_msgs.append({"from": "them", "time": "12:31", "text": "Mamma mia! Передал горячий кусок с курьером за счёт заведения!"})

		threads.append({
			"id": "mario", "name": "Шеф Марио", "role": "Пиццерия «У Марио»",
			"portrait": "res://danilassets/characters/Mario/povar_happy.png",
			"accent": Color(0.95, 0.46, 0.20), "messages": m_msgs, "replies": m_replies, "unread": not m_replies.is_empty(),
		})

	# 4. РАБОЧИЙ С ЗАВОДА
	if fv >= 1:
		var w_msgs: Array[Dictionary] = [
			{"from": "them", "time": "18:45", "text": "Новенький, заглядывай вечером в бар «Три Короны». Эрика знает, куда уходят ночные фуры Обломова."},
		]
		if fv >= 3 and not heist:
			w_msgs.append({"from": "them", "time": "20:10", "text": "Бронислав сегодня на взводе. Если хочешь проверить его кабинет — завтра последний шанс."})
		threads.append({
			"id": "worker", "name": "Инсайдер цеха", "role": "Завод Обломова",
			"portrait": "res://Characters/Worker/worker_neutral.png",
			"accent": Color(0.32, 0.68, 0.92), "messages": w_msgs, "replies": [], "unread": false,
		})

	# 5. АННА (Обоянь)
	if in_oboyan:
		var a_msgs: Array[Dictionary] = [
			{"from": "them", "time": "09:30", "text": "Добрый день, пан Марек! Добро пожаловать в Обоянь. Если понадобятся справки — пишите."},
		]
		if int(Variables.get_variable("oboyan_act2_done", 0)) == 1:
			a_msgs.append({"from": "them", "time": "17:20", "text": "Марек, осторожнее: сегодня в администрацию заходил майор Волков, спрашивал про вашу регистрацию."})
		threads.append({
			"id": "anna", "name": "Анна", "role": "Администрация Обояни",
			"portrait": "res://Characters/Sophia/sophia_neutral.png",
			"accent": Color(0.24, 0.78, 0.56), "messages": a_msgs, "replies": [], "unread": false,
		})

	return threads


func _count_unread_chats() -> int:
	var n := 0
	for t in _get_chat_threads():
		if bool(t.get("unread", false)):
			n += 1
	return n


# ============================================================
# ГЛАВНЫЙ ЭКРАН СМАРТФОНА (ЖИВЫЕ ОБОИ + ЧАСЫ + УВЕДОМЛЕНИЕ + 8 ИКОНОК)
# ============================================================

func _open_home() -> void:
	_current_app = "home"
	# Лёгкая кинематографичная дымка (0.16), чтобы красивые рисованные обои Варшавы/Обояни сияли на всю высоту!
	_setup_screen(Color(0.03, 0.04, 0.07, 0.16), false, false)

	var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
	var time_idx := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	var day := maxi(int(Variables.get_variable("current_day", 1)), 1)
	var dl := int(Variables.get_variable("days_left", -1))

	# 1. ВОЗДУШНЫЕ ЧАСЫ И ПОГОДА ПРЯМО НАД НЕБОМ ОБОЕВ
	var hero := VBoxContainer.new()
	hero.add_theme_constant_override("separation", 2)
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	var top_sp := Control.new()
	top_sp.custom_minimum_size = Vector2(0.0, 8.0)
	hero.add_child(top_sp)

	var big_clock := Label.new()
	big_clock.text = TIME_HOURS[time_idx]
	big_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_bold(big_clock, 56, Color(0.99, 0.98, 0.95), true)
	hero.add_child(big_clock)

	var sub_city := "%s · День %d · %s" % ["Обоянь" if in_oboyan else "Варшава", day, TIME_NAMES[time_idx]]
	if dl >= 0 and not in_oboyan and int(Variables.get_variable("hq_briefed", 0)) == 1:
		sub_city += " · Ост. %d дн." % dl
	var date_l := Label.new()
	date_l.text = sub_city
	date_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_bold(date_l, 12, Color(0.94, 0.86, 0.68), true)
	hero.add_child(date_l)
	_content_box.add_child(hero)

	# 2. КОМПАКТНАЯ МАТОВАЯ КАРТОЧКА ТЕКУЩЕЙ ЦЕЛИ (КАК PUSH-УВЕДОМЛЕНИЕ НА ЭКРАНЕ)
	var obj := _get_active_objective_summary()
	var push_btn := Button.new()
	push_btn.flat = true
	push_btn.focus_mode = Control.FOCUS_NONE
	push_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	push_btn.custom_minimum_size = Vector2(0.0, 68.0)
	push_btn.pressed.connect(func():
		_play_click()
		_case_tab = "tasks"
		_open_case()
	)
	var push_p := PanelContainer.new()
	push_p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	push_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	push_p.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.08, 0.13, 0.78), 16, 1, Color(1, 1, 1, 0.22), 14, 9))
	push_btn.add_child(push_p)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	push_p.add_child(pv)

	var ph := HBoxContainer.new()
	var p_app := Label.new()
	p_app.text = "ОТДЕЛ-4 · %s" % str(obj["tag"])
	p_app.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_bold(p_app, 10, Color(0.98, 0.76, 0.28))
	ph.add_child(p_app)
	var p_bal := Label.new()
	p_bal.text = GameGlobal.format_money(GameGlobal.player_money)
	_set_bold(p_bal, 11, Color(0.42, 0.92, 0.62))
	ph.add_child(p_bal)
	pv.add_child(ph)

	var p_title := Label.new()
	p_title.text = str(obj["title"])
	p_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_set_bold(p_title, 13, Color(0.98, 0.98, 0.98))
	pv.add_child(p_title)

	var p_sub := Label.new()
	p_sub.text = str(obj["sub"])
	p_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_set_reg(p_sub, 11, Color(0.80, 0.84, 0.90))
	pv.add_child(p_sub)
	_content_box.add_child(push_btn)

	# Воздушная пауза, чтобы было видно Дворец культуры / Собор на обоях!
	var air := Control.new()
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_box.add_child(air)

	# 3. ЖИВОЙ МИНИ-ПЛЕЕР РАДИО НАД ИКОНКАМИ (появляется, только когда радио играет!)
	if _is_radio_active() and current_station >= 0 and current_station < RADIO_STATIONS.size():
		var mp := PanelContainer.new()
		mp.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.08, 0.07, 0.84), 14, 1, Color(0.92, 0.68, 0.28, 0.45), 12, 7))
		var mph := HBoxContainer.new()
		mph.add_theme_constant_override("separation", 8)
		mp.add_child(mph)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(8.0, 8.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = Color(0.24, 0.92, 0.56)
		mph.add_child(dot)
		var ml := Label.new()
		ml.text = "FM %s · %s" % [RADIO_STATIONS[current_station]["freq"], radio_track_title]
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ml.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_set_bold(ml, 11, Color(0.98, 0.94, 0.84))
		mph.add_child(ml)
		var stop_m := Button.new()
		stop_m.text = "Стоп"
		stop_m.custom_minimum_size = Vector2(54.0, 24.0)
		stop_m.focus_mode = Control.FOCUS_NONE
		stop_m.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		stop_m.add_theme_stylebox_override("normal", _make_style(Color(0.76, 0.18, 0.20, 0.9), 8, 0, Color.TRANSPARENT, 6, 2))
		_set_bold(stop_m, 10, Color.WHITE)
		stop_m.pressed.connect(func():
			current_station = -1
			radio_track_title = ""
			if has_node("/root/AudioManager"):
				AudioManager.play_event("radio_close")
				AudioManager.stop_radio()
			_open_home()
		)
		mph.add_child(stop_m)
		_content_box.add_child(mp)

	# 4. ПОЛУПРОЗРАЧНАЯ СТЕКЛЯННАЯ ПАНЕЛЬ С 8 АВТОРСКИМИ ИКОНКАМИ ПРИЛОЖЕНИЙ (4×2)
	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.11, 0.68), 24, 1, Color(1, 1, 1, 0.18), 14, 16))
	_content_box.add_child(tray)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 16)
	tray.add_child(grid)

	var unread := _count_unread_chats()
	var coupon_badge := 1 if _is_coupon_ready() else 0

	_add_app_icon(grid, ICON_COMMS, "Связь", unread, false, func(): _open_comms())
	_add_app_icon(grid, ICON_CASE, "Задачи", 0, false, func(): _open_case())
	_add_app_icon(grid, ICON_DOSSIER, "Досье", 0, false, func(): _open_dossier())
	_add_app_icon(grid, ICON_GALLERY, "Галерея", 0, false, func(): _open_gallery())

	_add_app_icon(grid, ICON_BANK, "Банк", 0, false, func(): _open_bank())
	_add_app_icon(grid, ICON_EPUAP, "ePUAP", 0, false, func(): _open_epuap())
	_add_app_icon(grid, ICON_SHOP, "Бедронка", coupon_badge, false, func(): _open_shop())
	_add_app_icon(grid, ICON_RADIO, "Радио", 0, _is_radio_active(), func(): _open_radio())


func _add_app_icon(parent: GridContainer, icon_path: String, label_txt: String, badge: int, on_air: bool, cb: Callable) -> void:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_theme_constant_override("separation", 5)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(78.0, 78.0)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.pivot_offset = Vector2(39.0, 39.0)

	# Мягкая тень под каждой иконкой
	var sh := Panel.new()
	sh.position = Vector2(4.0, 6.0)
	sh.size = Vector2(70.0, 70.0)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.add_theme_stylebox_override("panel", _make_style(Color(0, 0, 0, 0.45), 18, 0, Color.TRANSPARENT, 0, 0))
	holder.add_child(sh)

	var btn := TextureButton.new()
	btn.position = Vector2(2.0, 2.0)
	btn.size = Vector2(74.0, 74.0)
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ResourceLoader.exists(icon_path):
		btn.texture_normal = load(icon_path)
	btn.mouse_entered.connect(func():
		if has_node("/root/AudioManager"):
			AudioManager.play_event("ui_hover")
		var tw := create_tween()
		tw.tween_property(holder, "scale", Vector2(1.09, 1.09), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		var tw := create_tween()
		tw.tween_property(holder, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(func():
		_play_click()
		cb.call()
	)
	holder.add_child(btn)

	if badge > 0:
		var bp := PanelContainer.new()
		bp.position = Vector2(54.0, -2.0)
		bp.custom_minimum_size = Vector2(24.0, 22.0)
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_discount := (icon_path == ICON_SHOP)
		bp.add_theme_stylebox_override("panel", _make_style(Color(0.95, 0.72, 0.12) if is_discount else Color(0.90, 0.16, 0.22), 11, 2, Color.WHITE, 4, 0))
		var bl := Label.new()
		bl.text = "%" if is_discount else str(badge)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_set_bold(bl, 10, Color(0.12, 0.06, 0.02) if is_discount else Color.WHITE)
		bp.add_child(bl)
		holder.add_child(bp)
	elif on_air:
		var dot := Panel.new()
		dot.position = Vector2(60.0, 2.0)
		dot.size = Vector2(14.0, 14.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", _make_style(Color(0.18, 0.88, 0.52), 7, 2, Color.WHITE, 0, 0))
		holder.add_child(dot)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_bold(lbl, 11, Color(0.97, 0.97, 0.98), true)

	cell.add_child(holder)
	cell.add_child(lbl)
	parent.add_child(cell)


# ============================================================
# 1. «СВЯЗЬ» — ИЗУМРУДНЫЙ ШИФРОМЕССЕНДЖЕР (ТЕМА: DARK SIGNAL TEAL)
# ============================================================

func _open_comms() -> void:
	_current_app = "comms"
	_setup_screen(Color(0.055, 0.095, 0.10, 0.97), false, true, "Связь · Шифрочат", Color(0.08, 0.17, 0.16, 1.0), Color(0.95, 0.98, 0.96), Color(0.16, 0.34, 0.30, 1.0))

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	_content_box.add_child(sc)

	for th in _get_chat_threads():
		var btn := Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(0.0, 76.0)

		var card := PanelContainer.new()
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var unread: bool = bool(th["unread"])
		card.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.17, 0.17, 1.0) if unread else Color(0.08, 0.13, 0.14, 0.95), 14, 1, Color(0.22, 0.72, 0.56, 0.65) if unread else Color(1, 1, 1, 0.08), 10, 8))
		btn.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(hb)

		# Аватар персонажа (clip_contents = true — без вложенного clip_children!)
		var av_p := Panel.new()
		av_p.custom_minimum_size = Vector2(54.0, 56.0)
		av_p.clip_contents = true
		av_p.add_theme_stylebox_override("panel", _make_style(th["accent"], 8, 0, Color.TRANSPARENT, 0, 0))
		av_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var av := TextureRect.new()
		av.position = Vector2(0.0, 2.0)
		av.size = Vector2(54.0, 108.0)
		av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if ResourceLoader.exists(str(th["portrait"])):
			av.texture = load(str(th["portrait"]))
		av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		av_p.add_child(av)
		hb.add_child(av_p)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 2)
		hb.add_child(tv)

		var top := HBoxContainer.new()
		var nl := Label.new()
		nl.text = str(th["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_set_bold(nl, 14, Color(0.95, 0.98, 0.97))
		top.add_child(nl)
		if unread:
			var tag := PanelContainer.new()
			tag.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.72, 0.50), 8, 0, Color.TRANSPARENT, 7, 1))
			var tl := Label.new()
			tl.text = "Ответить"
			_set_bold(tl, 10, Color(0.04, 0.12, 0.08))
			tag.add_child(tl)
			top.add_child(tag)
		tv.add_child(top)

		var rl := Label.new()
		rl.text = str(th["role"])
		_set_reg(rl, 10, Color(0.45, 0.76, 0.68))
		tv.add_child(rl)

		var msgs: Array = th["messages"]
		var pl := Label.new()
		pl.text = str(msgs[msgs.size() - 1]["text"]) if not msgs.is_empty() else ""
		pl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_set_reg(pl, 11, Color(0.72, 0.80, 0.80))
		tv.add_child(pl)

		var tid := str(th["id"])
		btn.pressed.connect(func():
			_play_click()
			_open_chat_thread(tid)
		)
		vb.add_child(btn)


func _open_chat_thread(thread_id: String) -> void:
	_current_app = "chat_thread"
	_active_chat_id = thread_id
	var target: Dictionary = {}
	for t in _get_chat_threads():
		if str(t["id"]) == thread_id:
			target = t
			break
	if target.is_empty():
		_open_comms()
		return

	_setup_screen(Color(0.055, 0.095, 0.10, 0.97), false, true, str(target["name"]), Color(0.08, 0.17, 0.16, 1.0), Color(0.95, 0.98, 0.96), Color(0.16, 0.34, 0.30, 1.0))

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	_content_box.add_child(sc)

	var msgs: Array = target["messages"]
	for m in msgs:
		var is_you := str(m.get("from", "them")) == "you"
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if is_you:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(54.0, 1.0)
			row.add_child(sp)

		var bub := PanelContainer.new()
		bub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_c := Color(0.11, 0.42, 0.35, 1.0) if is_you else Color(0.12, 0.18, 0.20, 1.0)
		bub.add_theme_stylebox_override("panel", _make_style(bg_c, 16, 0, Color.TRANSPARENT, 13, 9))

		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 3)
		var ml := Label.new()
		ml.text = str(m.get("text", ""))
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_set_reg(ml, 13, Color(0.96, 0.98, 0.97))
		bv.add_child(ml)

		var tm := Label.new()
		tm.text = str(m.get("time", "13:00"))
		tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_set_reg(tm, 9, Color(0.68, 0.84, 0.80) if is_you else Color(0.55, 0.66, 0.68))
		bv.add_child(tm)
		bub.add_child(bv)
		row.add_child(bub)

		if not is_you:
			var sp2 := Control.new()
			sp2.custom_minimum_size = Vector2(36.0, 1.0)
			row.add_child(sp2)
		vb.add_child(row)

	var replies: Array = target["replies"]
	if not replies.is_empty():
		var hint := Label.new()
		hint.text = "Быстрый ответ:"
		_set_bold(hint, 11, Color(0.45, 0.84, 0.68))
		_content_box.add_child(hint)
		for idx in range(replies.size()):
			var rep: Dictionary = replies[idx]
			var rbtn := Button.new()
			rbtn.text = str(rep["label"])
			rbtn.custom_minimum_size = Vector2(0.0, 42.0)
			rbtn.focus_mode = Control.FOCUS_NONE
			rbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			rbtn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.48, 0.38, 1.0), 12, 1, Color(0.32, 0.86, 0.66, 0.55), 12, 8))
			rbtn.add_theme_stylebox_override("hover", _make_style(Color(0.18, 0.58, 0.46, 1.0), 12, 1, Color(0.50, 0.95, 0.78, 0.85), 12, 8))
			_set_bold(rbtn, 12, Color.WHITE)
			var choice_idx := idx + 1
			rbtn.pressed.connect(func():
				_play_click()
				Variables.add_variable(str(rep["var_key"]), choice_idx)
				var dm := int(rep.get("money", 0))
				if dm > 0:
					GameGlobal.add_money(dm, str(rep.get("money_reason", "Перевод по связи")))
				var dk := int(rep.get("karma", 0))
				if dk != 0:
					KarmaManager.add_karma(dk)
				var dh := int(rep.get("hunger_delta", 0))
				if dh != 0:
					Variables.add_variable("hunger", clampi(int(Variables.get_variable("hunger", 100)) + dh, 0, 100))
				if has_node("/root/AudioManager"):
					AudioManager.play_event("notification")
				_refresh_worldmap_hud()
				_open_chat_thread(thread_id)
			)
			_content_box.add_child(rbtn)


# ============================================================
# 2. «ЗАДАЧИ» — ТЁПЛАЯ КРАФТОВАЯ ПАПКА ДЕЛА (ТЕМА: ARCHIVAL PAPER & INK)
# ============================================================

func _open_case() -> void:
	_current_app = "case"
	# Тёплая архивная бумага (#EFE7D6) + вишнёвый переплёт — контраст 100% против тёмных экранов!
	_setup_screen(Color(0.94, 0.90, 0.83, 0.98), true, true, "Папка дела", Color(0.56, 0.12, 0.15, 1.0), Color(0.99, 0.96, 0.92), Color(0.42, 0.08, 0.11, 1.0))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_content_box.add_child(tabs)
	for pair in [["tasks", "Приказы"], ["clues", "Улики"]]:
		var tid: String = pair[0]
		var active := (_case_tab == tid)
		var tb := Button.new()
		tb.text = pair[1]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 34.0)
		tb.focus_mode = Control.FOCUS_NONE
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.add_theme_stylebox_override("normal", _make_style(Color(0.68, 0.14, 0.17) if active else Color(0.84, 0.78, 0.68), 10, 0, Color.TRANSPARENT, 10, 4))
		_set_bold(tb, 12, Color.WHITE if active else Color(0.26, 0.20, 0.16))
		tb.pressed.connect(func():
			_play_click()
			_case_tab = tid
			_open_case()
		)
		tabs.add_child(tb)

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	_content_box.add_child(sc)

	if _case_tab == "tasks":
		var obj := _get_active_objective_summary()
		_add_paper_card(vb, str(obj["title"]), str(obj["sub"]), str(obj["tag"]), Color(0.72, 0.14, 0.18))
		var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
		if not in_oboyan:
			var ac := clampi(int(Variables.get_variable("academy_stage", 0)), 0, 5)
			var fv := clampi(int(Variables.get_variable("factory_visit_count", 0)), 0, 4)
			var heist := int(Variables.get_variable("factory_heist_done", 0)) == 1
			var ticket := int(Variables.get_variable("warsaw_ticket_bought", 0)) == 1
			_add_paper_progress(vb, "Академия Разведки", "%d / 5 этапов" % ac, float(ac) / 5.0, Color(0.78, 0.54, 0.12))
			_add_paper_progress(vb, "Завод Обломова", "Компромат добыт" if heist else "%d / 4 смен" % fv, 1.0 if heist else float(fv) / 4.0, Color(0.78, 0.30, 0.14))
			_add_paper_progress(vb, "Билет и паспорт у Шломо", "Оформлено" if ticket else "%d / 60 zł" % GameGlobal.player_money, 1.0 if ticket else clampf(float(GameGlobal.player_money) / 60.0, 0.0, 1.0), Color(0.16, 0.56, 0.34))
		else:
			var susp := clampi(int(Variables.get_variable("suspicion_level", 0)), 0, 100)
			_add_paper_progress(vb, "Подозрения ФСБ", "%d%%" % susp, float(susp) / 100.0, Color(0.76, 0.16, 0.18))
			_add_paper_card(vb, "Агентурные контакты", "Доверие Димы: %d  |  Контакт с Анной: %d" % [int(Variables.get_variable("friendship_dima", 0)), int(Variables.get_variable("friendship_anna", 0))], "ОБОЯНЬ", Color(0.18, 0.44, 0.62))
	else:
		var clues := [
			{"ok": int(Variables.get_variable("has_intel_brochure", 0)) == 1 or int(Variables.get_variable("warsaw_prologue_stage", 0)) == 1, "t": "Листовка «Белый Орёл»", "d": "ул. Пшемысла Гроховяка, 13. Пароль на входе — «ОРЁЛ»."},
			{"ok": int(Variables.get_variable("cafe_overheard_factory", 0)) == 1, "t": "Разговор рабочих в кафе", "d": "Подозрительные ночные отгрузки ящиков с красной маркировкой."},
			{"ok": int(Variables.get_variable("has_soviet_keychain", 0)) == 1, "t": "Стальной брелок «Пропуск О-13»", "d": "Тяжёлый металл из промзоны, слабо светится в темноте."},
			{"ok": int(Variables.get_variable("oblomov_secret_found", 0)) == 1 or int(Variables.get_variable("factory_heist_done", 0)) == 1, "t": "Чёрная бухгалтерия Обломова", "d": "Прямая связь варшавского цеха с Обоянским синдикатом."},
			{"ok": int(Variables.get_variable("warsaw_ticket_bought", 0)) == 1, "t": "Паспорт Марека Ковальского", "d": "Чистые документы бизнесмена и билет на ночной поезд."},
		]
		for c in clues:
			if bool(c["ok"]):
				_add_paper_card(vb, str(c["t"]), str(c["d"]), "УЛИКА", Color(0.16, 0.54, 0.34))
			else:
				_add_paper_card(vb, "Засекречено", "Исследуй локации и общайся с горожанами.", "НЕТ ДАННЫХ", Color(0.50, 0.46, 0.40))


func _add_paper_card(parent: Control, title_t: String, body_t: String, stamp_t: String, stamp_col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_style(Color(0.98, 0.96, 0.91, 1.0), 10, 1, Color(0.76, 0.69, 0.58, 1.0), 12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var h := HBoxContainer.new()
	var tl := Label.new()
	tl.text = title_t
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_bold(tl, 13, Color(0.14, 0.11, 0.09))
	h.add_child(tl)
	var st := PanelContainer.new()
	st.add_theme_stylebox_override("panel", _make_style(Color(stamp_col.r, stamp_col.g, stamp_col.b, 0.14), 6, 1, stamp_col, 7, 1))
	var sl := Label.new()
	sl.text = stamp_t
	_set_bold(sl, 9, stamp_col)
	st.add_child(sl)
	h.add_child(st)
	v.add_child(h)

	var bl := Label.new()
	bl.text = body_t
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_reg(bl, 12, Color(0.32, 0.27, 0.22))
	v.add_child(bl)
	p.add_child(v)
	parent.add_child(p)


func _add_paper_progress(parent: Control, title_t: String, val_t: String, ratio: float, bar_col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_style(Color(0.98, 0.96, 0.91, 1.0), 10, 1, Color(0.76, 0.69, 0.58, 1.0), 12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var h := HBoxContainer.new()
	var tl := Label.new()
	tl.text = title_t
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_bold(tl, 12, Color(0.14, 0.11, 0.09))
	h.add_child(tl)
	var vl := Label.new()
	vl.text = val_t
	_set_bold(vl, 11, bar_col)
	h.add_child(vl)
	v.add_child(h)

	var trk := Panel.new()
	trk.custom_minimum_size = Vector2(0.0, 10.0)
	trk.clip_contents = true
	trk.add_theme_stylebox_override("panel", _make_style(Color(0.84, 0.78, 0.68), 5, 0, Color.TRANSPARENT, 0, 0))
	var fl := Panel.new()
	fl.anchor_left = 0.0; fl.anchor_top = 0.0; fl.anchor_bottom = 1.0
	fl.anchor_right = clampf(ratio, 0.0, 1.0)
	fl.add_theme_stylebox_override("panel", _make_style(bar_col, 5, 0, Color.TRANSPARENT, 0, 0))
	trk.add_child(fl)
	v.add_child(trk)
	p.add_child(v)
	parent.add_child(p)


# ============================================================
# 3. «ДОСЬЕ» — ПОЛАРОИД-КАРТОЧКИ ПЕРСОНАЖЕЙ (ТЕМА: NOIR PHOTO BOARD)
# ============================================================

func _open_dossier() -> void:
	_current_app = "dossier"
	_setup_screen(Color(0.11, 0.10, 0.12, 0.97), false, true, "Досье контактов", Color(0.17, 0.14, 0.17, 1.0), Color(0.97, 0.95, 0.91), Color(0.32, 0.24, 0.28, 1.0))

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	_content_box.add_child(sc)

	for cid in GameGlobal.CARD_DATABASE:
		var info: Dictionary = GameGlobal.CARD_DATABASE[cid]
		var unlocked := GameGlobal.is_card_unlocked(cid)
		var accent: Color = info.get("accent", Color(0.85, 0.2, 0.25))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color(0.95, 0.93, 0.88, 1.0) if unlocked else Color(0.16, 0.15, 0.18, 1.0), 12, 1, Color(0.82, 0.78, 0.72) if unlocked else Color(0.28, 0.26, 0.32), 10, 10))

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		# Рамка-полароид с портретом персонажа (clip_contents = true!)
		var polaroid := Panel.new()
		polaroid.custom_minimum_size = Vector2(64.0, 74.0)
		polaroid.clip_contents = true
		polaroid.add_theme_stylebox_override("panel", _make_style(accent.darkened(0.25) if unlocked else Color(0.08, 0.08, 0.10), 4, 2, Color.WHITE if unlocked else Color(0.3, 0.3, 0.35), 0, 0))
		if unlocked and ResourceLoader.exists(str(info.get("texture_path", ""))):
			var tr := TextureRect.new()
			tr.position = Vector2(2.0, 2.0)
			tr.size = Vector2(60.0, 126.0)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture = load(str(info.get("texture_path", "")))
			polaroid.add_child(tr)
		hb.add_child(polaroid)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 3)
		hb.add_child(tv)

		var top := HBoxContainer.new()
		var nl := Label.new()
		nl.text = tr(str(info.get("name", cid))) if unlocked else "Неизвестный контакт"
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_set_bold(nl, 14, Color(0.12, 0.10, 0.10) if unlocked else Color(0.58, 0.58, 0.64))
		top.add_child(nl)
		if unlocked:
			var st := PanelContainer.new()
			st.add_theme_stylebox_override("panel", _make_style(accent, 6, 0, Color.TRANSPARENT, 6, 1))
			var sl := Label.new()
			sl.text = str(info.get("status", ""))
			_set_bold(sl, 9, Color.WHITE)
			st.add_child(sl)
			top.add_child(st)
		tv.add_child(top)

		var dl := Label.new()
		dl.text = str(info.get("description", "")) if unlocked else str(info.get("hint", "Встретьтесь по сюжету"))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_set_reg(dl, 11, Color(0.28, 0.25, 0.22) if unlocked else Color(0.48, 0.48, 0.54))
		tv.add_child(dl)

		vb.add_child(card)


# ============================================================
# 4. «БАНК» — СВЕТЛЫЙ ЕВРОПЕЙСКИЙ ФИНТЕХ PKO / МИР (ТЕМА: CRISP PLATINUM)
# ============================================================

func _open_bank() -> void:
	_current_app = "bank"
	var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
	var is_cover := int(Variables.get_variable("warsaw_ticket_bought", 0)) == 1 or in_oboyan
	var money := GameGlobal.player_money
	var curr := GameGlobal.get_currency_symbol()

	var bar_col := Color(0.08, 0.42, 0.28, 1.0) if in_oboyan else Color(0.07, 0.18, 0.40, 1.0)
	_setup_screen(Color(0.95, 0.96, 0.98, 0.99), true, true, "Обоянь-Банк · МИР" if in_oboyan else "PKO Bank Polski", bar_col, Color.WHITE, Color(1, 1, 1, 0.18))

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	sc.add_child(vb)
	_content_box.add_child(sc)

	# Металлическая банковская карта с чипом и логотипом (clip_contents = true!)
	var card_clip := Panel.new()
	card_clip.custom_minimum_size = Vector2(0.0, 168.0)
	card_clip.clip_contents = true
	card_clip.add_theme_stylebox_override("panel", _make_style(bar_col, 14, 1, Color(0.86, 0.72, 0.34, 0.45), 0, 0))
	vb.add_child(card_clip)

	var cart := BankCardArt.new()
	cart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cart.in_oboyan = in_oboyan
	card_clip.add_child(cart)

	var cm := MarginContainer.new()
	cm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cm.add_theme_constant_override("margin_left", 18); cm.add_theme_constant_override("margin_right", 18)
	cm.add_theme_constant_override("margin_top", 16); cm.add_theme_constant_override("margin_bottom", 14)
	card_clip.add_child(cm)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	cm.add_child(cv)

	var sub_b := Label.new()
	sub_b.text = "ДЕБЕТОВАЯ КАРТА МИР" if in_oboyan else "PKO KONTO ZA ZERO"
	_set_bold(sub_b, 10, Color(0.76, 0.86, 0.96))
	cv.add_child(sub_b)

	var bal := Label.new()
	bal.text = "%d,00 %s" % [money, curr]
	_set_bold(bal, 34, Color.WHITE)
	cv.add_child(bal)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(sp)

	var num := Label.new()
	num.text = "4276  ••••  ••••  8814"
	_set_bold(num, 13, Color(0.84, 0.90, 0.98))
	cv.add_child(num)

	var holder := Label.new()
	holder.text = "MAREK KOWALSKI" if is_cover else "DANILA KOWALSKI"
	_set_bold(holder, 11, Color(0.95, 0.80, 0.36))
	cv.add_child(holder)

	# Копилка на билет в Варшаве
	if not in_oboyan and int(Variables.get_variable("warsaw_ticket_bought", 0)) == 0:
		var goal_p := PanelContainer.new()
		goal_p.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 14, 1, Color(0.84, 0.88, 0.93), 14, 12))
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 6)
		var gh := HBoxContainer.new()
		var gl := Label.new()
		gl.text = "Цель: билет и паспорт"
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_set_bold(gl, 12, Color(0.12, 0.18, 0.28))
		gh.add_child(gl)
		var gv_l := Label.new()
		gv_l.text = "Готово!" if money >= 60 else "%d / 60 zł" % money
		_set_bold(gv_l, 12, Color(0.10, 0.62, 0.36) if money >= 60 else Color(0.12, 0.38, 0.78))
		gh.add_child(gv_l)
		gv.add_child(gh)

		var trk := Panel.new()
		trk.custom_minimum_size = Vector2(0.0, 10.0)
		trk.clip_contents = true
		trk.add_theme_stylebox_override("panel", _make_style(Color(0.88, 0.91, 0.95), 5, 0, Color.TRANSPARENT, 0, 0))
		var fl := Panel.new()
		fl.anchor_left = 0.0; fl.anchor_top = 0.0; fl.anchor_bottom = 1.0
		fl.anchor_right = clampf(float(money) / 60.0, 0.0, 1.0)
		fl.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.68, 0.40) if money >= 60 else Color(0.14, 0.44, 0.86), 5, 0, Color.TRANSPARENT, 0, 0))
		trk.add_child(fl)
		gv.add_child(trk)
		goal_p.add_child(gv)
		vb.add_child(goal_p)

	# История операций
	var h_lbl := Label.new()
	h_lbl.text = "История операций"
	_set_bold(h_lbl, 13, Color(0.28, 0.34, 0.44))
	vb.add_child(h_lbl)

	var txs := GameGlobal.get_transactions()
	var list_p := PanelContainer.new()
	list_p.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 14, 1, Color(0.84, 0.88, 0.93), 12, 8))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	list_p.add_child(lv)
	if txs.is_empty():
		var el := Label.new()
		el.text = "Операций пока не было"
		_set_reg(el, 12, Color(0.48, 0.54, 0.62))
		lv.add_child(el)
	else:
		for tx in txs:
			var amt := int(tx.get("amount", 0))
			var rh := HBoxContainer.new()
			var dl := Label.new()
			dl.text = str(tx.get("desc", "Операция"))
			dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_set_reg(dl, 12, Color(0.14, 0.18, 0.26))
			rh.add_child(dl)
			var al := Label.new()
			al.text = "%s%d %s" % ["+" if amt >= 0 else "", amt, curr]
			_set_bold(al, 13, Color(0.10, 0.62, 0.34) if amt >= 0 else Color(0.82, 0.16, 0.22))
			rh.add_child(al)
			lv.add_child(rh)
	vb.add_child(list_p)


# ============================================================
# 5. «ePUAP» — ПОЛЬСКИЙ ПАСПОРТ mObywatel (ТЕМА: WHITE & POLISH CRIMSON)
# ============================================================

func _open_epuap() -> void:
	_current_app = "epuap"
	var in_oboyan := int(Variables.get_variable("warsaw_prologue_done", 0)) == 1
	var ac_done := int(Variables.get_variable("academy_done", 0)) == 1
	var ticket := int(Variables.get_variable("warsaw_ticket_bought", 0)) == 1
	var is_cover := ticket or in_oboyan
	var fv := int(Variables.get_variable("factory_visit_count", 0))

	_setup_screen(Color(0.96, 0.95, 0.96, 0.99), true, true, "mObywatel · ePUAP", Color(0.80, 0.11, 0.18, 1.0), Color.WHITE, Color(0.60, 0.08, 0.14, 1.0))

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	_content_box.add_child(sc)

	# Официальная карточка польского удостоверения с живым фото Данилы!
	var id_card := PanelContainer.new()
	id_card.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 16, 2, Color(0.82, 0.14, 0.20, 0.55), 14, 12))
	vb.add_child(id_card)

	var id_v := VBoxContainer.new()
	id_v.add_theme_constant_override("separation", 10)
	id_card.add_child(id_v)

	# Бело-красная полоска Rzeczpospolita Polska
	var flag_h := HBoxContainer.new()
	var fl_t := Label.new()
	fl_t.text = "RZECZPOSPOLITA POLSKA · DOWÓD"
	fl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_bold(fl_t, 10, Color(0.78, 0.12, 0.18))
	flag_h.add_child(fl_t)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.62, 0.36) if is_cover else Color(0.86, 0.58, 0.12), 6, 0, Color.TRANSPARENT, 6, 1))
	var bl := Label.new()
	bl.text = "ПРИКРЫТИЕ" if is_cover else ("АГЕНТ" if ac_done else "БАЗОВЫЙ")
	_set_bold(bl, 9, Color.WHITE)
	badge.add_child(bl)
	flag_h.add_child(badge)
	id_v.add_child(flag_h)

	var body_h := HBoxContainer.new()
	body_h.add_theme_constant_override("separation", 14)
	id_v.add_child(body_h)

	# Паспортное фото Данилы (меняется на офицерскую форму после Академии!)
	var photo_box := Panel.new()
	photo_box.custom_minimum_size = Vector2(88.0, 106.0)
	photo_box.clip_contents = true
	photo_box.add_theme_stylebox_override("panel", _make_style(Color(0.88, 0.90, 0.94), 6, 1, Color(0.76, 0.78, 0.84), 0, 0))
	var d_path := "res://Characters/Danila/danila_neutral.png" if ac_done else "res://Characters/Danila/danila_casual_serious.png"
	if ResourceLoader.exists(d_path):
		var pt := TextureRect.new()
		pt.position = Vector2(-6.0, 2.0)
		pt.size = Vector2(100.0, 195.0)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pt.texture = load(d_path)
		photo_box.add_child(pt)
	body_h.add_child(photo_box)

	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 4)
	body_h.add_child(info_v)

	_add_id_field(info_v, "ИМЯ И ФАМИЛИЯ", "MAREK KOWALSKI" if is_cover else "DANILA KOWALSKI")
	_add_id_field(info_v, "СТАТУС", "Польский бизнесмен (легенда)" if is_cover else ("Оперативник Отдела-4" if ac_done else "Выпускник приюта Св. Лаврентия"))
	_add_id_field(info_v, "НОМЕР PESEL", "910412-04719" if is_cover else "020819-00014")

	# Динамические строки статуса из реальной игры
	_add_epuap_row(vb, "Прописка и адрес", "г. Обоянь, Гостиница «Обоянь» (регистрация %s)" % ("есть" if int(Variables.get_variable("oboyan_act1_done", 0)) == 1 else "ожидается") if in_oboyan else "Варшава, ул. Рабочая, 14 (съёмная квартира)", Color(0.16, 0.44, 0.78))
	_add_epuap_row(vb, "Трудовой стаж", "Фасовочный завод Обломова · смен: %d" % fv if fv > 0 else "Официальных записей нет (доступна подработка)", Color(0.84, 0.44, 0.14))

	var tier := KarmaManager.get_tier()
	var mod := KarmaManager.get_price_modifier()
	var pct := int(round((1.0 - mod) * 100.0))
	var tier_ru := "Нейтральная"
	match tier:
		"saint": tier_ru = "Безупречная (скидка -25%)"
		"good": tier_ru = "Добрая слава (скидка -10%)"
		"bad": tier_ru = "Сомнительная (наценка +10%)"
		"evil": tier_ru = "Тёмная репутация (наценка +25%)"
	_add_epuap_row(vb, "Индекс репутации", "%s · влияет на цены в лавке и доставке." % tier_ru, Color(0.12, 0.62, 0.36) if pct > 0 else (Color(0.82, 0.16, 0.22) if pct < 0 else Color(0.45, 0.48, 0.56)))


func _add_id_field(parent: Control, k_txt: String, v_txt: String) -> void:
	var k := Label.new()
	k.text = k_txt
	_set_bold(k, 9, Color(0.50, 0.54, 0.62))
	parent.add_child(k)
	var v := Label.new()
	v.text = v_txt
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_bold(v, 12, Color(0.10, 0.12, 0.18))
	parent.add_child(v)


func _add_epuap_row(parent: Control, title_t: String, val_t: String, dot_col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 12, 1, Color(0.86, 0.86, 0.90), 12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var tl := Label.new()
	tl.text = title_t
	_set_bold(tl, 11, dot_col)
	v.add_child(tl)
	var vl := Label.new()
	vl.text = val_t
	vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_reg(vl, 12, Color(0.16, 0.18, 0.24))
	v.add_child(vl)
	p.add_child(v)
	parent.add_child(p)


# ============================================================
# 6. «БЕДРОНКА» — ЯРКАЯ ДОСТАВКА ЕДЫ С АРТАМИ БЛЮД (ТЕМА: WARM YELLOW-RED)
# ============================================================

func _open_shop() -> void:
	_current_app = "shop"
	var hunger := clampi(int(Variables.get_variable("hunger", 100)), 0, 100)
	var energy := clampi(int(Variables.get_variable("energy", 100)), 0, 100)
	var coupon_ok := _is_coupon_ready()

	# Тёплый аппетитный крем + культовая жёлто-красная шапка Biedronka!
	_setup_screen(Color(0.99, 0.96, 0.90, 0.99), true, true, "Бедронка Экспресс", Color(0.96, 0.76, 0.12, 1.0), Color(0.16, 0.08, 0.04), Color(0.84, 0.16, 0.18, 1.0))
	_set_bold(_app_back_btn, 12, Color.WHITE)

	# Баннер купона -50% + живые полосы сытости и энергии
	var top_p := PanelContainer.new()
	top_p.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 14, 1, Color(0.92, 0.80, 0.56), 12, 10))
	_content_box.add_child(top_p)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	top_p.add_child(tv)

	var th := HBoxContainer.new()
	var bal_l := Label.new()
	bal_l.text = "Баланс: %s" % GameGlobal.format_money(GameGlobal.player_money)
	bal_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_bold(bal_l, 13, Color(0.16, 0.10, 0.06))
	th.add_child(bal_l)

	var cp_pill := PanelContainer.new()
	cp_pill.add_theme_stylebox_override("panel", _make_style(Color(0.84, 0.16, 0.18) if coupon_ok else Color(0.86, 0.84, 0.80), 8, 0, Color.TRANSPARENT, 8, 2))
	var cpl := Label.new()
	cpl.text = "КУПОН -50% АКТИВЕН" if coupon_ok else "КУПОН НА СЕГОДНЯ ПОТРАЧЕН"
	_set_bold(cpl, 9, Color.WHITE if coupon_ok else Color(0.45, 0.42, 0.38))
	cp_pill.add_child(cpl)
	th.add_child(cp_pill)
	tv.add_child(th)

	tv.add_child(_make_light_bar("Сытость", hunger, Color(0.92, 0.42, 0.14)))
	tv.add_child(_make_light_bar("Энергия", energy, Color(0.14, 0.56, 0.86)))

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	_content_box.add_child(sc)

	var items := [
		{"name": "Эспрессо из термоса", "desc": "Крепкий кофе · +40 Энергия", "price": 12, "dh": 0, "de": 40, "img": FOOD_ESPRESSO},
		{"name": "Кебаб в фольге", "desc": "Сочный варшавский · +55 Сытость, +10 Энергия", "price": 20, "dh": 55, "de": 10, "img": FOOD_KEBAB},
		{"name": "Энергетик «Орёл»", "desc": "Заряд Отдела-4 · +65 Энергия, -5 Сытость", "price": 18, "dh": -5, "de": 65, "img": FOOD_ENERGY},
		{"name": "Пицца от шефа Марио", "desc": "Горячая «Маргарита» · +100 Сытость, +85 Энергия", "price": 38, "dh": 100, "de": 85, "img": FOOD_PIZZA},
	]

	for it in items:
		var karma_price := GameGlobal.get_karma_price(int(it["price"]))
		var final_price := maxi(int(round(float(karma_price) * 0.5)), 1) if coupon_ok else karma_price
		var can_buy := GameGlobal.player_money >= final_price

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color.WHITE, 14, 1, Color(0.92, 0.84, 0.68), 10, 10))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		# Авторская иллюстрация блюда!
		var pic := Panel.new()
		pic.custom_minimum_size = Vector2(74.0, 74.0)
		pic.clip_contents = true
		pic.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.11, 0.14), 8, 1, Color(0.88, 0.78, 0.58), 0, 0))
		if ResourceLoader.exists(str(it["img"])):
			var tr := TextureRect.new()
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture = load(str(it["img"]))
			pic.add_child(tr)
		hb.add_child(pic)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.alignment = BoxContainer.ALIGNMENT_CENTER
		iv.add_theme_constant_override("separation", 3)
		var nl := Label.new()
		nl.text = str(it["name"])
		_set_bold(nl, 13, Color(0.14, 0.09, 0.06))
		iv.add_child(nl)
		var dl := Label.new()
		dl.text = str(it["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_set_reg(dl, 11, Color(0.44, 0.36, 0.30))
		iv.add_child(dl)
		hb.add_child(iv)

		var buy_btn := Button.new()
		buy_btn.text = GameGlobal.format_money(final_price)
		buy_btn.custom_minimum_size = Vector2(82.0, 42.0)
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		buy_btn.disabled = not can_buy
		var btn_c := Color(0.84, 0.16, 0.18) if can_buy else Color(0.76, 0.74, 0.72)
		buy_btn.add_theme_stylebox_override("normal", _make_style(btn_c, 12, 0, Color.TRANSPARENT, 8, 6))
		buy_btn.add_theme_stylebox_override("hover", _make_style(btn_c.lightened(0.12), 12, 0, Color.TRANSPARENT, 8, 6))
		_set_bold(buy_btn, 13, Color.WHITE)

		var item_c: Dictionary = it
		var cost_c := final_price
		var use_cp := coupon_ok
		buy_btn.pressed.connect(func():
			if GameGlobal.remove_money(cost_c, "Бедронка: " + str(item_c["name"])):
				if use_cp:
					Variables.add_variable("biedronka_coupon_day", maxi(int(Variables.get_variable("current_day", 1)), 1))
				Variables.add_variable("hunger", clampi(int(Variables.get_variable("hunger", 100)) + int(item_c["dh"]), 0, 100))
				Variables.add_variable("energy", clampi(int(Variables.get_variable("energy", 100)) + int(item_c["de"]), 0, 100))
				if has_node("/root/AudioManager"):
					AudioManager.play_event("notification")
				_refresh_worldmap_hud()
				_open_shop()
		)
		hb.add_child(buy_btn)
		vb.add_child(card)


func _make_light_bar(k_txt: String, val: int, col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var kl := Label.new()
	kl.text = k_txt
	kl.custom_minimum_size = Vector2(64.0, 16.0)
	_set_bold(kl, 11, Color(0.36, 0.30, 0.24))
	hb.add_child(kl)
	var trk := Panel.new()
	trk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trk.custom_minimum_size = Vector2(0.0, 10.0)
	trk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trk.clip_contents = true
	trk.add_theme_stylebox_override("panel", _make_style(Color(0.92, 0.88, 0.82), 5, 0, Color.TRANSPARENT, 0, 0))
	var fl := Panel.new()
	fl.anchor_left = 0.0; fl.anchor_top = 0.0; fl.anchor_bottom = 1.0
	fl.anchor_right = clampf(float(val) / 100.0, 0.0, 1.0)
	fl.add_theme_stylebox_override("panel", _make_style(Color(0.84, 0.16, 0.18) if val <= 25 else col, 5, 0, Color.TRANSPARENT, 0, 0))
	trk.add_child(fl)
	hb.add_child(trk)
	var vl := Label.new()
	vl.text = "%d" % val
	vl.custom_minimum_size = Vector2(28.0, 16.0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_set_bold(vl, 11, Color(0.16, 0.12, 0.08))
	hb.add_child(vl)
	return hb


# ============================================================
# 7. «РАДИО» — АНАЛОГОВЫЙ FM-ПРИЁМНИК (ТЕМА: WARM COPPER & WALNUT)
# ============================================================

func _sync_radio_connection() -> void:
	if has_node("/root/AudioManager"):
		_radio_player = AudioManager.get_radio_player()
		if _radio_player and not _radio_player.finished.is_connected(_on_radio_track_finished):
			_radio_player.finished.connect(_on_radio_track_finished)


func _is_radio_active() -> bool:
	return current_station >= 0 and has_node("/root/AudioManager") and AudioManager.is_radio_playing()


func _open_radio() -> void:
	_current_app = "radio"
	_sync_radio_connection()
	var active := _is_radio_active() and current_station >= 0 and current_station < RADIO_STATIONS.size()
	var accent: Color = RADIO_STATIONS[current_station]["color"] if active else Color(0.88, 0.62, 0.26)

	_setup_screen(Color(0.11, 0.085, 0.07, 0.98), false, true, "FM Приёмник", Color(0.20, 0.13, 0.09, 1.0), Color(0.98, 0.92, 0.80), Color(0.36, 0.22, 0.14, 1.0))

	# Блок аналоговой шкалы + дисплей частоты + живой эквалайзер
	var tuner_p := PanelContainer.new()
	tuner_p.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.06, 0.05, 1.0), 16, 2, Color(0.54, 0.38, 0.22, 0.72), 14, 12))
	_content_box.add_child(tuner_p)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	tuner_p.add_child(tv)

	var top := HBoxContainer.new()
	var f_lbl := Label.new()
	f_lbl.text = "%s MHz" % RADIO_STATIONS[current_station]["freq"] if active else "---.- MHz"
	f_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_bold(f_lbl, 30, Color(1.0, 0.92, 0.72) if active else Color(0.42, 0.38, 0.34))
	top.add_child(f_lbl)

	var air_p := PanelContainer.new()
	air_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	air_p.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.74, 0.44) if active else Color(0.22, 0.20, 0.18), 8, 0, Color.TRANSPARENT, 8, 3))
	var air_l := Label.new()
	air_l.text = "В ЭФИРЕ" if active else "ВЫКЛ"
	_set_bold(air_l, 10, Color(0.04, 0.12, 0.08) if active else Color(0.60, 0.56, 0.52))
	air_p.add_child(air_l)
	top.add_child(air_p)
	tv.add_child(top)

	var tr_lbl := Label.new()
	tr_lbl.text = "%s · %s" % [RADIO_STATIONS[current_station]["name"], radio_track_title] if active else "Выбери станцию ниже — музыка продолжит играть на карте"
	tr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_set_reg(tr_lbl, 11, Color(0.86, 0.74, 0.54) if active else Color(0.58, 0.52, 0.46))
	tv.add_child(tr_lbl)

	var dial := AnalogRadioDial.new()
	dial.custom_minimum_size = Vector2(0.0, 112.0)
	dial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dial.playing = active
	dial.accent = accent
	dial.target_mhz = float(RADIO_STATIONS[current_station]["mhz"]) if active else 96.0
	dial.cur_mhz = dial.target_mhz
	tv.add_child(dial)

	# Кнопки управления
	var ctrls := HBoxContainer.new()
	ctrls.add_theme_constant_override("separation", 8)
	_content_box.add_child(ctrls)

	var next_b := Button.new()
	next_b.text = "Следующий трек"
	next_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_b.custom_minimum_size = Vector2(0.0, 36.0)
	next_b.focus_mode = Control.FOCUS_NONE
	next_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	next_b.disabled = not active
	next_b.add_theme_stylebox_override("normal", _make_style(Color(0.28, 0.20, 0.14), 10, 1, Color(0.76, 0.56, 0.32, 0.5), 10, 6))
	_set_bold(next_b, 12, Color(0.98, 0.92, 0.80))
	next_b.pressed.connect(func():
		if _is_radio_active():
			if has_node("/root/AudioManager"):
				AudioManager.play_event("radio_open")
			radio_track_idx += 1
			_play_current_radio_track()
			_open_radio()
	)
	ctrls.add_child(next_b)

	var off_b := Button.new()
	off_b.text = "Выкл"
	off_b.custom_minimum_size = Vector2(92.0, 36.0)
	off_b.focus_mode = Control.FOCUS_NONE
	off_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	off_b.disabled = not active
	off_b.add_theme_stylebox_override("normal", _make_style(Color(0.68, 0.18, 0.16) if active else Color(0.20, 0.18, 0.16), 10, 0, Color.TRANSPARENT, 10, 6))
	_set_bold(off_b, 12, Color.WHITE)
	off_b.pressed.connect(func():
		current_station = -1
		radio_track_title = ""
		if has_node("/root/AudioManager"):
			AudioManager.play_event("radio_close")
			AudioManager.stop_radio()
		_open_radio()
	)
	ctrls.add_child(off_b)

	var sc := _make_scroll()
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	_content_box.add_child(sc)

	for st in RADIO_STATIONS:
		var is_cur := active and current_station == int(st["id"])
		var sbtn := Button.new()
		sbtn.flat = true
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		sbtn.custom_minimum_size = Vector2(0.0, 64.0)

		var sp := PanelContainer.new()
		sp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.17, 0.12, 1.0) if is_cur else Color(0.16, 0.12, 0.10, 0.95), 12, 1, st["color"] if is_cur else Color(0.54, 0.40, 0.28, 0.25), 14, 8))
		sbtn.add_child(sp)

		var sh := HBoxContainer.new()
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_child(sh)

		var sv := VBoxContainer.new()
		sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		var fn := Label.new()
		fn.text = "%s %s · %s" % [str(st["band"]), str(st["freq"]), str(st["name"])]
		_set_bold(fn, 13, st["color"] if is_cur else Color(0.96, 0.92, 0.84))
		sv.add_child(fn)
		var fd := Label.new()
		fd.text = str(st["desc"])
		_set_reg(fd, 11, Color(0.70, 0.62, 0.54))
		sv.add_child(fd)
		sh.add_child(sv)

		var sl := Label.new()
		sl.text = "Играет" if is_cur else "Слушать"
		sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_set_bold(sl, 11, Color(0.28, 0.90, 0.58) if is_cur else Color(0.78, 0.66, 0.50))
		sh.add_child(sl)

		var st_copy: Dictionary = st
		sbtn.pressed.connect(func(): _tune_station(st_copy))
		vb.add_child(sbtn)


func _tune_station(st: Dictionary) -> void:
	current_station = int(st["id"])
	radio_playlist.clear()
	radio_track_idx = 0

	if has_node("/root/AudioManager"):
		AudioManager.play_event("radio_open")
		AudioManager.stop_radio(0.0)

	var folder := str(st.get("folder", ""))
	if folder != "":
		var d := DirAccess.open(folder)
		if d:
			d.list_dir_begin()
			var f := d.get_next()
			while f != "":
				if not d.current_is_dir() and not f.begins_with("."):
					var clean := f.replace(".import", "").replace(".remap", "")
					if clean.ends_with(".ogg") or clean.ends_with(".mp3") or clean.ends_with(".wav"):
						var full := folder + "/" + clean
						if not radio_playlist.has(full):
							radio_playlist.append(full)
				f = d.get_next()

	for fb in st.get("fallback", []):
		var path_s := str(fb)
		if ResourceLoader.exists(path_s) and not radio_playlist.has(path_s):
			radio_playlist.append(path_s)

	if not radio_playlist.is_empty():
		_play_current_radio_track()
	_open_radio()


func _play_current_radio_track() -> void:
	if radio_playlist.is_empty():
		return
	radio_track_idx = radio_track_idx % radio_playlist.size()
	var p := radio_playlist[radio_track_idx]
	radio_track_title = p.get_file().get_basename().replace("_", " ").capitalize()
	if has_node("/root/AudioManager") and ResourceLoader.exists(p):
		AudioManager.play_radio(p)


func _on_radio_track_finished() -> void:
	if current_station >= 0 and not radio_playlist.is_empty():
		radio_track_idx += 1
		_play_current_radio_track()
		if visible and _current_app == "radio":
			_open_radio()


# ============================================================
# 8. «ГАЛЕРЕЯ» — ФОТОАРХИВ (ТЕМА: CLEAN DARKROOM)
# ============================================================

func _open_gallery() -> void:
	_current_app = "gallery"
	var gdata := GameGlobal.get_gallery_data()
	var unlocked := GameGlobal.get_unlocked_photos()
	var valid_cnt := _count_valid_unlocked_photos()
	_setup_screen(Color(0.075, 0.08, 0.105, 0.98), false, true, "Галерея (%d / %d)" % [valid_cnt, gdata.size()], Color(0.13, 0.11, 0.20, 1.0), Color(0.96, 0.95, 0.98), Color(0.28, 0.22, 0.44, 1.0))

	var cats: Array[String] = ["Все"]
	for pid in gdata:
		var c := str(gdata[pid].get("category", "Другое"))
		if not (c in cats):
			cats.append(c)

	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	_content_box.add_child(tabs)
	for cat in cats:
		var active := (cat == _gallery_cat)
		var tb := Button.new()
		tb.text = cat
		tb.custom_minimum_size = Vector2(0.0, 28.0)
		tb.focus_mode = Control.FOCUS_NONE
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.add_theme_stylebox_override("normal", _make_style(Color(0.46, 0.32, 0.86) if active else Color(0.16, 0.16, 0.22), 14, 0, Color.TRANSPARENT, 12, 3))
		_set_bold(tb, 11, Color.WHITE if active else Color(0.76, 0.76, 0.84))
		tb.pressed.connect(func():
			_play_click()
			_gallery_cat = cat
			_open_gallery()
		)
		tabs.add_child(tb)

	var sc := _make_scroll()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	_content_box.add_child(sc)

	for pid in gdata:
		var photo: Dictionary = gdata[pid]
		if _gallery_cat != "Все" and str(photo.get("category", "")) != _gallery_cat:
			continue
		var is_unlocked: bool = pid in unlocked

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0.0, 128.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.13, 0.18) if is_unlocked else Color(0.09, 0.09, 0.12), 12, 1, Color(1, 1, 1, 0.14) if is_unlocked else Color(1, 1, 1, 0.05), 4, 4))

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		var pic := Panel.new()
		pic.custom_minimum_size = Vector2(0.0, 92.0)
		pic.clip_contents = true
		pic.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.05, 0.07), 6, 0, Color.TRANSPARENT, 0, 0))
		if is_unlocked and ResourceLoader.exists(str(photo.get("texture_path", ""))):
			var tr := TextureRect.new()
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture = load(str(photo.get("texture_path", "")))
			pic.add_child(tr)
		else:
			var ll := Label.new()
			ll.text = "Закрыто"
			ll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_set_bold(ll, 10, Color(0.36, 0.36, 0.44))
			pic.add_child(ll)
		cv.add_child(pic)

		var tl := Label.new()
		tl.text = str(photo.get("title", "???")) if is_unlocked else "Скрытый кадр"
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_set_bold(tl, 10, Color(0.92, 0.92, 0.96) if is_unlocked else Color(0.40, 0.40, 0.46))
		cv.add_child(tl)
		card.add_child(cv)

		if is_unlocked:
			var cb := Button.new()
			cb.flat = true
			cb.focus_mode = Control.FOCUS_NONE
			cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			cb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var pid_c := str(pid)
			cb.pressed.connect(func():
				_play_click()
				_open_photo_viewer(pid_c)
			)
			card.add_child(cb)
		grid.add_child(card)


func _open_photo_viewer(photo_id: String) -> void:
	var photo: Dictionary = GameGlobal.get_gallery_data().get(photo_id, {})
	if photo.is_empty():
		_open_gallery()
		return
	_current_app = "photo_view"
	_setup_screen(Color(0.05, 0.05, 0.07, 0.99), false, true, str(photo.get("title", "Снимок")), Color(0.10, 0.09, 0.14, 1.0), Color.WHITE, Color(0.24, 0.20, 0.34, 1.0))

	var tr := TextureRect.new()
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(str(photo.get("texture_path", ""))):
		tr.texture = load(str(photo.get("texture_path", "")))
	_content_box.add_child(tr)

	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.12, 0.16), 14, 1, Color(1, 1, 1, 0.12), 14, 10))
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	var ct := Label.new()
	ct.text = "%s · %s" % [str(photo.get("title", "")), str(photo.get("category", ""))]
	_set_bold(ct, 13, Color(0.84, 0.74, 1.0))
	cv.add_child(ct)
	var cd := Label.new()
	cd.text = str(photo.get("description", ""))
	cd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_reg(cd, 12, Color(0.86, 0.86, 0.92))
	cv.add_child(cd)
	cap.add_child(cv)
	_content_box.add_child(cap)
