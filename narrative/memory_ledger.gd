class_name MemoryLedger
extends RefCounted

enum State { UNKNOWN, HELD, ARCHIVED, RESTORED }
enum Decision { RETURN, ARCHIVE }

var held_ids := PackedStringArray()
var archived_ids := PackedStringArray()
var restored_ids := PackedStringArray()

func state(id: String) -> State:
	if restored_ids.has(id):
		return State.RESTORED
	if archived_ids.has(id):
		return State.ARCHIVED
	if held_ids.has(id):
		return State.HELD
	return State.UNKNOWN

func receive(id: String, catalog: MemoryCatalog) -> bool:
	if catalog.find(id) == null or state(id) != State.UNKNOWN:
		return false
	held_ids.append(id)
	return true

func resolve(id: String, owner_id: String, decision: Decision, catalog: MemoryCatalog) -> bool:
	var definition: MemoryDefinition = catalog.find(id)
	if definition == null or definition.owner_id != owner_id:
		return false
	var current: State = state(id)
	if current != State.HELD and current != State.ARCHIVED:
		return false
	if decision == Decision.RETURN and definition.owner_consents_return:
		if current == State.HELD:
			held_ids.remove_at(held_ids.find(id))
		else:
			archived_ids.remove_at(archived_ids.find(id))
		restored_ids.append(id)
		return true
	if decision == Decision.ARCHIVE and current == State.HELD and definition.owner_consents_archive:
		held_ids.remove_at(held_ids.find(id))
		archived_ids.append(id)
		return true
	return false

func to_data() -> Dictionary:
	return {"held": Array(held_ids), "archived": Array(archived_ids), "restored": Array(restored_ids)}

static func from_data(catalog: MemoryCatalog, data: Variant) -> MemoryLedger:
	if not data is Dictionary:
		return null
	var ledger := MemoryLedger.new()
	for key: String in ["held", "archived", "restored"]:
		var records: Variant = data.get(key)
		if not records is Array:
			return null
		for id: Variant in records:
			if not id is String or catalog.find(id) == null or ledger.state(id) != State.UNKNOWN:
				return null
			match key:
				"held": ledger.held_ids.append(id)
				"archived": ledger.archived_ids.append(id)
				"restored": ledger.restored_ids.append(id)
	return ledger
