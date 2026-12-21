class_name PlanarPlayer
extends PigmentPlayer
## Free movement on the ground plane. The renderer projects height separately.

signal perfect_dodged(point: Vector2)

@export var planar_dash_duration: float = 0.17
@export var planar_dash_cooldown: float = 0.30
@export var planar_dash_speed: float = 800.0

## Optional inverse visual projection. The normal planar camera uses identity.
var screen_to_plane: Transform2D = Transform2D.IDENTITY
var aim_direction: Vector2 = Vector2.DOWN
var _dash_vector: Vector2 = Vector2.DOWN
var _attack_aim: Vector2 = Vector2.DOWN
var _dodge_feedback_given: bool = false

func _ready() -> void:
	super._ready()
	health.evaded.connect(_on_evaded)

func _physics_process(delta: float) -> void:
	if _defeated:
		return
	var movement: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down") if input_enabled else Vector2.ZERO
	var stick_aim: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down") if input_enabled else Vector2.ZERO
	movement = map_screen_direction(movement)
	stick_aim = map_screen_direction(stick_aim)
	var pointer_attack: bool = input_enabled and Input.is_action_just_pressed("pointer_attack")
	if stick_aim.length() > 0.15:
		aim_direction = stick_aim.normalized()
	elif movement.length() > 0.1 and not dashing:
		aim_direction = movement.normalized()
	if pointer_attack:
		var pointer: Vector2 = screen_to_plane * get_global_mouse_position() - global_position
		if pointer.length() > 1:
			aim_direction = pointer.normalized()
	if input_enabled and (Input.is_action_just_pressed("attack") or pointer_attack):
		_attack_aim = aim_direction
	if absf(aim_direction.x) > 0.15:
		facing = 1 if aim_direction.x > 0 else -1
	_dash_cooldown_remaining = maxf(0.0, _dash_cooldown_remaining - delta)
	_dash_buffer = maxf(0.0, _dash_buffer - delta)
	_knockback_remaining = maxf(0.0, _knockback_remaining - delta)
	movement_multiplier = attack_runner.attack.movement_multiplier if attack_runner.busy() else 1.0
	if input_enabled and (Input.is_action_just_pressed("dash") or Input.is_action_just_pressed("planar_dash")):
		_dash_buffer = dash_buffer_time
	if _dash_buffer > 0.0 and dash_available():
		_dash_buffer = 0.0
		_dash_vector = movement.normalized() if movement.length() > 0.1 else aim_direction
		_dash_remaining = planar_dash_duration
		_dash_cooldown_remaining = planar_dash_duration + planar_dash_cooldown
		dashing = true
		_dodge_feedback_given = false
		health.evasive = true
		dash_started.emit()
	if dashing:
		velocity = _dash_vector * planar_dash_speed
		_dash_remaining -= delta
		move_and_slide()
		if _dash_remaining <= 0.0 or get_slide_collision_count() > 0:
			dashing = false
			velocity = _dash_vector * max_speed
	elif _knockback_remaining > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 1050.0 * delta)
		move_and_slide()
	else:
		var target_velocity: Vector2 = movement * max_speed * movement_multiplier
		var response: float = acceleration if not movement.is_zero_approx() else deceleration
		if velocity.dot(target_velocity) < 0:
			response = turn_acceleration
		velocity = velocity.move_toward(target_velocity, response * delta)
		move_and_slide()
	_step_combat(delta, true, _attack_aim, pointer_attack)

func map_screen_direction(direction: Vector2) -> Vector2:
	# Preserve analog magnitude and normalize after undoing the visual compression.
	return screen_to_plane.basis_xform(direction).normalized() * direction.length()

func configure_camera(bounds: Rect2i) -> void:
	# Leave room for the HUD and the upright silhouettes along the north wall.
	camera.configure_planar_bounds(bounds)

func dash_available() -> bool:
	return input_enabled and not dashing and _dash_cooldown_remaining <= 0.0 and _knockback_remaining <= 0.0

func dash_recharge_fraction() -> float:
	var total: float = maxf(0.001, planar_dash_duration + planar_dash_cooldown)
	return 1.0 - clampf(_dash_cooldown_remaining / total, 0.0, 1.0)

func _process(delta: float) -> void:
	var visible_aim: Vector2 = attack_runner.direction_vector if attack_runner.busy() else aim_direction
	(visual as PlanarPlayerVisual).present_on_plane(delta, visible_aim, velocity, dashing, attack_runner, blade.definition, health.invulnerability_remaining, _defeated)
	camera.track_planar(delta, velocity, max_speed, visible_aim)

func _on_evaded(_hit: HitData) -> void:
	if not dashing or _dodge_feedback_given:
		return
	_dodge_feedback_given = true
	perfect_dodged.emit(global_position)
