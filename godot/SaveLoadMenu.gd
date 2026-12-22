extends Control
## Persona 5 x Noir Detective — «АРХИВ ПРОТОКОЛОВ // КАРТОТЕКА ДЕЛА № 000»
## Уникальный экран сохранения и загрузки мира в стиле секретного архива:
## - Глубокий гафтон-фон архивного стола с чертёжной разметкой (единый язык с Главным меню, Досье и Настройками)
## - Верхняя полоса быстрого протокола [F5 / F9] (Слот 0) + сетка 2×3 карточек-снимков (Слоты 1–6)
## - Правый живой Polaroid-проектор: крупный снимок, город, день, время суток, баланс, сытость/энергия
## - Переключатель «СОХРАНИТЬ / ЗАГРУЗИТЬ» (в паузе), безопасная перезапись, удаление записей и штамп «ЗАПИСАНО»

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"

const COL_INK := Color(0.045, 0.048, 0.064, 1.0)
const COL_PANEL := Color(0.072, 0.076, 0.098, 0.96)
const COL_PANEL_ELEV := Color(0.112, 0.118, 0.148, 1.0)
const COL_BORDER := Color(0.24, 0.25, 0.31, 0.90)
const COL_PAPER := Color(0.935, 0.895, 0.805, 1.0)
const COL_PAPER_AGED := Color(0.84, 0.79, 0.68, 1.0)
const COL_CRIMSON := Color(0.855, 0.125, 0.185, 1.0)
const COL_BRASS := Color(0.91, 0.72, 0.30, 1.0)
const COL_SAND := Color(0.73, 0.69, 0.62, 1.0)
const COL_STEEL := Color(0.36, 0.68, 0.84, 1.0)
const COL_PHOSPHOR := Color(0.28, 0.95, 0.56, 1.0)

const SHADER_ARCHIVE_BG := """
shader_type canvas_item;

uniform vec4 center_col : source_color = vec4(0.088, 0.092, 0.120, 1.0);
uniform vec4 edge_col : source_color = vec4(0.036, 0.039, 0.052, 1.0);
uniform vec4 dot_col : source_color = vec4(0.145, 0.148, 0.180, 1.0);
uniform float time_sec = 0.0;

void fragment() {
	vec2 uv = UV;
	float dist = length((uv - vec2(0.56, 0.44)) * vec2(1.12, 1.32));
	vec3 bg = mix(center_col.rgb, edge_col.rgb, smoothstep(0.08, 0.98, dist));

	vec2 pos = FRAGCOORD.xy;
	float cs = 0.848;
	float sn = 0.530;
	vec2 rot = vec2(pos.x * cs - pos.y * sn, pos.x * sn + pos.y * cs);
	vec2 cell = fract((rot + vec2(time_sec * 3.0, -time_sec * 2.2)) / 16.0) - 0.5;
	float dot_mask = 1.0 - smoothstep(0.13, 0.20, length(cell));
	vec3 col = mix(bg, dot_col.rgb, dot_mask * 0.45);
	COLOR = vec4(col, 1.0);
}
"""


class ArchiveBlueprintOverlay extends Control:
	var accent_color: Color = Color(0.855, 0.125, 0.185, 0.92)

	func _draw() -> void:
		var col_line := Color(0.935, 0.895, 0.805, 0.045)
		var col_red := Color(0.855, 0.125, 0.185, 0.085)

		# Signature Persona-Noir angled header divider rail (unifies with SettingsMenu & MainMenu!)
		var hy := 158.0
		var pts := PackedVector2Array([
			Vector2(0, hy),
			Vector2(size.x * 0.31, hy),
			Vector2(size.x * 0.33, hy - 8.0),
			Vector2(size.x * 0.67, hy - 8.0),
			Vector2(size.x * 0.69, hy),
			Vector2(size.x, hy),
		])
		draw_polyline(pts, Color(0.935, 0.895, 0.805, 0.85), 3.0, true)
		var pts2 := PackedVector2Array()
		for p in pts:
			pts2.append(p + Vector2(0, 4.0))
		draw_polyline(pts2, accent_color, 3.0, true)

		# Subtle drafting arcs in top-right (mirrors SettingsMenu blueprint language)
		var c1 := Vector2(size.x - 160.0, 210.0)
		for rad in [130.0, 220.0, 310.0]:
			draw_arc(c1, rad, 0.0, TAU, 64, col_line, 1.4, true)
		draw_line(c1 + Vector2(-340, 0), c1 + Vector2(180, 0), col_line, 1.0)
		draw_line(c1 + Vector2(0, -160), c1 + Vector2(0, 340), col_line, 1.0)

		# Bottom archival ruler scale
		var y_r := size.y - 24.0
		draw_line(Vector2(56, y_r), Vector2(size.x - 56, y_r), col_line, 1.5)
		for x in range(60, int(size.x) - 56, 36):
			var h := 10.0 if (x % 180 == 0) else 5.0
			draw_line(Vector2(x, y_r - h), Vector2(x, y_r), col_red if (x % 360 == 0) else col_line, 1.5)


# Public mode: "save" or "load"
var mode: String = "load"
var _allow_mode_switch: bool = false

var _font_bold: Font = null
var _elapsed: float = 0.0
var _is_closing: bool = false
var _selected_slot: int = 1
var _overwrite_armed_slot: int = -1
var _delete_armed_slot: int = -1
var _slot_infos: Dictionary = {}
var _slot_textures: Dictionary = {}
var _slot_cards: Dictionary = {}

# UI Nodes
var _root_wrap: Control
var _bg_mat: ShaderMaterial
var _bp_overlay: ArchiveBlueprintOverlay
var _header_bar: Control
var _mode_badge_panel: PanelContainer
var _mode_badge_lbl: Label
var _title_lbl: Label
var _count_lbl: Label
var _mode_tabs_box: HBoxContainer
var _tab_save_btn: Button
var _tab_load_btn: Button
var _back_btn: Button

var _left_pane: Control
var _quicksave_holder: Control
var _grid_container: GridContainer

var _right_pane: Control
var _insp_polaroid_img: TextureRect
var _insp_empty_lbl: Label
var _insp_stamp_panel: PanelContainer
var _insp_stamp_lbl: Label
var _insp_slot_code: Label
var _insp_city_badge: PanelContainer
var _insp_city_lbl: Label
var _insp_loc_lbl: Label
var _insp_time_lbl: Label
var _insp_date_lbl: Label
var _insp_money_lbl: Label
var _insp_hunger_fill: ColorRect
var _insp_hunger_val: Label
var _insp_energy_fill: ColorRect
var _insp_energy_val: Label
var _insp_stats_box: Control
var _insp_status_led: ColorRect
var _insp_status_lbl: Label
var _insp_action_btn: Button
var _insp_delete_btn: Button
var _insp_feedback_lbl: Label
var _feedback_tw: Tween
var _last_vp: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_build_ui(_get_vp())
	_refresh_all_slots()
	_select_initial_slot()
	_update_header_and_tabs()
	_animate_open()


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


func set_mode(new_mode: String) -> void:
	mode = "save" if new_mode == "save" else "load"
	_overwrite_armed_slot = -1
	_delete_armed_slot = -1
	if is_node_ready():
		_update_header_and_tabs()
		_refresh_all_slots()
		_update_inspector(_selected_slot)


func set_allow_mode_switch(allow: bool) -> void:
	_allow_mode_switch = allow
	if is_node_ready():
		_update_header_and_tabs()


# ============================================================
# UI CONSTRUCTION
# ============================================================

func _build_ui(vp: Vector2) -> void:
	_root_wrap = Control.new()
	_root_wrap.set_anchors_preset(PRESET_FULL_RECT)
	_root_wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_wrap)

	# 1. Deep Noir Halftone Desk Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_ARCHIVE_BG
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = sh
	bg.material = _bg_mat
	_root_wrap.add_child(bg)

	# 2. Architectural Blueprint & Ruler Overlay
	_bp_overlay = ArchiveBlueprintOverlay.new()
	_bp_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_bp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_wrap.add_child(_bp_overlay)

	# 3. Top Header Bar
	_header_bar = Control.new()
	_header_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_wrap.add_child(_header_bar)
	_build_header()

	# 4. Left Archive Grid Pane (QuickSave F5 + 6 Protocol Cards)
	_left_pane = Control.new()
	_left_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_wrap.add_child(_left_pane)
	_build_left_archive()

	# 5. Right Polaroid Evidence Projector Inspector
	_right_pane = Control.new()
	_right_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_wrap.add_child(_right_pane)
	_build_right_inspector()

	_layout_responsive(vp)


func _build_header() -> void:
	_mode_badge_panel = PanelContainer.new()
	_mode_badge_panel.position = Vector2(0, 6)
	_mode_badge_panel.rotation_degrees = -1.6
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = COL_CRIMSON
	bsb.content_margin_left = 14
	bsb.content_margin_right = 14
	bsb.content_margin_top = 4
	bsb.content_margin_bottom = 4
	_mode_badge_panel.add_theme_stylebox_override("panel", bsb)
	_header_bar.add_child(_mode_badge_panel)

	_mode_badge_lbl = Label.new()
	_mode_badge_lbl.text = "АРХИВ // ДЕЛО № 000"
	_apply_font(_mode_badge_lbl, 13, COL_PAPER)
	_mode_badge_panel.add_child(_mode_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.position = Vector2(0, 36)
	_title_lbl.size = Vector2(680, 56)
	_title_lbl.text = "ЗАГРУЗИТЬ МИР"
	_apply_font(_title_lbl, 44, COL_PAPER, 2)
	_header_bar.add_child(_title_lbl)

	_count_lbl = Label.new()
	_count_lbl.position = Vector2(4, 92)
	_count_lbl.size = Vector2(560, 22)
	_count_lbl.text = "КАРТОТЕКА ОПЕРАТИВНЫХ ПРОТОКОЛОВ"
	_apply_font(_count_lbl, 13, COL_SAND)
	_header_bar.add_child(_count_lbl)

	# Save / Load Mode Toggle Tabs (visible when opened from PauseMenu)
	_mode_tabs_box = HBoxContainer.new()
	_mode_tabs_box.add_theme_constant_override("separation", 10)
	_header_bar.add_child(_mode_tabs_box)

	_tab_save_btn = _make_flat_pill_btn("СОХРАНИТЬ", 160, 44)
	_tab_save_btn.pressed.connect(func():
		_play_sfx("ui_click")
		set_mode("save")
	)
	_mode_tabs_box.add_child(_tab_save_btn)

	_tab_load_btn = _make_flat_pill_btn("ЗАГРУЗИТЬ", 160, 44)
	_tab_load_btn.pressed.connect(func():
		_play_sfx("ui_click")
		set_mode("load")
	)
	_mode_tabs_box.add_child(_tab_load_btn)

	# Back Button
	_back_btn = _make_flat_pill_btn("НАЗАД  [ESC]", 176, 44)
	_back_btn.pressed.connect(_on_close_pressed)
	_header_bar.add_child(_back_btn)


func _make_flat_pill_btn(txt: String, w: float, h: float) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(w, h)
	btn.size = Vector2(w, h)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_font(btn, 15, COL_PAPER)
	_style_pill_button(btn, COL_PANEL_ELEV, COL_BORDER, COL_PAPER)
	btn.mouse_entered.connect(func(): _play_sfx("ui_hover"))
	return btn


func _style_pill_button(btn: Button, bg_col: Color, border_col: Color, txt_col: Color, hover_bg: Color = COL_PAPER, hover_txt: Color = COL_INK) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = bg_col
	n.border_color = border_col
	n.set_border_width_all(2)
	n.set_corner_radius_all(2)
	var h := StyleBoxFlat.new()
	h.bg_color = hover_bg
	h.border_color = COL_CRIMSON if hover_bg == COL_PAPER else COL_PAPER
	h.set_border_width_all(2)
	h.set_corner_radius_all(2)
	var p := StyleBoxFlat.new()
	p.bg_color = COL_CRIMSON
	p.border_color = COL_PAPER
	p.set_border_width_all(2)
	p.set_corner_radius_all(2)
	var d := StyleBoxFlat.new()
	d.bg_color = Color(0.06, 0.064, 0.08, 0.72)
	d.border_color = Color(0.18, 0.19, 0.24, 0.6)
	d.set_border_width_all(1)
	d.set_corner_radius_all(2)

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", hover_txt)
	btn.add_theme_color_override("font_pressed_color", COL_PAPER)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.42, 0.46, 0.75))


func _build_left_archive() -> void:
	# Quick-Save Strip (Slot 0 — F5 / F9)
	_quicksave_holder = Control.new()
	_quicksave_holder.position = Vector2(0, 0)
	_quicksave_holder.size = Vector2(960, 108)
	_left_pane.add_child(_quicksave_holder)
	_slot_cards[0] = _create_slot_card(_quicksave_holder, 0, true)

	# 2x3 Grid of 6 Protocol Cards (Slots 1..6)
	_grid_container = GridContainer.new()
	_grid_container.columns = 2
	_grid_container.add_theme_constant_override("h_separation", 18)
	_grid_container.add_theme_constant_override("v_separation", 16)
	_left_pane.add_child(_grid_container)

	for i in range(1, 7):
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(468, 174)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_grid_container.add_child(cell)
		_slot_cards[i] = _create_slot_card(cell, i, false)


func _create_slot_card(parent: Control, slot_id: int, is_quick: bool) -> Dictionary:
	var card := Panel.new()
	card.set_anchors_preset(PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_PANEL
	sb.border_color = COL_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	card.add_theme_stylebox_override("panel", sb)
	parent.add_child(card)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(PRESET_FULL_RECT)
	hbox.offset_left = 12.0
	hbox.offset_top = 10.0
	hbox.offset_right = -12.0
	hbox.offset_bottom = -10.0
	hbox.add_theme_constant_override("separation", 14)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hbox)

	# Screenshot Thumbnail Frame
	var thumb_w := 148.0 if is_quick else 198.0
	var thumb_h := 84.0 if is_quick else 112.0
	var thumb_frame := Panel.new()
	thumb_frame.custom_minimum_size = Vector2(thumb_w, thumb_h)
	thumb_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tf_sb := StyleBoxFlat.new()
	tf_sb.bg_color = Color(0.032, 0.035, 0.048, 1.0)
	tf_sb.border_color = Color(0.935, 0.895, 0.805, 0.18)
	tf_sb.set_border_width_all(1)
	thumb_frame.add_theme_stylebox_override("panel", tf_sb)
	hbox.add_child(thumb_frame)

	var thumb_tex := TextureRect.new()
	thumb_tex.set_anchors_preset(PRESET_FULL_RECT)
	thumb_tex.offset_left = 2.0
	thumb_tex.offset_top = 2.0
	thumb_tex.offset_right = -2.0
	thumb_tex.offset_bottom = -2.0
	thumb_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_child(thumb_tex)

	var empty_thumb_lbl := Label.new()
	empty_thumb_lbl.set_anchors_preset(PRESET_FULL_RECT)
	empty_thumb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_thumb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_thumb_lbl.text = "НЕТ СНИМКА"
	empty_thumb_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(empty_thumb_lbl, 11, Color(0.45, 0.44, 0.48, 0.80))
	thumb_frame.add_child(empty_thumb_lbl)

	# Corner Slot Index Tag on Thumbnail
	var idx_badge := PanelContainer.new()
	idx_badge.position = Vector2(5, 5)
	idx_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.04, 0.044, 0.06, 0.88)
	isb.content_margin_left = 7
	isb.content_margin_right = 7
	isb.content_margin_top = 2
	isb.content_margin_bottom = 2
	idx_badge.add_theme_stylebox_override("panel", isb)
	thumb_frame.add_child(idx_badge)

	var idx_lbl := Label.new()
	idx_lbl.text = "F5" if is_quick else ("№ %02d" % slot_id)
	_apply_font(idx_lbl, 11, COL_PHOSPHOR if is_quick else COL_PAPER)
	idx_badge.add_child(idx_lbl)

	# Right Metadata Column
	var meta_box := VBoxContainer.new()
	meta_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta_box.add_theme_constant_override("separation", 4 if is_quick else 6)
	meta_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(meta_box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_box.add_child(top_row)

	var tag_lbl := Label.new()
	tag_lbl.text = "БЫСТРЫЙ ПРОТОКОЛ  //  F5 • F9" if is_quick else ("ПРОТОКОЛ № %02d" % slot_id)
	_apply_font(tag_lbl, 11, COL_PHOSPHOR if is_quick else COL_BRASS)
	top_row.add_child(tag_lbl)

	var city_lbl := Label.new()
	city_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	city_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	city_lbl.text = ""
	_apply_font(city_lbl, 11, COL_CRIMSON)
	top_row.add_child(city_lbl)

	var loc_lbl := Label.new()
	loc_lbl.text = "ПУСТОЙ ПРОТОКОЛ"
	loc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_apply_font(loc_lbl, 18 if is_quick else 19, COL_PAPER)
	meta_box.add_child(loc_lbl)

	var detail_lbl := Label.new()
	detail_lbl.text = ""
	detail_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_apply_font(detail_lbl, 13, COL_SAND)
	meta_box.add_child(detail_lbl)

	var date_lbl := Label.new()
	date_lbl.text = ""
	_apply_font(date_lbl, 12, Color(0.58, 0.56, 0.52, 0.92))
	meta_box.add_child(date_lbl)

	# Full-card invisible hit button
	var hit := Button.new()
	hit.set_anchors_preset(PRESET_FULL_RECT)
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(hit)

	hit.mouse_entered.connect(func():
		_play_sfx("ui_hover")
		_select_slot(slot_id)
	)
	hit.pressed.connect(func():
		_on_slot_card_clicked(slot_id)
	)

	return {
		"slot_id": slot_id,
		"is_quick": is_quick,
		"card": card,
		"thumb_tex": thumb_tex,
		"empty_thumb_lbl": empty_thumb_lbl,
		"city_lbl": city_lbl,
		"loc_lbl": loc_lbl,
		"detail_lbl": detail_lbl,
		"date_lbl": date_lbl,
		"hit": hit,
	}


func _build_right_inspector() -> void:
	# Hard Graphic Shadow
	var sh := Panel.new()
	sh.set_anchors_preset(PRESET_FULL_RECT)
	sh.offset_left = 10.0
	sh.offset_top = 10.0
	sh.offset_right = 10.0
	sh.offset_bottom = 10.0
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.015, 0.016, 0.022, 0.88)
	sh.add_theme_stylebox_override("panel", sh_sb)
	_right_pane.add_child(sh)

	var panel := Panel.new()
	panel.set_anchors_preset(PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = COL_PANEL
	psb.border_color = COL_BORDER
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", psb)
	_right_pane.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(PRESET_FULL_RECT)
	vbox.offset_left = 24.0
	vbox.offset_top = 20.0
	vbox.offset_right = -24.0
	vbox.offset_bottom = -20.0
	vbox.add_theme_constant_override("separation", 12)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	# Inspector Header Row
	var hdr_row := HBoxContainer.new()
	hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hdr_row)

	_insp_slot_code = Label.new()
	_insp_slot_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_slot_code.text = "ПРОТОКОЛ № 01"
	_apply_font(_insp_slot_code, 13, COL_BRASS)
	hdr_row.add_child(_insp_slot_code)

	_insp_city_badge = PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = COL_CRIMSON
	csb.content_margin_left = 10
	csb.content_margin_right = 10
	csb.content_margin_top = 2
	csb.content_margin_bottom = 2
	_insp_city_badge.add_theme_stylebox_override("panel", csb)
	hdr_row.add_child(_insp_city_badge)

	_insp_city_lbl = Label.new()
	_insp_city_lbl.text = "ВАРШАВА"
	_apply_font(_insp_city_lbl, 11, COL_PAPER)
	_insp_city_badge.add_child(_insp_city_lbl)

	# Big Aged-Paper Polaroid Evidence Frame!
	var pol_wrap := Control.new()
	pol_wrap.custom_minimum_size = Vector2(0, 316)
	pol_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(pol_wrap)

	var pol_frame := Panel.new()
	pol_frame.set_anchors_preset(PRESET_FULL_RECT)
	pol_frame.offset_left = 4.0
	pol_frame.offset_top = 4.0
	pol_frame.offset_right = -4.0
	pol_frame.offset_bottom = -4.0
	var pol_sb := StyleBoxFlat.new()
	pol_sb.bg_color = COL_PAPER
	pol_sb.border_color = COL_PAPER_AGED
	pol_sb.set_border_width_all(2)
	pol_sb.set_corner_radius_all(2)
	pol_frame.add_theme_stylebox_override("panel", pol_sb)
	pol_wrap.add_child(pol_frame)

	var img_box := ColorRect.new()
	img_box.set_anchors_preset(PRESET_FULL_RECT)
	img_box.offset_left = 10.0
	img_box.offset_top = 10.0
	img_box.offset_right = -10.0
	img_box.offset_bottom = -36.0
	img_box.color = Color(0.055, 0.058, 0.075, 1.0)
	pol_frame.add_child(img_box)

	_insp_polaroid_img = TextureRect.new()
	_insp_polaroid_img.set_anchors_preset(PRESET_FULL_RECT)
	_insp_polaroid_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_polaroid_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img_box.add_child(_insp_polaroid_img)

	_insp_empty_lbl = Label.new()
	_insp_empty_lbl.set_anchors_preset(PRESET_FULL_RECT)
	_insp_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insp_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_insp_empty_lbl.text = "ЧИСТЫЙ ЛИСТ АРХИВА\nНЕТ ЗАПИСАННОГО КАДРА"
	_apply_font(_insp_empty_lbl, 14, Color(0.55, 0.54, 0.58, 0.85))
	img_box.add_child(_insp_empty_lbl)

	# Tactile Red/Green Rubber Stamp Overlay inside Polaroid (pops on Save!)
	_insp_stamp_panel = PanelContainer.new()
	_insp_stamp_panel.set_anchors_preset(PRESET_CENTER)
	_insp_stamp_panel.offset_left = -120.0
	_insp_stamp_panel.offset_top = -24.0
	_insp_stamp_panel.offset_right = 120.0
	_insp_stamp_panel.offset_bottom = 24.0
	_insp_stamp_panel.rotation_degrees = -7.0
	_insp_stamp_panel.visible = false
	var st_sb := StyleBoxFlat.new()
	st_sb.bg_color = Color(0.04, 0.14, 0.08, 0.90)
	st_sb.border_color = COL_PHOSPHOR
	st_sb.set_border_width_all(3)
	st_sb.content_margin_left = 14
	st_sb.content_margin_right = 14
	st_sb.content_margin_top = 6
	st_sb.content_margin_bottom = 6
	_insp_stamp_panel.add_theme_stylebox_override("panel", st_sb)
	img_box.add_child(_insp_stamp_panel)

	_insp_stamp_lbl = Label.new()
	_insp_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insp_stamp_lbl.text = "ПРОТОКОЛ ЗАПИСАН"
	_apply_font(_insp_stamp_lbl, 17, COL_PHOSPHOR)
	_insp_stamp_panel.add_child(_insp_stamp_lbl)

	# Polaroid Bottom Handwritten-Style Date Caption
	_insp_date_lbl = Label.new()
	_insp_date_lbl.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_insp_date_lbl.offset_left = 12.0
	_insp_date_lbl.offset_top = -30.0
	_insp_date_lbl.offset_right = -12.0
	_insp_date_lbl.offset_bottom = -4.0
	_insp_date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insp_date_lbl.text = "АРХИВ // ОЖИДАНИЕ"
	_apply_font(_insp_date_lbl, 13, COL_INK)
	pol_frame.add_child(_insp_date_lbl)

	# Red Tack Pin Top Center of Polaroid
	var pin := ColorRect.new()
	pin.set_anchors_preset(PRESET_CENTER_TOP)
	pin.offset_left = -6.0
	pin.offset_top = -2.0
	pin.offset_right = 6.0
	pin.offset_bottom = 10.0
	pin.color = COL_CRIMSON
	pol_wrap.add_child(pin)

	# Location Title + Day/Time + Money
	_insp_loc_lbl = Label.new()
	_insp_loc_lbl.text = "КАРТА ОБОЯНИ"
	_insp_loc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_insp_loc_lbl, 24, COL_PAPER)
	vbox.add_child(_insp_loc_lbl)

	var sub_row := HBoxContainer.new()
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sub_row)

	_insp_time_lbl = Label.new()
	_insp_time_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_time_lbl.text = "ДЕНЬ 1  •  УТРО"
	_apply_font(_insp_time_lbl, 15, COL_SAND)
	sub_row.add_child(_insp_time_lbl)

	_insp_money_lbl = Label.new()
	_insp_money_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_money_lbl.text = "0 zł"
	_apply_font(_insp_money_lbl, 22, COL_PHOSPHOR)
	sub_row.add_child(_insp_money_lbl)

	# Hunger / Energy Compact Telemetry Bars
	_insp_stats_box = VBoxContainer.new()
	_insp_stats_box.add_theme_constant_override("separation", 8)
	_insp_stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_insp_stats_box)

	var h_pair := _make_mini_bar(_insp_stats_box, "СЫТОСТЬ", COL_CRIMSON)
	_insp_hunger_fill = h_pair[0]
	_insp_hunger_val = h_pair[1]

	var e_pair := _make_mini_bar(_insp_stats_box, "ЭНЕРГИЯ", COL_STEEL)
	_insp_energy_fill = e_pair[0]
	_insp_energy_val = e_pair[1]

	# Archival Integrity / Protocol Status Strip (fills space cleanly with authentic spy-desk polish)
	var status_panel := PanelContainer.new()
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spsb := StyleBoxFlat.new()
	spsb.bg_color = Color(0.045, 0.048, 0.064, 0.94)
	spsb.border_color = Color(0.22, 0.23, 0.28, 0.85)
	spsb.set_border_width_all(1)
	spsb.set_corner_radius_all(2)
	spsb.content_margin_left = 12
	spsb.content_margin_right = 12
	spsb.content_margin_top = 10
	spsb.content_margin_bottom = 10
	status_panel.add_theme_stylebox_override("panel", spsb)
	vbox.add_child(status_panel)

	var st_hbox := HBoxContainer.new()
	st_hbox.add_theme_constant_override("separation", 10)
	st_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_child(st_hbox)

	_insp_status_led = ColorRect.new()
	_insp_status_led.custom_minimum_size = Vector2(9, 9)
	_insp_status_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_insp_status_led.color = COL_PHOSPHOR
	_insp_status_led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_hbox.add_child(_insp_status_led)

	_insp_status_lbl = Label.new()
	_insp_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_status_lbl.text = "ПРОТОКОЛ ЦЕЛ  •  ГОТОВ К ЗАГРУЗКЕ МИРА"
	_apply_font(_insp_status_lbl, 11, COL_SAND)
	st_hbox.add_child(_insp_status_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	# Status Feedback Label
	_insp_feedback_lbl = Label.new()
	_insp_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insp_feedback_lbl.text = ""
	_insp_feedback_lbl.modulate.a = 0.0
	_apply_font(_insp_feedback_lbl, 13, COL_PHOSPHOR)
	vbox.add_child(_insp_feedback_lbl)

	# Primary Action Hero Button ("ЗАГРУЗИТЬ МИР" / "ЗАПИСАТЬ В СЛОТ")
	_insp_action_btn = Button.new()
	_insp_action_btn.custom_minimum_size = Vector2(0, 58)
	_insp_action_btn.focus_mode = Control.FOCUS_NONE
	_insp_action_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_font(_insp_action_btn, 20, COL_PAPER)
	_insp_action_btn.mouse_entered.connect(func(): _play_sfx("ui_hover"))
	_insp_action_btn.pressed.connect(_on_inspector_action_pressed)
	vbox.add_child(_insp_action_btn)

	# Secondary Delete Slot Button (with safe 2-step confirmation)
	_insp_delete_btn = Button.new()
	_insp_delete_btn.custom_minimum_size = Vector2(0, 38)
	_insp_delete_btn.focus_mode = Control.FOCUS_NONE
	_insp_delete_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_insp_delete_btn.text = "УДАЛИТЬ ЗАПИСЬ"
	_apply_font(_insp_delete_btn, 13, Color(0.84, 0.56, 0.56, 0.92))
	_style_pill_button(_insp_delete_btn, Color(0.11, 0.06, 0.07, 0.85), Color(0.45, 0.16, 0.20, 0.80), Color(0.90, 0.64, 0.64), COL_CRIMSON, COL_PAPER)
	_insp_delete_btn.mouse_entered.connect(func(): _play_sfx("ui_hover"))
	_insp_delete_btn.pressed.connect(_on_inspector_delete_pressed)
	vbox.add_child(_insp_delete_btn)


func _make_mini_bar(parent: Control, label_txt: String, col: Color) -> Array:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 3)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wrap)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(top)

	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text = label_txt
	_apply_font(l, 11, COL_SAND)
	top.add_child(l)

	var v := Label.new()
	v.text = "100%"
	_apply_font(v, 11, COL_PAPER)
	top.add_child(v)

	var bar_bg := ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(0, 8)
	bar_bg.color = Color(0.032, 0.035, 0.048, 1.0)
	wrap.add_child(bar_bg)

	var fill := ColorRect.new()
	fill.set_anchors_preset(PRESET_LEFT_WIDE)
	fill.anchor_right = 1.0
	fill.color = col
	bar_bg.add_child(fill)

	return [fill, v]


func _layout_responsive(vp: Vector2) -> void:
	_last_vp = vp
	var pad_x := clampf(vp.x * 0.042, 48.0, 110.0)
	var pad_top := clampf(vp.y * 0.036, 30.0, 52.0)
	var pad_bot := clampf(vp.y * 0.052, 46.0, 68.0)
	var content_w := vp.x - pad_x * 2.0

	if _header_bar:
		_header_bar.position = Vector2(pad_x, pad_top)
		_header_bar.size = Vector2(content_w, 120.0)

	if _back_btn:
		_back_btn.position = Vector2(content_w - 176.0, 34.0)

	if _mode_tabs_box:
		_mode_tabs_box.position = Vector2(content_w - 532.0, 34.0)

	var body_y := 180.0
	var body_h := maxf(520.0, vp.y - body_y - pad_bot)
	var gap := 28.0
	var right_w := clampf(content_w * 0.34, 420.0, 560.0)
	var left_w := content_w - right_w - gap

	if _left_pane:
		_left_pane.position = Vector2(pad_x, body_y)
		_left_pane.size = Vector2(left_w, body_h)

	if _quicksave_holder:
		_quicksave_holder.position = Vector2(0, 0)
		_quicksave_holder.size = Vector2(left_w, 108.0)

	if _grid_container:
		var grid_y := 124.0
		var grid_h := maxf(380.0, body_h - grid_y)
		_grid_container.position = Vector2(0, grid_y)
		_grid_container.size = Vector2(left_w, grid_h)
		var cell_w := (left_w - 18.0) * 0.5
		var cell_h := (grid_h - 32.0) / 3.0
		for i in range(1, 7):
			if _slot_cards.has(i):
				var card_parent: Control = _slot_cards[i]["card"].get_parent()
				card_parent.custom_minimum_size = Vector2(cell_w, cell_h)

	if _right_pane:
		_right_pane.position = Vector2(pad_x + left_w + gap, body_y)
		_right_pane.size = Vector2(right_w, body_h)


# ============================================================
# DATA REFRESH & INTERACTION
# ============================================================

func _refresh_all_slots() -> void:
	_slot_infos.clear()
	_slot_textures.clear()
	var filled_count := 0

	for slot_id in range(0, 7):
		var info: Dictionary = GameGlobal.get_slot_info(slot_id)
		_slot_infos[slot_id] = info
		if slot_id > 0 and not info.get("empty", true):
			filled_count += 1

		var tex: Texture2D = null
		if not info.get("empty", true):
			var shot_path: String = GameGlobal.get_screenshot_path(slot_id)
			if FileAccess.file_exists(shot_path):
				var img := Image.load_from_file(shot_path)
				if img and img.get_size() != Vector2i.ZERO:
					tex = ImageTexture.create_from_image(img)
		_slot_textures[slot_id] = tex
		_refresh_slot_card_visual(slot_id)

	if _count_lbl:
		var quick_tag := "  •  БЫСТРЫЙ СЛОТ [F5] АКТИВЕН" if not _slot_infos.get(0, {"empty": true}).get("empty", true) else ""
		_count_lbl.text = "ЗАПИСЕЙ В АРХИВЕ: %d / 6%s" % [filled_count, quick_tag]


func _refresh_slot_card_visual(slot_id: int) -> void:
	if not _slot_cards.has(slot_id):
		return
	var ui: Dictionary = _slot_cards[slot_id]
	var info: Dictionary = _slot_infos.get(slot_id, {"empty": true})
	var tex: Texture2D = _slot_textures.get(slot_id, null)
	var is_empty: bool = bool(info.get("empty", true))
	var is_selected: bool = (slot_id == _selected_slot)
	var is_quick: bool = bool(ui["is_quick"])

	var thumb_tex: TextureRect = ui["thumb_tex"]
	var empty_lbl: Label = ui["empty_thumb_lbl"]
	var city_lbl: Label = ui["city_lbl"]
	var loc_lbl: Label = ui["loc_lbl"]
	var detail_lbl: Label = ui["detail_lbl"]
	var date_lbl: Label = ui["date_lbl"]
	var card: Panel = ui["card"]

	if not is_empty and tex != null:
		thumb_tex.texture = tex
		thumb_tex.visible = true
		empty_lbl.visible = false
	else:
		thumb_tex.texture = null
		thumb_tex.visible = false
		empty_lbl.visible = true
		empty_lbl.text = "ПУСТО" if is_empty else "БЕЗ КАДРА"

	if is_empty:
		city_lbl.text = ""
		loc_lbl.text = "ПУСТОЙ СЛОТ (F5)" if is_quick else "СВОБОДНЫЙ ПРОТОКОЛ"
		loc_lbl.add_theme_color_override("font_color", Color(0.54, 0.54, 0.58, 0.85))
		detail_lbl.text = "Нажмите, чтобы записать текущую операцию" if mode == "save" else "Запись отсутствует"
		date_lbl.text = ""
	else:
		var is_ob: bool = bool(info.get("is_oboyan", false))
		city_lbl.text = str(info.get("city", "ВАРШАВА"))
		city_lbl.add_theme_color_override("font_color", COL_CRIMSON if is_ob else COL_BRASS)
		loc_lbl.text = str(info.get("location_title", "Операция"))
		loc_lbl.add_theme_color_override("font_color", COL_PAPER)
		detail_lbl.text = "День %d  •  %s  •  %d %s" % [
			int(info.get("day", 1)),
			str(info.get("time_name", "Утро")),
			int(info.get("money", 0)),
			str(info.get("currency", "zł"))
		]
		date_lbl.text = str(info.get("formatted_date", info.get("timestamp", "")))

	# Clean uniform crisp card styling (NO thick left bar!)
	var sb := StyleBoxFlat.new()
	if is_selected:
		var accent := COL_BRASS if mode == "save" else COL_CRIMSON
		if is_quick and is_empty and mode == "load":
			accent = COL_BORDER
		sb.bg_color = Color(0.118, 0.122, 0.156, 0.98)
		sb.border_color = accent
		sb.set_border_width_all(2)
	else:
		sb.bg_color = Color(0.062, 0.066, 0.086, 0.88) if is_empty else COL_PANEL
		sb.border_color = Color(0.18, 0.24, 0.22, 0.85) if (is_quick and not is_empty) else COL_BORDER
		sb.set_border_width_all(1 if is_empty else 2)
	sb.set_corner_radius_all(3)
	card.add_theme_stylebox_override("panel", sb)


func _select_initial_slot() -> void:
	# Pick first occupied slot (preferring 1..6, then 0), else Slot 1
	for i in range(1, 7):
		if not _slot_infos.get(i, {"empty": true}).get("empty", true):
			_select_slot(i)
			return
	if not _slot_infos.get(0, {"empty": true}).get("empty", true):
		_select_slot(0)
		return
	_select_slot(1)


func _select_slot(slot_id: int) -> void:
	var prev := _selected_slot
	_selected_slot = slot_id
	if prev != slot_id:
		_overwrite_armed_slot = -1
		_delete_armed_slot = -1
		_refresh_slot_card_visual(prev)
	_refresh_slot_card_visual(slot_id)
	_update_inspector(slot_id)


func _update_header_and_tabs() -> void:
	var is_save := (mode == "save")
	if _title_lbl:
		_title_lbl.text = "СОХРАНИТЬ ПРОТОКОЛ" if is_save else "ЗАГРУЗИТЬ МИР"
	if _mode_badge_lbl:
		_mode_badge_lbl.text = "ЗАПИСЬ В АРХИВ  //  ДЕЛО № 000" if is_save else "ВОССТАНОВЛЕНИЕ  //  ДЕЛО № 000"
	if _mode_badge_panel:
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = COL_BRASS if is_save else COL_CRIMSON
		bsb.content_margin_left = 14
		bsb.content_margin_right = 14
		bsb.content_margin_top = 4
		bsb.content_margin_bottom = 4
		_mode_badge_panel.add_theme_stylebox_override("panel", bsb)
		_mode_badge_lbl.add_theme_color_override("font_color", COL_INK if is_save else COL_PAPER)

	if _bp_overlay:
		_bp_overlay.accent_color = COL_BRASS if is_save else COL_CRIMSON
		_bp_overlay.queue_redraw()
	if _mode_tabs_box:
		_mode_tabs_box.visible = _allow_mode_switch
	if _tab_save_btn and _tab_load_btn:
		if is_save:
			_style_pill_button(_tab_save_btn, COL_BRASS, COL_PAPER, COL_INK, COL_BRASS, COL_INK)
			_style_pill_button(_tab_load_btn, COL_PANEL_ELEV, COL_BORDER, COL_SAND)
		else:
			_style_pill_button(_tab_save_btn, COL_PANEL_ELEV, COL_BORDER, COL_SAND)
			_style_pill_button(_tab_load_btn, COL_CRIMSON, COL_PAPER, COL_PAPER, COL_CRIMSON, COL_PAPER)


func _update_inspector(slot_id: int) -> void:
	var info: Dictionary = _slot_infos.get(slot_id, {"empty": true})
	var tex: Texture2D = _slot_textures.get(slot_id, null)
	var is_empty: bool = bool(info.get("empty", true))
	var is_quick := (slot_id == 0)

	_insp_slot_code.text = "БЫСТРЫЙ ПРОТОКОЛ  //  F5" if is_quick else ("ПРОТОКОЛ № %02d" % slot_id)

	if not is_empty and tex != null:
		_insp_polaroid_img.texture = tex
		_insp_polaroid_img.visible = true
		_insp_empty_lbl.visible = false
	else:
		_insp_polaroid_img.texture = null
		_insp_polaroid_img.visible = false
		_insp_empty_lbl.visible = true

	if is_empty:
		_insp_city_badge.visible = false
		_insp_date_lbl.text = "СВОБОДНЫЙ СЛОТ  //  НЕТ ЗАПИСИ"
		_insp_loc_lbl.text = "ПУСТОЙ ПРОТОКОЛ"
		_insp_time_lbl.text = "Выберите для сохранения текущей сессии" if mode == "save" else "Нет данных для загрузки"
		_insp_money_lbl.text = ""
		_insp_stats_box.visible = false
		_insp_delete_btn.visible = false
		if _insp_status_led and _insp_status_lbl:
			_insp_status_led.color = COL_BRASS if mode == "save" else Color(0.45, 0.45, 0.50)
			_insp_status_lbl.text = "ЯЧЕЙКА СВОБОДНА  •  ДОСТУПНА ЗАПИСЬ" if mode == "save" else "СЛОТ ПУСТ  •  ВЫБЕРИТЕ ЗАНЯТЫЙ ПРОТОКОЛ"
	else:
		if _insp_status_led and _insp_status_lbl:
			_insp_status_led.color = COL_BRASS if mode == "save" else COL_PHOSPHOR
			_insp_status_lbl.text = "ЯЧЕЙКА ЗАНЯТА  •  ТРЕБУЕТСЯ ПОДТВЕРЖДЕНИЕ" if mode == "save" else "ПРОТОКОЛ ЦЕЛ  •  [ENTER] — ЗАГРУЗИТЬ МИР"
		var is_ob: bool = bool(info.get("is_oboyan", false))
		_insp_city_badge.visible = true
		_insp_city_lbl.text = str(info.get("city", "ВАРШАВА"))
		var csb := StyleBoxFlat.new()
		csb.bg_color = COL_CRIMSON if is_ob else COL_BRASS
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 2
		csb.content_margin_bottom = 2
		_insp_city_badge.add_theme_stylebox_override("panel", csb)
		_insp_city_lbl.add_theme_color_override("font_color", COL_PAPER if is_ob else COL_INK)

		_insp_date_lbl.text = str(info.get("formatted_date", info.get("timestamp", "")))
		_insp_loc_lbl.text = str(info.get("location_title", "Операция")).to_upper()
		_insp_time_lbl.text = "ДЕНЬ %d  •  %s" % [int(info.get("day", 1)), str(info.get("time_name", "Утро")).to_upper()]
		_insp_money_lbl.text = "%d %s" % [int(info.get("money", 0)), str(info.get("currency", "zł"))]

		var h_val := clampi(int(info.get("hunger", 100)), 0, 100)
		var e_val := clampi(int(info.get("energy", 100)), 0, 100)
		_insp_stats_box.visible = true
		_insp_hunger_fill.anchor_right = float(h_val) / 100.0
		_insp_hunger_val.text = "%d%%" % h_val
		_insp_energy_fill.anchor_right = float(e_val) / 100.0
		_insp_energy_val.text = "%d%%" % e_val

		_insp_delete_btn.visible = true
		if _delete_armed_slot == slot_id:
			_insp_delete_btn.text = "ПОДТВЕРДИТЬ УДАЛЕНИЕ?"
			_style_pill_button(_insp_delete_btn, COL_CRIMSON, COL_PAPER, COL_PAPER, COL_CRIMSON, COL_PAPER)
		else:
			_insp_delete_btn.text = "УДАЛИТЬ ЗАПИСЬ"
			_style_pill_button(_insp_delete_btn, Color(0.11, 0.06, 0.07, 0.85), Color(0.45, 0.16, 0.20, 0.80), Color(0.90, 0.64, 0.64), COL_CRIMSON, COL_PAPER)

	# Configure Primary Action Button
	if mode == "save":
		_insp_action_btn.disabled = false
		if not is_empty and _overwrite_armed_slot == slot_id:
			_insp_action_btn.text = "ПЕРЕЗАПИСАТЬ СЛОТ № %02d?" % slot_id if not is_quick else "ПЕРЕЗАПИСАТЬ F5?"
			_style_pill_button(_insp_action_btn, COL_CRIMSON, COL_PAPER, COL_PAPER, COL_PAPER, COL_INK)
		elif not is_empty:
			_insp_action_btn.text = "ПЕРЕЗАПИСАТЬ ПРОТОКОЛ"
			_style_pill_button(_insp_action_btn, COL_BRASS, COL_PAPER, COL_INK, COL_PAPER, COL_INK)
		else:
			_insp_action_btn.text = "ЗАПИСАТЬ В СЛОТ № %02d" % slot_id if not is_quick else "ЗАПИСАТЬ В БЫСТРЫЙ СЛОТ"
			_style_pill_button(_insp_action_btn, COL_BRASS, COL_PAPER, COL_INK, COL_PAPER, COL_INK)
	else:
		_insp_action_btn.disabled = is_empty
		_insp_action_btn.text = "НЕТ ЗАПИСИ" if is_empty else "ЗАГРУЗИТЬ МИР"
		_style_pill_button(_insp_action_btn, COL_CRIMSON, COL_PAPER, COL_PAPER, COL_PAPER, COL_INK)


func _on_slot_card_clicked(slot_id: int) -> void:
	_play_sfx("ui_click")
	var info: Dictionary = _slot_infos.get(slot_id, {"empty": true})
	var is_empty: bool = bool(info.get("empty", true))

	if mode == "load":
		_select_slot(slot_id)
		if not is_empty:
			_execute_load(slot_id)
	else:
		if _selected_slot != slot_id:
			_select_slot(slot_id)
			if is_empty:
				_execute_save(slot_id)
			else:
				_overwrite_armed_slot = slot_id
				_update_inspector(slot_id)
				_show_feedback("Слот занят — нажмите ещё раз для перезаписи", COL_BRASS)
		else:
			if is_empty or _overwrite_armed_slot == slot_id:
				_execute_save(slot_id)
			else:
				_overwrite_armed_slot = slot_id
				_update_inspector(slot_id)
				_show_feedback("Слот занят — нажмите ещё раз для перезаписи", COL_BRASS)


func _on_inspector_action_pressed() -> void:
	_play_sfx("ui_click")
	var info: Dictionary = _slot_infos.get(_selected_slot, {"empty": true})
	var is_empty: bool = bool(info.get("empty", true))
	if mode == "load":
		if not is_empty:
			_execute_load(_selected_slot)
	else:
		if is_empty or _overwrite_armed_slot == _selected_slot:
			_execute_save(_selected_slot)
		else:
			_overwrite_armed_slot = _selected_slot
			_update_inspector(_selected_slot)
			_show_feedback("Нажмите ещё раз для подтверждения перезаписи", COL_BRASS)


func _on_inspector_delete_pressed() -> void:
	_play_sfx("ui_click")
	if _delete_armed_slot != _selected_slot:
		_delete_armed_slot = _selected_slot
		_update_inspector(_selected_slot)
		_show_feedback("Нажмите «ПОДТВЕРДИТЬ УДАЛЕНИЕ?» ещё раз", COL_CRIMSON)
		return
	var target := _selected_slot
	_delete_armed_slot = -1
	_overwrite_armed_slot = -1
	if GameGlobal.delete_save(target):
		_refresh_all_slots()
		_update_inspector(target)
		_show_feedback("Запись из архива удалена", COL_SAND)


func _execute_save(slot_id: int) -> void:
	_overwrite_armed_slot = -1
	_delete_armed_slot = -1
	GameGlobal.save_game(slot_id)
	_refresh_all_slots()
	_update_inspector(slot_id)
	_pop_stamp("ПРОТОКОЛ ЗАПИСАН")
	_show_feedback("Протокол № %02d сохранён в архив" % slot_id if slot_id > 0 else "Быстрый протокол (F5) сохранён", COL_PHOSPHOR)
	if has_node("/root/NotificationLayer"):
		var msg := "Быстрое сохранение обновлено" if slot_id == 0 else ("Протокол № %02d сохранён" % slot_id)
		get_node("/root/NotificationLayer").show_notification(msg, "АРХИВ ОБНОВЛЁН")


func _execute_load(slot_id: int) -> void:
	if _is_closing:
		return
	if GameGlobal.load_game(slot_id):
		_is_closing = true
		get_tree().paused = false
		var host: Node = get_parent()
		if is_instance_valid(host) and host is CanvasLayer:
			host = host.get_parent()
		if is_instance_valid(host) and host is Control and host.get_script() and host != get_tree().root:
			# Prevent MainMenu or PauseMenu from flashing back on while WorldLoadTransition covers the screen
			if "_is_exiting_menu" in host:
				host.set("_is_exiting_menu", true)
			if "_is_closing" in host:
				host.set("_is_closing", true)
			if not host.is_queued_for_deletion():
				host.queue_free()
		if not is_queued_for_deletion():
			queue_free()


func _pop_stamp(txt: String) -> void:
	if not _insp_stamp_panel:
		return
	_insp_stamp_lbl.text = txt
	_insp_stamp_panel.visible = true
	_insp_stamp_panel.modulate.a = 0.0
	_insp_stamp_panel.scale = Vector2(1.32, 1.32)
	_insp_stamp_panel.pivot_offset = _insp_stamp_panel.size * 0.5
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_insp_stamp_panel, "modulate:a", 1.0, 0.10)
	tw.parallel().tween_property(_insp_stamp_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.25)
	tw.tween_property(_insp_stamp_panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): _insp_stamp_panel.visible = false)


func _show_feedback(msg: String, col: Color) -> void:
	if not _insp_feedback_lbl:
		return
	if _feedback_tw and _feedback_tw.is_valid():
		_feedback_tw.kill()
	_insp_feedback_lbl.text = msg
	_insp_feedback_lbl.add_theme_color_override("font_color", col)
	_insp_feedback_lbl.modulate.a = 1.0
	_feedback_tw = create_tween()
	_feedback_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_feedback_tw.tween_interval(2.0)
	_feedback_tw.tween_property(_insp_feedback_lbl, "modulate:a", 0.0, 0.4)


func _animate_open() -> void:
	_root_wrap.modulate.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_root_wrap, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_elapsed += delta
	if _bg_mat:
		_bg_mat.set_shader_parameter("time_sec", _elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if _is_closing:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close_pressed()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_on_inspector_action_pressed()


func _on_close_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	_play_sfx("ui_click")
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_root_wrap, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	await tw.finished
	queue_free()
