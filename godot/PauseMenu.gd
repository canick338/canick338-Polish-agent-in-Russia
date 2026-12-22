extends Control
## Persona 5 x Noir Detective — «ОПЕРАТИВНАЯ ПАУЗА // СВОДКА НА СТОЛЕ»
## Уникальная тактическая пауза поверх застывшего кадра игры:
## - Полупрозрачная гафтон-нуар вуаль, сквозь которую дышит замороженный мир
## - Левая скошенная колонка с фирменными Persona-полосками действий + безопасный выход в меню
## - Правая карточка живой сводки агента (портрет Данилы, город, день, баланс, сытость/энергия, локация и шпионская заметка)
## - Полная совместимость с паузой дерева (PROCESS_MODE_ALWAYS + TWEEN_PAUSE_PROCESS)

const SAVE_LOAD_SCENE := preload("res://SaveLoadMenu.tscn")
const SETTINGS_SCENE := preload("res://SettingsMenu.tscn")

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"
const TEX_DANILA_CASUAL := "res://Characters/Danila/danila_casual_serious.png"
const TEX_DANILA_OFFICER := "res://Characters/Danila/danila_salutes.png"

const COL_INK := Color(0.045, 0.048, 0.064, 1.0)
const COL_PANEL := Color(0.072, 0.076, 0.098, 0.96)
const COL_PANEL_ELEV := Color(0.115, 0.120, 0.150, 1.0)
const COL_BORDER := Color(0.25, 0.26, 0.32, 0.90)
const COL_PAPER := Color(0.935, 0.895, 0.805, 1.0)
const COL_PAPER_AGED := Color(0.84, 0.79, 0.68, 1.0)
const COL_CRIMSON := Color(0.855, 0.125, 0.185, 1.0)
const COL_BRASS := Color(0.91, 0.72, 0.30, 1.0)
const COL_SAND := Color(0.73, 0.69, 0.62, 1.0)
const COL_STEEL := Color(0.36, 0.68, 0.84, 1.0)
const COL_PHOSPHOR := Color(0.28, 0.95, 0.56, 1.0)

const SHADER_PAUSE_VEIL := """
shader_type canvas_item;

uniform float time_sec = 0.0;

void fragment() {
	vec2 uv = UV;
	// Left side darker for crisp tactical rail, right side lets frozen world map/scene breathe!
	float left_grad = 1.0 - smoothstep(0.12, 0.78, uv.x);
	vec2 d = (uv - vec2(0.58, 0.50)) * vec2(1.1, 1.25);
	float vig = smoothstep(0.25, 1.05, length(d));

	// Subtle 32-degree halftone print screen
	vec2 pos = FRAGCOORD.xy;
	float cs = 0.848;
	float sn = 0.530;
	vec2 rot = vec2(pos.x * cs - pos.y * sn, pos.x * sn + pos.y * cs);
	vec2 cell = fract((rot + vec2(time_sec * 3.0, -time_sec * 2.2)) / 16.0) - 0.5;
	float dot_m = 1.0 - smoothstep(0.13, 0.20, length(cell));

	vec3 col = mix(vec3(0.036, 0.039, 0.054), vec3(0.10, 0.105, 0.138), dot_m * 0.40);
	float alpha = clamp(0.56 + left_grad * 0.32 + vig * 0.22, 0.52, 0.92);
	COLOR = vec4(col, alpha);
}
"""

const FIELD_MEMOS := [
	"Напоминание штаба: если ситуация выходит из-под контроля — нажмите F5 или перекусите.",
	"Противник не дремлет. Впрочем, пока игра на паузе — он вежливо стоит и ждёт.",
	"Генерал Джонни одобряет тактическую передышку. Но не дольше трёх минут!",
	"Совет агенту: сохраняйтесь перед сомнительными сделками и визитами в казино.",
	"Запись прослушки приостановлена. Камера № 04 в режиме ожидания.",
	"Помните: хороший шпион всегда знает свой баланс, уровень сытости и путь к отходу.",
]


class PauseBackdropSlants extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var split_x := clampf(w * 0.44, 560.0, 860.0)
		var poly := PackedVector2Array([
			Vector2(0, 0),
			Vector2(split_x + 56.0, 0),
			Vector2(split_x - 68.0, h),
			Vector2(0, h),
		])
		draw_colored_polygon(poly, Color(0.045, 0.048, 0.064, 0.94))
		# Crisp crimson architectural slash trim along the diagonal edge
		draw_line(Vector2(split_x + 56.0, 0), Vector2(split_x - 68.0, h), Color(0.855, 0.125, 0.185, 0.92), 3.5, true)
		draw_line(Vector2(split_x + 70.0, 0), Vector2(split_x - 54.0, h), Color(0.935, 0.895, 0.805, 0.12), 1.2, true)

		# Subtle radar blueprint rings behind left panel
		var c1 := Vector2(110.0, h - 120.0)
		for rad in [120.0, 210.0, 300.0]:
			draw_arc(c1, rad, 0.0, TAU, 56, Color(0.935, 0.895, 0.805, 0.045), 1.4, true)


var _font_bold: Font = null
var _active_sub_menu: Control = null
var _elapsed: float = 0.0
var _is_closing: bool = false
var _exit_confirm_armed: bool = false
var _memo_idx: int = 0

var _layer: CanvasLayer
var _veil_mat: ShaderMaterial
var _content_root: Control
var _left_rail: Control
var _right_dossier: Control
var _led_dot: ColorRect
var _memo_lbl: Label
var _exit_title_lbl: Label
var _exit_sub_lbl: Label
var _exit_bg: Panel
var _rows: Array[Dictionary] = []
var _last_vp: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().paused = true

	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_memo_idx = randi() % FIELD_MEMOS.size()
	_build_ui(_get_vp())
	if get_viewport() and not get_viewport().size_changed.is_connected(_on_vp_resized):
		get_viewport().size_changed.connect(_on_vp_resized)
	_play_sfx("ui_click")
	_animate_open()


func _on_vp_resized() -> void:
	if is_node_ready():
		_layout_responsive(_get_vp())


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_layout_responsive(_get_vp())


func _get_vp() -> Vector2:
	var sz := get_viewport_rect().size
	if sz.x < 100.0 or sz.y < 100.0:
		return Vector2(1920.0, 1080.0)
	return sz


func _play_sfx(ev_name: String) -> void:
	if has_node("/root/AudioManager"):
		AudioManager.play_event(ev_name)


func _apply_font(ctrl: Control, font_size: int, col: Color, outline_px: int = 0) -> void:
	if _font_bold:
		ctrl.add_theme_font_override("font", _font_bold)
	ctrl.add_theme_font_size_override("font_size", font_size)
	ctrl.add_theme_color_override("font_color", col)
	if outline_px > 0:
		ctrl.add_theme_constant_override("outline_size", outline_px)
		ctrl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.78))


func _build_ui(vp: Vector2) -> void:
	# Dedicated high CanvasLayer (layer = 94) so PauseMenu & its submenus always render
	# cleanly above WorldMap/UI (layer = 10) AND WorldMap StatsHUD (layer = 90) —
	# while staying below WorldLoadTransition (layer = 96) & NotificationLayer (layer = 100).
	_layer = CanvasLayer.new()
	_layer.name = "PauseCanvasLayer"
	_layer.layer = 94
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)

	_content_root = Control.new()
	_content_root.set_anchors_preset(PRESET_FULL_RECT)
	_content_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_content_root)

	# 1. Translucent Noir Halftone Veil (frozen world shines subtly through!)
	var veil := ColorRect.new()
	veil.set_anchors_preset(PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vsh := Shader.new()
	vsh.code = SHADER_PAUSE_VEIL
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = vsh
	veil.material = _veil_mat
	_content_root.add_child(veil)

	# 2. Angled Cut-Paper Left Slash Backdrop
	var slants := PauseBackdropSlants.new()
	slants.set_anchors_preset(PRESET_FULL_RECT)
	slants.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(slants)

	# 3. Left Tactical Action Rail
	_left_rail = Control.new()
	_left_rail.size = Vector2(560, 760)
	_left_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_left_rail)
	_build_left_rail()

	# 4. Right Live Operative Field Dossier Card
	_right_dossier = Control.new()
	_right_dossier.size = Vector2(520, 620)
	_right_dossier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_right_dossier)
	_build_right_dossier()

	_layout_responsive(vp)


func _build_left_rail() -> void:
	# Top Status Pill (HOLD LED + ESC tag)
	var status_row := HBoxContainer.new()
	status_row.position = Vector2(0, 0)
	status_row.add_theme_constant_override("separation", 10)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_rail.add_child(status_row)

	_led_dot = ColorRect.new()
	_led_dot.custom_minimum_size = Vector2(10, 10)
	_led_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_led_dot.color = COL_PHOSPHOR
	_led_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(_led_dot)

	var tag_lbl := Label.new()
	tag_lbl.text = "ОПЕРАЦИЯ ПРИОСТАНОВЛЕНА  //  [ESC]"
	_apply_font(tag_lbl, 14, COL_BRASS)
	status_row.add_child(tag_lbl)

	# Stacked Persona-Noir Title ("ПАУЗА" with crisp crimson graphic shadow)
	var title_sh := Label.new()
	title_sh.text = "ПАУЗА"
	title_sh.position = Vector2(5, 31)
	_apply_font(title_sh, 72, COL_CRIMSON)
	_left_rail.add_child(title_sh)

	var title_main := Label.new()
	title_main.text = "ПАУЗА"
	title_main.position = Vector2(0, 26)
	_apply_font(title_main, 72, COL_PAPER, 2)
	_left_rail.add_child(title_main)

	var rule := ColorRect.new()
	rule.position = Vector2(0, 118)
	rule.size = Vector2(124, 4)
	rule.color = COL_CRIMSON
	_left_rail.add_child(rule)

	# 5 Persona-Noir Slanted Action Strips
	var items := [
		{"id": "resume", "title": "ПРОДОЛЖИТЬ", "sub": "ВЕРНУТЬСЯ К ОПЕРАЦИИ", "key": "ESC", "rot": -1.4, "x": 0.0, "primary": true, "cb": _on_resume_pressed},
		{"id": "save", "title": "СОХРАНИТЬ", "sub": "ЗАПИСАТЬ ПРОТОКОЛ В АРХИВ", "key": "F5", "rot": 0.9, "x": 14.0, "primary": false, "cb": _on_save_pressed},
		{"id": "load", "title": "ЗАГРУЗИТЬ МИР", "sub": "ВОССТАНОВИТЬ ИЗ КАРТОТЕКИ", "key": "F9", "rot": -1.0, "x": 4.0, "primary": false, "cb": _on_load_pressed},
		{"id": "settings", "title": "НАСТРОЙКИ", "sub": "ПУЛЬТ СВЯЗИ, ЗВУК И ТЕКСТ", "key": "", "rot": 1.1, "x": 18.0, "primary": false, "cb": _on_settings_pressed},
		{"id": "exit", "title": "В ГЛАВНОЕ МЕНЮ", "sub": "СВЕРНУТЬ ТЕКУЩЕЕ ДЕЛО", "key": "", "rot": -0.8, "x": 6.0, "primary": false, "cb": _on_exit_pressed},
	]

	var y := 154.0
	for item in items:
		var row := _create_action_strip(item, y)
		_rows.append(row)
		y += 96.0

	# Bottom Hotkey Hint Strip
	var hint_lbl := Label.new()
	hint_lbl.position = Vector2(2, y + 20.0)
	hint_lbl.size = Vector2(520, 26)
	hint_lbl.text = "F5 — быстрое сохранение   •   F9 — быстрая загрузка   •   ESC — вернуться"
	_apply_font(hint_lbl, 13, Color(0.68, 0.65, 0.59, 0.85))
	_left_rail.add_child(hint_lbl)


func _create_action_strip(item: Dictionary, y_pos: float) -> Dictionary:
	var holder := Control.new()
	holder.position = Vector2(float(item["x"]), y_pos)
	holder.size = Vector2(480, 78)
	holder.pivot_offset = Vector2(240, 39)
	holder.rotation_degrees = float(item["rot"])
	_left_rail.add_child(holder)

	var shadow := Panel.new()
	shadow.position = Vector2(7, 7)
	shadow.size = Vector2(480, 78)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.015, 0.016, 0.022, 0.88)
	shadow.add_theme_stylebox_override("panel", sh_sb)
	holder.add_child(shadow)

	var is_primary: bool = bool(item["primary"])
	var bg := Panel.new()
	bg.size = Vector2(480, 78)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = COL_CRIMSON if is_primary else COL_PANEL_ELEV
	normal_sb.border_color = COL_PAPER if is_primary else COL_BORDER
	normal_sb.set_border_width_all(2)
	normal_sb.set_corner_radius_all(2)
	bg.add_theme_stylebox_override("panel", normal_sb)
	holder.add_child(bg)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(22, 12)
	title_lbl.size = Vector2(360, 34)
	title_lbl.text = str(item["title"])
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(title_lbl, 25, COL_PAPER)
	holder.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.position = Vector2(22, 46)
	sub_lbl.size = Vector2(360, 22)
	sub_lbl.text = str(item["sub"])
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(sub_lbl, 12, Color(0.98, 0.94, 0.88, 0.88) if is_primary else COL_SAND)
	holder.add_child(sub_lbl)

	var key_str := str(item["key"])
	var key_badge: PanelContainer = null
	if not key_str.is_empty():
		key_badge = PanelContainer.new()
		key_badge.position = Vector2(404, 22)
		key_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ksb := StyleBoxFlat.new()
		ksb.bg_color = Color(0.04, 0.044, 0.058, 0.82)
		ksb.border_color = Color(0.935, 0.895, 0.805, 0.35)
		ksb.set_border_width_all(1)
		ksb.content_margin_left = 10
		ksb.content_margin_right = 10
		ksb.content_margin_top = 4
		ksb.content_margin_bottom = 4
		key_badge.add_theme_stylebox_override("panel", ksb)
		holder.add_child(key_badge)

		var klbl := Label.new()
		klbl.text = key_str
		_apply_font(klbl, 13, COL_PAPER if is_primary else COL_BRASS)
		key_badge.add_child(klbl)

	var hit := Button.new()
	hit.size = Vector2(480, 78)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	holder.add_child(hit)

	var row_data := {
		"id": str(item["id"]),
		"holder": holder,
		"bg": bg,
		"title": title_lbl,
		"sub": sub_lbl,
		"base_x": float(item["x"]),
		"base_rot": float(item["rot"]),
		"primary": is_primary,
		"normal_sb": normal_sb,
	}

	if str(item["id"]) == "exit":
		_exit_title_lbl = title_lbl
		_exit_sub_lbl = sub_lbl
		_exit_bg = bg

	hit.mouse_entered.connect(func():
		_play_sfx("ui_hover")
		_set_strip_hover(row_data, true)
	)
	hit.mouse_exited.connect(func():
		_set_strip_hover(row_data, false)
	)
	hit.pressed.connect(item["cb"])
	return row_data


func _set_strip_hover(row: Dictionary, hovered: bool) -> void:
	var holder: Control = row["holder"]
	var bg: Panel = row["bg"]
	var title_lbl: Label = row["title"]
	var sub_lbl: Label = row["sub"]
	var is_exit_armed: bool = (str(row["id"]) == "exit" and _exit_confirm_armed)

	var sb := StyleBoxFlat.new()
	if is_exit_armed:
		sb.bg_color = COL_CRIMSON
		sb.border_color = COL_PAPER
		sb.set_border_width_all(2)
		title_lbl.add_theme_color_override("font_color", COL_PAPER)
		sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.85))
	elif hovered:
		sb.bg_color = COL_PAPER
		sb.border_color = COL_CRIMSON
		sb.set_border_width_all(2)
		title_lbl.add_theme_color_override("font_color", COL_INK)
		sub_lbl.add_theme_color_override("font_color", COL_CRIMSON)
	else:
		sb = row["normal_sb"]
		title_lbl.add_theme_color_override("font_color", COL_PAPER)
		sub_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88, 0.88) if bool(row["primary"]) else COL_SAND)
	sb.set_corner_radius_all(2)
	bg.add_theme_stylebox_override("panel", sb)

	var tw := create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var target_x: float = float(row["base_x"]) + (20.0 if hovered else 0.0)
	var target_rot: float = 0.0 if hovered else float(row["base_rot"])
	tw.tween_property(holder, "position:x", target_x, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "rotation_degrees", target_rot, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_right_dossier() -> void:
	# Gather LIVE operational telemetry safely
	var is_oboyan := false
	var day := 1
	var time_idx := 0
	var hunger := 100
	var energy := 100
	var money := 0
	var currency := "zł"
	var scene_path := ""

	if has_node("/root/Variables"):
		var V = get_node("/root/Variables")
		is_oboyan = int(V.get_variable("warsaw_prologue_done", 0)) == 1
		day = maxi(1, int(V.get_variable("current_day", 1)))
		time_idx = clampi(int(V.get_variable("current_time", 0)), 0, 3)
		hunger = clampi(int(V.get_variable("hunger", 100)), 0, 100)
		energy = clampi(int(V.get_variable("energy", 100)), 0, 100)
	if has_node("/root/GameGlobal"):
		money = GameGlobal.player_money
		currency = GameGlobal.get_currency_symbol()
	var main_node := get_tree().root.get_node_or_null("Main")
	if main_node and main_node.has_method("get_current_state"):
		scene_path = str(main_node.get_current_state().get("scene_path", ""))

	var time_names := ["УТРО", "ДЕНЬ", "ВЕЧЕР", "НОЧЬ"]
	var loc_title := GameGlobal.get_scene_display_name(scene_path, is_oboyan) if has_node("/root/GameGlobal") else "Операция"
	var city_title := "ОБОЯНЬ // КУРСКАЯ ОБЛ." if is_oboyan else "ВАРШАВА // ПРОЛОГ"

	# Card Wrapper (subtle dynamic tilt!)
	var card_root := Control.new()
	card_root.size = Vector2(520, 560)
	card_root.pivot_offset = Vector2(260, 280)
	card_root.rotation_degrees = 1.2
	_right_dossier.add_child(card_root)

	# Hard Ink Shadow
	var sh := Panel.new()
	sh.position = Vector2(12, 12)
	sh.size = Vector2(520, 560)
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.015, 0.016, 0.024, 0.85)
	sh.add_theme_stylebox_override("panel", sh_sb)
	card_root.add_child(sh)

	# Main Dark Dossier Card
	var panel := Panel.new()
	panel.size = Vector2(520, 560)
	var psb := StyleBoxFlat.new()
	psb.bg_color = COL_PANEL
	psb.border_color = COL_BORDER
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", psb)
	card_root.add_child(panel)

	# Top Crimson/Brass Folder Tab
	var tab := PanelContainer.new()
	tab.position = Vector2(22, -20)
	tab.rotation_degrees = -1.4
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = COL_CRIMSON if is_oboyan else COL_BRASS
	tsb.content_margin_left = 14
	tsb.content_margin_right = 14
	tsb.content_margin_top = 5
	tsb.content_margin_bottom = 5
	tab.add_theme_stylebox_override("panel", tsb)
	panel.add_child(tab)

	var tab_lbl := Label.new()
	tab_lbl.text = "ОПЕРАТИВНАЯ СВОДКА  //  ДЕЛО № 000"
	_apply_font(tab_lbl, 13, COL_PAPER if is_oboyan else COL_INK)
	tab.add_child(tab_lbl)

	# Top Section: Polaroid Portrait Clip + Operative Info
	var polaroid := Panel.new()
	polaroid.position = Vector2(26, 36)
	polaroid.size = Vector2(146, 178)
	polaroid.rotation_degrees = -2.8
	var pol_sb := StyleBoxFlat.new()
	pol_sb.bg_color = COL_PAPER
	pol_sb.set_corner_radius_all(2)
	polaroid.add_theme_stylebox_override("panel", pol_sb)
	panel.add_child(polaroid)

	var photo_bg := ColorRect.new()
	photo_bg.position = Vector2(8, 8)
	photo_bg.size = Vector2(130, 136)
	photo_bg.clip_contents = true
	photo_bg.color = Color(0.085, 0.092, 0.122, 1.0)
	polaroid.add_child(photo_bg)

	var photo_slash := Polygon2D.new()
	photo_slash.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(78, 0), Vector2(46, 136), Vector2(0, 136)
	])
	photo_slash.color = Color(0.855, 0.125, 0.185, 0.24) if is_oboyan else Color(0.91, 0.72, 0.30, 0.20)
	photo_bg.add_child(photo_slash)

	var is_officer := has_node("/root/GameGlobal") and GameGlobal.is_danila_officer_unlocked()
	var sprite_path := TEX_DANILA_OFFICER if is_officer else TEX_DANILA_CASUAL
	if ResourceLoader.exists(sprite_path):
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.position = Vector2(-33, -6) if is_officer else Vector2(-30, -2)
		portrait.size = Vector2(190, 285)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.texture = load(sprite_path)
		photo_bg.add_child(portrait)

	var pol_cap := Label.new()
	pol_cap.position = Vector2(6, 148)
	pol_cap.size = Vector2(134, 22)
	pol_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pol_cap.text = "АГЕНТ НОЛЬ"
	_apply_font(pol_cap, 12, COL_INK)
	polaroid.add_child(pol_cap)

	# Red Brass Pin on Polaroid
	var pin := ColorRect.new()
	pin.position = Vector2(68, -4)
	pin.size = Vector2(10, 10)
	pin.color = COL_CRIMSON
	polaroid.add_child(pin)

	# Sector & Location Text to Right of Polaroid
	var sec_lbl := Label.new()
	sec_lbl.position = Vector2(194, 40)
	sec_lbl.size = Vector2(300, 22)
	sec_lbl.text = city_title
	_apply_font(sec_lbl, 13, COL_CRIMSON if is_oboyan else COL_BRASS)
	panel.add_child(sec_lbl)

	var loc_lbl := Label.new()
	loc_lbl.position = Vector2(194, 66)
	loc_lbl.size = Vector2(300, 62)
	loc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loc_lbl.text = loc_title.to_upper()
	_apply_font(loc_lbl, 23, COL_PAPER)
	panel.add_child(loc_lbl)

	var time_lbl := Label.new()
	time_lbl.position = Vector2(194, 134)
	time_lbl.size = Vector2(300, 26)
	time_lbl.text = "ДЕНЬ %d  •  %s" % [day, time_names[time_idx]]
	_apply_font(time_lbl, 16, COL_SAND)
	panel.add_child(time_lbl)

	var money_lbl := Label.new()
	money_lbl.position = Vector2(194, 166)
	money_lbl.size = Vector2(300, 36)
	money_lbl.text = "%d %s" % [money, currency]
	_apply_font(money_lbl, 28, COL_PHOSPHOR)
	panel.add_child(money_lbl)

	# Live Current Mission Objective Strip (pulled from WorldMap QuestLabel or Variables)
	var obj_text := _resolve_current_objective(is_oboyan)
	var obj_box := Panel.new()
	obj_box.position = Vector2(26, 224)
	obj_box.size = Vector2(468, 44)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.045, 0.048, 0.066, 0.96)
	osb.border_color = Color(0.855, 0.125, 0.185, 0.55) if is_oboyan else Color(0.91, 0.72, 0.30, 0.50)
	osb.set_border_width_all(1)
	osb.set_corner_radius_all(2)
	obj_box.add_theme_stylebox_override("panel", osb)
	panel.add_child(obj_box)

	var obj_tag := Label.new()
	obj_tag.position = Vector2(12, 12)
	obj_tag.size = Vector2(68, 20)
	obj_tag.text = "ЦЕЛЬ //"
	_apply_font(obj_tag, 12, COL_CRIMSON if is_oboyan else COL_BRASS)
	obj_box.add_child(obj_tag)

	var obj_lbl := Label.new()
	obj_lbl.position = Vector2(78, 11)
	obj_lbl.size = Vector2(378, 22)
	obj_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	obj_lbl.text = obj_text
	_apply_font(obj_lbl, 13, COL_PAPER)
	obj_box.add_child(obj_lbl)

	# Crisp Operational Stat Bars (Hunger & Energy)
	_add_stat_bar(panel, 26, 286, "СЫТОСТЬ", hunger, COL_CRIMSON)
	_add_stat_bar(panel, 26, 342, "ЭНЕРГИЯ", energy, COL_STEEL)

	# Interactive Aged-Paper Field Sticky Note (Click to cycle dry-ironic agent memos!)
	var memo_panel := Panel.new()
	memo_panel.position = Vector2(26, 408)
	memo_panel.size = Vector2(468, 126)
	memo_panel.rotation_degrees = -0.5
	var msb := StyleBoxFlat.new()
	msb.bg_color = COL_PAPER
	msb.border_color = COL_PAPER_AGED
	msb.set_border_width_all(2)
	msb.set_corner_radius_all(2)
	memo_panel.add_theme_stylebox_override("panel", msb)
	panel.add_child(memo_panel)

	var memo_hdr := Label.new()
	memo_hdr.position = Vector2(16, 12)
	memo_hdr.size = Vector2(436, 20)
	memo_hdr.text = "ЗАМЕТКА ШТАБА  //  НАЖМИТЕ ДЛЯ СЛЕДУЮЩЕЙ"
	_apply_font(memo_hdr, 11, COL_CRIMSON)
	memo_panel.add_child(memo_hdr)

	_memo_lbl = Label.new()
	_memo_lbl.position = Vector2(16, 38)
	_memo_lbl.size = Vector2(436, 86)
	_memo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_memo_lbl.text = FIELD_MEMOS[_memo_idx]
	_apply_font(_memo_lbl, 15, COL_INK)
	memo_panel.add_child(_memo_lbl)

	var memo_btn := Button.new()
	memo_btn.size = Vector2(468, 126)
	memo_btn.flat = true
	memo_btn.focus_mode = Control.FOCUS_NONE
	memo_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	memo_btn.pressed.connect(func():
		_play_sfx("ui_hover")
		_memo_idx = (_memo_idx + 1) % FIELD_MEMOS.size()
		_memo_lbl.text = FIELD_MEMOS[_memo_idx]
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		memo_panel.scale = Vector2(0.985, 0.985)
		tw.tween_property(memo_panel, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	memo_panel.add_child(memo_btn)


func _resolve_current_objective(is_oboyan: bool) -> String:
	# Try reading live QuestLabel text from active WorldMap if present
	var root_nodes := get_tree().root.get_children()
	for n in root_nodes:
		var q_lbl := n.find_child("QuestLabel", true, false)
		if q_lbl and q_lbl is Label:
			var raw: String = q_lbl.text.strip_edges()
			raw = raw.replace("📋", "").strip_edges()
			if raw.begins_with("ЦЕЛЬ:"):
				raw = raw.substr(5).strip_edges()
			if not raw.is_empty() and raw != "...":
				return raw
	if has_node("/root/Variables"):
		var V = get_node("/root/Variables")
		if is_oboyan:
			return "ОПЕРАЦИЯ В ОБОЯНИ — СЛЕД ОБЛОМОВА"
		if int(V.get_variable("academy_done", 0)) == 1:
			return "ВОКЗАЛ — ОТПРАВЛЕНИЕ В ОБОЯНЬ"
		if int(V.get_variable("hq_briefed", 0)) == 1:
			return "АКАДЕМИЯ РАЗВЕДКИ И ПОДГОТОВКА"
		return "УЛИЦЫ ВАРШАВЫ — ПОИСК ЗАЦЕПОК"
	return "ВЫПОЛНЕНИЕ ОПЕРАТИВНОГО ЗАДАНИЯ"


func _add_stat_bar(parent: Control, x: float, y: float, label_txt: String, val: int, bar_col: Color) -> void:
	var lbl := Label.new()
	lbl.position = Vector2(x, y)
	lbl.size = Vector2(220, 22)
	lbl.text = label_txt
	_apply_font(lbl, 13, COL_SAND)
	parent.add_child(lbl)

	var v_lbl := Label.new()
	v_lbl.position = Vector2(x + 360, y)
	v_lbl.size = Vector2(108, 22)
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_lbl.text = "%d / 100" % val
	_apply_font(v_lbl, 14, COL_PAPER)
	parent.add_child(v_lbl)

	var bg := ColorRect.new()
	bg.position = Vector2(x, y + 26)
	bg.size = Vector2(468, 12)
	bg.color = Color(0.032, 0.035, 0.048, 1.0)
	parent.add_child(bg)

	var fill := ColorRect.new()
	fill.position = Vector2(x, y + 26)
	fill.size = Vector2(468.0 * clampf(float(val) / 100.0, 0.0, 1.0), 12)
	fill.color = bar_col
	parent.add_child(fill)


func _layout_responsive(vp: Vector2) -> void:
	_last_vp = vp
	var left_x := clampf(vp.x * 0.068, 56.0, 180.0)
	var left_y := clampf((vp.y - 720.0) * 0.5, 42.0, 200.0)
	if _left_rail:
		_left_rail.position = Vector2(left_x, left_y)

	var right_x := clampf(vp.x * 0.56, left_x + 560.0, vp.x - 580.0)
	var right_y := clampf((vp.y - 560.0) * 0.5, 52.0, 240.0)
	if _right_dossier:
		_right_dossier.position = Vector2(right_x, right_y)


func _animate_open() -> void:
	_content_root.modulate.a = 0.0
	var lx := _left_rail.position.x
	var rx := _right_dossier.position.x
	_left_rail.position.x = lx - 48.0
	_right_dossier.position.x = rx + 48.0

	var tw := create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_content_root, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_left_rail, "position:x", lx, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_right_dossier, "position:x", rx, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_elapsed += delta
	if _veil_mat:
		_veil_mat.set_shader_parameter("time_sec", _elapsed)
	if _led_dot:
		_led_dot.modulate.a = 0.55 + 0.45 * sin(_elapsed * 3.4)


func _unhandled_input(event: InputEvent) -> void:
	if _is_closing:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_active_sub_menu):
			_active_sub_menu.queue_free()
			_active_sub_menu = null
		else:
			_on_resume_pressed()


func _open_sub_menu(menu: Control) -> void:
	_active_sub_menu = menu
	_content_root.visible = false
	if _layer:
		_layer.add_child(menu)
	else:
		add_child(menu)
	menu.tree_exited.connect(func():
		_active_sub_menu = null
		if is_inside_tree() and not _is_closing:
			_content_root.visible = true
	)


func _on_resume_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_play_sfx("ui_click")
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_content_root, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	await tw.finished
	get_tree().paused = false
	queue_free()


func _on_save_pressed() -> void:
	_play_sfx("ui_click")
	_reset_exit_confirm()
	var menu = SAVE_LOAD_SCENE.instantiate()
	menu.set_mode("save")
	if menu.has_method("set_allow_mode_switch"):
		menu.set_allow_mode_switch(true)
	_open_sub_menu(menu)


func _on_load_pressed() -> void:
	_play_sfx("ui_click")
	_reset_exit_confirm()
	var menu = SAVE_LOAD_SCENE.instantiate()
	menu.set_mode("load")
	if menu.has_method("set_allow_mode_switch"):
		menu.set_allow_mode_switch(true)
	_open_sub_menu(menu)


func _on_settings_pressed() -> void:
	_play_sfx("ui_click")
	_reset_exit_confirm()
	var settings = SETTINGS_SCENE.instantiate()
	_open_sub_menu(settings)


func _reset_exit_confirm() -> void:
	if not _exit_confirm_armed:
		return
	_exit_confirm_armed = false
	if _exit_title_lbl:
		_exit_title_lbl.text = "В ГЛАВНОЕ МЕНЮ"
	if _exit_sub_lbl:
		_exit_sub_lbl.text = "СВЕРНУТЬ ТЕКУЩЕЕ ДЕЛО"
	for r in _rows:
		if str(r["id"]) == "exit":
			_set_strip_hover(r, false)


func _on_exit_pressed() -> void:
	_play_sfx("ui_click")
	if not _exit_confirm_armed:
		_exit_confirm_armed = true
		if _exit_title_lbl:
			_exit_title_lbl.text = "ТОЧНО ВЫЙТИ В МЕНЮ?"
		if _exit_sub_lbl:
			_exit_sub_lbl.text = "НАЖМИТЕ ЕЩЁ РАЗ  •  НЕСОХРАНЁННОЕ ПРОПАДЁТ"
		for r in _rows:
			if str(r["id"]) == "exit":
				_set_strip_hover(r, true)
		return

	_is_closing = true
	get_tree().paused = false
	var main_node = get_parent()
	if main_node and main_node.has_method("return_to_main_menu"):
		main_node.return_to_main_menu()
	else:
		get_tree().change_scene_to_file("res://Main.tscn")
	queue_free()
