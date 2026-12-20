class_name GearAffixRoll
extends RefCounted

var id: String
var value: int

func _init(affix_id: String, rolled_value: int) -> void:
	id = affix_id
	value = rolled_value

func to_data() -> Dictionary:
	return {"id": id, "value": value}
