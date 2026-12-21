class_name ChamberExpeditionGenerator
extends RefCounted
## Seven stages, one optional reward choice, and a single terminal encounter.
const VERSION: int = 1

static func generate(catalog: ExpeditionCatalog, seed_value: int) -> ExpeditionGraph:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var graph := ExpeditionGraph.new(seed_value)
	graph.chambers = true
	graph.layout_version = VERSION
	var pool: Array[ExpeditionRoomDefinition] = catalog.encounter_rooms.duplicate()
	var entry: int = graph.add_room(catalog.entry, Vector2i.ZERO, 0)
	var first: int = graph.add_room(_draw(pool, rng), Vector2i.ZERO, 1)
	var junction: int = graph.add_room(_pick(catalog.opening_rooms, rng), Vector2i.ZERO, 2)
	var encounter: int = graph.add_room(_draw(pool, rng), Vector2i.ZERO, 3)
	var treasure: int = graph.add_room(_pick(catalog.treasure_rooms, rng), Vector2i.ZERO, 3)
	if pool.is_empty():
		pool = catalog.encounter_rooms.duplicate()
	var guard: int = graph.add_room(_draw(pool, rng), Vector2i.ZERO, 4)
	var refuge: int = graph.add_room(catalog.refuge, Vector2i.ZERO, 5)
	graph.boss_id = graph.add_room(catalog.boss, Vector2i.ZERO, 6)
	graph.connect_rooms(entry, first)
	graph.connect_rooms(first, junction)
	# Swap the reward signs by seed, while maintaining a short, forward path.
	if rng.randi_range(0, 1) == 0:
		graph.connect_rooms(junction, encounter)
		graph.connect_rooms(junction, treasure)
	else:
		graph.connect_rooms(junction, treasure)
		graph.connect_rooms(junction, encounter)
	graph.connect_rooms(encounter, guard)
	graph.connect_rooms(treasure, guard)
	graph.connect_rooms(guard, refuge)
	graph.connect_rooms(refuge, graph.boss_id)
	graph.main_path = PackedInt32Array([entry, first, junction, encounter, guard, refuge, graph.boss_id])
	return graph if graph.is_valid() else null

static func _pick(options: Array[ExpeditionRoomDefinition], rng: RandomNumberGenerator) -> ExpeditionRoomDefinition:
	return options[rng.randi_range(0, options.size() - 1)]

static func _draw(options: Array[ExpeditionRoomDefinition], rng: RandomNumberGenerator) -> ExpeditionRoomDefinition:
	var index: int = rng.randi_range(0, options.size() - 1)
	var definition: ExpeditionRoomDefinition = options[index]
	options.remove_at(index)
	return definition
