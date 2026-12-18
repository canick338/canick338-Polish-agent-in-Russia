extends Control
## Persona 5 x Noir Detective Cut-Paper DOSSIER & Evidence Archive
## Matches MainMenu graphic design: halftone noir backdrop, jagged crimson/cream paper slashes,
## character dossier files with live aura & expression viewer, pinned Polaroid gallery lightbox,
## and stamped operational achievements ledger.

signal back_requested

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"

const COL_INK := Color(0.045, 0.048, 0.062, 1.0)
const COL_CHARCOAL := Color(0.085, 0.090, 0.112, 1.0)
const COL_PAPER := Color(0.935, 0.895, 0.805, 1.0)
const COL_PAPER_DARK := Color(0.84, 0.79, 0.68, 1.0)
const COL_CRIMSON := Color(0.855, 0.125, 0.185, 1.0)
const COL_BRASS := Color(0.91, 0.72, 0.30, 1.0)

const SHADER_HALFTONE_BG := """
shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.045, 0.048, 0.064, 0.98);
uniform vec4 dot_color : source_color = vec4(0.105, 0.110, 0.135, 0.98);
uniform float time_sec = 0.0;

void fragment() {
	vec2 pos = FRAGCOORD.xy;
	float cs = 0.848;
	float sn = 0.530;
	vec2 rot = vec2(pos.x * cs - pos.y * sn, pos.x * sn + pos.y * cs);
	vec2 cell = fract((rot + vec2(time_sec * 4.0, -time_sec * 3.0)) / 15.0) - 0.5;
	float dot_mask = 1.0 - smoothstep(0.15, 0.21, length(cell));
	vec3 col = mix(base_color.rgb, dot_color.rgb, dot_mask * 0.85);
	COLOR = vec4(col, base_color.a);
}
"""

const SHADER_AURA_SUNBURST := """
shader_type canvas_item;

uniform vec4 ray_color : source_color = vec4(0.855, 0.125, 0.185, 0.38);
uniform float time_sec = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float rays = smoothstep(0.14, 0.28, sin(ang * 14.0 + time_sec * 0.35));
	float radial = (1.0 - smoothstep(0.18, 0.95, r)) * smoothstep(0.04, 0.18, r);
	float alpha = rays * ray_color.a * radial;
	COLOR = vec4(ray_color.rgb, alpha);
}
"""

const SHADER_SILHOUETTE := """
shader_type canvas_item;

uniform vec4 fill_color : source_color = vec4(0.855, 0.125, 0.185, 0.92);
uniform float stripe_mix : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float mask = smoothstep(0.18, 0.48, tex.a);
	vec3 col = fill_color.rgb;
	if (stripe_mix > 0.01) {
		float diag = sin((FRAGCOORD.x + FRAGCOORD.y) * 0.52);
		col = mix(col * 0.62, col * 1.12, mix(1.0, smoothstep(0.0, 0.25, diag), stripe_mix));
	}
	COLOR = vec4(col, mask * fill_color.a);
}
"""

var _font_bold: Font = null
var _elapsed: float = 0.0
var _bg_mat: ShaderMaterial
var _sunburst_mat: ShaderMaterial
var _aura_outer_mat: ShaderMaterial
var _aura_inner_mat: ShaderMaterial

var _active_tab: int = 0
var _tab_buttons: Array[Button] = []
var _tab_views: Array[Control] = []

# Tab 1 (Characters)
var _char_list_vbox: VBoxContainer
var _char_buttons: Dictionary = {}
var _selected_card_id: String = ""
var _portrait_tex: TextureRect
var _aura_outer_tex: TextureRect
var _aura_inner_tex: TextureRect
var _expr_row: HFlowContainer
var _sheet_unlocked_box: Control
var _sheet_locked_box: Control
var _sheet_name_lbl: Label
var _sheet_code_lbl: Label
var _sheet_stamp_lbl: Label
var _sheet_stamp_panel: PanelContainer
var _sheet_desc_lbl: Label
var _sheet_bio_lbl: Label
var _sheet_rel_lbl: Label
var _locked_hint_lbl: Label

# Tab 2 (Gallery Polaroids) + Lightbox
var _lightbox: Control
var _lb_tex: TextureRect
var _lb_cat: Label
var _lb_title: Label
var _lb_desc: Label


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)

	_build_ui()
	_select_tab(0, false)

	# Smooth Persona slide-in entrance
	modulate.a = 0.0
	position.y = 26.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_elapsed += delta
	if _bg_mat:
		_bg_mat.set_shader_parameter("time_sec", _elapsed)
	if _sunburst_mat:
		_sunburst_mat.set_shader_parameter("time_sec", _elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _lightbox and _lightbox.visible:
			_close_lightbox()
		else:
			_on_back_pressed()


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
# UI CONSTRUCTION (Persona 5 x Noir Detective Case Binder)
# ============================================================

func _build_ui() -> void:
	var vp := _get_vp()

	# 1. Opaque Matte Charcoal Halftone Backdrop (blocks clicks behind Dossier)
	var bg := ColorRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_STOP
	var bg_sh := Shader.new()
	bg_sh.code = SHADER_HALFTONE_BG
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = bg_sh
	bg.material = _bg_mat
	add_child(bg)

	# Giant faint background dossier watermark
	var wm := Label.new()
	wm.text = "АРХИВ РАЗВЕДКИ  //  ДЕЛО № 000  //  СОВЕРШЕННО СЕКРЕТНО"
	wm.position = Vector2(120, 480)
	wm.rotation_degrees = -12.0
	wm.mouse_filter = MOUSE_FILTER_IGNORE
	_apply_font(wm, 96, Color(0.94, 0.90, 0.80, 0.035))
	add_child(wm)

	# 2. Top Jagged Cut-Paper Header Slash
	var hdr_paper := Polygon2D.new()
	hdr_paper.polygon = PackedVector2Array([
		Vector2(-20, -10), Vector2(vp.x + 20, -10),
		Vector2(vp.x + 20, 128), Vector2(1280, 118),
		Vector2(1240, 134), Vector2(540, 122),
		Vector2(500, 138), Vector2(-20, 126)
	])
	hdr_paper.color = COL_PAPER
	add_child(hdr_paper)

	var hdr_red := Polygon2D.new()
	hdr_red.polygon = PackedVector2Array([
		Vector2(-20, -10), Vector2(vp.x + 20, -10),
		Vector2(vp.x + 20, 120), Vector2(1280, 110),
		Vector2(1240, 126), Vector2(540, 114),
		Vector2(500, 130), Vector2(-20, 118)
	])
	hdr_red.color = COL_CRIMSON
	add_child(hdr_red)

	var hdr_ink := Polygon2D.new()
	hdr_ink.polygon = PackedVector2Array([
		Vector2(-20, -10), Vector2(vp.x + 20, -10),
		Vector2(vp.x + 20, 112), Vector2(1280, 102),
		Vector2(1240, 118), Vector2(540, 106),
		Vector2(500, 122), Vector2(-20, 110)
	])
	hdr_ink.color = COL_INK
	add_child(hdr_ink)

	# 3. Cut-Paper Ransom Header Logo: "АРХИВ // ДОСЬЕ"
	var tag1 := PanelContainer.new()
	var t1st := StyleBoxFlat.new()
	t1st.bg_color = COL_PAPER
	t1st.border_width_left = 2; t1st.border_width_top = 2; t1st.border_width_right = 2; t1st.border_width_bottom = 2
	t1st.border_color = COL_INK
	t1st.content_margin_left = 14; t1st.content_margin_right = 14
	t1st.content_margin_top = 4; t1st.content_margin_bottom = 4
	tag1.add_theme_stylebox_override("panel", t1st)
	tag1.position = Vector2(44, 24)
	tag1.rotation_degrees = -2.4
	tag1.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(tag1)
	var t1_lbl := Label.new()
	t1_lbl.text = "АРХИВ"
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
	tag2.position = Vector2(212, 20)
	tag2.rotation_degrees = 1.6
	tag2.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(tag2)
	var t2_lbl := Label.new()
	t2_lbl.text = "ДОСЬЕ"
	_apply_font(t2_lbl, 42, COL_PAPER, 3, COL_INK)
	tag2.add_child(t2_lbl)

	# 4. Top Category Tabs (Figures / Polaroid Gallery / Achievements)
	var unlocked_cards_cnt := 0
	for cid in GameGlobal.CARD_DATABASE:
		if GameGlobal.is_card_unlocked(cid):
			unlocked_cards_cnt += 1
	var unlocked_photos_cnt := 0
	for pid in GameGlobal.GALLERY_DATABASE:
		if GameGlobal.is_photo_unlocked(pid):
			unlocked_photos_cnt += 1
	var total_photos_cnt := GameGlobal.GALLERY_DATABASE.size()
	var unlocked_ach_cnt := 0
	for aid in GameGlobal.ACHIEVEMENT_DATABASE:
		if GameGlobal.is_achievement_unlocked(aid):
			unlocked_ach_cnt += 1

	var tab_defs := [
		"01 ФИГУРАНТЫ  (%d/%d)" % [unlocked_cards_cnt, GameGlobal.CARD_DATABASE.size()],
		"02 ФОТОАРХИВ  (%d/%d)" % [unlocked_photos_cnt, total_photos_cnt],
		"03 ДОСТИЖЕНИЯ  (%d/%d)" % [unlocked_ach_cnt, GameGlobal.ACHIEVEMENT_DATABASE.size()],
	]
	var tx := 472.0
	for i in range(tab_defs.size()):
		var tb := _make_pill(tab_defs[i], Vector2(tx, 32), Vector2(310, 48), COL_CHARCOAL, COL_PAPER)
		tb.rotation_degrees = -1.2 if (i % 2 == 0) else 1.2
		tb.pressed.connect(func(): _select_tab(i, true))
		add_child(tb)
		_tab_buttons.append(tb)
		tx += 328.0

	# Back button (top-right)
	var back_btn := _make_pill("← НАЗАД [ESC]", Vector2(vp.x - 252, 30), Vector2(212, 50), COL_CRIMSON, COL_PAPER)
	back_btn.rotation_degrees = -1.4
	back_btn.pressed.connect(_on_back_pressed)
	add_child(back_btn)

	# 5. Build the 3 Tab Views
	var v_chars := _build_characters_tab(vp)
	var v_gallery := _build_gallery_tab(vp)
	var v_ach := _build_achievements_tab(vp)
	_tab_views = [v_chars, v_gallery, v_ach]
	for v in _tab_views:
		add_child(v)

	# 6. Full-Screen Polaroid Inspection Lightbox
	_build_lightbox(vp)


func _build_characters_tab(vp: Vector2) -> Control:
	var root := Control.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.mouse_filter = MOUSE_FILTER_IGNORE

	# Left Rail: Scrollable Dossier Index Strips
	var rail_bg := Panel.new()
	rail_bg.position = Vector2(42, 152)
	rail_bg.size = Vector2(414, vp.y - 190)
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(0.055, 0.058, 0.075, 0.92)
	rst.border_width_left = 4; rst.border_width_top = 2; rst.border_width_right = 2; rst.border_width_bottom = 2
	rst.border_color = COL_CRIMSON
	rail_bg.add_theme_stylebox_override("panel", rst)
	root.add_child(rail_bg)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 16)
	scroll.size = rail_bg.size - Vector2(28, 32)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail_bg.add_child(scroll)

	_char_list_vbox = VBoxContainer.new()
	_char_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_list_vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(_char_list_vbox)

	# Center Portrait Aura Stage
	var stage := Control.new()
	stage.position = Vector2(476, 150)
	stage.size = Vector2(560, vp.y - 188)
	stage.clip_contents = true
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	root.add_child(stage)

	var sunburst := ColorRect.new()
	sunburst.position = Vector2(-120, -60)
	sunburst.size = Vector2(800, 800)
	sunburst.mouse_filter = MOUSE_FILTER_IGNORE
	var s_sh := Shader.new()
	s_sh.code = SHADER_AURA_SUNBURST
	_sunburst_mat = ShaderMaterial.new()
	_sunburst_mat.shader = s_sh
	sunburst.material = _sunburst_mat
	stage.add_child(sunburst)

	_aura_outer_tex = TextureRect.new()
	_aura_outer_tex.position = Vector2(28, 22)
	_aura_outer_tex.size = Vector2(520, 740)
	_aura_outer_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aura_outer_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aura_outer_tex.mouse_filter = MOUSE_FILTER_IGNORE
	var ao_sh := Shader.new()
	ao_sh.code = SHADER_SILHOUETTE
	_aura_outer_mat = ShaderMaterial.new()
	_aura_outer_mat.shader = ao_sh
	_aura_outer_tex.material = _aura_outer_mat
	stage.add_child(_aura_outer_tex)

	_aura_inner_tex = TextureRect.new()
	_aura_inner_tex.position = Vector2(6, 8)
	_aura_inner_tex.size = Vector2(520, 740)
	_aura_inner_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aura_inner_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aura_inner_tex.mouse_filter = MOUSE_FILTER_IGNORE
	var ai_sh := Shader.new()
	ai_sh.code = SHADER_SILHOUETTE
	_aura_inner_mat = ShaderMaterial.new()
	_aura_inner_mat.shader = ai_sh
	_aura_inner_mat.set_shader_parameter("fill_color", Color(COL_PAPER.r, COL_PAPER.g, COL_PAPER.b, 0.96))
	_aura_inner_mat.set_shader_parameter("stripe_mix", 0.0)
	_aura_inner_tex.material = _aura_inner_mat
	stage.add_child(_aura_inner_tex)

	_portrait_tex = TextureRect.new()
	_portrait_tex.position = Vector2(14, 14)
	_portrait_tex.size = Vector2(520, 740)
	_portrait_tex.pivot_offset = _portrait_tex.size * 0.5
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.mouse_filter = MOUSE_FILTER_IGNORE
	stage.add_child(_portrait_tex)

	# Expression / Pose switcher strip below portrait
	var expr_bg := Panel.new()
	expr_bg.position = Vector2(10, stage.size.y - 120)
	expr_bg.size = Vector2(stage.size.x - 20, 110)
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.055, 0.058, 0.075, 0.92)
	est.border_width_left = 3; est.border_width_top = 2; est.border_width_right = 2; est.border_width_bottom = 2
	est.border_color = COL_BRASS
	expr_bg.add_theme_stylebox_override("panel", est)
	stage.add_child(expr_bg)

	var expr_lbl := Label.new()
	expr_lbl.text = "СНИМКИ И ЭМОЦИИ ФИГУРАНТА"
	expr_lbl.position = Vector2(14, 6)
	_apply_font(expr_lbl, 12, COL_BRASS)
	expr_bg.add_child(expr_lbl)

	_expr_row = HFlowContainer.new()
	_expr_row.position = Vector2(14, 28)
	_expr_row.size = Vector2(expr_bg.size.x - 28, 76)
	_expr_row.add_theme_constant_override("h_separation", 8)
	_expr_row.add_theme_constant_override("v_separation", 6)
	expr_bg.add_child(_expr_row)

	# Right Side: Aged-Cream Archival Paper Case Sheet
	var sheet_shadow := ColorRect.new()
	sheet_shadow.position = Vector2(1066, 166)
	sheet_shadow.size = Vector2(812, vp.y - 202)
	sheet_shadow.color = Color(0, 0, 0, 0.72)
	sheet_shadow.mouse_filter = MOUSE_FILTER_IGNORE
	root.add_child(sheet_shadow)

	var sheet := Panel.new()
	sheet.position = Vector2(1054, 154)
	sheet.size = Vector2(812, vp.y - 202)
	var shst := StyleBoxFlat.new()
	shst.bg_color = COL_PAPER
	shst.border_width_left = 8; shst.border_width_top = 3; shst.border_width_right = 3; shst.border_width_bottom = 3
	shst.border_color = COL_INK
	sheet.add_theme_stylebox_override("panel", shst)
	root.add_child(sheet)

	# Unlocked case sheet body
	_sheet_unlocked_box = Control.new()
	_sheet_unlocked_box.set_anchors_preset(PRESET_FULL_RECT)
	_sheet_unlocked_box.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(_sheet_unlocked_box)

	var s_scroll := ScrollContainer.new()
	s_scroll.position = Vector2(32, 28)
	s_scroll.size = sheet.size - Vector2(64, 56)
	s_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sheet_unlocked_box.add_child(s_scroll)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 18)
	s_scroll.add_child(svb)

	_sheet_code_lbl = Label.new()
	_apply_font(_sheet_code_lbl, 16, COL_CRIMSON)
	svb.add_child(_sheet_code_lbl)

	_sheet_name_lbl = Label.new()
	_sheet_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_sheet_name_lbl, 44, COL_INK)
	svb.add_child(_sheet_name_lbl)

	var rule1 := ColorRect.new()
	rule1.custom_minimum_size = Vector2(0, 4)
	rule1.color = COL_INK
	svb.add_child(rule1)

	var h_desc := Label.new()
	h_desc.text = "// КРАТКАЯ СВОДКА"
	_apply_font(h_desc, 16, COL_CRIMSON)
	svb.add_child(h_desc)

	_sheet_desc_lbl = Label.new()
	_sheet_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_sheet_desc_lbl, 21, Color(0.12, 0.11, 0.10))
	svb.add_child(_sheet_desc_lbl)

	var h_bio := Label.new()
	h_bio.text = "// БИОГРАФИЯ И ФАКТЫ"
	_apply_font(h_bio, 16, COL_CRIMSON)
	svb.add_child(h_bio)

	_sheet_bio_lbl = Label.new()
	_sheet_bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_sheet_bio_lbl, 19, Color(0.18, 0.16, 0.14))
	svb.add_child(_sheet_bio_lbl)

	var h_rel := Label.new()
	h_rel.text = "// ОПЕРАТИВНЫЕ СВЯЗИ"
	_apply_font(h_rel, 16, COL_CRIMSON)
	svb.add_child(h_rel)

	_sheet_rel_lbl = Label.new()
	_sheet_rel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_sheet_rel_lbl, 19, Color(0.18, 0.16, 0.14))
	svb.add_child(_sheet_rel_lbl)

	# Tilted Red Rubber Status Stamp in top-right corner of paper sheet
	_sheet_stamp_panel = PanelContainer.new()
	var stp := StyleBoxFlat.new()
	stp.bg_color = Color(0, 0, 0, 0)
	stp.border_width_left = 4; stp.border_width_top = 4; stp.border_width_right = 4; stp.border_width_bottom = 4
	stp.border_color = COL_CRIMSON
	stp.content_margin_left = 14; stp.content_margin_right = 14
	stp.content_margin_top = 4; stp.content_margin_bottom = 4
	_sheet_stamp_panel.add_theme_stylebox_override("panel", stp)
	_sheet_stamp_panel.position = Vector2(sheet.size.x - 265, 28)
	_sheet_stamp_panel.rotation_degrees = -7.5
	_sheet_stamp_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_sheet_unlocked_box.add_child(_sheet_stamp_panel)

	_sheet_stamp_lbl = Label.new()
	_apply_font(_sheet_stamp_lbl, 20, COL_CRIMSON)
	_sheet_stamp_panel.add_child(_sheet_stamp_lbl)

	# Locked Case File Notice
	_sheet_locked_box = Control.new()
	_sheet_locked_box.set_anchors_preset(PRESET_FULL_RECT)
	_sheet_locked_box.visible = false
	_sheet_locked_box.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.add_child(_sheet_locked_box)

	var l_stamp := PanelContainer.new()
	var lst := stp.duplicate()
	l_stamp.add_theme_stylebox_override("panel", lst)
	l_stamp.position = Vector2(215, 280)
	l_stamp.rotation_degrees = -6.0
	_sheet_locked_box.add_child(l_stamp)
	var ls_lbl := Label.new()
	ls_lbl.text = "ДОСТУП ЗАКРЫТ // ЗАСЕКРЕЧЕНО"
	_apply_font(ls_lbl, 28, COL_CRIMSON)
	l_stamp.add_child(ls_lbl)

	_locked_hint_lbl = Label.new()
	_locked_hint_lbl.position = Vector2(80, 390)
	_locked_hint_lbl.size = Vector2(sheet.size.x - 160, 140)
	_locked_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_locked_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_locked_hint_lbl, 22, COL_INK)
	_sheet_locked_box.add_child(_locked_hint_lbl)

	# Populate character index list
	_populate_character_list()
	return root


func _populate_character_list() -> void:
	for c in _char_list_vbox.get_children():
		c.queue_free()
	_char_buttons.clear()

	var idx := 1
	var first_unlocked := ""
	for card_id in GameGlobal.CARD_DATABASE:
		var data: Dictionary = GameGlobal.CARD_DATABASE[card_id]
		var unlocked := GameGlobal.is_card_unlocked(card_id)
		if unlocked and first_unlocked == "":
			first_unlocked = card_id

		var num := "%02d" % idx
		var label_txt := "%s  %s" % [num, tr(str(data["name"])).to_upper()] if unlocked else "%s  [ ЗАСЕКРЕЧЕНО ]" % num
		var btn := _make_pill(label_txt, Vector2.ZERO, Vector2(376, 62), COL_CHARCOAL if unlocked else Color(0.05, 0.052, 0.068, 0.85), COL_PAPER if unlocked else Color(0.55, 0.50, 0.48, 0.85))
		btn.custom_minimum_size = Vector2(376, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func(): _select_character_card(card_id))
		_char_list_vbox.add_child(btn)
		_char_buttons[card_id] = btn
		idx += 1

	if first_unlocked != "":
		_select_character_card(first_unlocked, false)


func _select_character_card(card_id: String, with_sfx: bool = true) -> void:
	_selected_card_id = card_id
	var data: Dictionary = GameGlobal.CARD_DATABASE[card_id]
	var unlocked := GameGlobal.is_card_unlocked(card_id)
	var accent: Color = data.get("accent", COL_CRIMSON)

	if with_sfx:
		_play_sfx("paper_rustle" if unlocked else "intro_projector_click")

	# Highlight selected rail button
	for cid in _char_buttons:
		var b: Button = _char_buttons[cid]
		var b_un := GameGlobal.is_card_unlocked(cid)
		var st := b.get_theme_stylebox("normal") as StyleBoxFlat
		if st:
			if cid == card_id:
				st.bg_color = COL_CRIMSON if b_un else Color(0.24, 0.08, 0.10, 0.95)
				st.border_color = COL_PAPER
			else:
				st.bg_color = COL_CHARCOAL if b_un else Color(0.05, 0.052, 0.068, 0.85)
				st.border_color = Color(0.45, 0.42, 0.38, 0.7) if b_un else Color(0.32, 0.14, 0.16, 0.55)

	if not unlocked:
		_sheet_unlocked_box.visible = false
		_sheet_locked_box.visible = true
		_locked_hint_lbl.text = str(data.get("hint", "Встретьте фигуранта по ходу сюжета, чтобы открыть дело."))
		_portrait_tex.texture = null
		_aura_outer_tex.texture = null
		_aura_inner_tex.texture = null
		for c in _expr_row.get_children():
			c.queue_free()
		return

	_sheet_unlocked_box.visible = true
	_sheet_locked_box.visible = false
	_sheet_code_lbl.text = str(data.get("codename", "ДЕЛО № 000"))
	_sheet_name_lbl.text = tr(str(data["name"])).to_upper()
	_sheet_stamp_lbl.text = str(data.get("status", "УСТАНОВЛЕН"))
	_sheet_desc_lbl.text = tr(str(data.get("description", "")))
	_sheet_bio_lbl.text = str(data.get("bio", ""))
	_sheet_rel_lbl.text = str(data.get("relationships", ""))

	# Update Aura & Portrait
	_sunburst_mat.set_shader_parameter("ray_color", Color(accent.r, accent.g, accent.b, 0.42))
	_aura_outer_mat.set_shader_parameter("fill_color", Color(accent.r, accent.g, accent.b, 0.90))
	_set_portrait_texture(str(data.get("texture_path", "")))

	# Populate Expression / Pose thumbnails
	for c in _expr_row.get_children():
		c.queue_free()
	var gallery: Array = data.get("gallery", [])
	if gallery.is_empty() and str(data.get("texture_path", "")) != "":
		gallery = [data["texture_path"]]

	for img_path in gallery:
		var p := str(img_path)
		if not ResourceLoader.exists(p):
			continue
		var tex: Texture2D = load(p)
		if not tex:
			continue
		var thumb := Button.new()
		thumb.custom_minimum_size = Vector2(72, 72)
		thumb.focus_mode = FOCUS_NONE
		thumb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tst := StyleBoxFlat.new()
		tst.bg_color = COL_INK
		tst.border_width_left = 2; tst.border_width_top = 2; tst.border_width_right = 2; tst.border_width_bottom = 2
		tst.border_color = COL_PAPER_DARK
		var tsth := tst.duplicate()
		tsth.border_color = accent
		thumb.add_theme_stylebox_override("normal", tst)
		thumb.add_theme_stylebox_override("hover", tsth)
		thumb.add_theme_stylebox_override("pressed", tsth)

		var tr_img := TextureRect.new()
		tr_img.set_anchors_preset(PRESET_FULL_RECT)
		tr_img.offset_left = 3; tr_img.offset_top = 3; tr_img.offset_right = -3; tr_img.offset_bottom = -3
		tr_img.texture = tex
		tr_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_img.mouse_filter = MOUSE_FILTER_IGNORE
		thumb.add_child(tr_img)

		thumb.pressed.connect(func():
			_play_sfx("paper_rustle")
			_set_portrait_texture(p)
		)
		_expr_row.add_child(thumb)


func _set_portrait_texture(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	if not tex:
		return
	_portrait_tex.texture = tex
	_aura_outer_tex.texture = tex
	_aura_inner_tex.texture = tex
	_portrait_tex.scale = Vector2(0.93, 0.93)
	var tw := create_tween()
	tw.tween_property(_portrait_tex, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_gallery_tab(vp: Vector2) -> Control:
	var root := Control.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.mouse_filter = MOUSE_FILTER_IGNORE
	root.visible = false

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(54, 156)
	scroll.size = Vector2(vp.x - 108, vp.y - 196)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 26)
	scroll.add_child(grid)

	var i := 0
	for photo_id in GameGlobal.GALLERY_DATABASE:
		var pdata: Dictionary = GameGlobal.GALLERY_DATABASE[photo_id]
		var unlocked := GameGlobal.is_photo_unlocked(photo_id)
		var card := _make_gallery_polaroid(photo_id, pdata, unlocked, i)
		grid.add_child(card)
		i += 1

	return root


func _make_gallery_polaroid(_pid: String, pdata: Dictionary, unlocked: bool, idx: int) -> Control:
	var cell := Control.new()
	cell.custom_minimum_size = Vector2(336, 266)
	cell.mouse_filter = MOUSE_FILTER_IGNORE

	var frame := Panel.new()
	frame.position = Vector2(6, 6)
	frame.size = Vector2(324, 254)
	frame.pivot_offset = frame.size * 0.5
	frame.rotation_degrees = -1.6 if (idx % 2 == 0) else 1.5
	var fst := StyleBoxFlat.new()
	fst.bg_color = COL_PAPER if unlocked else Color(0.11, 0.115, 0.14, 0.96)
	fst.border_width_left = 3; fst.border_width_top = 3; fst.border_width_right = 3; fst.border_width_bottom = 3
	fst.border_color = COL_INK if unlocked else Color(0.40, 0.16, 0.18, 0.8)
	fst.shadow_color = Color(0, 0, 0, 0.72)
	fst.shadow_size = 6
	fst.shadow_offset = Vector2(5, 6)
	frame.add_theme_stylebox_override("panel", fst)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	cell.add_child(frame)

	if unlocked:
		var tex_rect := TextureRect.new()
		tex_rect.position = Vector2(12, 12)
		tex_rect.size = Vector2(300, 174)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.mouse_filter = MOUSE_FILTER_IGNORE
		var tp := str(pdata.get("texture_path", ""))
		if ResourceLoader.exists(tp):
			tex_rect.texture = load(tp)
		frame.add_child(tex_rect)

		var cat_lbl := Label.new()
		cat_lbl.text = str(pdata.get("category", "АРХИВ")).to_upper()
		cat_lbl.position = Vector2(14, 192)
		_apply_font(cat_lbl, 12, COL_CRIMSON)
		frame.add_child(cat_lbl)

		var title_lbl := Label.new()
		title_lbl.text = str(pdata.get("title", "Снимок"))
		title_lbl.position = Vector2(14, 210)
		title_lbl.size = Vector2(296, 34)
		_apply_font(title_lbl, 18, COL_INK)
		frame.add_child(title_lbl)

		var btn := Button.new()
		btn.set_anchors_preset(PRESET_FULL_RECT)
		btn.flat = true
		btn.focus_mode = FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		frame.add_child(btn)
		btn.mouse_entered.connect(func():
			_play_sfx("ui_hover")
			fst.border_color = COL_CRIMSON
			var tw := create_tween()
			tw.tween_property(frame, "scale", Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func():
			fst.border_color = COL_INK
			var tw := create_tween()
			tw.tween_property(frame, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
		)
		btn.pressed.connect(func(): _open_lightbox(pdata))
	else:
		var neg := ColorRect.new()
		neg.position = Vector2(12, 12)
		neg.size = Vector2(300, 174)
		neg.color = Color(0.05, 0.055, 0.07, 1.0)
		frame.add_child(neg)

		var lock_lbl := Label.new()
		lock_lbl.text = "[ НЕТ СНИМКА ]"
		lock_lbl.set_anchors_preset(PRESET_FULL_RECT)
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_apply_font(lock_lbl, 20, Color(0.75, 0.18, 0.22, 0.8))
		neg.add_child(lock_lbl)

		var cat_lbl := Label.new()
		cat_lbl.text = "КАТЕГОРИЯ: " + str(pdata.get("category", "???")).to_upper()
		cat_lbl.position = Vector2(14, 206)
		_apply_font(cat_lbl, 14, Color(0.62, 0.60, 0.56))
		frame.add_child(cat_lbl)

	# Crimson pushpin on top
	var pin := Panel.new()
	pin.position = Vector2(frame.size.x * 0.5 - 7, 3)
	pin.size = Vector2(14, 14)
	var pst := StyleBoxFlat.new()
	pst.bg_color = COL_CRIMSON if unlocked else Color(0.4, 0.4, 0.4)
	pst.corner_radius_top_left = 7; pst.corner_radius_top_right = 7
	pst.corner_radius_bottom_left = 7; pst.corner_radius_bottom_right = 7
	pin.add_theme_stylebox_override("panel", pst)
	pin.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(pin)

	return cell


func _build_achievements_tab(vp: Vector2) -> Control:
	var root := Control.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.mouse_filter = MOUSE_FILTER_IGNORE
	root.visible = false

	var vb := VBoxContainer.new()
	vb.position = Vector2(220, 178)
	vb.size = Vector2(vp.x - 440, vp.y - 240)
	vb.add_theme_constant_override("separation", 22)
	root.add_child(vb)

	for ach_id in GameGlobal.ACHIEVEMENT_DATABASE:
		var adata: Dictionary = GameGlobal.ACHIEVEMENT_DATABASE[ach_id]
		var unlocked := GameGlobal.is_achievement_unlocked(ach_id)

		var card := Panel.new()
		card.custom_minimum_size = Vector2(0, 128)
		var cst := StyleBoxFlat.new()
		cst.bg_color = COL_PAPER if unlocked else Color(0.08, 0.085, 0.105, 0.94)
		cst.border_width_left = 8; cst.border_width_top = 2; cst.border_width_right = 2; cst.border_width_bottom = 2
		cst.border_color = COL_CRIMSON if unlocked else Color(0.35, 0.35, 0.38, 0.7)
		cst.shadow_color = Color(0, 0, 0, 0.65)
		cst.shadow_size = 6
		cst.shadow_offset = Vector2(5, 6)
		card.add_theme_stylebox_override("panel", cst)
		vb.add_child(card)

		var title := Label.new()
		title.text = str(adata.get("title", ach_id)).to_upper()
		title.position = Vector2(30, 22)
		_apply_font(title, 28, COL_INK if unlocked else COL_PAPER_DARK)
		card.add_child(title)

		var desc := Label.new()
		desc.text = str(adata.get("description", ""))
		desc.position = Vector2(30, 64)
		desc.size = Vector2(1050, 48)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_apply_font(desc, 19, Color(0.20, 0.18, 0.16) if unlocked else Color(0.58, 0.56, 0.52))
		card.add_child(desc)

		var badge := PanelContainer.new()
		var bst := StyleBoxFlat.new()
		bst.bg_color = Color(0, 0, 0, 0)
		bst.border_width_left = 3; bst.border_width_top = 3; bst.border_width_right = 3; bst.border_width_bottom = 3
		bst.border_color = COL_CRIMSON if unlocked else Color(0.45, 0.45, 0.48)
		bst.content_margin_left = 14; bst.content_margin_right = 14
		bst.content_margin_top = 6; bst.content_margin_bottom = 6
		badge.add_theme_stylebox_override("panel", bst)
		badge.position = Vector2(vp.x - 440 - 270, 38)
		badge.rotation_degrees = -5.0 if unlocked else 0.0
		card.add_child(badge)

		var blbl := Label.new()
		blbl.text = "ВЫПОЛНЕНО" if unlocked else "В ПРОЦЕССЕ"
		_apply_font(blbl, 20, COL_CRIMSON if unlocked else Color(0.55, 0.55, 0.58))
		badge.add_child(blbl)

	return root


func _build_lightbox(vp: Vector2) -> void:
	_lightbox = Control.new()
	_lightbox.set_anchors_preset(PRESET_FULL_RECT)
	_lightbox.visible = false
	_lightbox.z_index = 40
	add_child(_lightbox)

	var dim := ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.03, 0.85)
	_lightbox.add_child(dim)

	var close_btn := Button.new()
	close_btn.set_anchors_preset(PRESET_FULL_RECT)
	close_btn.flat = true
	close_btn.focus_mode = FOCUS_NONE
	close_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	close_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	close_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	close_btn.pressed.connect(_close_lightbox)
	_lightbox.add_child(close_btn)

	var card := Panel.new()
	card.name = "Card"
	card.size = Vector2(960, 740)
	card.position = (vp - card.size) * 0.5
	card.pivot_offset = card.size * 0.5
	card.rotation_degrees = -1.2
	var cst := StyleBoxFlat.new()
	cst.bg_color = COL_PAPER
	cst.border_width_left = 4; cst.border_width_top = 4; cst.border_width_right = 4; cst.border_width_bottom = 4
	cst.border_color = COL_INK
	cst.shadow_color = Color(0, 0, 0, 0.9)
	cst.shadow_size = 18
	cst.shadow_offset = Vector2(12, 14)
	card.add_theme_stylebox_override("panel", cst)
	card.mouse_filter = MOUSE_FILTER_STOP
	_lightbox.add_child(card)

	_lb_tex = TextureRect.new()
	_lb_tex.position = Vector2(28, 28)
	_lb_tex.size = Vector2(904, 508)
	_lb_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lb_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card.add_child(_lb_tex)

	_lb_cat = Label.new()
	_lb_cat.position = Vector2(32, 550)
	_apply_font(_lb_cat, 15, COL_CRIMSON)
	card.add_child(_lb_cat)

	_lb_title = Label.new()
	_lb_title.position = Vector2(32, 574)
	_apply_font(_lb_title, 34, COL_INK)
	card.add_child(_lb_title)

	_lb_desc = Label.new()
	_lb_desc.position = Vector2(32, 622)
	_lb_desc.size = Vector2(896, 76)
	_lb_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(_lb_desc, 20, Color(0.18, 0.16, 0.14))
	card.add_child(_lb_desc)

	var hint := Label.new()
	hint.text = "[ НАЖМИТЕ В ЛЮБОЕ МЕСТО ИЛИ ESC, ЧТОБЫ ЗАКРЫТЬ СНИМОК ]"
	hint.position = Vector2(32, 704)
	hint.size = Vector2(896, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(hint, 13, Color(0.48, 0.12, 0.14))
	card.add_child(hint)


func _open_lightbox(pdata: Dictionary) -> void:
	_play_sfx("intro_shutter")
	var tp := str(pdata.get("texture_path", ""))
	if ResourceLoader.exists(tp):
		_lb_tex.texture = load(tp)
	_lb_cat.text = "ФОТОАРХИВ // " + str(pdata.get("category", "АРХИВ")).to_upper()
	_lb_title.text = str(pdata.get("title", "Снимок"))
	_lb_desc.text = str(pdata.get("description", ""))
	_lightbox.visible = true
	_lightbox.modulate.a = 0.0
	var card: Control = _lightbox.get_node("Card")
	card.scale = Vector2(0.86, 0.86)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_lightbox, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_lightbox() -> void:
	if not _lightbox or not _lightbox.visible:
		return
	_play_sfx("paper_rustle")
	var tw := create_tween()
	tw.tween_property(_lightbox, "modulate:a", 0.0, 0.12)
	await tw.finished
	if is_inside_tree():
		_lightbox.visible = false


func _select_tab(idx: int, with_sfx: bool = true) -> void:
	_active_tab = clampi(idx, 0, _tab_views.size() - 1)
	if with_sfx:
		_play_sfx("ui_click")
	for i in range(_tab_views.size()):
		_tab_views[i].visible = (i == _active_tab)
		var tb: Button = _tab_buttons[i]
		var st := tb.get_theme_stylebox("normal") as StyleBoxFlat
		if st:
			st.bg_color = COL_CRIMSON if i == _active_tab else COL_CHARCOAL
			st.border_color = COL_PAPER if i == _active_tab else Color(0.55, 0.52, 0.48, 0.75)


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
	st_n.border_width_left = 3; st_n.border_width_top = 2; st_n.border_width_right = 2; st_n.border_width_bottom = 2
	st_n.border_color = COL_PAPER
	st_n.content_margin_left = 14; st_n.content_margin_right = 14
	st_n.shadow_color = Color(0, 0, 0, 0.65)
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
	btn.mouse_entered.connect(func(): _play_sfx("ui_hover"))
	return btn


func _on_back_pressed() -> void:
	_play_sfx("ui_click")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	await tw.finished
	back_requested.emit()
	queue_free()
