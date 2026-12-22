extends CanvasLayer
## Кинематографический экран «ЗАГРУЗКА МИРА // ПЕРЕБРОСКА В СЕКТОР»
## Единая Persona 5 x Noir Detective стилистика (гафтон-обсидиан, кремовая бумага досье,
## багровый штамп, вращающийся радар/катушка, зелёный фосфорный LED и остроумные заметки штаба).

signal midpoint_reached
signal transition_finished

const FONT_BOLD_PATH := "res://Theme/Montserrat-ExtraBold.ttf"
const TEX_DANILA_CASUAL := "res://Characters/Danila/danila_casual_serious.png"
const TEX_DANILA_OFFICER := "res://Characters/Danila/danila_salutes.png"

const COL_INK := Color(0.045, 0.048, 0.064, 1.0)
const COL_PANEL := Color(0.078, 0.082, 0.106, 0.98)
const COL_PAPER := Color(0.935, 0.895, 0.805, 1.0)
const COL_CRIMSON := Color(0.855, 0.125, 0.185, 1.0)
const COL_BRASS := Color(0.91, 0.72, 0.30, 1.0)
const COL_SAND := Color(0.74, 0.70, 0.63, 1.0)
const COL_PHOSPHOR := Color(0.28, 0.95, 0.56, 1.0)

const SHADER_LOAD_HALFTONE := """
shader_type canvas_item;

uniform vec4 base_col : source_color = vec4(0.042, 0.045, 0.060, 1.0);
uniform vec4 dot_col : source_color = vec4(0.118, 0.122, 0.155, 1.0);
uniform float time_sec = 0.0;

void fragment() {
	vec2 pos = FRAGCOORD.xy;
	float cs = 0.848;
	float sn = 0.530;
	vec2 rot = vec2(pos.x * cs - pos.y * sn, pos.x * sn + pos.y * cs);
	vec2 cell = fract((rot + vec2(time_sec * 18.0, -time_sec * 12.0)) / 15.0) - 0.5;
	float dot_mask = 1.0 - smoothstep(0.14, 0.21, length(cell));
	vec2 d = (UV - vec2(0.5)) * vec2(1.1, 1.3);
	float glow = (1.0 - smoothstep(0.05, 0.95, length(d))) * 0.08;
	vec3 col = mix(base_col.rgb, dot_col.rgb, dot_mask * 0.55) + vec3(0.75, 0.12, 0.16) * glow;
	COLOR = vec4(col, 1.0);
}
"""

const SHADER_SILHOUETTE := """
shader_type canvas_item;
uniform vec4 fill_col : source_color = vec4(0.855, 0.125, 0.185, 0.20);
void fragment() {
	float a = smoothstep(0.18, 0.58, texture(TEXTURE, UV).a);
	COLOR = vec4(fill_col.rgb, a * fill_col.a);
}
"""

const FIELD_TIPS := [
	"Сверка легенды с архивом штаба... Ни одного лишнего свидетеля.",
	"Калибровка частоты прослушки «Варшава-04» и проверка погоды в секторе...",
	"Подсказка штаба: F5 мгновенно пишет протокол, F9 возвращает его обратно.",
	"Генерал Джонни напоминает: голодный агент хуже работает на прослушке.",
	"Дешифровка маршрута... Документы чистые, фамилия почти правдоподобная.",
	"Проверка оперативного прикрытия: не привлекайте внимание участкового.",
]


class RadarReelGraphic extends Control:
	var angle: float = 0.0

	func _process(delta: float) -> void:
		angle += delta * 2.8
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		draw_arc(c, r, 0.0, TAU, 48, Color(0.935, 0.895, 0.805, 0.18), 1.6, true)
		draw_arc(c, r * 0.68, 0.0, TAU, 40, Color(0.855, 0.125, 0.185, 0.42), 1.4, true)
		draw_arc(c, r * 0.34, 0.0, TAU, 28, Color(0.28, 0.95, 0.56, 0.55), 1.6, true)
		draw_arc(c, r * 0.88, angle, angle + 1.45, 24, Color(0.855, 0.125, 0.185, 0.95), 3.2, true)
		draw_arc(c, r * 0.52, -angle * 1.4, -angle * 1.4 + 1.15, 20, Color(0.28, 0.95, 0.56, 0.88), 2.4, true)
		for k in range(3):
			var a := angle + float(k) * (TAU / 3.0)
			var p1 := c + Vector2(cos(a), sin(a)) * (r * 0.16)
			var p2 := c + Vector2(cos(a), sin(a)) * (r * 0.64)
			draw_line(p1, p2, Color(0.91, 0.72, 0.30, 0.72), 2.0, true)
		draw_circle(c, 5.5, Color(0.935, 0.895, 0.805, 0.95))


var _font_bold: Font = null
var _root: Control
var _bg_mat: ShaderMaterial
var _progress_fill: ColorRect
var _pct_lbl: Label
var _status_lbl: Label
var _elapsed: float = 0.0
var _progress: float = 0.0
var _skip_requested: bool = false
var _closing: bool = false
var _hold_preview: bool = false

# Display parameters (set before add_child)
var badge_text: String = "ЗАГРУЗКА МИРА"
var sector_text: String = "СЕКТОР // ВАРШАВА"
var title_text: String = "КАРТА ВАРШАВЫ"
var meta_text: String = "ДЕНЬ 1  •  УТРО  •  30 zł"
var tip_text: String = ""
var is_oboyan: bool = false


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH)
	if tip_text.is_empty():
		tip_text = FIELD_TIPS[randi() % FIELD_TIPS.size()]
	_build_ui()


func _apply_font(ctrl: Control, font_size: int, col: Color, outline_px: int = 0) -> void:
	if _font_bold:
		ctrl.add_theme_font_override("font", _font_bold)
	ctrl.add_theme_font_size_override("font_size", font_size)
	ctrl.add_theme_color_override("font_color", col)
	if outline_px > 0:
		ctrl.add_theme_constant_override("outline_size", outline_px)
		ctrl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.78))


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.modulate.a = 0.0
	add_child(_root)

	# 1. Halftone Noir Backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_LOAD_HALFTONE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = sh
	bg.material = _bg_mat
	_root.add_child(bg)

	# 2. Dramatic Crimson Diagonal Architectural Slash
	var slash := ColorRect.new()
	slash.set_anchors_preset(Control.PRESET_FULL_RECT)
	slash.anchor_left = 0.56
	slash.anchor_right = 1.24
	slash.anchor_top = -0.18
	slash.anchor_bottom = 1.24
	slash.rotation_degrees = 8.0
	slash.color = Color(0.068, 0.072, 0.095, 0.94)
	slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(slash)

	var slash_line := ColorRect.new()
	slash_line.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	slash_line.offset_right = 4.0
	slash_line.color = COL_CRIMSON if is_oboyan else COL_BRASS
	slash_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slash.add_child(slash_line)

	# 3. Subtle Graphic Silhouette of Danila on Right Half
	var sil_path := TEX_DANILA_OFFICER if (GameGlobal and GameGlobal.has_method("is_danila_officer_unlocked") and GameGlobal.is_danila_officer_unlocked()) else TEX_DANILA_CASUAL
	if ResourceLoader.exists(sil_path):
		var sil := TextureRect.new()
		sil.texture = load(sil_path)
		sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sil.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		sil.offset_left = -640.0
		sil.offset_top = -880.0
		sil.offset_right = -40.0
		sil.offset_bottom = 40.0
		sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ssh := Shader.new()
		ssh.code = SHADER_SILHOUETTE
		var smat := ShaderMaterial.new()
		smat.shader = ssh
		smat.set_shader_parameter("fill_col", Color(0.855, 0.125, 0.185, 0.24) if is_oboyan else Color(0.91, 0.72, 0.30, 0.20))
		sil.material = smat
		_root.add_child(sil)

	# 4. Main Center-Left Classified Dispatch Card (Aged Cream Paper + Ink Stamp)
	var center_box := Control.new()
	center_box.set_anchors_preset(Control.PRESET_CENTER)
	center_box.offset_left = -560.0
	center_box.offset_top = -180.0
	center_box.offset_right = 340.0
	center_box.offset_bottom = 180.0
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center_box)

	# Hard offset graphic ink shadow
	var card_shadow := Panel.new()
	card_shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_shadow.offset_left = 10.0
	card_shadow.offset_top = 10.0
	card_shadow.offset_right = 10.0
	card_shadow.offset_bottom = 10.0
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.015, 0.016, 0.022, 0.92)
	card_shadow.add_theme_stylebox_override("panel", sh_sb)
	center_box.add_child(card_shadow)

	var card := Panel.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = COL_PANEL
	card_sb.border_color = Color(0.32, 0.33, 0.40, 0.90)
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(3)
	card.add_theme_stylebox_override("panel", card_sb)
	center_box.add_child(card)

	# Top Skewed Crimson/Brass Stamp Banner
	var badge_panel := PanelContainer.new()
	badge_panel.position = Vector2(28, -22)
	badge_panel.rotation_degrees = -1.6
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = COL_CRIMSON if is_oboyan else COL_BRASS
	bsb.set_content_margin_all(8)
	bsb.content_margin_left = 16
	bsb.content_margin_right = 16
	badge_panel.add_theme_stylebox_override("panel", bsb)
	card.add_child(badge_panel)

	var badge_lbl := Label.new()
	badge_lbl.text = badge_text
	_apply_font(badge_lbl, 15, COL_PAPER if is_oboyan else COL_INK)
	badge_panel.add_child(badge_lbl)

	# Spinning Radar/Reel Graphic on Right Side of Card
	var radar := RadarReelGraphic.new()
	radar.position = Vector2(736, 38)
	radar.size = Vector2(138, 138)
	card.add_child(radar)

	# Sector Tag + Big Destination Title + Meta (smart auto-scale so long titles never touch radar!)
	var sec_lbl := Label.new()
	sec_lbl.position = Vector2(36, 38)
	sec_lbl.size = Vector2(650, 24)
	sec_lbl.text = sector_text
	_apply_font(sec_lbl, 15, COL_BRASS)
	card.add_child(sec_lbl)

	var title_up := title_text.to_upper()
	var title_sz := 40 if title_up.length() <= 16 else (32 if title_up.length() <= 24 else 26)
	var title_lbl := Label.new()
	title_lbl.position = Vector2(36, 68 if title_sz >= 36 else 74)
	title_lbl.size = Vector2(676, 60)
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.text = title_up
	_apply_font(title_lbl, title_sz, COL_PAPER, 2)
	card.add_child(title_lbl)

	var meta_lbl := Label.new()
	meta_lbl.position = Vector2(36, 134)
	meta_lbl.size = Vector2(676, 30)
	meta_lbl.text = meta_text
	_apply_font(meta_lbl, 17, COL_PHOSPHOR)
	card.add_child(meta_lbl)

	# Horizontal Hairline Divider
	var div := ColorRect.new()
	div.position = Vector2(36, 182)
	div.size = Vector2(828, 1)
	div.color = Color(0.935, 0.895, 0.805, 0.16)
	card.add_child(div)

	# Witty Spy Field Tip
	var tip_lbl := Label.new()
	tip_lbl.position = Vector2(36, 198)
	tip_lbl.size = Vector2(828, 56)
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.text = tip_text
	_apply_font(tip_lbl, 16, COL_SAND)
	card.add_child(tip_lbl)

	# Crisp Progress Bar + Live Decryption Status
	_status_lbl = Label.new()
	_status_lbl.position = Vector2(36, 274)
	_status_lbl.size = Vector2(640, 24)
	_status_lbl.text = "СИНХРОНИЗАЦИЯ СЕКТОРА..."
	_apply_font(_status_lbl, 13, Color(0.75, 0.72, 0.66, 0.90))
	card.add_child(_status_lbl)

	_pct_lbl = Label.new()
	_pct_lbl.position = Vector2(720, 270)
	_pct_lbl.size = Vector2(144, 28)
	_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pct_lbl.text = "0%"
	_apply_font(_pct_lbl, 18, COL_PAPER)
	card.add_child(_pct_lbl)

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(36, 304)
	bar_bg.size = Vector2(828, 10)
	bar_bg.color = Color(0.03, 0.032, 0.044, 1.0)
	card.add_child(bar_bg)

	_progress_fill = ColorRect.new()
	_progress_fill.position = Vector2(36, 304)
	_progress_fill.size = Vector2(0, 10)
	_progress_fill.color = COL_CRIMSON if is_oboyan else COL_PHOSPHOR
	card.add_child(_progress_fill)

	# Bottom-Left Classified Geo Coordinate Watermark
	var coord_lbl := Label.new()
	coord_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	coord_lbl.offset_left = 48.0
	coord_lbl.offset_top = -48.0
	coord_lbl.offset_right = 720.0
	coord_lbl.offset_bottom = -20.0
	coord_lbl.text = "51°12'N 36°16'E  //  ОБОЯНЬ • РЕЖИМ СКРЫТНОСТИ" if is_oboyan else "52°13'N 21°00'E  //  ВАРШАВА • УЗЕЛ ПРОСЛУШКИ №04"
	coord_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(coord_lbl, 12, Color(0.68, 0.65, 0.59, 0.55))
	_root.add_child(coord_lbl)


func _unhandled_input(event: InputEvent) -> void:
	if _elapsed < 0.25 or _closing or _hold_preview:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]):
		_skip_requested = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _bg_mat:
		_bg_mat.set_shader_parameter("time_sec", _elapsed)


func set_progress_visual(p: float) -> void:
	_progress = clampf(p, 0.0, 1.0)
	if _progress_fill:
		_progress_fill.size.x = 828.0 * _progress
	if _pct_lbl:
		_pct_lbl.text = "%d%%" % int(round(_progress * 100.0))
	if _status_lbl:
		if _progress < 0.35:
			_status_lbl.text = "РАСШИФРОВКА ПРОТОКОЛА..."
		elif _progress < 0.78:
			_status_lbl.text = "ПОДГРУЗКА ОБСТАНОВКИ И ДОСЬЕ..."
		else:
			_status_lbl.text = "СЕКТОР ГОТОВ  //  ВХОД РАЗРЕШЁН"


func run_transition(on_midpoint: Callable) -> void:
	"""Plays snappy cover-in -> executes world/save load cleanly at peak cover -> sweeps open."""
	var tw_in := create_tween()
	tw_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_in.tween_property(_root, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_in.parallel().tween_method(set_progress_visual, 0.0, 0.42, 0.22).set_trans(Tween.TRANS_SINE)
	await tw_in.finished

	midpoint_reached.emit()
	if on_midpoint.is_valid():
		on_midpoint.call()

	# Let newly instantiated scene settle 2 frames cleanly behind veil
	await get_tree().process_frame
	await get_tree().process_frame

	var hold_dur := 0.22 if _skip_requested else 0.52
	var tw_load := create_tween()
	tw_load.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_load.tween_method(set_progress_visual, _progress, 1.0, hold_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_load.finished

	if not _skip_requested:
		await get_tree().create_timer(0.12, true).timeout

	_closing = true
	var tw_out := create_tween()
	tw_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_out.tween_property(_root, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE)
	await tw_out.finished

	transition_finished.emit()
	queue_free()
