class_name LootDropData
extends RefCounted

var uid: String
var item: GearItem
var dust: int
var fragments: PigmentStock = PigmentStock.new()

func _init(drop_id: String, rolled_item: GearItem, material_count: int) -> void:
	uid = drop_id
	item = rolled_item
	dust = material_count
