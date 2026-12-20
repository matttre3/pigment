class_name LootRoller
extends RefCounted
## Local RNG keyed by room and enemy slot, independent of graph RNG or kill order.

static func roll(catalog: GearCatalog, seed_value: int, run_id: String, room_id: int, enemy_slot: int, depth: int, boss: bool, blue_available: bool = false) -> LootDropData:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ ((room_id + 1) * 73856093) ^ ((enemy_slot + 1) * 19349663)
	var uid: String = "%s:%d:%d" % [run_id, room_id, enemy_slot]
	var item: GearItem
	var has_item: bool = boss or enemy_slot == 0 or rng.randi_range(1, 100) <= 48
	if has_item and not catalog.definitions.is_empty():
		var definition: GearDefinition = _weighted_item(catalog.definitions, rng)
		item = GearItem.new(uid, definition.id)
		item.item_level = maxi(1, depth)
		var rarity_roll: int = rng.randi_range(1, 100)
		if rarity_roll <= (38 if boss else 12):
			item.rarity = GearItem.Rarity.RARE
		elif rarity_roll <= (82 if boss else 42):
			item.rarity = GearItem.Rarity.UNCOMMON
		var available: Array[GearAffixDefinition] = catalog.affix_definitions.duplicate()
		for i: int in range(int(item.rarity)):
			if available.is_empty():
				item = null
				break
			var affix: GearAffixDefinition = _weighted_affix(available, rng)
			item.affixes.append(GearAffixRoll.new(affix.id, rng.randi_range(affix.minimum, affix.maximum)))
			available.erase(affix)
	var drop := LootDropData.new(uid, item, 4 if boss else 1)
	drop.fragments.crimson = 4 if boss else (1 if enemy_slot == 0 else 0)
	drop.fragments.azure = (2 if boss else (1 if enemy_slot == 0 else 0)) if blue_available else 0
	return drop

static func _weighted_item(options: Array[GearDefinition], rng: RandomNumberGenerator) -> GearDefinition:
	var weights := PackedFloat32Array()
	for definition: GearDefinition in options:
		weights.append(maxi(1, definition.weight))
	return options[rng.rand_weighted(weights)]

static func _weighted_affix(options: Array[GearAffixDefinition], rng: RandomNumberGenerator) -> GearAffixDefinition:
	var weights := PackedFloat32Array()
	for definition: GearAffixDefinition in options:
		weights.append(maxi(1, definition.weight))
	return options[rng.rand_weighted(weights)]
