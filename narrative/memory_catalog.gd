class_name MemoryCatalog
extends Resource

const CARILLON: String = "carillon"
const ARTISAN: String = "artisan"

@export var definitions: Array[MemoryDefinition] = []
@export var echo_title: String = "Eco residua"
@export var echo_clue: String = "Una risonanza lieve insiste fra le pietre."
@export_multiline var echo_text: String = "Un'impressione senza nome. Il passato lascia ancora tracce, ma questa non è una memoria da restituire."
@export var echo_audio: AudioStream

func is_valid() -> bool:
	if echo_title.is_empty() or echo_clue.is_empty() or echo_text.is_empty():
		return false
	var ids := PackedStringArray()
	for definition: MemoryDefinition in definitions:
		if definition == null or definition.id.is_empty() or ids.has(definition.id) or definition.owner_id.is_empty() or definition.artifact_name.is_empty() or definition.display_name.is_empty() or definition.clue_text.is_empty() or definition.discovery_text.is_empty():
			return false
		ids.append(definition.id)
	return true

func pending_for_owner(owner: String, ledger: MemoryLedger) -> MemoryDefinition:
	var archived: MemoryDefinition
	for definition: MemoryDefinition in definitions:
		if definition == null or definition.owner_id != owner:
			continue
		var state: MemoryLedger.State = ledger.state(definition.id)
		if state == MemoryLedger.State.HELD:
			return definition
		if state == MemoryLedger.State.ARCHIVED and (archived == null or (definition.owner_consents_return and not archived.owner_consents_return)):
			archived = definition
	return archived

func restored_for_owner(owner: String, ledger: MemoryLedger) -> MemoryDefinition:
	# The most recent accepted memory sets the owner's accent, independently of other stories.
	for index: int in range(ledger.restored_ids.size() - 1, -1, -1):
		var definition: MemoryDefinition = find(ledger.restored_ids[index])
		if definition != null and definition.owner_id == owner:
			return definition
	return null

func owner_restored(owner: String, ledger: MemoryLedger) -> bool:
	return restored_for_owner(owner, ledger) != null

func find(id: String) -> MemoryDefinition:
	for definition: MemoryDefinition in definitions:
		if definition != null and definition.id == id:
			return definition
	return null
