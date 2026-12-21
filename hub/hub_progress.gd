class_name HubProgress
extends RefCounted
## Permanent narrative state. A run is closed once by a failed incarnation
## or a deliberate ritual after a successful extraction.

var flower_met: bool = false
var trial_completed: bool = false
var last_expedition: ExpeditionResult
var completed_expeditions: int = 0
var failed_expeditions: int = 0
var incarnation_id: String = Crypto.new().generate_random_bytes(16).hex_encode()
var incarnation_number: int = 1
var flower_traces: int = 0
var greeted_incarnation_id: String = ""
var pending_ritual_run_id: String = ""
var concluded_run_ids := PackedStringArray()
var memories: MemoryLedger = MemoryLedger.new()

func record_return(result: ExpeditionResult) -> bool:
	if result == null or not result.extracted or result.incarnation_id != incarnation_id:
		return false
	if not pending_ritual_run_id.is_empty() or concluded_run_ids.has(result.run_id):
		return false
	last_expedition = result
	pending_ritual_run_id = result.run_id
	if result.boss_defeated:
		trial_completed = true
	return true

func record_failure(result: ExpeditionResult) -> bool:
	if result == null or result.extracted or result.incarnation_id != incarnation_id:
		return false
	if not pending_ritual_run_id.is_empty() or concluded_run_ids.has(result.run_id):
		return false
	last_expedition = result
	failed_expeditions += 1
	_rebirth(result.run_id)
	return true

func complete_ritual(run_id: String) -> bool:
	if run_id.is_empty() or pending_ritual_run_id != run_id or concluded_run_ids.has(run_id):
		return false
	if last_expedition == null or not last_expedition.extracted or last_expedition.run_id != run_id:
		return false
	pending_ritual_run_id = ""
	_rebirth(run_id)
	return true

func _rebirth(run_id: String) -> void:
	concluded_run_ids.append(run_id)
	incarnation_number += 1
	flower_traces += 1
	incarnation_id = Crypto.new().generate_random_bytes(16).hex_encode()
	greeted_incarnation_id = ""

func to_data() -> Dictionary:
	return {
		"flower_met": flower_met, "trial_completed": trial_completed,
		"last_expedition": last_expedition.to_data() if last_expedition != null else null,
		"completed_expeditions": completed_expeditions, "failed_expeditions": failed_expeditions,
		"incarnation_id": incarnation_id, "incarnation_number": incarnation_number,
		"flower_traces": flower_traces, "greeted_incarnation_id": greeted_incarnation_id,
		"pending_ritual_run_id": pending_ritual_run_id,
		"concluded_run_ids": Array(concluded_run_ids), "memories": memories.to_data()
	}

static func from_data(catalog: GearCatalog, data: Variant, claimed_runs: PackedStringArray) -> HubProgress:
	if not data is Dictionary or not data.get("flower_met") is bool or not data.get("trial_completed") is bool:
		return null
	var story := HubProgress.new()
	story.flower_met = data["flower_met"]
	story.trial_completed = data["trial_completed"]
	for key: String in ["completed_expeditions", "failed_expeditions", "incarnation_number", "flower_traces"]:
		var value: int = GearCatalog.read_integer(data.get(key), 0, 1000000000)
		if value < 0:
			return null
		story.set(key, value)
	if story.completed_expeditions != claimed_runs.size():
		return null
	for key: String in ["incarnation_id", "greeted_incarnation_id", "pending_ritual_run_id"]:
		var value: Variant = data.get(key)
		if not value is String:
			return null
		story.set(key, value)
	if story.incarnation_id.is_empty() or (not story.greeted_incarnation_id.is_empty() and story.greeted_incarnation_id != story.incarnation_id):
		return null
	var closed: Variant = data.get("concluded_run_ids")
	if not closed is Array:
		return null
	for id: Variant in closed:
		if not id is String or id.is_empty() or story.concluded_run_ids.has(id):
			return null
		story.concluded_run_ids.append(id)
	if story.flower_traces != story.concluded_run_ids.size() or story.incarnation_number != story.flower_traces + 1:
		return null
	if story.concluded_run_ids.size() > story.completed_expeditions + story.failed_expeditions:
		return null
	story.memories = MemoryLedger.from_data(catalog.memories, data.get("memories"))
	if story.memories == null:
		return null
	var last: Variant = data.get("last_expedition")
	if last != null:
		story.last_expedition = ExpeditionResult.from_data(catalog, last)
		if story.last_expedition == null:
			return null
		if story.last_expedition.extracted and not claimed_runs.has(story.last_expedition.run_id):
			return null
		if not story.last_expedition.extracted and not story.concluded_run_ids.has(story.last_expedition.run_id):
			return null
	if not story.pending_ritual_run_id.is_empty():
		if story.concluded_run_ids.has(story.pending_ritual_run_id) or story.last_expedition == null or not story.last_expedition.extracted:
			return null
		if story.last_expedition.run_id != story.pending_ritual_run_id or story.last_expedition.incarnation_id != story.incarnation_id:
			return null
	return story
