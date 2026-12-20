class_name ExpeditionGraph
extends RefCounted

class Room:
	extends RefCounted
	var definition: ExpeditionRoomDefinition
	var next_ids: PackedInt32Array = []

	func _init(template: ExpeditionRoomDefinition) -> void:
		definition = template

var seed: int
var rooms: Array[Room] = []
var boss_id: int = -1

func _init(value: int) -> void:
	seed = value

func add_room(definition: ExpeditionRoomDefinition) -> int:
	rooms.append(Room.new(definition))
	return rooms.size() - 1

func connect_rooms(from_id: int, to_id: int) -> void:
	rooms[from_id].next_ids.append(to_id)

func signature() -> String:
	var entries := PackedStringArray()
	for i: int in range(rooms.size()):
		entries.append("%d:%s:%s" % [i, rooms[i].definition.id, str(rooms[i].next_ids)])
	return "|".join(entries)

func is_valid() -> bool:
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
