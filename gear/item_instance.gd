class_name GearItem
extends RefCounted

enum Rarity { COMMON, UNCOMMON, RARE }

var uid: String
var definition_id: String
var rarity: Rarity = Rarity.COMMON
var item_level: int = 1
var upgrade_level: int = 0
var infusion_id: String = ""
var affixes: Array[GearAffixRoll] = []

func _init(instance_id: String, archetype_id: String) -> void:
	uid = instance_id
	definition_id = archetype_id

func to_data() -> Dictionary:
	var rolls: Array[Dictionary] = []
	for affix: GearAffixRoll in affixes:
		rolls.append(affix.to_data())
	return {
		"uid": uid,
		"definition_id": definition_id,
		"rarity": int(rarity),
		"item_level": item_level,
		"upgrade_level": upgrade_level,
		"infusion_id": infusion_id,
		"affixes": rolls
	}
