extends Control
## Persona 5 Cut-Out World Map HUD
## - Текущие иллюстрации карт Варшавы и Обояни с чистой цветокоррекцией времени суток (без сеток и мутных облаков)
## - Резкий диагональный календарь в духе Persona 5 с гигантской цифрой дня и косыми вырезными полигонами
## - Правые парящие скошенные ленты-индикаторы (деньги, сытость, энергия, остаток дней — без коробок и скруглений)
## - Острые вырезные портреты-стикеры на карте, вырезная лента цели внизу, без бесполезной левой панели и эмодзи

const MANIFEST_PATH = "res://Story/Manifests/main_story.json"
const PHONE_HUD_SCENE = preload("res://PhoneHUD.tscn")
const MAP_TRAFFIC_3D_SCRIPT = preload("res://UI/WorldMap/MapTraffic3D.gd")
const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"

const COL_BLACK := Color(0.04, 0.045, 0.06, 1.0)
const COL_WHITE := Color(0.97, 0.95, 0.90, 1.0)
const COL_CRIMSON := Color(0.88, 0.11, 0.17, 1.0)
const COL_GOLD := Color(0.94, 0.72, 0.18, 1.0)
const COL_ORANGE := Color(0.95, 0.44, 0.18, 1.0)
const COL_CYAN := Color(0.18, 0.68, 0.94, 1.0)
const COL_NIGHT_BLUE := Color(0.24, 0.42, 0.88, 1.0)

# Чистая цветокоррекция карты по времени суток с тёплым свечением окон вечером/ночью и плавным ходом солнца
const SHADER_CLEAN_MAP := """
shader_type canvas_item;

uniform float time_idx_f : hint_range(0.0, 3.0) = 1.0;
uniform float time_sec = 0.0;

vec3 grade_period(vec3 c, int p) {
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	if (p == 0) {
		// УТРО — свежий лёгкий рассвет с тёплым утренним светом
		return mix(vec3(luma), c, 0.94) * vec3(0.98, 0.96, 1.04) + vec3(0.025, 0.018, 0.028);
	} else if (p == 1) {
		// ДЕНЬ — чистая живая рисованная карта
		return c * vec3(1.02, 1.01, 0.98);
	} else if (p == 2) {
		// ВЕЧЕР — сочный золотисто-медный закат
		vec3 dusk = mix(vec3(luma), c, 0.92) * vec3(1.06, 0.82, 0.64) + vec3(0.022, 0.008, 0.014);
		float warm_w = smoothstep(0.62, 0.88, luma) * 0.12;
		return dusk + vec3(1.0, 0.72, 0.32) * warm_w;
	} else {
		// НОЧЬ — глубокий кинематографичный синий с тёплым светом фонарей и окон
		vec3 night_c = mix(vec3(luma), c, 0.52) * vec3(0.32, 0.39, 0.62);
		float warm_win = smoothstep(0.62, 0.90, luma) * (0.26 + 0.04 * sin(time_sec * 1.4));
		return night_c + vec3(1.0, 0.78, 0.38) * warm_win;
	}
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float t = clamp(time_idx_f, 0.0, 3.0);
	int p0 = int(floor(t));
	int p1 = min(p0 + 1, 3);
	float f = fract(t);

	vec3 col = mix(grade_period(src.rgb, p0), grade_period(src.rgb, p1), f);

	// Мягкое живое «дыхание» солнечного света по диагонали карты
	float sun_wave = sin(UV.x * 2.2 - UV.y * 1.4 + time_sec * 0.25) * 0.018 * (1.0 - smoothstep(2.0, 3.0, t));
	col += vec3(1.0, 0.94, 0.80) * sun_wave;

	// Лёгкая виньетка по самым краям
	vec2 d = (UV - vec2(0.5)) * vec2(1.04, 1.08);
	float vig = smoothstep(0.56, 1.06, length(d)) * 0.25;
	col *= (1.0 - vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), src.a);
}
"""


# ============================================================
# PERSONA 5 CUT-OUT GRAPHIC PRIMITIVES (Острые полигоны, 0 скруглений)
# ============================================================

class P5CalendarGraphic extends Control:
	var phase_color: Color = Color(0.88, 0.11, 0.17, 1.0)
	var time_idx: int = 1

	func _draw() -> void:
		var blk := Color(0.04, 0.045, 0.06, 1.0)
		var wht := Color(0.97, 0.95, 0.90, 1.0)

		# 1. Резкий алый вырезной росчерк-подложка сзади календаря
		var red_slash := PackedVector2Array([
			Vector2(18.0, 10.0),
			Vector2(294.0, -4.0),
			Vector2(268.0, 114.0),
			Vector2(0.0, 100.0),
		])
		draw_colored_polygon(red_slash, phase_color)

		# 2. Контрастный белый срез
		var white_cut := PackedVector2Array([
			Vector2(10.0, 3.0),
			Vector2(284.0, -9.0),
			Vector2(256.0, 104.0),
			Vector2(-6.0, 92.0),
		])
		draw_colored_polygon(white_cut, wht)

		# 3. Основной чёрный блок гигантской цифры дня (левая часть)
		var day_poly := PackedVector2Array([
			Vector2(14.0, 7.0),
			Vector2(138.0, 1.0),
			Vector2(118.0, 96.0),
			Vector2(0.0, 88.0),
		])
		draw_colored_polygon(day_poly, blk)

		# 4. Правая скошенная плашка времени суток (ДЕНЬ / ВЕЧЕР / НОЧЬ / УТРО)
		var phase_poly := PackedVector2Array([
			Vector2(130.0, 14.0),
			Vector2(288.0, 4.0),
			Vector2(274.0, 56.0),
			Vector2(120.0, 62.0),
		])
		draw_colored_polygon(phase_poly, phase_color)
		draw_polyline(
			PackedVector2Array([phase_poly[0], phase_poly[1], phase_poly[2], phase_poly[3], phase_poly[0]]),
			blk, 3.0, true
		)

		# 5. Нижняя чёрная полоса города + часов
		var sub_poly := PackedVector2Array([
			Vector2(118.0, 62.0),
			Vector2(266.0, 56.0),
			Vector2(254.0, 94.0),
			Vector2(110.0, 96.0),
		])
		draw_colored_polygon(sub_poly, blk)


class P5SlantButtonBg extends Control:
	var base_col: Color = Color(0.04, 0.045, 0.06, 1.0)
	var trim_col: Color = Color(0.88, 0.11, 0.17, 1.0)
	var hovered: bool = false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sk := 12.0
		var shift := Vector2(6.0, 5.0) if not hovered else Vector2(8.0, 6.0)
		var back := PackedVector2Array([
			Vector2(sk, 0.0) + shift,
			Vector2(w, -2.0) + shift,
			Vector2(w - sk, h) + shift,
			Vector2(0.0, h + 1.0) + shift,
		])
		draw_colored_polygon(back, Color(0.04, 0.045, 0.06, 1.0) if hovered else trim_col)

		var front := PackedVector2Array([
			Vector2(sk, 0.0),
			Vector2(w, -2.0),
			Vector2(w - sk, h),
			Vector2(0.0, h + 1.0),
		])
		draw_colored_polygon(front, trim_col if hovered else base_col)
		draw_polyline(
			PackedVector2Array([front[0], front[1], front[2], front[3], front[0]]),
			Color(0.97, 0.95, 0.90, 1.0), 2.5, true
		)


class P5MoneyRibbon extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var blk := Color(0.04, 0.045, 0.06, 1.0)
		var wht := Color(0.97, 0.95, 0.90, 1.0)
		var gold := Color(0.94, 0.72, 0.18, 1.0)

		# Золотой резкий срез-подложка
		draw_colored_polygon(PackedVector2Array([
			Vector2(18.0, 6.0),
			Vector2(w + 4.0, 1.0),
			Vector2(w, h + 6.0),
			Vector2(4.0, h + 4.0),
		]), gold)

		# Белая вырезная подложка
		draw_colored_polygon(PackedVector2Array([
			Vector2(12.0, 1.0),
			Vector2(w + 2.0, -3.0),
			Vector2(w, h + 1.0),
			Vector2(-2.0, h),
		]), wht)

		# Основной чёрный острый клин
		draw_colored_polygon(PackedVector2Array([
			Vector2(15.0, 4.0),
			Vector2(w - 2.0, 0.0),
			Vector2(w - 2.0, h - 2.0),
			Vector2(3.0, h - 3.0),
		]), blk)


class P5GaugeRibbon extends Control:
	var ratio: float = 1.0
	var bar_color: Color = Color(0.95, 0.44, 0.18, 1.0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var blk := Color(0.04, 0.045, 0.06, 1.0)
		var wht := Color(0.97, 0.95, 0.90, 1.0)

		# Острая чёрная рамка-трапеция с белой тенью-срезом
		draw_colored_polygon(PackedVector2Array([
			Vector2(14.0, 4.0),
			Vector2(w + 3.0, 1.0),
			Vector2(w, h + 4.0),
			Vector2(3.0, h + 3.0),
		]), wht)

		draw_colored_polygon(PackedVector2Array([
			Vector2(11.0, 0.0),
			Vector2(w, -2.0),
			Vector2(w - 2.0, h),
			Vector2(0.0, h + 1.0),
		]), blk)

		# Скошенная внутренняя шкала заполнения (справа от ярлыка)
		var tx0 := 104.0
		var tx1 := w - 58.0
		var ty0 := 9.0
		var ty1 := h - 8.0
		var sk := 7.0

		# Тёмный пустой трек
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx0 + sk, ty0),
			Vector2(tx1 + sk, ty0 - 1.0),
			Vector2(tx1, ty1),
			Vector2(tx0, ty1 + 1.0),
		]), Color(0.97, 0.95, 0.90, 0.14))

		# Яркое заполнение
		var r := clampf(ratio, 0.0, 1.0)
		if r > 0.01:
			var fx := lerpf(tx0, tx1, r)
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx0 + sk, ty0),
				Vector2(fx + sk, ty0 - 1.0 * r),
				Vector2(fx, ty1),
				Vector2(tx0, ty1 + 1.0),
			]), bar_color)


class P5QuestRibbonBg extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 20.0:
			return
		var blk := Color(0.04, 0.045, 0.06, 1.0)
		var wht := Color(0.97, 0.95, 0.90, 1.0)
		var red := Color(0.88, 0.11, 0.17, 1.0)

		# Вырезная алая подложка
		draw_colored_polygon(PackedVector2Array([
			Vector2(20.0, 5.0),
			Vector2(w + 5.0, 0.0),
			Vector2(w - 4.0, h + 6.0),
			Vector2(4.0, h + 5.0),
		]), red)

		# Основная чёрная полоса с белым контуром
		var front := PackedVector2Array([
			Vector2(14.0, 0.0),
			Vector2(w, -3.0),
			Vector2(w - 10.0, h),
			Vector2(0.0, h + 1.0),
		])
		draw_colored_polygon(front, blk)
		draw_polyline(
			PackedVector2Array([front[0], front[1], front[2], front[3], front[0]]),
			wht, 2.5, true
		)

		# Острый алый клин слева под слово «ЦЕЛЬ»
		draw_colored_polygon(PackedVector2Array([
			Vector2(15.0, 1.0),
			Vector2(98.0, -1.0),
			Vector2(86.0, h - 1.0),
			Vector2(2.0, h),
		]), red)


class P5PhoneGlyph extends Control:
	func _draw() -> void:
		var wht := Color(0.97, 0.95, 0.90, 1.0)
		draw_rect(Rect2(5.0, 2.0, 13.0, 21.0), wht, false, 2.2)
		draw_rect(Rect2(7.5, 5.0, 8.0, 12.0), Color(wht.r, wht.g, wht.b, 0.25), true)
		draw_rect(Rect2(10.0, 19.5, 3.0, 2.0), wht, true)


class P5NightLanterns extends Control:
	# Шелковистые оптические ореолы уличных фонарей (без ступенек-колец!) поверх карты вечером и ночью
	var city_id: String = "warsaw_center"
	var night_strength: float = 0.0
	var _glow_tex: GradientTexture2D = null

	const WARSAW_LAMPS := [
		Vector3(440, 270, 84),   # Перекрёсток у костёла / Шломо
		Vector3(566, 636, 92),   # Левый перекрёсток
		Vector3(636, 838, 82),   # Южный выезд к квартире
		Vector3(1196, 514, 96),  # Центральная площадь у пиццерии
		Vector3(1296, 668, 92),  # Перекрёсток под казино
		Vector3(1432, 916, 92),  # Переезд у завода Обломова
		Vector3(1635, 760, 114), # Перрон завода Обломова
		Vector3(1408, 224, 118), # Подсветка ратуши с флагом
		Vector3(1548, 464, 88),  # Огни казино
		Vector3(240, 820, 84),   # Окна дома Данилы
	]

	const OBOYAN_LAMPS := [
		Vector3(1126, 466, 130), # Тёплая подсветка золотых куполов собора
		Vector3(856, 424, 92),   # Здание администрации на площади
		Vector3(974, 594, 88),   # Площадь у собора
		Vector3(974, 924, 88),   # Нижний перекрёсток проспекта
		Vector3(736, 594, 78),   # Левый перекрёсток
		Vector3(1328, 594, 82),  # Правый перекрёсток у казино
		Vector3(1448, 924, 82),  # Юго-восточный перекрёсток
		Vector3(260, 820, 88),   # Гостиница «Обоянь»
	]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

		# Деликатная мягкая радиальная подсветка фонарей (не перебивает яркие конусы фар 3D-машин!)
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.20, 0.50, 0.80, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 0.86, 0.50, 0.25),
			Color(1.0, 0.72, 0.32, 0.14),
			Color(1.0, 0.58, 0.20, 0.055),
			Color(1.0, 0.48, 0.14, 0.012),
			Color(1.0, 0.44, 0.12, 0.0),
		])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = grad
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(0.5, 0.0)
		_glow_tex.width = 128
		_glow_tex.height = 128

	func set_state(p_city: String, time_f: float) -> void:
		city_id = p_city
		night_strength = smoothstep(1.55, 2.85, clampf(time_f, 0.0, 3.0))
		visible = night_strength > 0.01
		if visible:
			queue_redraw()

	func _draw() -> void:
		if night_strength <= 0.01 or _glow_tex == null:
			return
		var sx := size.x / 1920.0
		var sy := size.y / 1080.0
		var pts: Array = OBOYAN_LAMPS if city_id == "oboyan_center" else WARSAW_LAMPS
		var tint := Color(1.0, 1.0, 1.0, night_strength)
		for p in pts:
			var center := Vector2(p.x * sx, p.y * sy)
			var rad: float = p.z * minf(sx, sy)
			var rect := Rect2(center - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
			draw_texture_rect(_glow_tex, rect, false, tint)


var manifest_data: Dictionary = {}
var current_location_id: String = "warsaw_center"
var _font_bold: Font = null
var _map_mat: ShaderMaterial = null
var _map_time_f: float = 1.0
var _map_grade_tween: Tween = null
var _night_lanterns: P5NightLanterns = null
var _traffic_3d: Control = null
var _cycle_timer: float = 0.0
var _custom_tooltip_node: Control = null
var custom_tooltip_loaded: bool = false
var _quest_ribbon: Control = null
var _quest_ribbon_bg: P5QuestRibbonBg = null
var _quest_text_lbl: Label = null

@onready var map_background: TextureRect = $MapBackground
@onready var nodes_container: Control = $MapNodes
@onready var location_label: Label = %LocationLabel
@onready var time_label: RichTextLabel = %TimeLabel
@onready var phone_button: Button = %PhoneButton
@onready var side_panel: Control = %SidePanel
@onready var location_buttons_container: VBoxContainer = %LocationButtonsContainer

const TIME_NAMES = ["УТРО", "ДЕНЬ", "ВЕЧЕР", "НОЧЬ"]
const TIME_HOURS = ["07:30", "13:00", "19:30", "23:30"]
const TIME_COLORS = [
	Color(0.86, 0.62, 0.18, 1.0),   # УТРО — дерзкое золото
	Color(0.88, 0.11, 0.17, 1.0),   # ДЕНЬ — фирменный алый Persona 5
	Color(0.94, 0.36, 0.14, 1.0),   # ВЕЧЕР — яркий огненный закат
	Color(0.22, 0.42, 0.88, 1.0),   # НОЧЬ — контрастный электрик-синий
]

signal scene_requested(scene_path: String)
signal transit_event_requested(event_path: String, destination_path: String)


func _ready() -> void:
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if has_node("/root/AudioManager"):
		AudioManager.play_event("map_open")

	_load_manifest()
	_sync_time_and_day_state()
	if int(Variables.get_variable("warsaw_prologue_done", 0)) == 1:
		current_location_id = "oboyan_center"

	# Навсегда убираем старую бесполезную левую панель и базовые кнопки из .tscn
	if side_panel:
		side_panel.visible = false
	var old_loc_btn = get_node_or_null("%ToggleSidePanelButton")
	if old_loc_btn:
		old_loc_btn.visible = false
	if phone_button:
		phone_button.visible = false
	var old_qb = get_node_or_null("%QuestBanner")
	if old_qb:
		old_qb.visible = false

	_setup_map_visuals()
	_create_tooltip_ui()
	_build_quest_ribbon()

	_refresh_map()
	_update_time_hud()
	_update_quest_banner()
	_setup_ambient_barks()
	_start_map_music()

	if Variables.get_variable("map_tutorial_done") != 1:
		_run_map_tutorial()
	elif int(Variables.get_variable("current_time", 0)) == 3:
		var cur_day := int(Variables.get_variable("current_day", 1))
		var shown_key := "%s_%d" % [current_location_id, cur_day]
		if str(Variables.get_variable("night_popup_shown_key", "")) != shown_key:
			Variables.add_variable("night_popup_shown_key", shown_key)
			_show_night_popup()


func _apply_font(ctrl: Control, font_size: int, col: Color, outline_px: int = 0) -> void:
	if _font_bold:
		ctrl.add_theme_font_override("font", _font_bold)
	ctrl.add_theme_font_size_override("font_size", font_size)
	ctrl.add_theme_color_override("font_color", col)
	if outline_px > 0:
		ctrl.add_theme_constant_override("outline_size", outline_px)
		ctrl.add_theme_color_override("font_outline_color", COL_BLACK)


func _setup_map_visuals() -> void:
	if map_background:
		var sh := Shader.new()
		sh.code = SHADER_CLEAN_MAP
		_map_mat = ShaderMaterial.new()
		_map_mat.shader = sh
		_map_time_f = float(clampi(int(Variables.get_variable("current_time", 0)), 0, 3))
		_map_mat.set_shader_parameter("time_idx_f", _map_time_f)
		map_background.material = _map_mat

		var cloud_layer = map_background.get_node_or_null("CloudLayer")
		if cloud_layer:
			cloud_layer.visible = false

	var time_modulate = get_node_or_null("DayNightModulate")
	if time_modulate:
		time_modulate.color = Color.WHITE

	# Слой мягких ночных фонарей и огней кварталов (между картой и 3D-машинами)
	if not _night_lanterns:
		_night_lanterns = P5NightLanterns.new()
		add_child(_night_lanterns)
		if nodes_container:
			move_child(_night_lanterns, nodes_container.get_index())
		_night_lanterns.set_state(current_location_id, _map_time_f)

	# Слой 3D-машинок и 3D-поезда прямо поверх 2D-дорог и ПОД пинами локаций!
	if not _traffic_3d and MAP_TRAFFIC_3D_SCRIPT:
		_traffic_3d = MAP_TRAFFIC_3D_SCRIPT.new()
		add_child(_traffic_3d)
		if nodes_container:
			move_child(_traffic_3d, nodes_container.get_index())
		_traffic_3d.set_city(current_location_id)
		_traffic_3d.set_time_of_day(_map_time_f)


func _sync_time_and_day_state() -> void:
	var day := int(Variables.get_variable("current_day", 0))
	if day <= 0:
		day = 1
		Variables.add_variable("current_day", 1)
	var time_idx := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	Variables.add_variable("current_time", time_idx)
	Variables.add_variable("is_night", 1 if time_idx == 3 else 0)

	var h = Variables.get_variable("hunger", -1)
	if h is int and h == -1:
		Variables.add_variable("hunger", 100)
	else:
		Variables.add_variable("hunger", clampi(int(h), 0, 100))

	var e = Variables.get_variable("energy", -1)
	if e is int and e == -1:
		Variables.add_variable("energy", 100)
	else:
		Variables.add_variable("energy", clampi(int(e), 0, 100))


func _run_map_tutorial() -> void:
	Variables.add_variable("map_tutorial_done", 1)
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return

	var tutorial_path = "res://Story/00_Warsaw/00_map_tutorial.json"
	if FileAccess.file_exists(tutorial_path):
		var sp_scene = load("res://ScenePlayer.tscn")
		if sp_scene:
			var canvas = CanvasLayer.new()
			canvas.name = "TutorialCanvas"
			canvas.layer = 100
			add_child(canvas)

			var sp = sp_scene.instantiate()
			sp.name = "TutorialScenePlayer"
			canvas.add_child(sp)

			var LoaderClass = load("res://Parser/JSONDialogueLoader.gd")
			var loader = LoaderClass.new()
			var tree = loader.load_scene(tutorial_path)

			if tree:
				sp.load_scene(tree)
				sp.scene_finished.connect(func():
					canvas.queue_free()
				)
				sp.run_scene(0)


func _create_tooltip_ui() -> void:
	var custom_tt_path = "res://UI/WorldMap/Tooltip.tscn"
	if ResourceLoader.exists(custom_tt_path):
		var tt_packed = load(custom_tt_path)
		if tt_packed:
			_custom_tooltip_node = tt_packed.instantiate()
			_custom_tooltip_node.name = "CustomTooltipRoot"
			_custom_tooltip_node.visible = false
			_custom_tooltip_node.z_index = 100
			var ui_layer = get_node_or_null("UI")
			if ui_layer:
				ui_layer.add_child(_custom_tooltip_node)
			else:
				add_child(_custom_tooltip_node)
			custom_tooltip_loaded = true


func _build_quest_ribbon() -> void:
	var ui_layer = get_node_or_null("UI")
	if not ui_layer:
		return

	_quest_ribbon = Control.new()
	_quest_ribbon.name = "P5QuestRibbon"
	_quest_ribbon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_quest_ribbon.offset_left = -740.0
	_quest_ribbon.offset_top = -74.0
	_quest_ribbon.offset_right = -24.0
	_quest_ribbon.offset_bottom = -24.0
	_quest_ribbon.rotation_degrees = -0.8
	_quest_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_ribbon.z_index = 50
	ui_layer.add_child(_quest_ribbon)

	_quest_ribbon_bg = P5QuestRibbonBg.new()
	_quest_ribbon_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quest_ribbon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_ribbon.add_child(_quest_ribbon_bg)

	var tag := Label.new()
	tag.text = "ЦЕЛЬ"
	tag.position = Vector2(12.0, 0.0)
	tag.size = Vector2(78.0, 50.0)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(tag, 16, COL_WHITE)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_ribbon.add_child(tag)

	_quest_text_lbl = Label.new()
	_quest_text_lbl.position = Vector2(108.0, 0.0)
	_quest_text_lbl.size = Vector2(640.0, 50.0)
	_quest_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(_quest_text_lbl, 15, COL_WHITE)
	_quest_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_ribbon.add_child(_quest_text_lbl)


func _get_unlocked_locations() -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	if not manifest_data.has("locations"):
		return res
	for loc in manifest_data["locations"]:
		if _check_requirements(loc.get("requires_location", [])):
			res.append(loc)
	return res


func _update_time_hud() -> void:
	var ui_layer = get_node_or_null("UI")
	if not ui_layer:
		return

	if time_label and time_label.get_parent():
		time_label.get_parent().visible = false

	var old_hud = ui_layer.get_node_or_null("P5MapHUD")
	if old_hud:
		ui_layer.remove_child(old_hud)
		old_hud.free()

	var day := int(Variables.get_variable("current_day", 1))
	if day <= 0:
		day = 1
	var time_idx := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	Variables.add_variable("is_night", 1 if time_idx == 3 else 0)

	var in_warsaw_week := (int(Variables.get_variable("accepted_johny", 0)) == 1 and int(Variables.get_variable("warsaw_prologue_done", 0)) == 0)
	var in_oboyan := (current_location_id == "oboyan_center")
	var phase_col: Color = TIME_COLORS[time_idx]

	var hud := Control.new()
	hud.name = "P5MapHUD"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud)

	# ==========================================================
	# 1. TOP-LEFT: КУЛЬТОВЫЙ КАЛЕНДАРЬ PERSONA 5 + ТЕЛЕФОН
	# ==========================================================
	var cal_wrap := Control.new()
	cal_wrap.position = Vector2(22.0, 20.0)
	cal_wrap.size = Vector2(300.0, 118.0)
	cal_wrap.rotation_degrees = -2.8
	cal_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cal_wrap)

	var cal_gfx := P5CalendarGraphic.new()
	cal_gfx.phase_color = phase_col
	cal_gfx.time_idx = time_idx
	cal_gfx.size = Vector2(300.0, 118.0)
	cal_gfx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cal_wrap.add_child(cal_gfx)

	# Маленькая подпись «ДЕНЬ» сверху над гигантской цифрой
	var day_word := Label.new()
	day_word.text = "ДЕНЬ"
	day_word.position = Vector2(20.0, 9.0)
	day_word.size = Vector2(70.0, 18.0)
	_apply_font(day_word, 12, Color(0.97, 0.95, 0.90, 0.72))
	cal_wrap.add_child(day_word)

	# ГИГАНТСКАЯ цифра дня (главный якорь Persona 5!)
	var big_num := Label.new()
	big_num.text = "%02d" % day
	big_num.position = Vector2(12.0, 20.0)
	big_num.size = Vector2(96.0, 74.0)
	big_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big_num.rotation_degrees = -4.0
	_apply_font(big_num, 54, COL_WHITE)
	cal_wrap.add_child(big_num)

	if in_warsaw_week:
		var of_lbl := Label.new()
		of_lbl.text = "/7"
		of_lbl.position = Vector2(95.0, 56.0)
		of_lbl.size = Vector2(34.0, 32.0)
		_apply_font(of_lbl, 20, phase_col.lightened(0.18))
		cal_wrap.add_child(of_lbl)

	# Крупное время суток в яркой диагональной плашке
	var phase_lbl := Label.new()
	phase_lbl.text = TIME_NAMES[time_idx]
	phase_lbl.position = Vector2(138.0, 12.0)
	phase_lbl.size = Vector2(142.0, 44.0)
	phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(phase_lbl, 26, COL_BLACK if time_idx == 0 else COL_WHITE)
	cal_wrap.add_child(phase_lbl)

	# Город и часы в нижней чёрной плашке
	var city_hr := Label.new()
	city_hr.text = "%s   %s" % [("ОБОЯНЬ" if in_oboyan else "ВАРШАВА"), TIME_HOURS[time_idx]]
	city_hr.position = Vector2(124.0, 62.0)
	city_hr.size = Vector2(136.0, 30.0)
	city_hr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	city_hr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(city_hr, 13, COL_WHITE)
	cal_wrap.add_child(city_hr)

	# Кнопка «ТЕЛЕФОН» — резкий скошенный вырез рядом с календарём
	var phone_wrap := _make_p5_action_button("ТЕЛЕФОН", COL_CRIMSON, true)
	phone_wrap.position = Vector2(326.0, 22.0)
	phone_wrap.rotation_degrees = -2.0
	hud.add_child(phone_wrap)

	# Компактная кнопка смены времени суток («ЖДАТЬ» — плавно переводит Утро→День→Вечер→Ночь на глазах у игрока!)
	var wait_label := "ДО УТРА" if time_idx == 3 else "ЖДАТЬ"
	var wait_col := COL_NIGHT_BLUE if time_idx == 3 else COL_GOLD
	var wait_wrap := _make_p5_wait_button(wait_label, wait_col)
	wait_wrap.position = Vector2(320.0, 78.0)
	wait_wrap.rotation_degrees = -2.2
	hud.add_child(wait_wrap)

	# Компактный переключатель города ТОЛЬКО если открыто 2+ города!
	var unlocked_locs := _get_unlocked_locations()
	if unlocked_locs.size() > 1:
		var sx := 498.0
		for loc in unlocked_locs:
			var is_cur: bool = (loc["id"] == current_location_id)
			var short_name := str(loc.get("name", "")).split(" (")[0].to_upper()
			var sw := _make_p5_city_tab(short_name, is_cur, loc["id"])
			sw.position = Vector2(sx, 28.0)
			sw.rotation_degrees = -1.8
			hud.add_child(sw)
			sx += 136.0

	# ==========================================================
	# 2. TOP-RIGHT: ПАРЯЩИЕ ДИАГОНАЛЬНЫЕ ЛЕНТЫ СТАТУСА (HP/SP STYLE)
	# ==========================================================
	var hunger := int(Variables.get_variable("hunger", 100))
	var energy := int(Variables.get_variable("energy", 100))
	var money := int(GameGlobal.player_money)
	var days_left := int(Variables.get_variable("days_left", -1))

	var right_hud := Control.new()
	right_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_hud.offset_left = -332.0
	right_hud.offset_top = 20.0
	right_hud.offset_right = -18.0
	right_hud.offset_bottom = 240.0
	right_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(right_hud)

	# Лента 1: Крупные деньги
	var mon_wrap := Control.new()
	mon_wrap.position = Vector2(34.0, 0.0)
	mon_wrap.size = Vector2(280.0, 48.0)
	mon_wrap.rotation_degrees = 1.6
	mon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_hud.add_child(mon_wrap)

	var mon_bg := P5MoneyRibbon.new()
	mon_bg.size = Vector2(280.0, 48.0)
	mon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mon_wrap.add_child(mon_bg)

	var mon_tag := Label.new()
	mon_tag.text = "ДЕНЬГИ"
	mon_tag.position = Vector2(26.0, 0.0)
	mon_tag.size = Vector2(90.0, 46.0)
	mon_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(mon_tag, 13, Color(0.97, 0.95, 0.90, 0.72))
	mon_wrap.add_child(mon_tag)

	var mon_val := Label.new()
	mon_val.text = GameGlobal.format_money(money)
	mon_val.position = Vector2(106.0, -1.0)
	mon_val.size = Vector2(158.0, 48.0)
	mon_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mon_val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(mon_val, 28, COL_GOLD)
	mon_wrap.add_child(mon_val)

	# Лента 2: СЫТОСТЬ (скошенная шкала Persona 5)
	var h_col := COL_CRIMSON if hunger <= 25 else COL_ORANGE
	_add_p5_gauge(right_hud, "СЫТОСТЬ", hunger, h_col, Vector2(10.0, 58.0), 304.0, 1.2)

	# Лента 3: ЭНЕРГИЯ (скошенная шкала Persona 5)
	var e_col := COL_CRIMSON if energy <= 25 else COL_CYAN
	_add_p5_gauge(right_hud, "ЭНЕРГИЯ", energy, e_col, Vector2(22.0, 100.0), 292.0, 1.2)

	# Лента 4: ОСТАЛОСЬ ДНЕЙ (алый дерзкий штамп-клин во время 7-дневной операции)
	if in_warsaw_week and days_left >= 0:
		var dl_wrap := Control.new()
		dl_wrap.position = Vector2(78.0, 146.0)
		dl_wrap.size = Vector2(236.0, 34.0)
		dl_wrap.rotation_degrees = 2.0
		dl_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right_hud.add_child(dl_wrap)

		var dl_bg := P5SlantButtonBg.new()
		dl_bg.base_col = COL_CRIMSON
		dl_bg.trim_col = COL_BLACK
		dl_bg.size = Vector2(236.0, 34.0)
		dl_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dl_wrap.add_child(dl_bg)

		var dl_lbl := Label.new()
		dl_lbl.text = "ОСТАЛОСЬ: %s" % _format_days_ru(days_left).to_upper()
		dl_lbl.position = Vector2(10.0, 0.0)
		dl_lbl.size = Vector2(216.0, 34.0)
		dl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_apply_font(dl_lbl, 14, COL_WHITE)
		dl_wrap.add_child(dl_lbl)


func _add_p5_gauge(parent: Control, label_txt: String, value: int, fill_col: Color, pos: Vector2, width: float, rot_deg: float) -> void:
	var h := 34.0
	var wrap := Control.new()
	wrap.position = pos
	wrap.size = Vector2(width, h)
	wrap.rotation_degrees = rot_deg
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wrap)

	var bg := P5GaugeRibbon.new()
	bg.size = Vector2(width, h)
	bg.ratio = float(clampi(value, 0, 100)) / 100.0
	bg.bar_color = fill_col
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var k := Label.new()
	k.text = label_txt
	k.position = Vector2(18.0, 0.0)
	k.size = Vector2(86.0, h)
	k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(k, 13, COL_WHITE)
	wrap.add_child(k)

	var v := Label.new()
	v.text = str(clampi(value, 0, 100))
	v.position = Vector2(width - 54.0, -1.0)
	v.size = Vector2(46.0, h)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(v, 17, Color(1.0, 0.36, 0.38, 1.0) if value <= 25 else COL_WHITE)
	wrap.add_child(v)


func _make_p5_action_button(label_txt: String, accent: Color, with_phone_icon: bool) -> Control:
	var w := 160.0
	var h := 48.0
	var wrap := Control.new()
	wrap.size = Vector2(w, h)
	wrap.pivot_offset = Vector2(w * 0.5, h * 0.5)

	var bg := P5SlantButtonBg.new()
	bg.size = Vector2(w, h)
	bg.base_col = COL_BLACK
	bg.trim_col = accent
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(hb)

	if with_phone_icon:
		var ic := P5PhoneGlyph.new()
		ic.custom_minimum_size = Vector2(22.0, 24.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)

	var lbl := Label.new()
	lbl.text = label_txt
	_apply_font(lbl, 16, COL_WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lbl)

	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func():
		bg.hovered = true
		bg.queue_redraw()
		if has_node("/root/AudioManager"):
			AudioManager.play_event("map_node_hover")
		var tw := create_tween()
		tw.tween_property(wrap, "scale", Vector2(1.07, 1.07), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		bg.hovered = false
		bg.queue_redraw()
		var tw := create_tween()
		tw.tween_property(wrap, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(_on_phone_pressed)
	wrap.add_child(btn)
	return wrap


func _make_p5_wait_button(label_txt: String, accent: Color) -> Control:
	var w := 134.0
	var h := 34.0
	var wrap := Control.new()
	wrap.size = Vector2(w, h)
	wrap.pivot_offset = Vector2(w * 0.5, h * 0.5)

	var bg := P5SlantButtonBg.new()
	bg.size = Vector2(w, h)
	bg.base_col = COL_BLACK
	bg.trim_col = accent
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(lbl, 13, COL_WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)

	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func():
		bg.hovered = true
		bg.queue_redraw()
		_apply_font(lbl, 13, COL_BLACK if accent == COL_GOLD else COL_WHITE)
		if has_node("/root/AudioManager"):
			AudioManager.play_event("map_node_hover")
		var tw := create_tween()
		tw.tween_property(wrap, "scale", Vector2(1.07, 1.07), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		bg.hovered = false
		bg.queue_redraw()
		_apply_font(lbl, 13, COL_WHITE)
		var tw := create_tween()
		tw.tween_property(wrap, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(_on_wait_period_pressed)
	wrap.add_child(btn)
	return wrap


func _on_wait_period_pressed() -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event("time_pass")
	var time_idx := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	if time_idx >= 3:
		# Ночью мягко подсказываем лечь спать дома, чтобы не тратить дни операции случайно
		_show_map_bark("Уже глубокая ночь — лучше дойти до квартиры и выспаться до утра.", "thinking")
		return
	var next_t := time_idx + 1
	Variables.add_variable("current_time", next_t)
	Variables.add_variable("is_night", 1 if next_t == 3 else 0)
	_update_weather_visuals_instant(next_t)
	_update_time_hud()
	_refresh_map(false)
	_update_quest_banner()
	if next_t == 3:
		_show_night_popup()


func _make_p5_city_tab(label_txt: String, is_cur: bool, loc_id: String) -> Control:
	var w := 124.0
	var h := 40.0
	var wrap := Control.new()
	wrap.size = Vector2(w, h)
	wrap.pivot_offset = Vector2(w * 0.5, h * 0.5)

	var bg := P5SlantButtonBg.new()
	bg.size = Vector2(w, h)
	bg.base_col = COL_WHITE if is_cur else COL_BLACK
	bg.trim_col = COL_CRIMSON if is_cur else COL_GOLD
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(lbl, 14, COL_BLACK if is_cur else COL_WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)

	if not is_cur:
		var btn := Button.new()
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.mouse_entered.connect(func():
			bg.hovered = true
			bg.queue_redraw()
			_apply_font(lbl, 14, COL_BLACK)
			var tw := create_tween()
			tw.tween_property(wrap, "scale", Vector2(1.07, 1.07), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func():
			bg.hovered = false
			bg.queue_redraw()
			_apply_font(lbl, 14, COL_WHITE)
			var tw := create_tween()
			tw.tween_property(wrap, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)
		btn.pressed.connect(func():
			if has_node("/root/AudioManager"):
				AudioManager.play_event("ui_click")
			set_location(loc_id)
		)
		wrap.add_child(btn)
	return wrap


func _format_days_ru(n: int) -> String:
	var m := n % 10
	var m100 := n % 100
	if m == 1 and m100 != 11:
		return "%d день" % n
	elif m >= 2 and m <= 4 and (m100 < 12 or m100 > 14):
		return "%d дня" % n
	return "%d дней" % n


func _load_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("Main story manifest not found!")
		return
	var file = FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	var json = JSON.new()
	if json.parse(file.get_as_text()) == OK:
		manifest_data = json.get_data()


func set_location(loc_id: String) -> void:
	current_location_id = loc_id
	if _traffic_3d and _traffic_3d.has_method("set_city"):
		_traffic_3d.set_city(loc_id)
	_refresh_map(true)
	_update_time_hud()
	_update_quest_banner()


func _refresh_map(snap_lighting: bool = true) -> void:
	var time_idx := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)

	if snap_lighting:
		_map_time_f = float(time_idx)
		if _map_mat:
			_map_mat.set_shader_parameter("time_idx_f", _map_time_f)
		if _night_lanterns:
			_night_lanterns.set_state(current_location_id, _map_time_f)
		if _traffic_3d and _traffic_3d.has_method("set_time_of_day"):
			_traffic_3d.set_time_of_day(_map_time_f)

	var time_modulate = get_node_or_null("DayNightModulate")
	if time_modulate:
		time_modulate.color = Color.WHITE

	# Слой мягких ночных фонарей и огней кварталов (между картой и 3D-машинами)
	if not _night_lanterns:
		_night_lanterns = P5NightLanterns.new()
		add_child(_night_lanterns)
		if nodes_container:
			move_child(_night_lanterns, nodes_container.get_index())
		_night_lanterns.set_state(current_location_id, _map_time_f)

	# Слой 3D-машинок и 3D-поезда прямо поверх 2D-дорог и ПОД пинами локаций!
	if not _traffic_3d and MAP_TRAFFIC_3D_SCRIPT:
		_traffic_3d = MAP_TRAFFIC_3D_SCRIPT.new()
		add_child(_traffic_3d)
		if nodes_container:
			move_child(_traffic_3d, nodes_container.get_index())
		_traffic_3d.set_city(current_location_id)
		_traffic_3d.set_time_of_day(_map_time_f)

	var preplaced_nodes: Array[Node] = []
	for child in nodes_container.get_children():
		if child.has_method("setup") or child.name.begins_with("MapNode"):
			preplaced_nodes.append(child)
			child.visible = false
		else:
			child.queue_free()

	var map_res_path := ""
	var fallback_color := Color(0.15, 0.2, 0.25)
	if current_location_id == "warsaw_center":
		map_res_path = "res://Assets/Textures/Maps/map_bg_warsaw.png"
	elif current_location_id == "oboyan_center":
		map_res_path = "res://danilassets/location/Oboyan/oboyan_map.png"
		fallback_color = Color(0.22, 0.16, 0.1)

	var img_loaded := false
	if map_res_path != "" and ResourceLoader.exists(map_res_path):
		var tex = load(map_res_path)
		if tex is Texture2D:
			map_background.texture = tex
			map_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			map_background.modulate = Color.WHITE
			img_loaded = true

	var fallback = map_background.get_node_or_null("MapColorFallback")
	if fallback:
		fallback.visible = not img_loaded
		if not img_loaded:
			fallback.material = null
			fallback.color = fallback_color

	if not manifest_data.has("locations"):
		return

	var loc_data = null
	for loc in manifest_data["locations"]:
		if loc["id"] == current_location_id:
			loc_data = loc
			break
	if not loc_data:
		return

	if location_label:
		location_label.text = loc_data.get("name", "Unknown")

	if loc_data.has("nodes"):
		for node in loc_data["nodes"]:
			if not _check_time_period(node.get("time_period", []), time_idx):
				continue
			if _check_requirements(node.get("requires", [])):
				var nid := str(node.get("id", ""))
				var existing_node = null
				for pn in preplaced_nodes:
					var ed_id = pn.get("location_id") if "location_id" in pn else ""
					if ed_id == nid or pn.name.to_lower().ends_with(nid.to_lower()):
						existing_node = pn
						break

				if existing_node:
					existing_node.visible = true
					var chibi_id := str(node.get("chibi", ""))
					var tex_path := _get_chibi_texture(chibi_id)
					existing_node.setup(node, tex_path)
					if not existing_node.node_clicked.is_connected(_on_node_clicked):
						existing_node.node_clicked.connect(_on_node_clicked)
						existing_node.node_hovered.connect(_on_node_hovered)
						existing_node.node_unhovered.connect(_hide_tooltip)
				else:
					_create_map_node(node)


func _on_node_clicked(scene_path: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event("map_node_click")
	_hide_tooltip()

	var is_exempt_travel := scene_path.ends_with("08_home.json") \
		or scene_path.ends_with("system_sleep.json") \
		or scene_path.ends_with("01_intro_streets.json") \
		or scene_path.ends_with("00_map_tutorial.json") \
		or scene_path.ends_with("06_academy.json") \
		or scene_path.ends_with("07_hq_briefing.json") \
		or scene_path.ends_with("05_train_to_oboyan.json")

	if not is_exempt_travel and int(Variables.get_variable("hq_briefed", 0)) == 1:
		var h = clampi(int(Variables.get_variable("hunger", 100)) - 5, 0, 100)
		var e = clampi(int(Variables.get_variable("energy", 100)) - 5, 0, 100)
		Variables.add_variable("hunger", h)
		Variables.add_variable("energy", e)
		if h <= 0 or e <= 0:
			_handle_exhaustion()
			return

	if scene_path.ends_with("02_factory_shift.json"):
		if int(Variables.get_variable("current_day", 1)) >= 50 and int(Variables.get_variable("refused_johny", 0)) == 1:
			scene_requested.emit("res://Story/00_Warsaw/factory_death_ending.json")
			return

	if scene_path.ends_with("random_event.json"):
		var picked := _pick_random_event_type(true)
		Variables.add_variable("random_event_type", picked)
		Variables.add_variable("random_event_is_transit", 0)
		Variables.add_variable("walked_today", 1)
		scene_requested.emit(scene_path)
		return

	var node_meta := _find_node_meta_by_scene(scene_path)
	var is_main_quest := str(node_meta.get("priority", "")) == "main"
	var is_safe_dest := is_main_quest \
		or scene_path.ends_with("08_home.json") \
		or scene_path.ends_with("system_sleep.json") \
		or scene_path.ends_with("05_train_to_oboyan.json") \
		or scene_path.ends_with("01_intro_streets.json") \
		or scene_path.ends_with("00_map_tutorial.json")

	if current_location_id == "warsaw_center" and not is_safe_dest and int(Variables.get_variable("hq_briefed", 0)) == 1:
		var cooldown := int(Variables.get_variable("random_event_cooldown", 0))
		if cooldown > 0:
			Variables.add_variable("random_event_cooldown", cooldown - 1)
		else:
			var unseen := _pick_random_event_type(false)
			if unseen != -1 and randf() < 0.20:
				Variables.add_variable("random_event_type", unseen)
				Variables.add_variable("random_event_is_transit", 1)
				Variables.add_variable("random_event_cooldown", 2)
				var event_path = "res://Story/00_Warsaw/random_event.json"
				if FileAccess.file_exists(event_path):
					transit_event_requested.emit(event_path, scene_path)
					return

	scene_requested.emit(scene_path)


func _find_node_meta_by_scene(scene_path: String) -> Dictionary:
	if not manifest_data.has("locations"):
		return {}
	for loc in manifest_data["locations"]:
		if loc.get("id", "") != current_location_id:
			continue
		for node in loc.get("nodes", []):
			if node.get("scene", "") == scene_path:
				return node
	return {}


func _find_node_meta_by_title(title: String) -> Dictionary:
	if not manifest_data.has("locations"):
		return {}
	for loc in manifest_data["locations"]:
		if loc.get("id", "") != current_location_id:
			continue
		for node in loc.get("nodes", []):
			if str(node.get("name", "")) == title:
				return node
	return {}


func _pick_random_event_type(allow_repeatable_fallback: bool) -> int:
	var unseen: Array[int] = []
	for i in range(1, 5):
		if int(Variables.get_variable("rand_evt_%d_done" % i, 0)) == 0:
			unseen.append(i)
	if not unseen.is_empty():
		return unseen[randi() % unseen.size()]
	if allow_repeatable_fallback:
		var repeat_pool: Array[int] = [2, 3]
		var last_type := int(Variables.get_variable("random_event_type", 0))
		for candidate in repeat_pool:
			if candidate != last_type:
				return candidate
		return repeat_pool[randi() % repeat_pool.size()]
	return -1


func _check_time_period(periods: Array, current_time: int) -> bool:
	if periods.is_empty():
		return true
	for p in periods:
		if int(p) == current_time:
			return true
	return false


func _on_node_hovered(title: String, desc: String, icon: String, pos: Vector2, chibi_id: String, _chibi_path: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event("map_node_hover")
	var meta := _find_node_meta_by_title(title)
	var prio := str(meta.get("priority", "side"))
	var nid := str(meta.get("id", ""))
	var bg_tex := _get_location_preview_bg(nid)
	var sched := _format_schedule(meta.get("time_period", []))
	_show_tooltip(title, desc, icon, pos, chibi_id, prio, bg_tex, sched)


func _get_location_preview_bg(node_id: String) -> Texture2D:
	var bg_id := ""
	match node_id:
		"academy": bg_id = "academy_range"
		"hq": bg_id = "intelligence_hq"
		"factory": bg_id = "factory_inside"
		"cafe": bg_id = "cafe_interior"
		"pizzeria": bg_id = "pizzeria_inside"
		"bar": bg_id = "bar_inside"
		"casino": bg_id = "factory_inside"
		"park_walk", "streets": bg_id = "polish_gateway"
		"jewish_shop", "jewish_shop_menu": bg_id = "polish_shop"
		"train_station": bg_id = "train_station"
		"home", "home_finale":
			bg_id = "oboyan_hotel" if current_location_id == "oboyan_center" else "polish_home"
		"arrival", "oboyan_casino": bg_id = "oboyan_square"
		"infiltration": bg_id = "bar_inside"
		"danger": bg_id = "oboyan_hotel"
		_:
			bg_id = "oboyan_square" if current_location_id == "oboyan_center" else "polish_gateway"

	if bg_id != "" and has_node("/root/ResourceDB"):
		var bg_res = ResourceDB.get_background(bg_id)
		if bg_res and bg_res.texture:
			return bg_res.texture
	return null


func _format_schedule(periods: Array) -> String:
	if periods.is_empty():
		return "КРУГЛОСУТОЧНО"
	var names: Array[String] = []
	for p in periods:
		var idx := clampi(int(p), 0, 3)
		names.append(TIME_NAMES[idx])
	return " / ".join(names)


func _check_requirements(reqs: Array) -> bool:
	for req in reqs:
		var r_str = str(req).strip_edges()
		if ">=" in r_str:
			var parts = r_str.split(">=")
			if float(Variables.get_variable(parts[0].strip_edges(), 0)) < float(parts[1].strip_edges()):
				return false
			continue
		if "<=" in r_str:
			var parts = r_str.split("<=")
			if float(Variables.get_variable(parts[0].strip_edges(), 0)) > float(parts[1].strip_edges()):
				return false
			continue
		if ">" in r_str:
			var parts = r_str.split(">")
			if float(Variables.get_variable(parts[0].strip_edges(), 0)) <= float(parts[1].strip_edges()):
				return false
			continue
		if "<" in r_str:
			var parts = r_str.split("<")
			if float(Variables.get_variable(parts[0].strip_edges(), 0)) >= float(parts[1].strip_edges()):
				return false
			continue
		if r_str.begins_with("!"):
			var r = r_str.substr(1).strip_edges()
			if float(Variables.get_variable(r, 0)) > 0:
				return false
		else:
			if float(Variables.get_variable(r_str, 0)) <= 0:
				return false
	return true


func _create_map_node(data: Dictionary) -> void:
	var chibi_id := str(data.get("chibi", ""))
	var tex_path := _get_chibi_texture(chibi_id)
	var pos_data = data.get("position", {"x": 0, "y": 0})
	var target_pos := Vector2(pos_data.get("x", 0), pos_data.get("y", 0)) - Vector2(40.0, 0.0)

	var custom_node_path := "res://UI/WorldMap/MapNode.tscn"
	if ResourceLoader.exists(custom_node_path):
		var custom_packed = load(custom_node_path)
		if custom_packed:
			var node = custom_packed.instantiate()
			node.position = target_pos
			node.setup(data, tex_path)
			node.node_clicked.connect(_on_node_clicked)
			node.node_hovered.connect(_on_node_hovered)
			node.node_unhovered.connect(_hide_tooltip)
			nodes_container.add_child(node)


func _show_tooltip(title: String, desc: String, _icon: String, pos: Vector2, chibi_id: String = "", priority: String = "side", bg_tex: Texture2D = null, schedule_txt: String = "ВЕСЬ ДЕНЬ") -> void:
	var tex_path := _get_chibi_texture(chibi_id)
	if custom_tooltip_loaded and _custom_tooltip_node:
		_custom_tooltip_node.show_info(title, desc, chibi_id, tex_path, priority, bg_tex, schedule_txt)
		var vp := get_viewport_rect().size
		if vp.x < 100.0:
			vp = Vector2(1920.0, 1080.0)
		if _custom_tooltip_node.has_method("position_near"):
			_custom_tooltip_node.position_near(pos, vp)
		else:
			_custom_tooltip_node.global_position = pos - Vector2(180, 260)


func _hide_tooltip() -> void:
	if custom_tooltip_loaded and _custom_tooltip_node:
		_custom_tooltip_node.hide_info()


func _get_chibi_texture(chibi_id: String) -> String:
	match chibi_id:
		"danila":
			if int(Variables.get_variable("academy_done", 0)) == 1:
				return "res://Characters/Danila/danila_neutral.png"
			return "res://Characters/Danila/danila_casual_serious.png"
		"worker": return "res://Characters/Worker/worker_neutral.png"
		"boss": return "res://Characters/boss_of_factory/boss_of_factory_angry.png"
		"commander": return "res://danilassets/characters/Polishcompany/PolishGeneral/chief_neutral.png"
		"mario": return "res://danilassets/characters/Mario/povar_happy.png"
		"shlomo": return "res://danilassets/characters/Evrey/shlomo_neutral.png"
		"erika": return "res://danilassets/characters/Erika/erika_neutral.png"
		"anna": return "res://Characters/Sophia/sophia_neutral.png"
		"serega", "dima": return "res://Characters/Worker/worker_neutral.png"
		"volkov": return "res://danilassets/characters/MajorRuslan/formidableMajor.png"
	return ""


func _on_phone_pressed() -> void:
	if not has_node("PhoneHUD"):
		var phone = PHONE_HUD_SCENE.instantiate()
		phone.name = "PhoneHUD"
		add_child(phone)
	else:
		get_node("PhoneHUD").toggle()


func _update_quest_banner() -> void:
	if not _quest_ribbon or not _quest_text_lbl:
		return

	var goal_text := ""
	var is_night := int(Variables.get_variable("current_time", 0)) == 3
	var in_oboyan := current_location_id == "oboyan_center"

	if not in_oboyan:
		var academy_stage := int(Variables.get_variable("academy_stage", 0))
		var hq_briefed := int(Variables.get_variable("hq_briefed", 0))
		var factory_visits := int(Variables.get_variable("factory_visit_count", 0))
		var heist_done := int(Variables.get_variable("factory_heist_done", 0))
		var ticket_bought := int(Variables.get_variable("warsaw_ticket_bought", 0))
		var worked_today := int(Variables.get_variable("factory_worked_today", 0))
		var academy_done_today := int(Variables.get_variable("academy_done_today", 0))
		var money := GameGlobal.player_money
		var days_left := int(Variables.get_variable("days_left", -1))

		if academy_stage < 5:
			if is_night or academy_done_today == 1:
				goal_text = "КВАРТИРА — ВЫСПАТЬСЯ ПЕРЕД НОВЫМ ДНЁМ АКАДЕМИИ (%d/5)" % academy_stage
			else:
				goal_text = "АКАДЕМИЯ РАЗВЕДКИ — ЭТАП %d ИЗ 5" % (academy_stage + 1)
		elif hq_briefed == 0:
			if is_night:
				goal_text = "КВАРТИРА — ВЫСПАТЬСЯ, УТРОМ В ШТАБ РАЗВЕДКИ"
			else:
				goal_text = "ШТАБ РАЗВЕДКИ — ПОЛУЧИТЬ ЗАДАНИЕ У ГЕНЕРАЛА"
		elif heist_done == 1 and ticket_bought == 1:
			goal_text = "ВОКЗАЛ — СРОЧНЫЙ ОТЪЕЗД В ОБОЯНЬ!"
		elif is_night:
			if factory_visits >= 1 and int(Variables.get_variable("bar_visited_today", 0)) == 0:
				goal_text = "НОЧЬ — ЗАГЛЯНУТЬ В БАР К ЭРИКЕ ИЛИ ДОМОЙ СПАТЬ"
			else:
				goal_text = "НОЧЬ — ВЕРНУТЬСЯ В КВАРТИРУ И ВЫСПАТЬСЯ (ОСТ. %d ДН.)" % max(days_left, 0)
		elif heist_done == 0:
			if worked_today == 0:
				goal_text = "ЗАВОД ОБЛОМОВА (%d/4)   БИЛЕТ У ШЛОМО: %s" % [factory_visits, "КУПЛЕН" if ticket_bought == 1 else ("%d / 60 zł" % money)]
			else:
				if ticket_bought == 0 and money >= 60:
					goal_text = "СМЕНА СДЕЛАНА (%d/4) — МОЖНО КУПИТЬ БИЛЕТ У ШЛОМО" % factory_visits
				else:
					goal_text = "СМЕНА СДЕЛАНА (%d/4) — СВОБОДНОЕ ВРЕМЯ ДО СНА" % factory_visits
		else:
			if money >= 60:
				goal_text = "КОМПРОМАТ ДОБЫТ — КУПИТЬ БИЛЕТ У ШЛОМО (60 zł)"
			else:
				goal_text = "КОМПРОМАТ ДОБЫТ — НАКОПИТЬ НА БИЛЕТ (%d / 60 zł)" % money
	else:
		if is_night:
			goal_text = "НОЧЬ В ОБОЯНИ — ВЕРНУТЬСЯ В ГОСТИНИЦУ И ВЫСПАТЬСЯ"
		elif int(Variables.get_variable("oboyan_act1_done", 0)) == 0:
			goal_text = "ПРИБЫТИЕ В ОБОЯНЬ — ЗАРЕГИСТРИРОВАТЬСЯ"
		elif int(Variables.get_variable("oboyan_act2_done", 0)) == 0:
			goal_text = "БАР «У МИХАЛЫЧА» — ВОЙТИ В ДОВЕРИЕ"
		elif int(Variables.get_variable("oboyan_act3_done", 0)) == 0:
			goal_text = "ПРОВЕРКА ВОЛКОВА — НЕ ВЫДАТЬ ПРИКРЫТИЕ"
		else:
			goal_text = "ОПЕРАЦИЯ В ОБОЯНИ ЗАВЕРШЕНА"

	if goal_text == "":
		_quest_ribbon.visible = false
		return

	_quest_ribbon.visible = true
	_quest_text_lbl.text = goal_text

	# Точно измеряем ширину текста через шрифт, чтобы ни один символ не обрезался!
	var measure_font: Font = _font_bold if _font_bold else _quest_text_lbl.get_theme_font("font")
	var txt_w := measure_font.get_string_size(goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x if measure_font else float(goal_text.length()) * 10.5
	var total_w := clampf(txt_w + 150.0, 420.0, 1080.0)
	_quest_ribbon.offset_left = -total_w - 24.0
	_quest_ribbon.offset_right = -24.0
	_quest_text_lbl.size = Vector2(total_w - 128.0, 50.0)
	_quest_ribbon_bg.call_deferred("queue_redraw")

	_quest_ribbon.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(_quest_ribbon, "modulate:a", 1.0, 0.32).set_ease(Tween.EASE_OUT)


func _advance_time_action() -> void:
	var time_idx := int(Variables.get_variable("current_time", 0))
	if time_idx < 0 or time_idx > 3:
		time_idx = 0

	time_idx += 1
	if time_idx > 3:
		time_idx = 0
		var day := int(Variables.get_variable("current_day", 1))
		Variables.add_variable("current_day", day + 1)

	Variables.add_variable("current_time", time_idx)

	var h := int(Variables.get_variable("hunger", 100)) - 20
	var e := int(Variables.get_variable("energy", 100)) - 20
	Variables.add_variable("hunger", clamp(h, 0, 100))
	Variables.add_variable("energy", clamp(e, 0, 100))

	_update_weather_visuals_instant(time_idx)
	_update_time_hud()
	_refresh_map(false)
	_update_quest_banner()

	if time_idx == 3:
		_show_night_popup()

	if h <= 0 or e <= 0:
		_handle_exhaustion()


func _on_time_tick() -> void:
	pass


func _show_night_popup() -> void:
	var ui_layer = get_node_or_null("UI")
	var parent_node: Node = ui_layer if ui_layer else self

	var popup := PanelContainer.new()
	popup.name = "NightPopup"
	var style := StyleBoxFlat.new()
	style.bg_color = COL_BLACK
	style.border_width_left = 3; style.border_width_top = 3
	style.border_width_right = 3; style.border_width_bottom = 3
	style.border_color = COL_WHITE
	style.skew = Vector2(0.08, 0.0)
	style.content_margin_left = 32; style.content_margin_right = 32
	style.content_margin_top = 18; style.content_margin_bottom = 18
	popup.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var title := Label.new()
	title.text = "НАСТУПИЛА НОЧЬ"
	_apply_font(title, 26, COL_WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var desc := Label.new()
	var bar_open := (current_location_id == "warsaw_center" \
		and int(Variables.get_variable("hq_briefed", 0)) == 1 \
		and int(Variables.get_variable("factory_visit_count", 0)) >= 1 \
		and int(Variables.get_variable("bar_visited_today", 0)) == 0)
	if bar_open:
		desc.text = "Дневные точки закрыты. Можно заглянуть в бар «Три Короны» или вернуться домой спать."
	else:
		desc.text = "Город спит. Возвращайся домой и ложись спать, чтобы начать новый день."
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.82, 0.85, 0.94, 1.0))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(desc)

	popup.add_child(vbox)
	popup.set_anchors_preset(Control.PRESET_CENTER)
	popup.grow_horizontal = Control.GROW_DIRECTION_BOTH
	popup.grow_vertical = Control.GROW_DIRECTION_BOTH
	popup.z_index = 60
	parent_node.add_child(popup)

	popup.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(popup, "modulate:a", 1.0, 0.35)
	tw.tween_interval(3.0)
	tw.tween_property(popup, "modulate:a", 0.0, 0.4)
	tw.tween_callback(popup.queue_free)


func _handle_exhaustion() -> void:
	Variables.add_variable("hunger", 55)
	Variables.add_variable("energy", 60)

	var penalty := int(GameGlobal.player_money * 0.2)
	if penalty > 0:
		GameGlobal.remove_money(penalty, "Обокрали в обмороке")

	Variables.add_variable("current_time", 0)
	Variables.add_variable("is_night", 0)
	Variables.add_variable("current_day", int(Variables.get_variable("current_day", 1)) + 1)
	for flag in ["factory_worked_today", "pizzeria_worked_today", "bar_visited_today", "cafe_visited_today", "casino_played_today", "walked_today", "academy_done_today", "home_activity_done"]:
		Variables.add_variable(flag, 0)

	if int(Variables.get_variable("accepted_johny", 0)) == 1 and int(Variables.get_variable("warsaw_prologue_done", 0)) == 0:
		var dl := int(Variables.get_variable("days_left", 1)) - 1
		Variables.add_variable("days_left", dl)
		if dl <= 0:
			scene_requested.emit("res://Story/00_Warsaw/failed_mission.json")
			return

	_update_weather_visuals_instant(0)
	_update_time_hud()
	_refresh_map()
	_update_quest_banner()

	var ui_layer = get_node_or_null("UI")
	var parent_node: Node = ui_layer if ui_layer else self

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COL_CRIMSON
	style.border_width_left = 4; style.border_width_top = 4
	style.border_width_right = 4; style.border_width_bottom = 4
	style.border_color = COL_BLACK
	style.skew = Vector2(0.08, 0.0)
	style.content_margin_left = 30; style.content_margin_right = 30
	style.content_margin_top = 18; style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)

	var text := Label.new()
	text.text = "ПОТЕРЯ СОЗНАНИЯ ОТ ИСТОЩЕНИЯ\nПока вы спали на улице, вас обокрали на %s." % GameGlobal.format_money(penalty)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(text, 20, COL_WHITE)
	panel.add_child(text)

	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.z_index = 65
	parent_node.add_child(panel)

	var tw = create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.7)
	tw.tween_callback(panel.queue_free)


func _process(delta: float) -> void:
	if _map_mat:
		_map_mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)

	# Мягкий живой ход суток на карте: если игрок просто любуется городом,
	# свет плавно перетекает вперёд каждые 45 сек (Утро → День → Вечер → Ночь, без сжигания дней и статов!)
	var in_overlay: bool = (get_tree().get_nodes_in_group("ScenePlayer").size() > 0 or has_node("TutorialCanvas") or (has_node("PhoneHUD") and bool(get_node("PhoneHUD").visible)))
	var cur_t := clampi(int(Variables.get_variable("current_time", 0)), 0, 3)
	if not in_overlay and cur_t < 3:
		_cycle_timer += delta
		# Непрерывное микро-течение света внутри текущей фазы
		if not (_map_grade_tween and _map_grade_tween.is_valid()):
			var drift := clampf(_cycle_timer / 48.0, 0.0, 0.85) * 0.25
			var live_f := clampf(float(cur_t) + drift, 0.0, 3.0)
			if _map_mat:
				_map_mat.set_shader_parameter("time_idx_f", live_f)
			if _night_lanterns:
				_night_lanterns.set_state(current_location_id, live_f)
			if _traffic_3d and _traffic_3d.has_method("set_time_of_day"):
				_traffic_3d.set_time_of_day(live_f)
		if _cycle_timer >= 48.0:
			_cycle_timer = 0.0
			var next_t := cur_t + 1
			Variables.add_variable("current_time", next_t)
			Variables.add_variable("is_night", 1 if next_t == 3 else 0)
			_update_weather_visuals_instant(next_t)
			_update_time_hud()
			_refresh_map(false)
			_update_quest_banner()
			if next_t == 3:
				_show_night_popup()

	var passed = Variables.get_variable("system_pass_time", 0)
	if passed > 0:
		Variables.add_variable("system_pass_time", 0)
		for i in range(passed):
			_advance_time_action()


func _update_weather_visuals_instant(time_idx: int) -> void:
	time_idx = clampi(time_idx, 0, 3)
	_cycle_timer = 0.0
	if _map_grade_tween and _map_grade_tween.is_valid():
		_map_grade_tween.kill()
	var start_f := _map_time_f
	var end_f := float(time_idx)
	_map_grade_tween = create_tween()
	_map_grade_tween.tween_method(func(v: float):
		_map_time_f = v
		if _map_mat:
			_map_mat.set_shader_parameter("time_idx_f", v)
		if _night_lanterns:
			_night_lanterns.set_state(current_location_id, v)
		if _traffic_3d and _traffic_3d.has_method("set_time_of_day"):
			_traffic_3d.set_time_of_day(v)
	, start_f, end_f, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# === BACKGROUND MUSIC ===
const LOCATION_MUSIC = {
	"warsaw_center": "res://Assets/Audio/Music/WorldMap",
	"oboyan_center": "res://Assets/Audio/Music/WorldMap",
}


func _start_map_music() -> void:
	var music_folder = LOCATION_MUSIC.get(current_location_id, "res://Assets/Audio/Music/WorldMap")
	var d = DirAccess.open(music_folder)
	if not d:
		return

	var tracks: Array[String] = []
	d.list_dir_begin()
	var file = d.get_next()
	while file != "":
		if not d.current_is_dir() and not file.begins_with("."):
			var clean = file.replace(".import", "").replace(".remap", "")
			if clean.ends_with(".ogg") or clean.ends_with(".mp3") or clean.ends_with(".wav"):
				var full_path = music_folder + "/" + clean
				if not tracks.has(full_path):
					tracks.append(full_path)
		file = d.get_next()

	if tracks.is_empty():
		return

	tracks.shuffle()
	AudioManager.play_bgm(tracks[0], 1.8, -14.5)
	AudioManager.stop_ambience(1.2)


# === AMBIENT BARKS (PERSONA 5 CUT-OUT BUBBLE) ===
var _ambient_bark_timer: Timer


func _setup_ambient_barks() -> void:
	_ambient_bark_timer = Timer.new()
	_ambient_bark_timer.wait_time = randf_range(15.0, 25.0)
	_ambient_bark_timer.one_shot = true
	_ambient_bark_timer.timeout.connect(_on_ambient_bark_timer_timeout)
	add_child(_ambient_bark_timer)
	_ambient_bark_timer.start()


func _on_ambient_bark_timer_timeout() -> void:
	_ambient_bark_timer.wait_time = randf_range(15.0, 30.0)
	_ambient_bark_timer.start()

	if get_tree().get_nodes_in_group("ScenePlayer").size() > 0 or has_node("TutorialCanvas"):
		return

	var h := int(Variables.get_variable("hunger", 100))
	var e := int(Variables.get_variable("energy", 100))
	var is_night := int(Variables.get_variable("current_time", 0)) == 3
	var in_oboyan := current_location_id == "oboyan_center"

	var bark_text := ""
	var bark_expr := "neutral"

	var r := randf()
	if h < 30 and r < 0.6:
		bark_text = "Живот крутит... Надо бы перекусить." if in_oboyan else "Живот крутит... Надо бы перекусить в пиццерии."
		bark_expr = "sad"
	elif e < 30 and r < 0.6:
		bark_text = "Как же я устал... Ноги скоро отвалятся от недосыпа."
		bark_expr = "tired"
	elif is_night and r < 0.5:
		bark_text = "Ночь на дворе, всё закрыто. Пора на квартиру." if in_oboyan else "Варшава ночью красивая, но всё закрыто. Пора домой."
		bark_expr = "thinking"
	elif in_oboyan:
		var oboyan_barks = [
			{"t": "Тихий городок... Но расслабляться нельзя.", "e": "serious"},
			{"t": "Главное — не сбиться с легенды про польского бизнесмена.", "e": "thinking"},
			{"t": "Местные вроде дружелюбные, но кто знает, кто стучит в ФСБ.", "e": "worried"},
			{"t": "Воздух другой... Провинциальная Россия, совсем не Варшава.", "e": "neutral"}
		]
		var choice = oboyan_barks[randi() % oboyan_barks.size()]
		bark_text = choice.t
		bark_expr = choice.e
	else:
		var hq_briefed := int(Variables.get_variable("hq_briefed", 0)) == 1
		var heist_done := int(Variables.get_variable("factory_heist_done", 0)) == 1
		var generic: Array = []
		if not hq_briefed:
			generic = [
				{"t": "Надо пройти эту безумную Академию до конца.", "e": "serious"},
				{"t": "Интересно, как там пацаны в приюте Святого Лаврентия?", "e": "sad"},
				{"t": "Листовка бродяги привела в реальную разведку... С ума сойти.", "e": "thinking"},
				{"t": "Главное — не уснуть на тренировке у генерала.", "e": "worried"}
			]
		elif heist_done:
			generic = [
				{"t": "Компромат на руках. Пора рвать когти на вокзал, пока не накрыли!", "e": "worried"},
				{"t": "Братва Обломова ищет меня по всему району. Нельзя медлить.", "e": "serious"},
				{"t": "Билет у Шломо и ночной поезд до Обояни — вот мой выход.", "e": "thinking"}
			]
		else:
			generic = [
				{"t": "Смены на заводе и 60 злотых для Шломо — у меня ровно неделя.", "e": "danila_determined_fabric"},
				{"t": "Бронислав явно что-то скрывает в своём кабинете на заводе.", "e": "serious"},
				{"t": "Надо заглянуть к Марио или в кафе, если кончатся силы.", "e": "thinking"},
				{"t": "Иногда кажется, что люди Обломова уже следят за мной...", "e": "worried"}
			]
		var choice = generic[randi() % generic.size()]
		bark_text = choice.t
		bark_expr = choice.e

	_show_map_bark(bark_text, bark_expr)


func _show_map_bark(text: String, expr: String) -> void:
	if has_node("AmbientBark"):
		get_node("AmbientBark").queue_free()

	var canvas := CanvasLayer.new()
	canvas.name = "AmbientBark"
	canvas.layer = 90
	add_child(canvas)

	var wrap := Control.new()
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	wrap.offset_left = -492.0
	wrap.offset_top = -188.0
	wrap.offset_right = -24.0
	wrap.offset_bottom = -92.0
	wrap.rotation_degrees = -1.2
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(wrap)

	var bg := P5SlantButtonBg.new()
	bg.size = Vector2(468.0, 92.0)
	bg.base_col = COL_BLACK
	bg.trim_col = COL_CRIMSON
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	# Вырезанный портрет Данилы слева (выпрыгивает вверх из пузыря!)
	var portrait := TextureRect.new()
	portrait.position = Vector2(-12.0, -34.0)
	portrait.size = Vector2(114.0, 122.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 outline_col : source_color = vec4(0.97, 0.95, 0.90, 1.0);
float sa(sampler2D t, vec2 u) {
	if (u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) return 0.0;
	return texture(t, u).a;
}
void fragment() {
	if (UV.y > 0.96) discard;
	vec2 tu = vec2(0.5 + (UV.x - 0.5) * 0.72, UV.y * 0.48);
	vec4 b = (tu.x >= 0.0 && tu.x <= 1.0 && tu.y >= 0.0 && tu.y <= 1.0) ? texture(TEXTURE, tu) : vec4(0.0);
	vec2 px = TEXTURE_PIXEL_SIZE * 5.0;
	float m = max(b.a, max(max(sa(TEXTURE, tu + vec2(px.x, 0.0)), sa(TEXTURE, tu - vec2(px.x, 0.0))),
		max(sa(TEXTURE, tu + vec2(0.0, px.y)), sa(TEXTURE, tu - vec2(0.0, px.y)))));
	COLOR = vec4(mix(outline_col.rgb, b.rgb, smoothstep(0.35, 0.65, b.a)), smoothstep(0.25, 0.55, m));
}
"""
	var pmat := ShaderMaterial.new()
	pmat.shader = sh
	portrait.material = pmat

	var is_off := int(Variables.get_variable("academy_done", 0)) == 1
	var expr_paths = {
		"neutral": "res://Characters/Danila/danila_neutral.png" if is_off else "res://Characters/Danila/danila_casual_neutral.png",
		"sad": "res://Characters/Danila/danila_casual_sad.png",
		"tired": "res://Characters/Danila/danila_casual_tired.png",
		"thinking": "res://Characters/Danila/danila_thinking.png" if is_off else "res://Characters/Danila/danila_casual_thinking.png",
		"serious": "res://Characters/Danila/danila_serious.png" if is_off else "res://Characters/Danila/danila_casual_serious.png",
		"worried": "res://Characters/Danila/danila_worried.png" if is_off else "res://Characters/Danila/danila_casual_worried.png",
		"danila_determined_fabric": "res://Characters/Danila/danila_determined_fabric.png"
	}
	var tex_path: String = expr_paths.get(expr, expr_paths["neutral"])
	if ResourceLoader.exists(tex_path):
		portrait.texture = load(tex_path)
	wrap.add_child(portrait)

	var who := Label.new()
	who.text = "ДАНИЛА"
	who.position = Vector2(106.0, 9.0)
	who.size = Vector2(180.0, 18.0)
	_apply_font(who, 12, COL_GOLD)
	wrap.add_child(who)

	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.position = Vector2(106.0, 28.0)
	lbl.size = Vector2(336.0, 56.0)
	lbl.custom_minimum_size = Vector2(336.0, 56.0)
	lbl.add_theme_color_override("font_color", COL_WHITE)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.text = text
	wrap.add_child(lbl)

	wrap.modulate.a = 0.0
	var base_x := wrap.offset_left
	wrap.offset_left = base_x + 36.0
	var tw = create_tween()
	tw.tween_property(wrap, "modulate:a", 1.0, 0.28)
	tw.parallel().tween_property(wrap, "offset_left", base_x, 0.30).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(4.2)
	tw.tween_property(wrap, "modulate:a", 0.0, 0.28)
	tw.tween_callback(canvas.queue_free)
