extends Control

## Cinematic Layer for displaying Plot Frames (CGs) with dynamic effects.
## Supports Ken Burns effect (Pan/Zoom) and "Alive" idle animations.

signal cinematic_finished

# Nodes
@onready var _texture_rect: TextureRect = $TextureRect
@onready var _dim: ColorRect = $Dim
var _backdrop: ColorRect

# State
var _original_size: Vector2
var _fade_tween: Tween
var _current_tween: Tween
var _idle_tween: Tween

const IDLE_EFFECTS = {
	"none": null,
	"breathing": "_idle_breathing",
	"handheld": "_idle_handheld",
	"shake": "_idle_shake",
	"heartbeat": "_idle_heartbeat",
	"wiggle": "_idle_wiggle",
	"bounce": "_idle_bounce"
}

func _ready() -> void:
	clip_contents = true
	# Opaque dark backing underneath CG so shakes/impacts can NEVER expose the VN room behind!
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.color = Color(0.02, 0.02, 0.03, 0.0)
	add_child(_backdrop)
	move_child(_backdrop, 0)

	# Ensure the texture rect fills cleanly and zooms from true center
	_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_texture_rect.anchor_right = 1.0
	_texture_rect.anchor_bottom = 1.0
	_texture_rect.offset_left = 0
	_texture_rect.offset_top = 0
	_texture_rect.offset_right = 0
	_texture_rect.offset_bottom = 0
	_update_pivot()
	resized.connect(_update_pivot)
	
	# Ensure Dim is ready
	if _dim:
		_dim.visible = false
		_dim.color = Color(0, 0, 0, 0)


func _update_pivot() -> void:
	if _texture_rect:
		var sz := _texture_rect.size
		if sz.x <= 1.0 or sz.y <= 1.0:
			sz = size
		_texture_rect.pivot_offset = sz * 0.5


func reset_layer() -> void:
	"""Completely clears texture, transforms, and tweens so an old CG can never flash on the next reveal."""
	_kill_tweens()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_texture_rect.texture = null
	_texture_rect.scale = Vector2.ONE
	_texture_rect.position = Vector2.ZERO
	_texture_rect.rotation = 0.0
	_texture_rect.modulate = Color.WHITE
	if _backdrop:
		_backdrop.color.a = 0.0
	if _dim:
		_dim.visible = false
		_dim.color = Color(0, 0, 0, 0)


func fade_out_and_hide(duration: float = 0.45) -> void:
	"""Smoothly dissolves the active CG back to the scene underneath, then resets cleanly."""
	if not visible:
		reset_layer()
		return
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(_texture_rect, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _backdrop:
		_fade_tween.tween_property(_backdrop, "color:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _fade_tween.finished
	if is_inside_tree():
		hide()
		reset_layer()


func show_image(texture_path: String, transition_time: float = 0.65, instant: bool = false) -> void:
	"""Shows a new CG image with a smooth fade transition (or immediately behind a black curtain)."""
	if not ResourceLoader.exists(texture_path):
		push_error("Cinematic image not found: " + texture_path)
		return

	var texture = load(texture_path)
	if not texture:
		push_error("Failed to load texture: " + texture_path)
		return

	var had_visible_texture: bool = visible and _texture_rect.texture != null and _texture_rect.modulate.a > 0.05

	# Reset transform and stop old motion/fade tweens
	_kill_tweens()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_update_pivot()
	_texture_rect.scale = Vector2.ONE
	_texture_rect.position = Vector2.ZERO
	_texture_rect.rotation = 0.0

	if instant:
		_texture_rect.texture = texture
		_texture_rect.modulate = Color.WHITE
		if _backdrop:
			_backdrop.color.a = 1.0
		return

	if had_visible_texture:
		# Smooth crossfade between back-to-back CG shots over opaque dark backdrop
		if _backdrop:
			_backdrop.color.a = 1.0
		_fade_tween = create_tween()
		_fade_tween.tween_property(_texture_rect, "modulate:a", 0.0, transition_time * 0.42).set_trans(Tween.TRANS_SINE)
		_fade_tween.tween_callback(func():
			_texture_rect.texture = texture
			_texture_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
			_update_pivot()
		)
		_fade_tween.tween_property(_texture_rect, "modulate:a", 1.0, transition_time * 0.58).set_trans(Tween.TRANS_SINE)
	else:
		# Clean fresh reveal from transparent
		_texture_rect.texture = texture
		_texture_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_fade_tween = create_tween().set_parallel(true)
		_fade_tween.tween_property(_texture_rect, "modulate:a", 1.0, transition_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if _backdrop:
			_backdrop.color.a = 0.0
			_fade_tween.tween_property(_backdrop, "color:a", 1.0, transition_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func start_slow_zoom(start_zoom: float = 1.0, end_zoom: float = 1.11, duration: float = 10.5, target_offset: Vector2 = Vector2.ZERO) -> void:
	"""Non-blocking continuous Ken Burns cinema drift that keeps moving gently across multiple dialogue lines."""
	_kill_tweens(true)
	_update_pivot()
	_texture_rect.scale = Vector2(start_zoom, start_zoom)
	_texture_rect.position = Vector2.ZERO
	_current_tween = create_tween()
	_current_tween.set_parallel(true)
	_current_tween.set_trans(Tween.TRANS_SINE)
	_current_tween.set_ease(Tween.EASE_OUT)
	_current_tween.tween_property(_texture_rect, "scale", Vector2(end_zoom, end_zoom), duration)
	_current_tween.tween_property(_texture_rect, "position", target_offset, duration)

func move_camera(target_zoom: float, target_offset: Vector2, duration: float = 0.0) -> void:
	"""
	Moves the 'camera' (scales and moves the image).
	target_zoom: 1.0 = fit screen, >1.0 = zoom in.
	target_offset: Vector2 offset from center in pixels.
	"""
	_kill_tweens(true) # Kill movement tween, keep idle
	_update_pivot()

	var target_scale = Vector2(target_zoom, target_zoom)
	var target_pos = target_offset 

	if duration <= 0.0:
		_texture_rect.scale = target_scale
		_texture_rect.position = target_pos
	else:
		_current_tween = create_tween()
		_current_tween.set_parallel(true)
		_current_tween.set_ease(Tween.EASE_IN_OUT)
		_current_tween.set_trans(Tween.TRANS_SINE)
		
		_current_tween.tween_property(_texture_rect, "scale", target_scale, duration)
		_current_tween.tween_property(_texture_rect, "position", target_pos, duration)
		
		await _current_tween.finished
		cinematic_finished.emit()

func start_idle(effect_name: String, intensity: float = 1.0) -> void:
	"""Starts an idle animation loop."""
	if _idle_tween:
		_idle_tween.kill()
	
	if not IDLE_EFFECTS.has(effect_name) or IDLE_EFFECTS[effect_name] == null:
		return

	call(IDLE_EFFECTS[effect_name], intensity)

func apply_mood(mood_name: String, duration: float = 1.0) -> void:
	"""Applies a color tint to the image."""
	var target_color = Color.WHITE
	match mood_name:
		"sepia": target_color = Color(1.0, 0.9, 0.7, 1.0)
		"night": target_color = Color(0.4, 0.5, 0.8, 1.0)
		"danger": target_color = Color(1.0, 0.5, 0.5, 1.0)
		"bw": target_color = Color(0.5, 0.5, 0.5, 1.0) # Just gray tint, properly needs saturation shader
		"dark": target_color = Color(0.3, 0.3, 0.3, 1.0)
		"normal": target_color = Color.WHITE
		_: return

	var t = create_tween()
	t.tween_property(_texture_rect, "modulate", target_color, duration)

func trigger_flash(color_name: String = "white", duration: float = 0.5) -> void:
	"""Triggers a screen flash."""
	var flash_color = Color.WHITE
	match color_name:
		"white": flash_color = Color.WHITE
		"red": flash_color = Color(1.0, 0.0, 0.0, 0.8)
		"black": flash_color = Color.BLACK
	
	_dim.visible = true
	_dim.color = flash_color
	_dim.color.a = 0.0
	
	var t = create_tween()
	t.tween_property(_dim, "color:a", 1.0 if color_name == "black" else 0.8, duration * 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(_dim, "color:a", 0.0, duration * 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): _dim.visible = false)

func trigger_impact(intensity: float = 1.0) -> void:
	"""Triggers a single heavy impact shake with overscan scaling so edges NEVER expose the room behind."""
	_kill_tweens(true)
	_update_pivot()
	# Ensure safe overscan scale (at least 1.11x -> >59px bleed per edge at 1080p) before shaking
	var min_scale := maxf(_texture_rect.scale.x, 1.11)
	_texture_rect.scale = Vector2(min_scale, min_scale)

	var mag := clampf(26.0 * intensity, 10.0, 44.0)
	var impact_vector := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * mag
	var duration := 0.42

	_current_tween = create_tween()
	# Multi-hit punchy recoil damped smoothly back to center
	_current_tween.tween_property(_texture_rect, "position", impact_vector, 0.045).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_current_tween.tween_property(_texture_rect, "position", -impact_vector * 0.55, 0.055).set_trans(Tween.TRANS_SINE)
	_current_tween.tween_property(_texture_rect, "position", impact_vector * 0.25, 0.065).set_trans(Tween.TRANS_SINE)
	_current_tween.tween_property(_texture_rect, "position", Vector2.ZERO, duration * 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	await _current_tween.finished
	cinematic_finished.emit()


func stop_idle() -> void:
	if _idle_tween:
		_idle_tween.kill()
	# Reset minimal offsets if needed? 
	# For now, we assume idle effects are subtle relative movements that don't need hard reset

func _kill_tweens(movement_only: bool = false) -> void:
	if _current_tween:
		_current_tween.kill()
	if not movement_only and _idle_tween:
		_idle_tween.kill()

# --- Idle Effects ---

func _idle_breathing(intensity: float) -> void:
	"""Subtle zoom in/out resembling breathing."""
	var base_scale = _texture_rect.scale
	var strength = 0.03 * intensity
	var duration = 4.0
	
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	_idle_tween.set_trans(Tween.TRANS_SINE)
	_idle_tween.set_ease(Tween.EASE_IN_OUT)
	
	_idle_tween.tween_property(_texture_rect, "scale", base_scale * (1.0 + strength), duration)
	_idle_tween.tween_property(_texture_rect, "scale", base_scale, duration)

func _idle_heartbeat(intensity: float) -> void:
	"""Tense heartbeat pulsing."""
	var base_scale = _texture_rect.scale
	var strength = 0.05 * intensity # Sharp pulse
	# BPM simulation
	
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	
	# Pulse out (beat)
	_idle_tween.tween_property(_texture_rect, "scale", base_scale * (1.0 + strength), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	# Relax
	_idle_tween.tween_property(_texture_rect, "scale", base_scale, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	# Rest
	_idle_tween.tween_interval(0.4)

func _idle_handheld(intensity: float) -> void:
	"""Slow drift and rotation like a handheld camera (overscanned so edges never reveal gaps)."""
	_update_pivot()
	var safe_s := maxf(_texture_rect.scale.x, 1.08)
	_texture_rect.scale = Vector2(safe_s, safe_s)
	var base_pos = _texture_rect.position
	var base_rot = _texture_rect.rotation
	
	var drift_range = 14.0 * intensity
	var rot_range = 0.015 * intensity # radians
	
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	
	# Random sequence of drifts
	for i in range(5):
		var target_pos = base_pos + Vector2(randf_range(-drift_range, drift_range), randf_range(-drift_range, drift_range))
		var target_rot = base_rot + randf_range(-rot_range, rot_range)
		var duration = randf_range(2.0, 4.0)
		
		_idle_tween.tween_property(_texture_rect, "position", target_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_idle_tween.parallel().tween_property(_texture_rect, "rotation", target_rot, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _idle_shake(intensity: float) -> void:
	"""Nervous shaking (overscanned so edges never reveal background location)."""
	_update_pivot()
	var safe_s := maxf(_texture_rect.scale.x, 1.06)
	_texture_rect.scale = Vector2(safe_s, safe_s)
	var base_pos = _texture_rect.position
	var shake_range = clampf(6.0 * intensity, 2.0, 14.0)
	var duration = 0.05
	
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	
	# Rapid random movements
	_idle_tween.tween_callback(func():
		var offset = Vector2(randf_range(-shake_range, shake_range), randf_range(-shake_range, shake_range))
		_texture_rect.position = base_pos + offset
	).set_delay(duration)

func _idle_wiggle(intensity: float) -> void:
	"""Playful rotation wiggle."""
	var base_rot = _texture_rect.rotation
	var rot_amount = 0.05 * intensity # radians
	var duration = 0.2
	
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	
	# Right
	_idle_tween.tween_property(_texture_rect, "rotation", base_rot + rot_amount, duration).set_trans(Tween.TRANS_SINE)
	# Left
	_idle_tween.tween_property(_texture_rect, "rotation", base_rot - rot_amount, duration).set_trans(Tween.TRANS_SINE)

func _idle_bounce(intensity: float) -> void:
	"""Bouncing scale effect."""
	var base_scale = _texture_rect.scale
	var strength = 0.05 * intensity
	var duration = 0.5
	
	_idle_tween = create_tween()
	_idle_tween.set_loops()
	
	# Up
	_idle_tween.tween_property(_texture_rect, "scale", base_scale * (1.0 + strength), duration * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	# Down
	_idle_tween.tween_property(_texture_rect, "scale", base_scale, duration * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
