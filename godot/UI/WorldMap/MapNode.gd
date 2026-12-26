extends Control
## Persona 5 Cut-Out Map Pin: острый несимметричный полигон + выпрыгивающий портрет со стикер-обводкой + дерзкая косая лента

@export var location_id: String = ""

signal node_clicked(scene_path)
signal node_hovered(title, desc, icon, pos, chibi, chibi_path)
signal node_unhovered()

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"

const COL_BLACK := Color(0.04, 0.045, 0.06, 1.0)
const COL_WHITE := Color(0.97, 0.95, 0.90, 1.0)
const COL_CRIMSON := Color(0.88, 0.11, 0.17, 1.0)
const COL_GOLD := Color(0.94, 0.72, 0.18, 1.0)
const COL_HOME := Color(0.14, 0.72, 0.50, 1.0)
const COL_STEEL := Color(0.16, 0.54, 0.86, 1.0)

# Шейдер вырезанного по грудь стикер-портрета с косым нижним срезом и белым комикс-контуром
const SHADER_CUTOUT_BUST := """
shader_type canvas_item;

uniform vec4 outline_col : source_color = vec4(0.97, 0.95, 0.90, 1.0);
uniform float crop_scale = 0.54;
uniform float crop_y = 0.0;
uniform float cut_y = 0.84;
uniform float cut_slope = -0.10;

float sample_alpha(sampler2D tex, vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(tex, uv).a;
}

void fragment() {
	// Резкий косой диагональный срез по нижнему краю полигона
	float clip_line = cut_y + (UV.x - 0.5) * cut_slope;
	if (UV.y > clip_line) {
		discard;
	}

	vec2 t_uv = vec2(
		0.5 + (UV.x - 0.5) * (crop_scale * 1.48),
		crop_y + UV.y * crop_scale
	);

	vec4 base = vec4(0.0);
	if (t_uv.x >= 0.0 && t_uv.x <= 1.0 && t_uv.y >= 0.0 && t_uv.y <= 1.0) {
		base = texture(TEXTURE, t_uv);
	}

	// Чёткий комиксный 2.5px стикер-контур вокруг головы и плеч
	vec2 px = TEXTURE_PIXEL_SIZE * 5.2;
	float max_a = base.a;
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(px.x, 0.0)));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(-px.x, 0.0)));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(0.0, px.y)));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(0.0, -px.y)));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(px.x, px.y) * 0.72));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(-px.x, px.y) * 0.72));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(px.x, -px.y) * 0.72));
	max_a = max(max_a, sample_alpha(TEXTURE, t_uv + vec2(-px.x, -px.y) * 0.72));

	float outline_mask = smoothstep(0.25, 0.55, max_a);
	float fill_mask = smoothstep(0.35, 0.65, base.a);

	vec3 col = mix(outline_col.rgb, base.rgb, fill_mask);
	COLOR = vec4(col, outline_mask);
}
"""


class PersonaPinBack extends Control:
	var accent: Color = Color(0.88, 0.11, 0.17, 1.0)
	var is_main: bool = false
	var is_hovered: bool = false
	var anim_t: float = 0.0

	func _draw() -> void:
		var blk := Color(0.04, 0.045, 0.06, 1.0)
		var wht := Color(0.97, 0.95, 0.90, 1.0)

		# Динамическая вспышка-ромб за главной сюжетной точкой или при наведении
		if is_main or is_hovered:
			var p := fmod(anim_t, 1.0)
			var sc := lerpf(1.04, 1.48, p)
			var al := (1.0 - p) * (0.78 if is_hovered else 0.56)
			var flash_poly := PackedVector2Array([
				Vector2(-46.0 * sc, -58.0 * sc + 16.0),
				Vector2(44.0 * sc, -66.0 * sc + 16.0),
				Vector2(50.0 * sc, 2.0 * sc),
				Vector2(-40.0 * sc, 10.0 * sc),
			])
			draw_polyline(
				PackedVector2Array([flash_poly[0], flash_poly[1], flash_poly[2], flash_poly[3], flash_poly[0]]),
				Color(accent.r, accent.g, accent.b, al), 3.0, true
			)

		# Резкие косые комикс-лучи при наведении
		if is_hovered:
			var ray_col := Color(wht.r, wht.g, wht.b, 0.92)
			draw_colored_polygon(PackedVector2Array([Vector2(-56, -54), Vector2(-38, -64), Vector2(-32, -46)]), accent)
			draw_colored_polygon(PackedVector2Array([Vector2(54, -68), Vector2(36, -60), Vector2(46, -44)]), ray_col)

		# Мягкая точка-тень контакта на крыше здания
		draw_circle(Vector2(-1.0, 26.0), 11.0, Color(0.02, 0.02, 0.04, 0.34))
		draw_circle(Vector2(-1.0, 26.0), 5.0, Color(accent.r, accent.g, accent.b, 0.55 if is_main or is_hovered else 0.30))

		# 1. Жёсткая чёрная вырезная тень-подложка (острые углы, асимметрия)
		var shadow_poly := PackedVector2Array([
			Vector2(-42.0, -56.0),
			Vector2(48.0, -64.0),
			Vector2(42.0, 12.0),
			Vector2(-48.0, 18.0),
		])
		draw_colored_polygon(shadow_poly, blk)

		# 2. Резкий контрастный белый/алый нижний срез-акцент
		var trim_poly := PackedVector2Array([
			Vector2(-45.0, -60.0),
			Vector2(43.0, -68.0),
			Vector2(46.0, 5.0),
			Vector2(-40.0, 13.0),
		])
		draw_colored_polygon(trim_poly, wht if not is_hovered else accent)

		# 3. Основной цветной ромб-трапеция (фон позади выпрыгивающего персонажа)
		var core_poly := PackedVector2Array([
			Vector2(-41.0, -56.0),
			Vector2(39.0, -64.0),
			Vector2(42.0, 1.0),
			Vector2(-36.0, 9.0),
		])
		draw_colored_polygon(core_poly, accent if not is_hovered else blk)

		# Тонкие комиксные гафтон-точки внутри цветного полигона
		var dot_c := Color(0.04, 0.04, 0.06, 0.22) if not is_hovered else Color(accent.r, accent.g, accent.b, 0.26)
		for py in range(-50, 2, 9):
			for px in range(-32, 34, 9):
				draw_circle(Vector2(px, py), 1.35, dot_c)

		# Резкая диагональная полоса-блик внутри фона
		var slash := PackedVector2Array([
			Vector2(-18.0, -58.0),
			Vector2(4.0, -60.0),
			Vector2(-14.0, 7.0),
			Vector2(-30.0, 8.0),
		])
		draw_colored_polygon(slash, Color(1.0, 1.0, 1.0, 0.16))

		# Острый нижний указатель прямо на крышу здания
		var tip_blk := PackedVector2Array([
			Vector2(-12.0, 10.0),
			Vector2(14.0, 8.0),
			Vector2(-1.0, 26.0),
		])
		draw_colored_polygon(tip_blk, blk)
		var tip_col := PackedVector2Array([
			Vector2(-7.0, 10.0),
			Vector2(9.0, 8.5),
			Vector2(-1.0, 21.0),
		])
		draw_colored_polygon(tip_col, accent)


class PersonaRibbonBg extends Control:
	var bg_col: Color = Color(0.04, 0.045, 0.06, 1.0)
	var trim_col: Color = Color(0.88, 0.11, 0.17, 1.0)
	var is_hovered: bool = false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		var sk := 9.0
		# Жёсткая сдвинутая цветная подложка (фирменный вырез Persona 5!)
		var back := PackedVector2Array([
			Vector2(sk + 4.0, 4.0),
			Vector2(w + 5.0, 2.0),
			Vector2(w - sk + 4.0, h + 4.0),
			Vector2(3.0, h + 5.0),
		])
		draw_colored_polygon(back, trim_col)

		# Основная острая вырезная лента
		var front := PackedVector2Array([
			Vector2(sk, 0.0),
			Vector2(w, -1.5),
			Vector2(w - sk, h),
			Vector2(0.0, h + 1.0),
		])
		draw_colored_polygon(front, bg_col)

		# Резкая тонкая контрастная обводка сверху-снизу
		draw_polyline(
			PackedVector2Array([front[0], front[1], front[2], front[3], front[0]]),
			Color(0.97, 0.95, 0.90, 0.92) if is_hovered else Color(0.04, 0.045, 0.06, 1.0),
			2.0, true
		)


var data: Dictionary = {}
var chibi_path: String = ""
var _setup_done: bool = false
var _font_bold: Font = null

var _pin_root: Control
var _bob_group: Control
var _back_canvas: PersonaPinBack
var _bust_rect: TextureRect
var _bust_mat: ShaderMaterial
var _ribbon_holder: Control
var _ribbon_bg: PersonaRibbonBg
var _name_lbl: Label
var _hit_btn: Button

var _accent_col: Color = COL_CRIMSON
var _is_main: bool = false
var _is_hovered: bool = false
var _hover_tween: Tween
var _float_phase: float = 0.0


func _ready() -> void:
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)
	_float_phase = randf() * TAU
	_hide_legacy_children()
	_build_pin_ui()
	if _setup_done:
		_apply_data()


func _hide_legacy_children() -> void:
	for child in get_children():
		if child is CanvasItem:
			child.visible = false
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_pin_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_pin_root = Control.new()
	_pin_root.name = "PersonaPinRoot"
	_pin_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_root.position = Vector2(40.0, 0.0)
	add_child(_pin_root)

	_bob_group = Control.new()
	_bob_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_root.add_child(_bob_group)

	_back_canvas = PersonaPinBack.new()
	_back_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bob_group.add_child(_back_canvas)

	# Выпрыгивающий портрет персонажа (голова и плечи выходят свободно за верхний край полигона!)
	var sh := Shader.new()
	sh.code = SHADER_CUTOUT_BUST
	_bust_mat = ShaderMaterial.new()
	_bust_mat.shader = sh
	_bust_mat.set_shader_parameter("outline_col", COL_WHITE)
	_bust_mat.set_shader_parameter("crop_scale", 0.52)
	_bust_mat.set_shader_parameter("crop_y", 0.0)
	_bust_mat.set_shader_parameter("cut_y", 0.88)
	_bust_mat.set_shader_parameter("cut_slope", -0.10)

	_bust_rect = TextureRect.new()
	_bust_rect.position = Vector2(-50.0, -90.0)
	_bust_rect.size = Vector2(100.0, 106.0)
	_bust_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bust_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_bust_rect.material = _bust_mat
	_bust_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bob_group.add_child(_bust_rect)

	# Острая вырезная лента названия под пином
	_ribbon_holder = Control.new()
	_ribbon_holder.position = Vector2(0.0, 22.0)
	_ribbon_holder.rotation_degrees = -2.2
	_ribbon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_root.add_child(_ribbon_holder)

	_ribbon_bg = PersonaRibbonBg.new()
	_ribbon_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_holder.add_child(_ribbon_bg)

	_name_lbl = Label.new()
	_name_lbl.text = "ЛОКАЦИЯ"
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		_name_lbl.add_theme_font_override("font", _font_bold)
	_name_lbl.add_theme_font_size_override("font_size", 14)
	_name_lbl.add_theme_color_override("font_color", COL_WHITE)
	_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_holder.add_child(_name_lbl)

	# Большая удобная область клика
	_hit_btn = Button.new()
	_hit_btn.position = Vector2(-72.0, -88.0)
	_hit_btn.size = Vector2(144.0, 142.0)
	_hit_btn.flat = true
	_hit_btn.focus_mode = Control.FOCUS_NONE
	_hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hit_btn.pressed.connect(_on_button_pressed)
	_hit_btn.mouse_entered.connect(_on_button_mouse_entered)
	_hit_btn.mouse_exited.connect(_on_button_mouse_exited)
	_pin_root.add_child(_hit_btn)


func setup(node_data: Dictionary, p_chibi_path: String) -> void:
	data = node_data
	chibi_path = p_chibi_path
	_setup_done = true
	if is_inside_tree() and _pin_root != null:
		_apply_data()


func _apply_data() -> void:
	var title_txt := str(data.get("name", "???")).to_upper()
	var prio := str(data.get("priority", "side"))
	var nid := str(data.get("id", location_id))
	_is_main = (prio == "main")

	if _is_main:
		_accent_col = COL_CRIMSON
	elif nid == "home" or nid == "home_finale" or nid == "hotel":
		_accent_col = COL_HOME
	elif prio == "job":
		_accent_col = COL_GOLD
	else:
		_accent_col = COL_STEEL

	_back_canvas.accent = _accent_col
	_back_canvas.is_main = _is_main
	_ribbon_bg.bg_col = COL_BLACK
	_ribbon_bg.trim_col = _accent_col
	_name_lbl.text = title_txt
	_name_lbl.add_theme_color_override("font_color", COL_WHITE)

	call_deferred("_layout_ribbon")

	if chibi_path != "" and ResourceLoader.exists(chibi_path):
		var tex = load(chibi_path)
		if tex is Texture2D:
			_bust_rect.texture = tex
			_bust_rect.visible = true
			var low := chibi_path.to_lower()
			if "erika" in low:
				_bust_mat.set_shader_parameter("crop_scale", 0.56)
				_bust_mat.set_shader_parameter("crop_y", 0.02)
			elif "shlomo" in low:
				_bust_mat.set_shader_parameter("crop_scale", 0.45)
				_bust_mat.set_shader_parameter("crop_y", 0.01)
			elif "povar" in low or "mario" in low:
				_bust_mat.set_shader_parameter("crop_scale", 0.56)
				_bust_mat.set_shader_parameter("crop_y", -0.02)
			elif "major" in low or "volkov" in low:
				_bust_mat.set_shader_parameter("crop_scale", 0.84)
				_bust_mat.set_shader_parameter("crop_y", 0.0)
			else:
				_bust_mat.set_shader_parameter("crop_scale", 0.50)
				_bust_mat.set_shader_parameter("crop_y", 0.0)
		else:
			_bust_rect.visible = false
	else:
		_bust_rect.visible = false

	_back_canvas.queue_redraw()
	_ribbon_bg.queue_redraw()


func _layout_ribbon() -> void:
	if not is_instance_valid(_name_lbl) or not is_instance_valid(_ribbon_bg):
		return
	var txt_sz := _name_lbl.get_combined_minimum_size()
	var rw := txt_sz.x + 30.0
	var rh := maxf(txt_sz.y + 8.0, 27.0)
	_ribbon_bg.position = Vector2(-rw * 0.5, 0.0)
	_ribbon_bg.size = Vector2(rw, rh)
	_name_lbl.position = Vector2(-rw * 0.5, 0.0)
	_name_lbl.size = Vector2(rw, rh)
	_ribbon_bg.queue_redraw()


func get_pin_anchor_global() -> Vector2:
	if _pin_root:
		return _pin_root.global_position + Vector2(0.0, -34.0)
	return global_position


func _process(delta: float) -> void:
	if not visible or _bob_group == null:
		return
	_float_phase += delta * 2.2
	_bob_group.position.y = sin(_float_phase) * (2.6 if not _is_hovered else 0.8)
	if _is_main or _is_hovered:
		_back_canvas.anim_t += delta * (1.15 if _is_hovered else 0.62)
		_back_canvas.queue_redraw()


func _on_button_pressed() -> void:
	node_clicked.emit(data.get("scene", ""))


func _on_button_mouse_entered() -> void:
	_is_hovered = true
	_back_canvas.is_hovered = true
	_ribbon_bg.is_hovered = true
	z_index = 65

	# Мгновенная инверсия ленты в духе Persona 5 (алый фон + чёрная подложка + белый текст!)
	_ribbon_bg.bg_col = _accent_col
	_ribbon_bg.trim_col = COL_BLACK
	_name_lbl.add_theme_color_override("font_color", COL_BLACK if _accent_col == COL_GOLD else COL_WHITE)
	_ribbon_bg.queue_redraw()
	_back_canvas.queue_redraw()

	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(_pin_root, "scale", Vector2(1.16, 1.16), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(_ribbon_holder, "rotation_degrees", 0.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var title := str(data.get("name", ""))
	var desc := str(data.get("description", ""))
	var icon := str(data.get("icon", ""))
	var chibi := str(data.get("chibi", ""))
	node_hovered.emit(title, desc, icon, get_pin_anchor_global(), chibi, chibi_path)


func _on_button_mouse_exited() -> void:
	_is_hovered = false
	_back_canvas.is_hovered = false
	_ribbon_bg.is_hovered = false
	z_index = 0

	_ribbon_bg.bg_col = COL_BLACK
	_ribbon_bg.trim_col = _accent_col
	_name_lbl.add_theme_color_override("font_color", COL_WHITE)
	_ribbon_bg.queue_redraw()
	_back_canvas.queue_redraw()

	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(_pin_root, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(_ribbon_holder, "rotation_degrees", -2.2, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	node_unhovered.emit()
