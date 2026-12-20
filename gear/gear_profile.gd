class_name GearProfile
extends RefCounted

const SAVE_VERSION: int = 1

var items: Array[GearItem] = []
var equipped_uid: String
var dust: int = 0
var claimed_run_ids := PackedStringArray()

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

func claim(run_id: String, loot: RunLoot, catalog: GearCatalog) -> bool:
	if run_id.is_empty() or loot == null or loot.dust < 0 or claimed_run_ids.has(run_id):
		return false
	var pending := PackedStringArray()
	for item: GearItem in loot.items:
		if not catalog.validates(item) or find_item(item.uid) != null or pending.has(item.uid):
			return false
		pending.append(item.uid)
	items.append_array(loot.items)
	dust += loot.dust
	claimed_run_ids.append(run_id)
	return true

func to_data() -> Dictionary:
	var serialized: Array[Dictionary] = []
	for item: GearItem in items:
		serialized.append(item.to_data())
	return {
		"save_version": SAVE_VERSION,
		"items": serialized,
		"equipped_uid": equipped_uid,
		"dust": dust,
		"claimed_run_ids": Array(claimed_run_ids)
	}

static func from_data(catalog: GearCatalog, data: Variant) -> GearProfile:
	if not data is Dictionary or GearCatalog.read_integer(data.get("save_version"), SAVE_VERSION, SAVE_VERSION) < 0:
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
	return profile

func copy(catalog: GearCatalog) -> GearProfile:
	return from_data(catalog, to_data())
