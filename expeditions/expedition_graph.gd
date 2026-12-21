class_name ExpeditionGraph
extends RefCounted

class Room:
	extends RefCounted
	var definition: ExpeditionRoomDefinition
	var next_ids: PackedInt32Array = []
	var return_sockets: PackedInt32Array = []
	var origin: Vector2i
	var depth: int

	func _init(template: ExpeditionRoomDefinition, grid_origin: Vector2i = Vector2i.ZERO, route_depth: int = 0) -> void:
		definition = template
		origin = grid_origin
		depth = route_depth
		if not template.footprint.is_empty():
			next_ids.resize(template.connectors.size())
			next_ids.fill(-1)
			return_sockets.resize(template.connectors.size())
			return_sockets.fill(-1)

var seed: int
var rooms: Array[Room] = []
var boss_id: int = -1
var spatial: bool = false
var chambers: bool = false
var layout_version: int = 0
var main_path: PackedInt32Array = []
var occupied: Dictionary[Vector2i, int] = {}

func _init(value: int) -> void:
	seed = value

func add_room(definition: ExpeditionRoomDefinition, origin: Vector2i = Vector2i.ZERO, depth: int = 0) -> int:
	var id: int = rooms.size()
	rooms.append(Room.new(definition, origin, depth))
	if spatial:
		for cell: Vector2i in definition.footprint:
			occupied[origin + cell] = id
	return id

func can_place(definition: ExpeditionRoomDefinition, origin: Vector2i) -> bool:
	for cell: Vector2i in definition.footprint:
		if occupied.has(origin + cell):
			return false
	return true

func connect_spatial(from_id: int, from_socket: int, to_id: int, to_socket: int) -> bool:
	if from_id == to_id:
		return false
	var first: Room = rooms[from_id]
	var second: Room = rooms[to_id]
	if first.next_ids[from_socket] >= 0 or second.next_ids[to_socket] >= 0 or first.next_ids.has(to_id):
		return false
	var a: Vector3i = first.definition.connectors[from_socket]
	var b: Vector3i = second.definition.connectors[to_socket]
	if ExpeditionRoomDefinition.DIRECTIONS[a.z] != -ExpeditionRoomDefinition.DIRECTIONS[b.z]:
		return false
	if first.origin + Vector2i(a.x, a.y) + ExpeditionRoomDefinition.DIRECTIONS[a.z] != second.origin + Vector2i(b.x, b.y):
		return false
	first.next_ids[from_socket] = to_id
	first.return_sockets[from_socket] = to_socket
	second.next_ids[to_socket] = from_id
	second.return_sockets[to_socket] = from_socket
	return true

func route_to(from_id: int, to_id: int) -> int:
	return rooms[from_id].next_ids.find(to_id)

func connect_rooms(from_id: int, to_id: int) -> void:
	rooms[from_id].next_ids.append(to_id)

func signature() -> String:
	var entries := PackedStringArray()
	for i: int in range(rooms.size()):
		if spatial:
			entries.append("%d:%s:%s:%s:%s" % [i, rooms[i].definition.id, str(rooms[i].origin), str(rooms[i].next_ids), str(rooms[i].return_sockets)])
		else:
			entries.append("%d:%s:%s" % [i, rooms[i].definition.id, str(rooms[i].next_ids)])
	return ("c%d|" % layout_version if chambers else ("v%d|" % layout_version if spatial else "")) + "|".join(entries)

func is_valid() -> bool:
	if chambers:
		return _valid_chambers()
	if spatial:
		return _valid_spatial()
	if rooms.size() < 5 or boss_id != rooms.size() - 1:
		return false
	if rooms[0].definition.kind != ExpeditionRoomDefinition.Kind.ENTRY or rooms[boss_id].definition.kind != ExpeditionRoomDefinition.Kind.BOSS:
		return false
	var reachable := PackedInt32Array([0])
	var refuge_count: int = 0
	for i: int in range(rooms.size()):
		var room: Room = rooms[i]
		if not reachable.has(i):
			return false
		if room.definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
			refuge_count += 1
		if i != boss_id and room.next_ids.is_empty():
			return false
		if not room.definition.validates(room.next_ids.size()):
			return false
		var connections := PackedInt32Array()
		for destination: int in room.next_ids:
			# Forward links guarantee acyclicity and one terminal boss.
			if destination <= i or destination >= rooms.size() or connections.has(destination):
				return false
			connections.append(destination)
			if not reachable.has(destination):
				reachable.append(destination)
	return refuge_count == 1 and rooms[boss_id].next_ids.is_empty()

func _valid_spatial() -> bool:
	if rooms.size() < 7 or main_path.size() < 6 or boss_id < 0 or boss_id >= rooms.size() or main_path[0] != 0 or main_path[-1] != boss_id:
		return false
	if rooms[0].definition.kind != ExpeditionRoomDefinition.Kind.ENTRY or rooms[boss_id].definition.kind != ExpeditionRoomDefinition.Kind.BOSS:
		return false
	var actual: Dictionary[Vector2i, int] = {}
	var seen_main := PackedInt32Array()
	var refuge_count: int = 0
	var bosses: int = 0
	var has_vertical: bool = false
	var has_optional: bool = false
	for i: int in range(rooms.size()):
		var room: Room = rooms[i]
		if not room.definition.grid_valid() or room.next_ids.size() != room.definition.connectors.size() or room.return_sockets.size() != room.next_ids.size():
			return false
		if room.definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
			refuge_count += 1
		elif room.definition.kind == ExpeditionRoomDefinition.Kind.BOSS:
			bosses += 1
		elif room.definition.kind == ExpeditionRoomDefinition.Kind.TREASURE and not main_path.has(i):
			has_optional = true
		for cell: Vector2i in room.definition.footprint:
			var position: Vector2i = room.origin + cell
			if actual.has(position) or occupied.get(position, -1) != i:
				return false
			actual[position] = i
		var linked := PackedInt32Array()
		for j: int in range(room.next_ids.size()):
			var neighbor: int = room.next_ids[j]
			var reciprocal: int = room.return_sockets[j]
			if neighbor < 0:
				if reciprocal != -1:
					return false
				continue
			if neighbor >= rooms.size() or neighbor == i or linked.has(neighbor):
				return false
			var other: Room = rooms[neighbor]
			if reciprocal < 0 or reciprocal >= other.next_ids.size() or other.next_ids[reciprocal] != i or other.return_sockets[reciprocal] != j:
				return false
			var a: Vector3i = room.definition.connectors[j]
			var b: Vector3i = other.definition.connectors[reciprocal]
			var direction: Vector2i = ExpeditionRoomDefinition.DIRECTIONS[a.z]
			if direction != -ExpeditionRoomDefinition.DIRECTIONS[b.z] or room.origin + Vector2i(a.x,a.y) + direction != other.origin + Vector2i(b.x,b.y):
				return false
			has_vertical = has_vertical or (direction.y != 0)
			linked.append(neighbor)
		if linked.is_empty():
			return false
		if room.definition.kind == ExpeditionRoomDefinition.Kind.BOSS and linked.size() != 1:
			return false
	if occupied.size() != actual.size() or refuge_count != 1 or bosses != 1 or not has_optional or not has_vertical:
		return false
	for i: int in range(main_path.size()):
		var id: int = main_path[i]
		if id < 0 or id >= rooms.size() or seen_main.has(id) or (i > 0 and not rooms[main_path[i-1]].next_ids.has(id)):
			return false
		seen_main.append(id)
	if rooms[main_path[-2]].definition.kind != ExpeditionRoomDefinition.Kind.REFUGE:
		return false
	var reachable: Array[int] = [0]
	var cursor: int = 0
	while cursor < reachable.size():
		for neighbor: int in rooms[reachable[cursor]].next_ids:
			if neighbor >= 0 and not reachable.has(neighbor):
				reachable.append(neighbor)
		cursor += 1
	return reachable.size() == rooms.size()

func _valid_chambers() -> bool:
	const STAGES: Array[int] = [1, 1, 2, 1, 3, 1, 1]
	const EXITS: Array[int] = [1, 2, 1, 3, 1, 1, 0]
	if spatial or rooms.size() != 10 or boss_id != rooms.size() - 1:
		return false
	if rooms[0].definition.kind != ExpeditionRoomDefinition.Kind.COMBAT or rooms[boss_id].definition.kind != ExpeditionRoomDefinition.Kind.BOSS:
		return false
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var reachable := PackedInt32Array([0])
	for i: int in range(rooms.size()):
		var room: Room = rooms[i]
		var depth: int = room.depth
		if depth < 0 or depth >= STAGES.size() or not reachable.has(i) or not room.definition.chamber_valid() or room.next_ids.size() != EXITS[depth] or room.next_ids.size() != room.definition.chamber_exits:
			return false
		counts[depth] += 1
		var kind: ExpeditionRoomDefinition.Kind = room.definition.kind
		match depth:
			0, 1, 3:
				if kind != ExpeditionRoomDefinition.Kind.COMBAT:
					return false
			2, 4:
				if kind != ExpeditionRoomDefinition.Kind.COMBAT and kind != ExpeditionRoomDefinition.Kind.TREASURE:
					return false
			5:
				if kind != ExpeditionRoomDefinition.Kind.REFUGE:
					return false
			6:
				if i != boss_id or kind != ExpeditionRoomDefinition.Kind.BOSS:
					return false
		var seen := PackedInt32Array()
		var reward_labels := PackedStringArray()
		for destination: int in room.next_ids:
			if destination <= i or destination >= rooms.size() or seen.has(destination) or rooms[destination].depth != depth + 1:
				return false
			seen.append(destination)
			if not reachable.has(destination):
				reachable.append(destination)
			if depth == 1 or depth == 3:
				var next: ExpeditionRoomDefinition = rooms[destination].definition
				var label: String = next.chamber_reward_label if next.kind == ExpeditionRoomDefinition.Kind.TREASURE else "Equipaggiamento"
				if reward_labels.has(label):
					return false
				reward_labels.append(label)
		if (depth == 1 or depth == 3) and not reward_labels.has("Equipaggiamento"):
			return false
	return counts == STAGES and reachable.size() == rooms.size()
