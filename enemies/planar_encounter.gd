class_name PlanarEncounter
extends RefCounted
## Shared navigation and attack concurrency for one loaded chamber.

const MAX_COMMITTED: int = 2
const SPACING: float = 82.0

var navigation: PlanarNavigation
var enemies: Array[MemoryEnemy] = []

func _init(level: PrototypeLevel) -> void:
	var cells: Array[Vector2i] = []
	cells.assign(level.get_node("Floor").get("footprint"))
	navigation = PlanarNavigation.new(level.bounds, cells, level.terrain_rectangles())
	for child: Node in level.get_children():
		var enemy: MemoryEnemy = child as MemoryEnemy
		if enemy != null:
			enemies.append(enemy)

func can_commit(requester: MemoryEnemy) -> bool:
	var committed: int = 0
	for enemy: MemoryEnemy in enemies:
		if not is_instance_valid(enemy) or enemy == requester:
			continue
		if enemy.state != MemoryEnemy.State.WINDUP and enemy.state != MemoryEnemy.State.ATTACK:
			continue
		committed += 1
		if requester.kind == MemoryEnemy.Kind.CHARGER and enemy.kind == MemoryEnemy.Kind.CHARGER:
			return false
	return committed < MAX_COMMITTED

func separation(requester: MemoryEnemy) -> Vector2:
	var force := Vector2.ZERO
	for enemy: MemoryEnemy in enemies:
		if not is_instance_valid(enemy) or enemy == requester or not enemy.health.is_alive() or not enemy.is_awake():
			continue
		var offset: Vector2 = requester.position - enemy.position
		var distance: float = offset.length()
		if distance > 0.1 and distance < SPACING:
			force += offset.normalized() * (1.0 - distance / SPACING)
	return force.limit_length(1.0)
