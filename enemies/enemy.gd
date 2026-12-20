class_name MemoryEnemy
extends CharacterBody2D

signal attack_telegraphed(point: Vector2)
signal projectile_fired(point: Vector2)

enum Kind { MELEE, RANGED, CHARGER }
enum State { PATROL, WINDUP, ATTACK, RECOVERY, STAGGER, DEAD }

@export var kind: Kind = Kind.MELEE
@export var walk_speed: float = 100.0
@export var notice_range: float = 435.0
@export var patrol_distance: float = 115.0
@export var melee_range: float = 75.0
@export var ranged_range: float = 335.0
@export var charge_speed: float = 520.0
@export var windup_time: float = 0.38
@export var recovery_time: float = 0.68
@export var melee_definition: AttackDefinition
@export var projectile_scene: PackedScene

@onready var health: HealthComponent = $Health
@onready var runner: AttackRunner = $AttackRunner
@onready var visual: EnemyVisual = $Visual
@onready var hurtbox: Hurtbox = $Hurtbox
var target: PigmentPlayer
var state: State = State.PATROL
var facing: int = -1
var _home_x: float
var _remaining: float = 0.0
var _aim: Vector2
var _death_time: float = 0.0

func _ready() -> void:
	_home_x = global_position.x
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_death_time += delta
		if _death_time > 0.35:
			queue_free()
		return
	_remaining -= delta
	velocity.y = minf(920.0, velocity.y + 1700.0 * delta)
	match state:
		State.PATROL:
			_patrol()
		State.WINDUP:
			velocity.x = 0.0
			if _remaining <= 0.0:
				if kind == Kind.RANGED:
					_fire()
					_recover()
				else:
					runner.begin(melee_definition, facing)
					state = State.ATTACK
		State.ATTACK:
			runner.step(delta)
			velocity.x = 0.0
			if kind == Kind.CHARGER and runner.active():
				# The charge commits to the telegraphed direction and stops at ledges/walls.
				if _safe_step(facing) and not is_on_wall():
					velocity.x = charge_speed * facing
				else:
					runner.cancel()
			if not runner.busy():
				_recover()
		State.RECOVERY:
			velocity.x = move_toward(velocity.x, 0.0, delta * 1200.0)
			if _remaining <= 0.0:
				state = State.PATROL
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, delta * 900.0)
			if _remaining <= 0.0:
				_recover()
	move_and_slide()

func _process(delta: float) -> void:
	visual.present(delta, state == State.PATROL and absf(velocity.x) > 5.0, state == State.WINDUP, state == State.RECOVERY, facing, health.current, health.maximum, health.invulnerability_remaining, _aim, windup_time, _remaining, runner, _death_time, melee_range, kind == Kind.CHARGER)

func _patrol() -> void:
	if is_instance_valid(target) and target.health.is_alive():
		var offset: Vector2 = target.global_position - global_position
		if absf(offset.x) < notice_range and absf(offset.y) < (135.0 if kind == Kind.RANGED else 65.0):
			facing = 1 if offset.x >= 0.0 else -1
			var reach: float = ranged_range if kind == Kind.RANGED else melee_range
			if absf(offset.x) <= reach and _can_see_target():
				_begin_windup()
				return
			_walk(facing)
			return
	if absf(global_position.x - _home_x) > patrol_distance:
		facing = -1 if global_position.x > _home_x else 1
	if not _safe_step(facing) or is_on_wall():
		facing *= -1
	_walk(facing)

func _walk(direction: int) -> void:
	velocity.x = walk_speed * direction if _safe_step(direction) else 0.0

func _safe_step(direction: int) -> bool:
	if not is_on_floor():
		return false
	var ahead: Vector2 = global_position + Vector2(direction * 24, -4)
	var query := PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 40), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _can_see_target() -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -30), target.global_position + Vector2(0, -28), 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _begin_windup() -> void:
	state = State.WINDUP
	_remaining = windup_time
	velocity.x = 0.0
	_aim = (target.global_position + Vector2(0, -28) - (global_position + Vector2(facing * 22, -32))).normalized()
	if _aim.is_zero_approx():
		_aim = Vector2(facing, 0)
	attack_telegraphed.emit(global_position)

func _fire() -> void:
	if projectile_scene == null:
		return
	var projectile: InkProjectile = projectile_scene.instantiate() as InkProjectile
	projectile.direction = _aim
	projectile.source = self
	projectile.position = position + Vector2(facing * 22, -32)
	get_parent().add_child(projectile)
	projectile_fired.emit(projectile.global_position)

func _recover() -> void:
	state = State.RECOVERY
	_remaining = recovery_time

func _on_damaged(hit: HitData) -> void:
	runner.cancel()
	state = State.STAGGER
	_remaining = 0.19
	velocity = hit.impulse

func _on_died() -> void:
	runner.cancel()
	state = State.DEAD
	remove_from_group("enemies")
	hurtbox.set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
