class_name GearProfile
extends RefCounted

const SAVE_VERSION: int = 3

var items: Array[GearItem] = []
var equipped_uid: String
var dust: int = 0
var claimed_run_ids := PackedStringArray()
var unlocked_cores := PackedStringArray()
var learned_recipes := PackedStringArray()
var fragments: PigmentStock = PigmentStock.new()
var story: HubProgress = HubProgress.new()

static func starting(catalog: GearCatalog) -> GearProfile:
	var profile := GearProfile.new()
	for definition: GearDefinition in catalog.definitions:
		profile.items.append(GearItem.new("starter:" + definition.id, definition.id))
	if not profile.items.is_empty():
		profile.equipped_uid = profile.items[0].uid
	return profile

func find_item(uid: String) -> GearItem:
	for item: GearItem in items:
		if item.uid == uid:
			return item
	return null

func equipped() -> GearItem:
	return find_item(equipped_uid)

func equip(uid: String) -> bool:
	if find_item(uid) == null:
		return false
	equipped_uid = uid
	return true

func upgrade_cost(item: GearItem) -> int:
	return 3 + item.upgrade_level * 2

func upgrade(uid: String) -> bool:
	var item: GearItem = find_item(uid)
	if item == null or item.upgrade_level >= GearCatalog.MAX_UPGRADE:
		return false
	var cost: int = upgrade_cost(item)
	if dust < cost:
		return false
	dust -= cost
	item.upgrade_level += 1
	return true

func claim(run_id: String, loot: RunLoot, catalog: GearCatalog, carried_memory_id: String = "") -> bool:
	if run_id.is_empty() or loot == null or loot.dust < 0 or claimed_run_ids.has(run_id) or not fragments.can_add(loot.fragments):
		return false
	for id: String in loot.pending_cores:
		if catalog.pigments == null or not catalog.pigments.is_core(id):
			return false
	for id: String in loot.pending_memories:
		if catalog.memories.find(id) == null:
			return false
	if not carried_memory_id.is_empty() and (catalog.memories.find(carried_memory_id) == null or story.memories.state(carried_memory_id) != MemoryLedger.State.UNKNOWN or loot.pending_memories.has(carried_memory_id)):
		return false
	var pending := PackedStringArray()
	for item: GearItem in loot.items:
		if not catalog.validates(item) or find_item(item.uid) != null or pending.has(item.uid):
			return false
		pending.append(item.uid)
	items.append_array(loot.items)
	dust += loot.dust
	fragments.add(loot.fragments)
	for id: String in loot.pending_cores:
		if not unlocked_cores.has(id):
			unlocked_cores.append(id)
	for id: String in loot.pending_memories:
		story.memories.receive(id, catalog.memories)
	if not carried_memory_id.is_empty():
		story.memories.receive(carried_memory_id, catalog.memories)
	claimed_run_ids.append(run_id)
	story.completed_expeditions = claimed_run_ids.size()
	return true

func has_cores(definition: PigmentDefinition) -> bool:
	if definition == null:
		return false
	for id: String in definition.required_cores:
		if not unlocked_cores.has(id):
			return false
	return true

func learn_blue_trial() -> bool:
	if not unlocked_cores.has(PigmentCatalog.CRIMSON) or unlocked_cores.has(PigmentCatalog.AZURE):
		return false
	if not fragments.add(PigmentStock.new(0, 4)):
		return false
	unlocked_cores.append(PigmentCatalog.AZURE)
	return true

func can_infuse(uid: String, pigment_id: String, catalog: GearCatalog) -> bool:
	var item: GearItem = find_item(uid)
	if item == null or item.infusion_id == pigment_id:
		return false
	if pigment_id.is_empty():
		return true
	var definition: PigmentDefinition = catalog.pigments.find(pigment_id)
	return has_cores(definition) and fragments.can_pay(definition.crimson_cost, definition.azure_cost)

func infuse(uid: String, pigment_id: String, catalog: GearCatalog) -> bool:
	if not can_infuse(uid, pigment_id, catalog):
		return false
	var item: GearItem = find_item(uid)
	if pigment_id.is_empty():
		item.infusion_id = ""
		return true
	var definition: PigmentDefinition = catalog.pigments.find(pigment_id)
	if not fragments.spend(definition.crimson_cost, definition.azure_cost):
		return false
	item.infusion_id = pigment_id
	if catalog.pigments.recipe_for(pigment_id) != null and not learned_recipes.has(pigment_id):
		learned_recipes.append(pigment_id)
	return true

func fuse(uid: String, left: String, right: String, catalog: GearCatalog) -> bool:
	var recipe: PigmentRecipe = catalog.pigments.find_recipe(left, right)
	return recipe != null and infuse(uid, recipe.output, catalog)

func to_data() -> Dictionary:
	var serialized: Array[Dictionary] = []
	for item: GearItem in items:
		serialized.append(item.to_data())
	return {
		"save_version": SAVE_VERSION,
		"items": serialized,
		"equipped_uid": equipped_uid,
		"dust": dust,
		"claimed_run_ids": Array(claimed_run_ids),
		"unlocked_cores": Array(unlocked_cores),
		"learned_recipes": Array(learned_recipes),
		"fragments": fragments.to_data(),
		"story": story.to_data()
	}

static func from_data(catalog: GearCatalog, data: Variant) -> GearProfile:
	if not data is Dictionary:
		return null
	var version: int = GearCatalog.read_integer(data.get("save_version"), 1, SAVE_VERSION)
	if version < 0:
		return null
	var records: Variant = data.get("items")
	var equipped: Variant = data.get("equipped_uid")
	var claims: Variant = data.get("claimed_run_ids")
	var material: int = GearCatalog.read_integer(data.get("dust"), 0, 1000000000)
	if not records is Array or not equipped is String or not claims is Array or material < 0:
		return null
	var profile := GearProfile.new()
	for record: Variant in records:
		var item: GearItem = catalog.read_item(record)
		if item == null or profile.find_item(item.uid) != null:
			return null
		profile.items.append(item)
	if not profile.equip(equipped):
		return null
	for run_id: Variant in claims:
		if not run_id is String or run_id.is_empty() or profile.claimed_run_ids.has(run_id):
			return null
		profile.claimed_run_ids.append(run_id)
	profile.dust = material
	# v1 equipment and claim ledger are retained with empty pigment progress.
	if version >= 2:
		var cores: Variant = data.get("unlocked_cores")
		var recipes: Variant = data.get("learned_recipes")
		profile.fragments = PigmentStock.from_data(data.get("fragments"))
		if not cores is Array or not recipes is Array or profile.fragments == null:
			return null
		for id: Variant in cores:
			if not id is String or not catalog.pigments.is_core(id) or profile.unlocked_cores.has(id):
				return null
			profile.unlocked_cores.append(id)
		for id: Variant in recipes:
			if not id is String or catalog.pigments.recipe_for(id) == null or profile.learned_recipes.has(id) or not profile.has_cores(catalog.pigments.find(id)):
				return null
			profile.learned_recipes.append(id)
	if version >= 3:
		profile.story = HubProgress.from_data(catalog, data.get("story"), profile.claimed_run_ids)
		if profile.story == null:
			return null
	else:
		profile.story.completed_expeditions = profile.claimed_run_ids.size()
	for item: GearItem in profile.items:
		if not item.infusion_id.is_empty():
			if not profile.has_cores(catalog.pigments.find(item.infusion_id)):
				return null
			if catalog.pigments.recipe_for(item.infusion_id) != null and not profile.learned_recipes.has(item.infusion_id):
				return null
	return profile

func copy(catalog: GearCatalog) -> GearProfile:
	return from_data(catalog, to_data())
