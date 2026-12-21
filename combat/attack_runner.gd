class_name AttackRunner
extends Area2D

signal hit_confirmed(hitstop: float, point: Vector2, damage: int)
signal active_started(definition: AttackDefinition)
signal target_hit(target: Hurtbox, hit: HitData)

@onready var collider: CollisionShape2D = $CollisionShape2D

var attack: AttackDefinition
var elapsed: float = 0.0
@export var planar: bool = false
var direction: int = 1
var direction_vector: Vector2 = Vector2.RIGHT
var _hit_targets: Array[Hurtbox] = []
var _rectangle: RectangleShape2D
var _circle := CircleShape2D.new()

func _ready() -> void:
	# Each instance owns its shape. Definitions are shared, runtime state is local.
	_rectangle = collider.shape.duplicate() as RectangleShape2D
	collider.shape = _rectangle

func begin(definition: AttackDefinition, facing: int, aim: Vector2 = Vector2.ZERO) -> void:
	attack = definition
	elapsed = 0.0
	direction = facing
	direction_vector = aim.normalized() if not aim.is_zero_approx() else Vector2(facing, 0)
	_hit_targets.clear()
	if planar and definition.radial_radius > 0.0:
		position = Vector2.ZERO
		rotation = 0.0
		_circle.radius = definition.radial_radius
		collider.shape = _circle
	else:
		if planar:
			position = direction_vector * definition.hitbox_offset.x
			rotation = direction_vector.angle()
		else:
			position = Vector2(definition.hitbox_offset.x * facing, definition.hitbox_offset.y)
		_rectangle.size = definition.hitbox_size
		collider.shape = _rectangle

func busy() -> bool:
	return attack != null

func active() -> bool:
	return busy() and elapsed >= attack.startup and elapsed < attack.startup + attack.active

func progress() -> float:
	return elapsed / attack.total_duration() if busy() else 0.0

func cancel() -> void:
	attack = null
	_hit_targets.clear()

func step(delta: float) -> void:
	if not busy():
		return
	var was_active: bool = active()
	elapsed += delta
	if active():
		if not was_active:
			active_started.emit(attack)
		for area: Area2D in get_overlapping_areas():
			var target: Hurtbox = area as Hurtbox
			if target == null or _hit_targets.has(target):
				continue
			var hit_point: Vector2 = target.hit_center()
			var origin: Vector2 = (get_parent() as Node2D).global_position + (Vector2.ZERO if planar else Vector2(0, attack.hitbox_offset.y))
			var obstruction := PhysicsRayQueryParameters2D.create(origin, hit_point, 1)
			if not get_world_2d().direct_space_state.intersect_ray(obstruction).is_empty():
				continue
			var impulse: Vector2 = direction_vector * absf(attack.knockback.x) if planar else Vector2(attack.knockback.x * direction, attack.knockback.y)
			if planar and attack.radial_radius > 0.0:
				impulse = (hit_point - origin).normalized() * absf(attack.knockback.x)
			var hit := HitData.new(attack.damage, impulse, attack.hitstop, get_parent() as Node2D)
			if target.receive(hit):
				_hit_targets.append(target)
				hit_confirmed.emit(hit.hitstop, hit_point, hit.damage)
				target_hit.emit(target, hit)
	if elapsed >= attack.total_duration():
		cancel()
