class_name ExpeditionCatalog
extends Resource

@export var entry: ExpeditionRoomDefinition
@export var opening_rooms: Array[ExpeditionRoomDefinition] = []
@export var traversal_rooms: Array[ExpeditionRoomDefinition] = []
@export var encounter_rooms: Array[ExpeditionRoomDefinition] = []
@export var refuge: ExpeditionRoomDefinition
@export var boss: ExpeditionRoomDefinition

func is_valid() -> bool:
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
