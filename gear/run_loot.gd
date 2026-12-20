class_name RunLoot
extends RefCounted

var items: Array[GearItem] = []
var dust: int = 0
var _collected_ids := PackedStringArray()

func collect(drop: LootDropData) -> bool:
	if drop == null or drop.uid.is_empty() or _collected_ids.has(drop.uid) or drop.dust < 0:
		return false
	_collected_ids.append(drop.uid)
	if drop.item != null:
		items.append(drop.item)
	dust += drop.dust
	return true

func summary() -> String:
	return "%d oggetti · %d polvere" % [items.size(), dust]
