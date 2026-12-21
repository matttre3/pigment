class_name ExpeditionResult
extends RefCounted

var run_id: String
var incarnation_id: String
var seed: int
var extracted: bool
var boss_defeated: bool
var rooms_visited: int
var encounters_cleared: int
var health_remaining: int
var loot_items: int
var dust: int
var crimson_fragments: int
var azure_fragments: int
var pending_cores := PackedStringArray()
var pending_memories := PackedStringArray()

func summary() -> String:
	var outcome: String = "Custode sconfitto" if extracted and boss_defeated else ("Estrazione riuscita" if extracted else "Incarnazione perduta")
	return "%s · %d stanze · %s %d ogg / P%d R%d B%d" % [outcome, rooms_visited, "Salvati" if extracted else "Persi", loot_items, dust, crimson_fragments, azure_fragments]

func to_data() -> Dictionary:
	return {
		"run_id": run_id, "incarnation_id": incarnation_id, "seed": str(seed),
		"extracted": extracted, "boss_defeated": boss_defeated,
		"rooms_visited": rooms_visited, "encounters_cleared": encounters_cleared,
		"health_remaining": health_remaining, "loot_items": loot_items, "dust": dust,
		"crimson_fragments": crimson_fragments, "azure_fragments": azure_fragments,
		"pending_cores": Array(pending_cores), "pending_memories": Array(pending_memories),
	}

static func from_data(catalog: GearCatalog, data: Variant) -> ExpeditionResult:
	if not data is Dictionary:
		return null
	var run: Variant = data.get("run_id")
	var body_id: Variant = data.get("incarnation_id")
	var seed_text: Variant = data.get("seed")
	if not run is String or run.is_empty() or not body_id is String or body_id.is_empty() or not seed_text is String or not seed_text.is_valid_int():
		return null
	if str(seed_text.to_int()) != seed_text or seed_text.to_int() < 0:
		return null
	if not data.get("extracted") is bool or not data.get("boss_defeated") is bool:
		return null
	var result := ExpeditionResult.new()
	result.run_id = run
	result.incarnation_id = body_id
	result.seed = seed_text.to_int()
	result.extracted = data["extracted"]
	result.boss_defeated = data["boss_defeated"]
	for key: String in ["rooms_visited", "encounters_cleared", "health_remaining", "loot_items", "dust", "crimson_fragments", "azure_fragments"]:
		var value: int = GearCatalog.read_integer(data.get(key), 0, 1000000000)
		if value < 0:
			return null
		result.set(key, value)
	if result.rooms_visited < 1 or result.encounters_cleared > result.rooms_visited:
		return null
	var cores: Variant = data.get("pending_cores")
	var memories: Variant = data.get("pending_memories")
	if not cores is Array or not memories is Array:
		return null
	for id: Variant in cores:
		if not id is String or not catalog.pigments.is_core(id) or result.pending_cores.has(id):
			return null
		result.pending_cores.append(id)
	for id: Variant in memories:
		if not id is String or catalog.memories.find(id) == null or result.pending_memories.has(id):
			return null
		result.pending_memories.append(id)
	return result
