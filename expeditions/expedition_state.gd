class_name ExpeditionState
extends RefCounted

enum Status { ACTIVE, EXTRACTED, FAILED }

const REFUGE_HEAL: int = 2

var graph: ExpeditionGraph
var run_id: String
var incarnation_id: String
var status: Status = Status.ACTIVE
var current_id: int = 0
var arrival_socket: int = -1
var pending_drops: Dictionary[int, Dictionary] = {}
var refuge_healed: bool = false
var maximum_health: int
var health: int
var visited_ids: PackedInt32Array = PackedInt32Array([0])
var cleared_ids: PackedInt32Array = []
var loot: RunLoot = RunLoot.new()
var secret: ExpeditionSecret
var carried_memory_id: String:
	get:
		return secret.memory_id if secret != null and secret.discovered else ""

func discover_secret() -> bool:
	if secret == null or secret.discovered or current_id != secret.room_id or not can_leave():
		return false
	secret.discovered = true
	return true

func _init(layout: ExpeditionGraph, max_health: int, body_id: String = "") -> void:
	graph = layout
	maximum_health = max_health
	health = max_health
	run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	incarnation_id = body_id if not body_id.is_empty() else Crypto.new().generate_random_bytes(16).hex_encode()

func current_room() -> ExpeditionGraph.Room:
	return graph.rooms[current_id]

func record_health(value: int) -> void:
	if status == Status.ACTIVE:
		health = clampi(value, 0, maximum_health)

func mark_cleared() -> bool:
	if status != Status.ACTIVE or not current_room().definition.is_combat() or cleared_ids.has(current_id):
		return false
	cleared_ids.append(current_id)
	return true

func can_leave() -> bool:
	return status == Status.ACTIVE and health > 0 and (not current_room().definition.is_combat() or cleared_ids.has(current_id))

func can_extract() -> bool:
	var kind: ExpeditionRoomDefinition.Kind = current_room().definition.kind
	return can_leave() and (kind == ExpeditionRoomDefinition.Kind.REFUGE or kind == ExpeditionRoomDefinition.Kind.BOSS)

func advance(route_index: int) -> bool:
	if not can_leave():
		return false
	var routes: PackedInt32Array = current_room().next_ids
	if route_index < 0 or route_index >= routes.size() or routes[route_index] < 0:
		return false
	arrival_socket = current_room().return_sockets[route_index] if graph.spatial else -1
	current_id = routes[route_index]
	if not visited_ids.has(current_id):
		visited_ids.append(current_id)
	if current_room().definition.kind == ExpeditionRoomDefinition.Kind.REFUGE and not refuge_healed:
		health = mini(maximum_health, health + REFUGE_HEAL)
		refuge_healed = true
	return true

func remember_drop(data: LootDropData, point: Vector2) -> void:
	if not pending_drops.has(current_id):
		pending_drops[current_id] = {}
	pending_drops[current_id][data.uid] = {"data": data, "position": point}

func forget_drop(uid: String) -> void:
	if pending_drops.has(current_id):
		pending_drops[current_id].erase(uid)

func current_drops() -> Array:
	return pending_drops.get(current_id, {}).values()

func preview_result(extracted: bool) -> ExpeditionResult:
	if status != Status.ACTIVE or (extracted and not can_extract()):
		return null
	var result := ExpeditionResult.new()
	result.run_id = run_id
	result.incarnation_id = incarnation_id
	result.seed = graph.seed
	result.extracted = extracted
	result.boss_defeated = cleared_ids.has(graph.boss_id)
	result.rooms_visited = visited_ids.size()
	result.encounters_cleared = cleared_ids.size()
	result.health_remaining = health
	result.loot_items = loot.items.size()
	result.dust = loot.dust
	result.crimson_fragments = loot.fragments.crimson
	result.azure_fragments = loot.fragments.azure
	result.pending_cores = loot.pending_cores.duplicate()
	result.pending_memories = loot.pending_memories.duplicate()
	if not carried_memory_id.is_empty() and not result.pending_memories.has(carried_memory_id):
		result.pending_memories.append(carried_memory_id)
	return result

func finish(extracted: bool) -> ExpeditionResult:
	var result: ExpeditionResult = preview_result(extracted)
	if result != null:
		status = Status.EXTRACTED if extracted else Status.FAILED
	return result
