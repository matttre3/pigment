class_name SpatialExpeditionGenerator
extends RefCounted
## Places authored multi-cell rooms through compatible perimeter sockets.
const VERSION: int = 1
const MAX_ATTEMPTS: int = 48

class Placement:
	var from_id: int
	var from_socket: int
	var definition: ExpeditionRoomDefinition
	var socket: int
	var origin: Vector2i

static func generate(catalog: ExpeditionCatalog, seed_value: int) -> ExpeditionGraph:
	for attempt: int in range(MAX_ATTEMPTS):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value ^ (attempt * 73856093)
		var graph: ExpeditionGraph = _build(catalog, seed_value, rng)
		if graph != null and graph.is_valid():
			return graph
	return null

static func _build(catalog: ExpeditionCatalog, seed_value: int, rng: RandomNumberGenerator) -> ExpeditionGraph:
	var graph := ExpeditionGraph.new(seed_value)
	graph.spatial = true
	graph.layout_version = VERSION
	graph.main_path.append(graph.add_room(catalog.entry))
	var pools: Array = [catalog.encounter_rooms, catalog.traversal_rooms, catalog.encounter_rooms, catalog.traversal_rooms]
	if rng.randi_range(0, 1) == 1:
		pools.append(catalog.encounter_rooms)
	pools.append([catalog.refuge])
	pools.append([catalog.boss])
	var vertical: bool = false
	for i: int in range(pools.size()):
		var previous: int = graph.main_path[-1]
		var options: Array[ExpeditionRoomDefinition] = []
		options.assign(pools[i])
		var candidates: Array[Placement] = _placements(graph, previous, options)
		if candidates.is_empty():
			return null
		if not vertical and i >= 1:
			var vertical_candidates: Array[Placement] = []
			for candidate: Placement in candidates:
				var side: int = graph.rooms[previous].definition.connectors[candidate.from_socket].z
				if ExpeditionRoomDefinition.DIRECTIONS[side].y != 0:
					vertical_candidates.append(candidate)
			if not vertical_candidates.is_empty():
				candidates = vertical_candidates
		var chosen: Placement = candidates[rng.randi_range(0, candidates.size() - 1)]
		var direction: Vector2i = ExpeditionRoomDefinition.DIRECTIONS[graph.rooms[previous].definition.connectors[chosen.from_socket].z]
		vertical = vertical or direction.y != 0
		var id: int = _place(graph, chosen)
		graph.main_path.append(id)
	graph.boss_id = graph.main_path[-1]
	if not vertical:
		return null
	# Guarantee one optional reward room; extra detours can contain traversal or combat.
	var optional: Array[Placement] = _branch_placements(graph, catalog.treasure_rooms)
	if optional.is_empty():
		return null
	_place(graph, optional[rng.randi_range(0, optional.size() - 1)])
	var extra: Array[ExpeditionRoomDefinition] = catalog.traversal_rooms.duplicate()
	extra.append_array(catalog.encounter_rooms)
	for i: int in range(rng.randi_range(0, 2)):
		var choices: Array[Placement] = _branch_placements(graph, extra)
		if choices.is_empty():
			break
		_place(graph, choices[rng.randi_range(0, choices.size() - 1)])
	_connect_adjacent(graph, rng)
	return graph

static func _placements(graph: ExpeditionGraph, from_id: int, pool: Array[ExpeditionRoomDefinition]) -> Array[Placement]:
	var candidates: Array[Placement] = []
	var unused: Array[Placement] = []
	var room: ExpeditionGraph.Room = graph.rooms[from_id]
	for index: int in range(room.next_ids.size()):
		if room.next_ids[index] >= 0:
			continue
		var source: Vector3i = room.definition.connectors[index]
		var direction: Vector2i = ExpeditionRoomDefinition.DIRECTIONS[source.z]
		var target_cell: Vector2i = room.origin + Vector2i(source.x, source.y) + direction
		if graph.occupied.has(target_cell):
			continue
		for definition: ExpeditionRoomDefinition in pool:
			for socket_index: int in range(definition.connectors.size()):
				var socket: Vector3i = definition.connectors[socket_index]
				if ExpeditionRoomDefinition.DIRECTIONS[socket.z] != -direction:
					continue
				var origin: Vector2i = target_cell - Vector2i(socket.x, socket.y)
				if not graph.can_place(definition, origin):
					continue
				var candidate := Placement.new()
				candidate.from_id = from_id
				candidate.from_socket = index
				candidate.definition = definition
				candidate.socket = socket_index
				candidate.origin = origin
				candidates.append(candidate)
				var repeated: bool = false
				for other: ExpeditionGraph.Room in graph.rooms:
					if other.definition == definition:
						repeated = true
						break
				if not repeated:
					unused.append(candidate)
	return unused if not unused.is_empty() else candidates

static func _branch_placements(graph: ExpeditionGraph, pool: Array[ExpeditionRoomDefinition]) -> Array[Placement]:
	var candidates: Array[Placement] = []
	for id: int in range(1, graph.rooms.size()):
		var kind: ExpeditionRoomDefinition.Kind = graph.rooms[id].definition.kind
		if kind == ExpeditionRoomDefinition.Kind.BOSS or kind == ExpeditionRoomDefinition.Kind.REFUGE or kind == ExpeditionRoomDefinition.Kind.TREASURE:
			continue
		candidates.append_array(_placements(graph, id, pool))
	return candidates

static func _place(graph: ExpeditionGraph, placement: Placement) -> int:
	var id: int = graph.add_room(placement.definition, placement.origin, graph.rooms[placement.from_id].depth + 1)
	graph.connect_spatial(placement.from_id, placement.from_socket, id, placement.socket)
	return id

static func _connect_adjacent(graph: ExpeditionGraph, rng: RandomNumberGenerator) -> void:
	for id: int in range(graph.rooms.size()):
		var room: ExpeditionGraph.Room = graph.rooms[id]
		if id == graph.boss_id:
			continue
		for socket_id: int in range(room.next_ids.size()):
			if room.next_ids[socket_id] >= 0:
				continue
			var socket: Vector3i = room.definition.connectors[socket_id]
			var adjacent: Vector2i = room.origin + Vector2i(socket.x, socket.y) + ExpeditionRoomDefinition.DIRECTIONS[socket.z]
			var other_id: int = graph.occupied.get(adjacent, -1)
			if other_id <= id or other_id == graph.boss_id or room.next_ids.has(other_id):
				continue
			var other: ExpeditionGraph.Room = graph.rooms[other_id]
			for other_socket: int in range(other.next_ids.size()):
				if other.next_ids[other_socket] == -1 and rng.randf() < 0.65 and graph.connect_spatial(id,socket_id,other_id,other_socket):
					break
