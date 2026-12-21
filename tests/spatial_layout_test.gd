extends SceneTree

const CATALOG: ExpeditionCatalog = preload("res://data/expedition/planar_catalog.tres")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check(CATALOG.is_valid() and CATALOG.definitions().size() == 15, "15 authored room definitions form a valid catalog")
	var footprints: Dictionary = {}
	for definition: ExpeditionRoomDefinition in CATALOG.definitions():
		_check(definition.validates(definition.connectors.size()), definition.id + " has aligned physical doors and a connected walkable floor")
		footprints[str(definition.footprint)] = true
	_check(footprints.size() >= 7, "Catalog contains compact, wide, tall, square, L and T footprints")
	var signatures: Dictionary = {}
	var seen_templates: Dictionary = {}
	var cyclic: int = 0
	var all_valid: bool = true
	var deterministic: bool = true
	var varied: bool = true
	var vertical: bool = true
	for seed: int in range(500):
		var graph: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG, seed)
		var replay: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG, seed)
		if graph == null or replay == null or not graph.is_valid():
			all_valid = false
			continue
		deterministic = deterministic and graph.signature() == replay.signature()
		signatures[graph.signature()] = true
		var shape_set: Dictionary = {}
		var edge_count: int = 0
		var vertical_edge: bool = false
		for room: ExpeditionGraph.Room in graph.rooms:
			seen_templates[room.definition.id] = true
			shape_set[str(room.definition.footprint)] = true
			for i: int in range(room.next_ids.size()):
				if room.next_ids[i] >= 0:
					edge_count += 1
					vertical_edge = vertical_edge or ExpeditionRoomDefinition.DIRECTIONS[room.definition.connectors[i].z].y != 0
		if edge_count / 2 > graph.rooms.size() - 1:
			cyclic += 1
		varied = varied and shape_set.size() >= 2
		vertical = vertical and vertical_edge
	_check(all_valid, "500 seeds produce reachable, non-overlapping bidirectional maps")
	_check(deterministic, "Repeating all 500 seeds reproduces footprints, positions and reciprocal doors")
	_check(signatures.size() >= 475, "Seed variation yields hundreds of distinct layouts")
	_check(seen_templates.size() == CATALOG.definitions().size(), "All authored templates occur in generated journeys")
	_check(varied and vertical, "Every run contains multiple footprints and north/south connections")
	_check(cyclic > 0 and cyclic < 500, "Some layouts contain optional loops, others contain branches")
	print("SPATIAL LAYOUT TESTS: %d checks, %d failures; %d distinct layouts, %d with loops" % [checks,failures,signatures.size(),cyclic])
	quit(0 if failures == 0 else 1)

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + description)
	else:
		failures += 1
		push_error("FAIL  " + description)
