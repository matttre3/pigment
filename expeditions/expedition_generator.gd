class_name ExpeditionGenerator
extends RefCounted
## Recombines a small authored catalog into a reproducible forward-only graph.

static func generate(catalog: ExpeditionCatalog, seed_value: int) -> ExpeditionGraph:
	if catalog == null or not catalog.is_valid():
		return null
	if catalog.chambers:
		return ChamberExpeditionGenerator.generate(catalog, seed_value)
	if catalog.spatial:
		return SpatialExpeditionGenerator.generate(catalog, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var graph := ExpeditionGraph.new(seed_value)
	var entrance: int = graph.add_room(catalog.entry)
	var previous: int = entrance
	var branch_encounter: ExpeditionRoomDefinition = _pick(catalog.encounter_rooms, rng)
	# Some seeds add a short encounter before the fork. Prefer a distinct template.
	if rng.randi_range(0, 1) == 1:
		var candidates: Array[ExpeditionRoomDefinition] = catalog.encounter_rooms.duplicate()
		if candidates.size() > 1:
			candidates.erase(branch_encounter)
		var extra: int = graph.add_room(_pick(candidates, rng))
		graph.connect_rooms(previous, extra)
		previous = extra
	var junction: int = graph.add_room(_pick(catalog.opening_rooms, rng))
	graph.connect_rooms(previous, junction)
	var traversal: int = graph.add_room(_pick(catalog.traversal_rooms, rng))
	var encounter: int = graph.add_room(branch_encounter)
	if rng.randi_range(0, 1) == 0:
		graph.connect_rooms(junction, traversal)
		graph.connect_rooms(junction, encounter)
	else:
		graph.connect_rooms(junction, encounter)
		graph.connect_rooms(junction, traversal)
	var refuge: int = graph.add_room(catalog.refuge)
	graph.connect_rooms(traversal, refuge)
	graph.connect_rooms(encounter, refuge)
	graph.boss_id = graph.add_room(catalog.boss)
	graph.connect_rooms(refuge, graph.boss_id)
	return graph if graph.is_valid() else null

static func _pick(options: Array[ExpeditionRoomDefinition], rng: RandomNumberGenerator) -> ExpeditionRoomDefinition:
	return options[rng.randi_range(0, options.size() - 1)]
