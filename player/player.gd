class_name PigmentPlayer
extends PlayerMovement

signal defeated
signal hit_confirmed(duration: float)
signal pigment_impact(point: Vector2, color: Color, damage: int)

@onready var health: HealthComponent = $Health
@onready var blade: Blade = $Blade
@onready var attack_runner: AttackRunner = $AttackRunner
@onready var visual: PlayerVisual = $Visual
@onready var camera: PlayerCamera = $Camera2D
@onready var pigment: PigmentCombat = $PigmentCombat

@export var attack_buffer_time: float = 0.12
var _attack_buffer: float = 0.0
var _defeated: bool = false

func _ready() -> void:
	super._ready()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	fell.connect(health.force_defeat)
	landed.connect(visual.play_landing)
	dash_started.connect(blade.cancel)
	dash_started.connect(pigment.begin_dash)
	pigment.impact.connect(_on_pigment_impact)
	pigment.configure(blade.definition)
	attack_runner.hit_confirmed.connect(_on_attack_hit)

func _physics_process(delta: float) -> void:
	if _defeated:
		return
	movement_multiplier = attack_runner.attack.movement_multiplier if attack_runner.busy() else 1.0
	super._physics_process(delta)
	_step_combat(delta, is_on_floor())

func _step_combat(delta: float, grounded: bool, aim: Vector2 = Vector2.ZERO, extra_attack: bool = false) -> void:
	health.evasive = dashing
	_attack_buffer = maxf(0.0, _attack_buffer - delta)
	if input_enabled and (Input.is_action_just_pressed("attack") or extra_attack):
		_attack_buffer = attack_buffer_time
	if input_enabled and not dashing and _knockback_remaining <= 0.0 and _attack_buffer > 0.0:
		blade.request(grounded, facing, aim)
		_attack_buffer = 0.0
	blade.step(delta, grounded, facing, aim)
	pigment.step(delta, dashing)

func _process(delta: float) -> void:
	var visual_facing: int = attack_runner.direction if attack_runner.busy() else facing
	visual.present(delta, visual_facing, velocity, is_on_floor(), dashing, wall_sliding, attack_runner, blade.definition, health.invulnerability_remaining, _defeated)
	camera.track(delta, facing, velocity, max_speed)

func configure_camera(bounds: Rect2i) -> void:
	camera.configure_bounds(bounds)

func equip_weapon(definition: WeaponDefinition) -> void:
	_attack_buffer = 0.0
	blade.equip(definition)
	pigment.configure(definition)

func _on_attack_hit(duration: float, _point: Vector2, damage: int) -> void:
	camera.kick(0.4 + damage * 0.22)
	hit_confirmed.emit(duration)

func _on_pigment_impact(point: Vector2, color: Color, damage: int) -> void:
	pigment_impact.emit(point, color, damage)
	if damage > 0:
		camera.kick(0.35)
		hit_confirmed.emit(0.035)

func lock_input(locked: bool) -> void:
	input_enabled = not locked
	if locked:
		blade.cancel()
		pigment.clear_transient()
		_attack_buffer = 0.0
		stop()
		health.evasive = false

func _on_damaged(hit: HitData) -> void:
	blade.cancel()
	pigment.stop_dash()
	_attack_buffer = 0.0
	camera.kick(1.0)
	apply_knockback(hit.impulse)
	hit_confirmed.emit(hit.hitstop)

func _on_died() -> void:
	if _defeated:
		return
	_defeated = true
	lock_input(true)
	defeated.emit()
