extends Control
## Persona 5 Cut-Out Hover Preview Card:
## - Мини-окошко живого превью локации: реальный фон места + персонаж внутри + лёгкое живое движение!
## - Резкие острые полигоны, гафтон-текстура печати, расписание работы и кнопка «ИДТИ»

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"

const COL_BLACK := Color(0.04, 0.045, 0.06, 1.0)
const COL_WHITE := Color(0.97, 0.95, 0.90, 1.0)
const COL_CRIMSON := Color(0.88, 0.11, 0.17, 1.0)
const COL_GOLD := Color(0.94, 0.72, 0.18, 1.0)
const COL_STEEL := Color(0.18, 0.56, 0.88, 1.0)

const SHADER_PREVIEW_CHAR := """
shader_type canvas_item;
uniform float crop_scale = 0.56;
uniform float crop_y = 0.01;
void fragment() {
	vec2 tu = vec2(0.5 + (UV.x - 0.5) * (crop_scale * 1.38), crop_y + UV.y * crop_scale);
	if (tu.x < 0.0 || tu.x > 1.0 || tu.y < 0.0 || tu.y > 1.0) discard;
	vec4 c = texture(TEXTURE, tu);
	// Лёгкая плавная интеграция нижнего края
	float fade = 1.0 - smoothstep(0.88, 1.0, UV.y);
	COLOR = vec4(c.rgb, c.a * fade);
}
"""


class PreviewCardBack extends Control:
	var accent: Color = Color(0.88, 0.11, 0.17, 1.0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 20.0:
			return
		# 1. Сдвинутая цветная подложка Persona 5
		draw_colored_polygon(PackedVector2Array([
			Vector2(10.0, 7.0),
			Vector2(w + 7.0, 0.0),
			Vector2(w - 2.0, h + 7.0),
			Vector2(1.0, h + 3.0),
		]), accent)

		# 2. Резкий белый вырезной контур
		draw_colored_polygon(PackedVector2Array([
			Vector2(3.0, -2.0),
			Vector2(w + 2.0, -7.0),
			Vector2(w - 7.0, h + 2.0),
			Vector2(-4.0, h - 2.0),
		]), Color(0.97, 0.95, 0.90, 1.0))

		# 3. Основной чёрный лист
		draw_colored_polygon(PackedVector2Array([
			Vector2(6.0, 1.0),
			Vector2(w - 2.0, -4.0),
			Vector2(w - 10.0, h - 2.0),
			Vector2(0.0, h - 5.0),
		]), Color(0.045, 0.048, 0.064, 1.0))

		# Тонкие декоративные гафтон-точки в нижней тёмной зоне
		var dot_col := Color(0.97, 0.95, 0.90, 0.045)
		for y in range(156, int(h) - 10, 12):
			for x in range(16, int(w) - 18, 12):
				draw_circle(Vector2(x, y), 1.4, dot_col)


class SlashTagBg extends Control:
	var fill_col: Color = Color(0.97, 0.95, 0.90, 1.0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_colored_polygon(PackedVector2Array([
			Vector2(8.0, 0.0),
			Vector2(w, -2.0),
			Vector2(w - 8.0, h),
			Vector2(0.0, h + 1.0),
		]), fill_col)


var _font_bold: Font = null
var _root_card: Control
var _back_poly: PreviewCardBack
var _preview_clip: Control
var _preview_bg: TextureRect
var _preview_grad: ColorRect
var _preview_char: TextureRect
var _preview_char_mat: ShaderMaterial
var _sched_bg: SlashTagBg
var _sched_lbl: Label
var _title_bg: SlashTagBg
var _title_lbl: Label
var _tag_lbl: Label
var _desc_lbl: Label
var _go_bg: SlashTagBg
var _go_lbl: Label

var _pop_tween: Tween
var _drift_t: float = 0.0
var _card_size: Vector2 = Vector2(376.0, 268.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)
	for c in get_children():
		if c is CanvasItem:
			c.visible = false
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_preview_tooltip()


func _apply_font(lbl: Label, sz: int, col: Color) -> void:
	if _font_bold:
		lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)


func _build_preview_tooltip() -> void:
	_root_card = Control.new()
	_root_card.name = "P5PreviewTooltipCard"
	_root_card.size = _card_size
	_root_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_card)

	_back_poly = PreviewCardBack.new()
	_back_poly.size = _card_size
	_back_poly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(_back_poly)

	# === ВЕРХНЕЕ МИНИ-ОКОШКО ПРЕВЬЮ: ФОН ЛОКАЦИИ + ПЕРСОНАЖ ВНУТРИ ===
	var frame_border := ColorRect.new()
	frame_border.position = Vector2(14.0, 10.0)
	frame_border.size = Vector2(344.0, 130.0)
	frame_border.color = COL_WHITE
	frame_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(frame_border)

	_preview_clip = Control.new()
	_preview_clip.position = Vector2(16.0, 12.0)
	_preview_clip.size = Vector2(340.0, 126.0)
	_preview_clip.clip_contents = true
	_preview_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(_preview_clip)

	var fallback_bg := ColorRect.new()
	fallback_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fallback_bg.color = Color(0.10, 0.11, 0.15, 1.0)
	fallback_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_clip.add_child(fallback_bg)

	# Реальный фон локации (чуть больше окна для плавного Ken Burns движения!)
	_preview_bg = TextureRect.new()
	_preview_bg.position = Vector2(-12.0, -8.0)
	_preview_bg.size = Vector2(364.0, 142.0)
	_preview_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_clip.add_child(_preview_bg)

	# Мягкое затемнение снизу и справа, чтобы персонаж и плашка отлично читались поверх интерьера
	_preview_grad = ColorRect.new()
	_preview_grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_grad.color = Color(0.04, 0.045, 0.07, 0.24)
	_preview_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_clip.add_child(_preview_grad)

	# Персонаж стоит прямо внутри комнаты в правой части окошка!
	var csh := Shader.new()
	csh.code = SHADER_PREVIEW_CHAR
	_preview_char_mat = ShaderMaterial.new()
	_preview_char_mat.shader = csh
	_preview_char_mat.set_shader_parameter("crop_scale", 0.56)
	_preview_char_mat.set_shader_parameter("crop_y", 0.01)

	_preview_char = TextureRect.new()
	_preview_char.position = Vector2(198.0, 2.0)
	_preview_char.size = Vector2(138.0, 126.0)
	_preview_char.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_char.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_char.material = _preview_char_mat
	_preview_char.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_clip.add_child(_preview_char)

	# Плашка расписания работы локации в верхнем левом углу превью
	_sched_bg = SlashTagBg.new()
	_sched_bg.position = Vector2(8.0, 8.0)
	_sched_bg.size = Vector2(166.0, 22.0)
	_sched_bg.fill_col = Color(0.04, 0.045, 0.06, 0.88)
	_sched_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_clip.add_child(_sched_bg)

	_sched_lbl = Label.new()
	_sched_lbl.text = "ВЕСЬ ДЕНЬ"
	_sched_lbl.position = Vector2(10.0, 0.0)
	_sched_lbl.size = Vector2(146.0, 22.0)
	_sched_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(_sched_lbl, 10, COL_GOLD)
	_sched_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sched_bg.add_child(_sched_lbl)

	# === ПЕРЕКРЫВАЮЩАЯ БЕЛАЯ НАКЛОННАЯ ПОЛОСА ЗАГОЛОВКА ===
	_title_bg = SlashTagBg.new()
	_title_bg.position = Vector2(10.0, 126.0)
	_title_bg.size = Vector2(290.0, 32.0)
	_title_bg.rotation_degrees = -1.6
	_title_bg.fill_col = COL_WHITE
	_title_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(_title_bg)

	_title_lbl = Label.new()
	_title_lbl.position = Vector2(14.0, 1.0)
	_title_lbl.size = Vector2(264.0, 30.0)
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(_title_lbl, 16, COL_BLACK)
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_bg.add_child(_title_lbl)

	# Подзаголовок роли точки
	_tag_lbl = Label.new()
	_tag_lbl.position = Vector2(22.0, 162.0)
	_tag_lbl.size = Vector2(240.0, 16.0)
	_apply_font(_tag_lbl, 11, COL_CRIMSON)
	_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(_tag_lbl)

	# Текст описания
	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.position = Vector2(22.0, 180.0)
	_desc_lbl.size = Vector2(326.0, 56.0)
	_desc_lbl.custom_minimum_size = Vector2(326.0, 56.0)
	_desc_lbl.add_theme_font_size_override("font_size", 13)
	_desc_lbl.add_theme_color_override("font_color", COL_WHITE)
	_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(_desc_lbl)

	# Острый клин «ИДТИ» внизу справа
	_go_bg = SlashTagBg.new()
	_go_bg.position = Vector2(256.0, 232.0)
	_go_bg.size = Vector2(102.0, 26.0)
	_go_bg.rotation_degrees = -2.4
	_go_bg.fill_col = COL_CRIMSON
	_go_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_card.add_child(_go_bg)

	_go_lbl = Label.new()
	_go_lbl.text = "ИДТИ"
	_go_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_go_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_font(_go_lbl, 13, COL_WHITE)
	_go_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_go_bg.add_child(_go_lbl)


func show_info(p_title: String, p_desc: String, chibi_id: String, chibi_path: String, priority: String = "side", bg_tex: Texture2D = null, schedule_txt: String = "ВЕСЬ ДЕНЬ") -> void:
	var accent := COL_STEEL
	var tag_txt := "МЕСТО В ГОРОДЕ"
	match priority:
		"main":
			accent = COL_CRIMSON
			tag_txt = "ГЛАВНОЕ ЗАДАНИЕ"
		"job":
			accent = COL_GOLD
			tag_txt = "ПОДРАБОТКА"
		_:
			accent = COL_STEEL
			tag_txt = "ЛОКАЦИЯ"

	_back_poly.accent = accent
	_go_bg.fill_col = accent
	_apply_font(_go_lbl, 13, COL_BLACK if priority == "job" else COL_WHITE)
	_tag_lbl.text = tag_txt
	_apply_font(_tag_lbl, 11, accent.lightened(0.22))
	_title_lbl.text = p_title.to_upper()
	_desc_lbl.text = p_desc if p_desc != "" else "Спокойное место без срочных дел."
	_sched_lbl.text = schedule_txt

	var measure_f: Font = _font_bold if _font_bold else _title_lbl.get_theme_font("font")
	var tw := measure_f.get_string_size(_title_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x if measure_f else 220.0
	_title_bg.size.x = clampf(tw + 34.0, 180.0, 344.0)
	_title_lbl.size.x = _title_bg.size.x - 24.0

	var sw := measure_f.get_string_size(schedule_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x if measure_f else 110.0
	_sched_bg.size.x = clampf(sw + 24.0, 86.0, 210.0)
	_sched_lbl.size.x = _sched_bg.size.x - 16.0

	# Реальный фон локации
	if bg_tex:
		_preview_bg.texture = bg_tex
		_preview_bg.visible = true
	else:
		_preview_bg.visible = false

	# Живой персонаж внутри локации
	if chibi_id != "" and chibi_path != "" and ResourceLoader.exists(chibi_path):
		var ctex = load(chibi_path)
		if ctex is Texture2D:
			_preview_char.texture = ctex
			_preview_char.visible = true
			var low := chibi_path.to_lower()
			if "erika" in low:
				_preview_char_mat.set_shader_parameter("crop_scale", 0.62)
				_preview_char_mat.set_shader_parameter("crop_y", 0.02)
			elif "shlomo" in low:
				_preview_char_mat.set_shader_parameter("crop_scale", 0.50)
				_preview_char_mat.set_shader_parameter("crop_y", 0.01)
			elif "major" in low or "volkov" in low:
				_preview_char_mat.set_shader_parameter("crop_scale", 0.86)
				_preview_char_mat.set_shader_parameter("crop_y", 0.0)
			else:
				_preview_char_mat.set_shader_parameter("crop_scale", 0.56)
				_preview_char_mat.set_shader_parameter("crop_y", 0.0)
		else:
			_preview_char.visible = false
	else:
		_preview_char.visible = false

	_drift_t = 0.0
	_back_poly.queue_redraw()
	_title_bg.queue_redraw()
	_sched_bg.queue_redraw()
	_go_bg.queue_redraw()

	show()
	modulate.a = 0.0
	_root_card.position = Vector2(-12.0, 8.0)
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()
	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(self, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(_root_card, "position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not visible or not _preview_bg:
		return
	_drift_t += delta
	_preview_bg.position.x = -12.0 + sin(_drift_t * 0.65) * 8.0
	_preview_char.position.y = 2.0 + sin(_drift_t * 2.1) * 2.0


func position_near(anchor_global: Vector2, vp_size: Vector2) -> void:
	var x := anchor_global.x - _card_size.x * 0.5
	var y := anchor_global.y - _card_size.y - 62.0
	# Если пин высоко у верхнего края (как «Лавка Шломо»), ставим карточку чисто СБОКУ,
	# чтобы никогда не перекрывать ленту с названием локации!
	if y < 126.0:
		if anchor_global.x + 92.0 + _card_size.x <= vp_size.x - 24.0:
			x = anchor_global.x + 92.0
			y = maxf(anchor_global.y - 68.0, 126.0)
		elif anchor_global.x - 92.0 - _card_size.x >= 24.0:
			x = anchor_global.x - 92.0 - _card_size.x
			y = maxf(anchor_global.y - 68.0, 126.0)
		else:
			y = anchor_global.y + 106.0
	x = clampf(x, 24.0, maxf(24.0, vp_size.x - _card_size.x - 24.0))
	y = clampf(y, 122.0, maxf(122.0, vp_size.y - _card_size.y - 94.0))
	global_position = Vector2(x, y)


func hide_info() -> void:
	if _pop_tween and _pop_tween.is_valid():
		_pop_tween.kill()
	hide()
