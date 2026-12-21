class_name PlayerCamera
extends Camera2D

@export var horizontal_look_ahead: float = 108.0
@export var idle_look_ahead: float = 35.0
@export var vertical_offset: float = -85.0
@export var fall_look_ahead: float = 52.0
@export var look_response: float = 6.0
@export_range(0.0, 12.0) var impact_shake: float = 5.0
@export var shake_decay: float = 28.0
@export_category("Planar camera")
@export var planar_look_ahead: float = 63.0
@export var planar_aim_look: float = 17.0
@export var compact_zoom: float = 1.06
@export var wide_zoom: float = 0.94

var shake_multiplier: float = 1.0:
	set(value):
		shake_multiplier = clampf(value, 0.0, 1.0)
		if is_zero_approx(shake_multiplier):
			_shake = 0.0
			offset = Vector2.ZERO

var _shake: float = 0.0
var _phase: float = 0.0
var _chamber_fixed: bool = false
var _chamber_center: Vector2

func track(delta: float, facing: int, velocity: Vector2, run_speed: float) -> void:
	var ahead: float = lerpf(idle_look_ahead, horizontal_look_ahead, clampf(absf(velocity.x) / maxf(run_speed, 1.0), 0.0, 1.0))
	var vertical_look: float = clampf(velocity.y / 690.0, -0.5, 1.0) * fall_look_ahead
	var target := Vector2(facing * ahead, vertical_offset + vertical_look)
	position = position.lerp(target, 1.0 - exp(-look_response * delta))
	_step_shake(delta)

func track_planar(delta: float, velocity: Vector2, run_speed: float, aim: Vector2 = Vector2.ZERO) -> void:
	if _chamber_fixed:
		global_position = _chamber_center
		_step_shake(delta)
		return
	var target: Vector2 = velocity.limit_length(run_speed) / maxf(run_speed, 1.0) * planar_look_ahead + aim * planar_aim_look + Vector2(0, -30)
	position = position.lerp(target, 1.0 - exp(-look_response * delta))
	_step_shake(delta)

func _step_shake(delta: float) -> void:
	_phase += delta * 86.0
	_shake = move_toward(_shake, 0.0, shake_decay * delta)
	offset = Vector2(sin(_phase), cos(_phase * 1.39)) * _shake

func kick(strength: float) -> void:
	_shake = maxf(_shake, impact_shake * shake_multiplier * clampf(strength, 0.0, 1.0))

func configure_bounds(bounds: Rect2i) -> void:
	limit_left = bounds.position.x
	limit_top = bounds.position.y
	limit_right = bounds.end.x
	limit_bottom = bounds.end.y
	reset_smoothing()

func configure_planar_bounds(bounds: Rect2i) -> void:
	_chamber_fixed = false
	var compact: bool = bounds.size.x <= 1100 and bounds.size.y <= 750
	zoom = Vector2.ONE * (compact_zoom if compact else wide_zoom)
	configure_bounds(Rect2i(bounds.position - Vector2i(130, 150), bounds.size + Vector2i(260, 260)))

func configure_chamber_bounds(bounds: Rect2i) -> void:
	# The entire arena stays on screen, with space for the top and bottom HUD.
	var viewport_size: Vector2 = get_viewport_rect().size
	var usable := viewport_size - Vector2(40, 148)
	var scale_factor: float = minf(1.09, minf(usable.x / bounds.size.x, usable.y / bounds.size.y))
	zoom = Vector2.ONE * scale_factor
	_chamber_fixed = true
	_chamber_center = Vector2(bounds.get_center()) - Vector2(0, 22.0 / scale_factor)
	position_smoothing_enabled = false
	configure_bounds(bounds.grow(900))
	global_position = _chamber_center
	reset_smoothing()
