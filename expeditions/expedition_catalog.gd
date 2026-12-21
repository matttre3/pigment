class_name ExpeditionCatalog
extends Resource

@export var spatial: bool = false
@export var chambers: bool = false
@export var treasure_rooms: Array[ExpeditionRoomDefinition] = []
@export var entry: ExpeditionRoomDefinition
@export var opening_rooms: Array[ExpeditionRoomDefinition] = []
@export var traversal_rooms: Array[ExpeditionRoomDefinition] = []
@export var encounter_rooms: Array[ExpeditionRoomDefinition] = []
@export var refuge: ExpeditionRoomDefinition
@export var boss: ExpeditionRoomDefinition

func is_valid() -> bool:
	if chambers:
		if spatial or entry == null or entry.kind != ExpeditionRoomDefinition.Kind.COMBAT or refuge == null or refuge.kind != ExpeditionRoomDefinition.Kind.REFUGE or boss == null or boss.kind != ExpeditionRoomDefinition.Kind.BOSS:
			return false
		if not _valid_pool(encounter_rooms, ExpeditionRoomDefinition.Kind.COMBAT) or not _valid_pool(opening_rooms, ExpeditionRoomDefinition.Kind.COMBAT) or not _valid_pool(treasure_rooms, ExpeditionRoomDefinition.Kind.TREASURE):
			return false
		var ids := PackedStringArray()
		for definition: ExpeditionRoomDefinition in definitions():
			if definition == null or ids.has(definition.id) or not definition.chamber_valid():
				return false
			ids.append(definition.id)
		var has_two: bool = false
		var has_three: bool = false
		for definition: ExpeditionRoomDefinition in opening_rooms:
			if definition.chamber_exits == 2:
				has_two = true
			elif definition.chamber_exits == 3:
				has_three = true
			else:
				return false
		for definition: ExpeditionRoomDefinition in encounter_rooms:
			if definition.chamber_exits != 1:
				return false
		var rewards := PackedStringArray()
		for definition: ExpeditionRoomDefinition in treasure_rooms:
			if rewards.has(definition.chamber_reward_label):
				return false
			rewards.append(definition.chamber_reward_label)
		return entry.chamber_exits == 1 and entry.has_secret_anchor() and has_two and has_three and rewards.size() >= 2 and encounter_rooms.size() >= 2

	if spatial:
		if entry == null or entry.kind != ExpeditionRoomDefinition.Kind.ENTRY or refuge == null or refuge.kind != ExpeditionRoomDefinition.Kind.REFUGE or boss == null or boss.kind != ExpeditionRoomDefinition.Kind.BOSS:
			return false
		if not _valid_pool(encounter_rooms, ExpeditionRoomDefinition.Kind.COMBAT) or not _valid_pool(traversal_rooms, ExpeditionRoomDefinition.Kind.TRAVERSAL) or not _valid_pool(treasure_rooms, ExpeditionRoomDefinition.Kind.TREASURE):
			return false
		var ids: PackedStringArray = []
		for room: ExpeditionRoomDefinition in definitions():
			if room == null or room.id.is_empty() or room.display_name.is_empty() or room.scene == null or ids.has(room.id) or not room.grid_valid():
				return false
			ids.append(room.id)
		return true
	return (
		entry != null and entry.kind == ExpeditionRoomDefinition.Kind.ENTRY
		and refuge != null and refuge.kind == ExpeditionRoomDefinition.Kind.REFUGE
		and boss != null and boss.kind == ExpeditionRoomDefinition.Kind.BOSS
		and _valid_pool(opening_rooms, ExpeditionRoomDefinition.Kind.COMBAT)
		and _valid_pool(traversal_rooms, ExpeditionRoomDefinition.Kind.TRAVERSAL)
		and _valid_pool(encounter_rooms, ExpeditionRoomDefinition.Kind.COMBAT)
	)

func _valid_pool(rooms: Array[ExpeditionRoomDefinition], kind: ExpeditionRoomDefinition.Kind) -> bool:
	if rooms.is_empty():
		return false
	for definition: ExpeditionRoomDefinition in rooms:
		if definition == null or definition.kind != kind:
			return false
	return true

func definitions() -> Array[ExpeditionRoomDefinition]:
	var rooms: Array[ExpeditionRoomDefinition] = [entry, refuge, boss]
	rooms.append_array(encounter_rooms)
	if chambers:
		rooms.append_array(opening_rooms)
	rooms.append_array(traversal_rooms)
	rooms.append_array(treasure_rooms)
	return rooms
