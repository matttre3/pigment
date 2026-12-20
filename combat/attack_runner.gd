class_name AttackRunner
extends Area2D

signal hit_confirmed(hitstop: float)

@onready var collider: CollisionShape2D = $CollisionShape2D

var attack: AttackDefinition
var elapsed: float = 0.0
var direction: int = 1
var _hit_targets: Array[Hurtbox] = []

func _ready() -> void:
	# Each instance owns its shape. Definitions are shared, runtime state is local.
	collider.shape = collider.shape.duplicate()

func begin(definition: AttackDefinition, facing: int) -> void:
	attack = definition
	elapsed = 0.0
	direction = facing
	_hit_targets.clear()
	position = Vector2(definition.hitbox_offset.x * facing, definition.hitbox_offset.y)
	var rectangle: RectangleShape2D = collider.shape as RectangleShape2D
	rectangle.size = definition.hitbox_size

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
	elapsed += delta
	if active():
		for area: Area2D in get_overlapping_areas():
			var target: Hurtbox = area as Hurtbox
			if target == null or _hit_targets.has(target):
				continue
			var hit := HitData.new(attack.damage, Vector2(attack.knockback.x * direction, attack.knockback.y), attack.hitstop, get_parent() as Node2D)
			if target.receive(hit):
				_hit_targets.append(target)
				hit_confirmed.emit(hit.hitstop)
	if elapsed >= attack.total_duration():
		cancel()
