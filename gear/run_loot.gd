class_name RunLoot
extends RefCounted

var items: Array[GearItem] = []
var dust: int = 0
var fragments: PigmentStock = PigmentStock.new()
var pending_cores := PackedStringArray()
var pending_memories := PackedStringArray()
var _collected_ids := PackedStringArray()

func collect(drop: LootDropData) -> bool:
	if drop == null or drop.uid.is_empty() or _collected_ids.has(drop.uid) or drop.dust < 0 or not fragments.can_add(drop.fragments):
		return false
	_collected_ids.append(drop.uid)
	if drop.item != null:
		items.append(drop.item)
	dust += drop.dust
	fragments.add(drop.fragments)
	return true

func has_collected(uid: String) -> bool:
	return _collected_ids.has(uid)

func summary() -> String:
	return "%d oggetti · %d polvere" % [items.size(), dust]

func discover_core(id: String) -> void:
	if not pending_cores.has(id):
		pending_cores.append(id)

func discover_memory(id: String) -> void:
	if not pending_memories.has(id):
		pending_memories.append(id)
