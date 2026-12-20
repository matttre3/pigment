class_name PlayerMovement
extends CharacterBody2D

signal fell
signal dash_started
signal landed
signal jumped

@export_category("Corsa")
@export var max_speed: float = 310.0
@export var acceleration: float = 2600.0
@export var deceleration: float = 3200.0
@export var air_acceleration: float = 2000.0
@export var air_deceleration: float = 1400.0
@export var turn_acceleration: float = 4200.0
@export var air_turn_acceleration: float = 2500.0
@export_category("Salto")
@export var jump_speed: float = 670.0
@export var jump_cut_speed: float = 260.0
@export var gravity: float = 1740.0
@export var falling_gravity_multiplier: float = 1.18
@export var apex_gravity_multiplier: float = 0.78
@export var apex_speed_threshold: float = 90.0
@export var max_fall_speed: float = 960.0
@export var coyote_time: float = 0.115
@export var jump_buffer_time: float = 0.13
@export_category("Parete")
@export var wall_slide_speed: float = 115.0
@export var wall_jump_velocity: Vector2 = Vector2(480, -645)
@export var wall_jump_control_lock: float = 0.14
@export var wall_coyote_time: float = 0.085
@export_category("Dash")
@export var dash_speed: float = 850.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.28
@export var dash_buffer_time: float = 0.12
@export var dash_jump_cancel_after: float = 0.055
@export var air_dashes: int = 1
@export_category("Mondo")
@export var fall_limit: float = 1100.0

var facing: int = 1
var input_enabled: bool = true
var dashing: bool = false
var wall_sliding: bool = false
var movement_multiplier: float = 1.0
var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _wall_grace: float = 0.0
var _wall_normal: Vector2 = Vector2.ZERO
var _wall_lock: float = 0.0
var _dash_remaining: float = 0.0
var _dash_buffer: float = 0.0
var _dash_cooldown_remaining: float = 0.0
var _air_dashes_left: int = 0
var _knockback_remaining: float = 0.0
var _dash_direction: int = 1

func _ready() -> void:
	_air_dashes_left = air_dashes

func apply_knockback(impulse: Vector2) -> void:
	dashing = false
	_dash_remaining = 0.0
	_dash_buffer = 0.0
	_jump_buffer = 0.0
	_knockback_remaining = 0.15
	velocity = impulse

func stop() -> void:
	dashing = false
	_dash_remaining = 0.0
	_jump_buffer = 0.0
	_dash_buffer = 0.0
	velocity = Vector2.ZERO

func dash_available() -> bool:
	return input_enabled and not dashing and _dash_cooldown_remaining <= 0.0 and _knockback_remaining <= 0.0 and (is_on_floor() or _air_dashes_left > 0)

func dash_recharge_fraction() -> float:
	var total: float = maxf(0.001, dash_duration + dash_cooldown)
	if not is_on_floor() and _air_dashes_left <= 0:
		return 0.0
	return 1.0 - clampf(_dash_cooldown_remaining / total, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	# Cache the previous physics contact before moving.
	var grounded: bool = is_on_floor()
	var axis: float = Input.get_axis("move_left", "move_right") if input_enabled else 0.0
	_coyote = coyote_time if grounded else maxf(0.0, _coyote - delta)
	_wall_grace = maxf(0.0, _wall_grace - delta)
	_wall_lock = maxf(0.0, _wall_lock - delta)
	_dash_cooldown_remaining = maxf(0.0, _dash_cooldown_remaining - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_dash_buffer = maxf(0.0, _dash_buffer - delta)
	_knockback_remaining = maxf(0.0, _knockback_remaining - delta)
	if grounded:
		_air_dashes_left = air_dashes
	if is_on_wall_only():
		_wall_normal = get_wall_normal()
		_wall_grace = wall_coyote_time
	if input_enabled and Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	if absf(axis) > 0.1 and _wall_lock <= 0.0 and not dashing:
		facing = 1 if axis > 0.0 else -1

	if input_enabled and Input.is_action_just_pressed("dash"):
		_dash_buffer = dash_buffer_time
	if _dash_buffer > 0.0 and dash_available():
		_dash_buffer = 0.0
		_start_dash(grounded)
	if dashing:
		# A grounded dash may transition directly into a buffered jump.
		if grounded and _jump_buffer > 0.0 and dash_duration - _dash_remaining >= dash_jump_cancel_after:
			_finish_dash()
		else:
			_dash_remaining -= delta
			velocity = Vector2(_dash_direction * dash_speed, 0.0)
			move_and_slide()
			if _dash_remaining <= 0.0 or is_on_wall():
				_finish_dash()
			_check_fall()
			return

	if _jump_buffer > 0.0 and input_enabled and _knockback_remaining <= 0.0:
		if _coyote > 0.0:
			velocity.y = -jump_speed if Input.is_action_pressed("jump") else -jump_cut_speed
			_coyote = 0.0
			_jump_buffer = 0.0
			jumped.emit()
		elif _wall_grace > 0.0:
			facing = int(signf(_wall_normal.x))
			velocity = Vector2(wall_jump_velocity.x * facing, wall_jump_velocity.y)
			_wall_lock = wall_jump_control_lock
			_wall_grace = 0.0
			_jump_buffer = 0.0
			jumped.emit()
	if input_enabled and Input.is_action_just_released("jump") and velocity.y < -jump_cut_speed:
		velocity.y = -jump_cut_speed
	if _wall_lock <= 0.0 and _knockback_remaining <= 0.0:
		var rate: float = acceleration if grounded else air_acceleration
		if absf(axis) < 0.1:
			rate = deceleration if grounded else air_deceleration
		elif velocity.x * axis < 0.0:
			rate = turn_acceleration if grounded else air_turn_acceleration
		velocity.x = move_toward(velocity.x, axis * max_speed * movement_multiplier, rate * delta)
	if not grounded or velocity.y < 0.0:
		var gravity_scale: float = falling_gravity_multiplier if velocity.y > 0.0 else 1.0
		if input_enabled and Input.is_action_pressed("jump") and absf(velocity.y) < apex_speed_threshold:
			gravity_scale = apex_gravity_multiplier
		velocity.y = minf(max_fall_speed, velocity.y + gravity * gravity_scale * delta)
	wall_sliding = not grounded and is_on_wall_only() and velocity.y > 0.0 and axis * _wall_normal.x < -0.1
	if wall_sliding:
		velocity.y = minf(velocity.y, wall_slide_speed)
	move_and_slide()
	if not grounded and is_on_floor():
		landed.emit()
	_check_fall()

func _start_dash(grounded: bool) -> void:
	if not grounded:
		_air_dashes_left -= 1
	_dash_direction = facing
	_dash_remaining = dash_duration
	_dash_cooldown_remaining = dash_duration + dash_cooldown
	dashing = true
	wall_sliding = false
	dash_started.emit()

func _finish_dash() -> void:
	dashing = false
	_dash_remaining = 0.0
	velocity.x = _dash_direction * max_speed

func _check_fall() -> void:
	if global_position.y > fall_limit:
		fell.emit()
