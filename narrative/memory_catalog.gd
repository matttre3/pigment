class_name MemoryCatalog
extends Resource

const CARILLON: String = "carillon"
const ARTISAN: String = "artisan"

@export var definitions: Array[MemoryDefinition] = []

func find(id: String) -> MemoryDefinition:
	for definition: MemoryDefinition in definitions:
		if definition.id == id:
			return definition
	return null
