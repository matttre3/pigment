class_name ExpeditionRoomDefinition
extends Resource

enum Kind { ENTRY, COMBAT, TRAVERSAL, REFUGE, BOSS }

@export var id: String
@export var display_name: String
@export var kind: Kind = Kind.COMBAT
@export var scene: PackedScene

func is_combat() -> bool:
	return kind == Kind.COMBAT or kind == Kind.BOSS

func validates(route_count: int) -> bool:
	if id.is_empty() or display_name.is_empty() or scene == null:
		return false
	var instance: Node = scene.instantiate()
	var room: PrototypeLevel = instance as PrototypeLevel
	var requires_extraction: bool = kind == Kind.REFUGE or kind == Kind.BOSS
	var valid: bool = room != null and room.validate_room_contract(route_count, requires_extraction, is_combat())
	instance.free()
	return valid
