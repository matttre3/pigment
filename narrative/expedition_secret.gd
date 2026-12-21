class_name ExpeditionSecret
extends RefCounted
## A single optional narrative discovery reserved for this expedition.
## Empty memory_id identifies a repeatable echo, never an authentic memory.
var room_id: int = -1
var memory_id: String = ""
var discovered: bool = false

static func select(graph: ExpeditionGraph, catalog: MemoryCatalog, ledger: MemoryLedger) -> ExpeditionSecret:
	if not graph.chambers or catalog == null or not catalog.is_valid() or ledger == null:
		return null
	var slots: Array[int] = []
	for id: int in range(graph.rooms.size()):
		var room: ExpeditionGraph.Room = graph.rooms[id]
		if not room.definition.has_secret_anchor() or room.definition.kind == ExpeditionRoomDefinition.Kind.BOSS:
			continue
		# Every compact route crosses exactly one room at each depth. A unique
		# room at that depth guarantees the secret is reachable on every branch.
		var count: int = 0
		for other: ExpeditionGraph.Room in graph.rooms:
			if other.depth == room.depth:
				count += 1
		if count == 1:
			slots.append(id)
	if slots.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = graph.seed ^ 0x4d454d4f
	var candidates: Array[MemoryDefinition] = []
	for definition: MemoryDefinition in catalog.definitions:
		if ledger.state(definition.id) == MemoryLedger.State.UNKNOWN and not _compatible_slots(graph, slots, definition).is_empty():
			candidates.append(definition)
	var secret := ExpeditionSecret.new()
	if candidates.is_empty():
		secret.room_id = slots[rng.randi_range(0, slots.size() - 1)]
	else:
		var chosen: MemoryDefinition = candidates[rng.randi_range(0, candidates.size() - 1)]
		var compatible: Array[int] = _compatible_slots(graph, slots, chosen)
		secret.memory_id = chosen.id
		secret.room_id = compatible[rng.randi_range(0, compatible.size() - 1)]
	return secret

static func _compatible_slots(graph: ExpeditionGraph, slots: Array[int], definition: MemoryDefinition) -> Array[int]:
	var compatible: Array[int] = []
	for id: int in slots:
		if definition.secret_room_ids.is_empty() or definition.secret_room_ids.has(graph.rooms[id].definition.id):
			compatible.append(id)
	return compatible
