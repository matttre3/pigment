class_name ChamberExpeditionGenerator
extends RefCounted
## Seven stages, two readable choices, and a single terminal encounter.
const VERSION: int = 2

static func generate(catalog: ExpeditionCatalog, seed_value: int) -> ExpeditionGraph:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var graph := ExpeditionGraph.new(seed_value)
	graph.chambers = true
	graph.layout_version = VERSION
	var pool: Array[ExpeditionRoomDefinition] = catalog.encounter_rooms.duplicate()
	var two_gate_rooms: Array[ExpeditionRoomDefinition] = []
	var three_gate_rooms: Array[ExpeditionRoomDefinition] = []
	for definition: ExpeditionRoomDefinition in catalog.opening_rooms:
		if definition.chamber_exits == 2:
			two_gate_rooms.append(definition)
		else:
			three_gate_rooms.append(definition)
	var entry: int = graph.add_room(catalog.entry, Vector2i.ZERO, 0)
	var first_choice: int = graph.add_room(_pick(two_gate_rooms, rng), Vector2i.ZERO, 1)
	var first_encounter: int = graph.add_room(_draw(pool, rng), Vector2i.ZERO, 2)
	var first_treasure: int = graph.add_room(_pick(catalog.treasure_rooms, rng), Vector2i.ZERO, 2)
	var second_choice: int = graph.add_room(_pick(three_gate_rooms, rng), Vector2i.ZERO, 3)
	var second_encounter: int = graph.add_room(_draw(pool, rng), Vector2i.ZERO, 4)
	var treasures: Array[ExpeditionRoomDefinition] = catalog.treasure_rooms.duplicate()
	var second_treasure: int = graph.add_room(_draw(treasures, rng), Vector2i.ZERO, 4)
	var third_treasure: int = graph.add_room(_draw(treasures, rng), Vector2i.ZERO, 4)
	var refuge: int = graph.add_room(catalog.refuge, Vector2i.ZERO, 5)
	graph.boss_id = graph.add_room(catalog.boss, Vector2i.ZERO, 6)

	graph.connect_rooms(entry, first_choice)
	_connect_choices(graph, first_choice, [first_encounter, first_treasure], rng)
	graph.connect_rooms(first_encounter, second_choice)
	graph.connect_rooms(first_treasure, second_choice)
	_connect_choices(graph, second_choice, [second_encounter, second_treasure, third_treasure], rng)
	graph.connect_rooms(second_encounter, refuge)
	graph.connect_rooms(second_treasure, refuge)
	graph.connect_rooms(third_treasure, refuge)
	graph.connect_rooms(refuge, graph.boss_id)
	graph.main_path = PackedInt32Array([entry, first_choice, first_encounter, second_choice, second_encounter, refuge, graph.boss_id])
	return graph if graph.is_valid() else null

static func _connect_choices(graph: ExpeditionGraph, source: int, choices: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(choices.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, i)
		var value: int = choices[i]
		choices[i] = choices[other]
		choices[other] = value
	for destination: int in choices:
		graph.connect_rooms(source, destination)

static func _pick(options: Array[ExpeditionRoomDefinition], rng: RandomNumberGenerator) -> ExpeditionRoomDefinition:
	return options[rng.randi_range(0, options.size() - 1)]

static func _draw(options: Array[ExpeditionRoomDefinition], rng: RandomNumberGenerator) -> ExpeditionRoomDefinition:
	var index: int = rng.randi_range(0, options.size() - 1)
	var definition: ExpeditionRoomDefinition = options[index]
	options.remove_at(index)
	return definition
