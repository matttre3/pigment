class_name PigmentPlayer
extends PlayerMovement

signal defeated
signal hit_confirmed(duration: float)

@onready var health: HealthComponent = $Health
@onready var blade: Blade = $Blade
@onready var attack_runner: AttackRunner = $AttackRunner
@onready var visual: PlayerVisual = $Visual
@onready var camera: Camera2D = $Camera2D
var _defeated: bool = false

func _ready() -> void:
	super._ready()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	fell.connect(health.force_defeat)
	landed.connect(visual.play_landing)
	dash_started.connect(blade.cancel)
	attack_runner.hit_confirmed.connect(hit_confirmed.emit)

func _physics_process(delta: float) -> void:
	if _defeated:
		return
	super._physics_process(delta)
	health.evasive = dashing
	if input_enabled and not dashing and _knockback_remaining <= 0.0 and Input.is_action_just_pressed("attack"):
		blade.request(is_on_floor(), facing)
	blade.step(delta, is_on_floor(), facing)

func _process(delta: float) -> void:
	var visual_facing: int = attack_runner.direction if attack_runner.busy() else facing
	visual.present(delta, visual_facing, velocity, is_on_floor(), dashing, wall_sliding, attack_runner, health.invulnerability_remaining, _defeated)
	var look_ahead: Vector2 = Vector2(facing * 95.0, -85.0)
	camera.position = camera.position.lerp(look_ahead, 1.0 - exp(-5.0 * delta))

func configure_camera(bounds: Rect2i) -> void:
	camera.limit_left = bounds.position.x
	camera.limit_top = bounds.position.y
	camera.limit_right = bounds.end.x
	camera.limit_bottom = bounds.end.y
	camera.reset_smoothing()

func lock_input(locked: bool) -> void:
	input_enabled = not locked
	if locked:
		blade.cancel()
		stop()
		health.evasive = false

func _on_damaged(hit: HitData) -> void:
	blade.cancel()
	apply_knockback(hit.impulse)
	hit_confirmed.emit(hit.hitstop)

func _on_died() -> void:
	if _defeated:
		return
	_defeated = true
	lock_input(true)
	defeated.emit()
