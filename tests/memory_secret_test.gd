extends SceneTree

const GAME: PackedScene = preload("res://world/isometric_game.tscn")
const CATALOG: ExpeditionCatalog = preload("res://data/expedition/chamber_catalog.tres")
const MEMORIES: MemoryCatalog = preload("res://data/memories/catalog.tres")
const SEED: int = 8
var game: IsometricAdventure
var checks: int = 0
var failures: int = 0
var path: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_validate_pool()
	path = "user://memory-secret-test-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	game = GAME.instantiate() as IsometricAdventure
	game.profile_path = path
	game.settings_path = ""
	root.add_child(game)
	await _frames(5)
	game.load_level("village")
	await _frames(5)
	await _skip_and_win()
	await _discover_and_lose()
	await _discover_and_extract()
	await _find_echo()
	await _another_story()
	game.queue_free()
	await process_frame
	await _frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("MEMORY SECRET TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _validate_pool() -> void:
	var eligible := PackedStringArray()
	for definition: ExpeditionRoomDefinition in CATALOG.definitions():
		if definition.has_secret_anchor():
			eligible.append(definition.id)
			_check(definition.validates(definition.chamber_exits), definition.id + " secret anchor is clear and reachable")
	_check(eligible.size() == 4, "Four authored secret anchors across mandatory stages")
	var catalog := MemoryCatalog.new()
	var carillon: MemoryDefinition = MEMORIES.find(MemoryCatalog.CARILLON)
	var second: MemoryDefinition = _test_letter()
	catalog.definitions = [carillon, second]
	_check(catalog.is_valid(), "Catalog validates authored unique memories and the fallback echo")
	var invalid := MemoryCatalog.new()
	invalid.definitions = [carillon, carillon]
	_check(not invalid.is_valid() and ExpeditionSecret.select(ExpeditionGenerator.generate(CATALOG, SEED), invalid, MemoryLedger.new()) == null, "Duplicate story IDs are rejected before selection")
	var new_story := MemoryLedger.new()
	var owned := MemoryLedger.new()
	owned.receive(MemoryCatalog.CARILLON, catalog)
	var exhausted := MemoryLedger.new()
	exhausted.receive(MemoryCatalog.CARILLON, catalog)
	exhausted.receive(second.id, catalog)
	var deterministic: bool = true
	var guaranteed: bool = true
	var second_available: bool = true
	var echoes_only: bool = true
	var visited_slots := PackedStringArray()
	for seed: int in range(500):
		var graph: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG, seed)
		var plan: ExpeditionSecret = ExpeditionSecret.select(graph, MEMORIES, new_story)
		var replay: ExpeditionSecret = ExpeditionSecret.select(graph, MEMORIES, new_story)
		deterministic = deterministic and plan.room_id == replay.room_id and plan.memory_id == MemoryCatalog.CARILLON and replay.memory_id == plan.memory_id
		var planned_room: ExpeditionGraph.Room = graph.rooms[plan.room_id]
		if not visited_slots.has(planned_room.definition.id):
			visited_slots.append(planned_room.definition.id)
		var at_depth: int = 0
		for room: ExpeditionGraph.Room in graph.rooms:
			at_depth += int(room.depth == planned_room.depth)
		guaranteed = guaranteed and at_depth == 1 and planned_room.depth < graph.rooms[graph.boss_id].depth and planned_room.definition.has_secret_anchor()
		var next: ExpeditionSecret = ExpeditionSecret.select(graph, catalog, owned)
		second_available = second_available and next.memory_id == second.id and graph.rooms[next.room_id].definition.id == "triad_hall"
		var echo: ExpeditionSecret = ExpeditionSecret.select(graph, catalog, exhausted)
		echoes_only = echoes_only and echo.memory_id.is_empty() and echo.room_id >= 0
	_check(deterministic and visited_slots.size() == eligible.size(), "500 seeds choose deterministic memories and vary all authored secret slots")
	_check(guaranteed, "Every seed reserves a reachable secret on a mandatory pre-boss stage")
	_check(second_available, "A second authored story is chosen without code changes when the carillon is already held")
	_check(echoes_only, "Exhausted authentic pool always produces a repeatable echo")
	_check(catalog.pending_for_owner("archivist", exhausted) == second, "Delivery resolves the correct story by owner ID")
	_check(owned.resolve(MemoryCatalog.CARILLON, carillon.owner_id, MemoryLedger.Decision.ARCHIVE, catalog), "A held memory can move to persistent archival custody")
	var archived_plan: ExpeditionSecret = ExpeditionSecret.select(ExpeditionGenerator.generate(CATALOG, SEED), catalog, owned)
	_check(archived_plan.memory_id == second.id, "Archived memories stay excluded from future secrets")
	_check(owned.resolve(MemoryCatalog.CARILLON, carillon.owner_id, MemoryLedger.Decision.RETURN, catalog), "Archived memory may later be restored")
	var restored_plan: ExpeditionSecret = ExpeditionSecret.select(ExpeditionGenerator.generate(CATALOG, SEED), catalog, owned)
	_check(restored_plan.memory_id == second.id, "Restored memory cannot be duplicated by the selector")

func _skip_and_win() -> void:
	game.start_expedition(SEED)
	await _frames(4)
	var run: ExpeditionState = game.expedition
	_check(run.secret != null and run.secret.memory_id == MemoryCatalog.CARILLON, "Fresh run reserves the carillon")
	await _advance_until(run.graph.boss_id)
	await _clear()
	_check(run.carried_memory_id.is_empty() and run.loot.pending_memories.is_empty(), "Skipping the secret and defeating the boss does not collect the carillon")
	await _at(game.level.get_node("Extract"))
	_check(game.expedition == null and game.progress.last_expedition.boss_defeated and game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.UNKNOWN, "A missed secret never blocks successful extraction")
	await _ritual()

func _discover_and_lose() -> void:
	game.start_expedition(SEED)
	await _frames(4)
	var run: ExpeditionState = game.expedition
	await _advance_until(run.secret.room_id)
	await _clear()
	await _discover(run)
	_check(game.gear_profile.story.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.UNKNOWN, "Carried memory remains volatile until extraction")
	game.player.health.force_defeat()
	await create_timer(1.3, true, false, true).timeout
	_check(game.expedition == null and game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.UNKNOWN and not game.progress.last_expedition.extracted, "Premature death releases the unclaimed memory for a future run")

func _discover_and_extract() -> void:
	game.start_expedition(SEED)
	await _frames(4)
	var run: ExpeditionState = game.expedition
	_check(run.secret.memory_id == MemoryCatalog.CARILLON, "Carillon reappears after both a miss and a death")
	await _advance_until(run.secret.room_id)
	await _clear()
	await _discover(run)
	var refuge: int = -1
	for id: int in range(run.graph.rooms.size()):
		if run.graph.rooms[id].definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
			refuge = id
	await _advance_until(refuge)
	await _at(game.level.get_node("Extract"))
	_check(game.expedition == null and not game.progress.last_expedition.boss_defeated and game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.HELD, "Early extraction stabilizes a carried memory without defeating the boss")
	var saved: GearProfile = game.profile_store.load_or_new(game.gear_catalog)
	_check(saved.story.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.HELD and saved.story.last_expedition.pending_memories.has(MemoryCatalog.CARILLON), "Stabilized memory survives profile save/load")
	await _action("memory_journal")
	_check(game.hud.is_dialogue_open() and game.hud.line.text.contains("Carillon") and game.hud.line.text.contains("In custodia"), "Read-only village journal shows persistent custody")
	await _close_dialogue()
	await _at(game.level.get_node("InteractionArtisan"))
	_check(game.hud.decision.visible and game.hud.decision.title_label.text.contains("Carillon"), "The matching owner can receive the named memory")
	game.hud.decision.buttons[0].pressed.emit()
	await _frames(4)
	_check(game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.RESTORED, "Accepted return preserves the existing story consequence")
	await _close_dialogue()
	await _ritual()

func _find_echo() -> void:
	game.start_expedition(SEED)
	await _frames(4)
	var run: ExpeditionState = game.expedition
	_check(run.secret.memory_id.is_empty(), "After restoration the guaranteed secret is an echo")
	await _advance_until(run.secret.room_id)
	await _clear()
	var dust: int = run.loot.dust
	var items: int = run.loot.items.size()
	await _at(game.level.get_node("MemorySecret"))
	_check(run.secret.discovered and run.carried_memory_id.is_empty() and run.loot.dust == dust and run.loot.items.size() == items, "Echo is narrative feedback, not authentic memory or ordinary loot")
	_check(game.hud.is_dialogue_open() and game.hud.speaker.text.contains("ECO"), "Echo supplies a distinct narrative fragment")
	await _close_dialogue()
	_check(game.progress.memories.restored_ids.size() == 1, "No repeatable echo duplicates the restored story")

func _test_letter() -> MemoryDefinition:
	var definition := MemoryDefinition.new()
	definition.id = "test_letter"
	definition.display_name = "Test memory"
	definition.artifact_name = "Test letter"
	definition.owner_id = "archivist"
	definition.owner_name = "Archivista"
	definition.restoration_color = Color("#8b6087")
	definition.secret_room_ids = PackedStringArray(["triad_hall"])
	definition.discovery_text = "Test fragment."
	definition.offer_text = "Test owner accepts this memory."
	definition.owner_consents_return = true
	definition.owner_consents_archive = true
	return definition

func _another_story() -> void:
	# Only the test supplies an additional Resource; the shipped catalog still has one authentic story.
	var run: ExpeditionState = game.expedition
	var refuge: int = -1
	for id: int in range(run.graph.rooms.size()):
		if run.graph.rooms[id].definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
			refuge = id
	await _advance_until(refuge)
	await _at(game.level.get_node("Extract"))
	_check(game.progress.last_expedition.pending_memories.is_empty() and game.progress.memories.restored_ids.size() == 1, "Extracting after an echo leaves the authentic ledger untouched")
	await _ritual()
	var additional: MemoryCatalog = MEMORIES.duplicate() as MemoryCatalog
	var second: MemoryDefinition = _test_letter()
	additional.definitions.append(second)
	game.gear_catalog = game.gear_catalog.duplicate() as GearCatalog
	game.gear_catalog.memories = additional
	game.start_expedition(SEED)
	await _frames(4)
	run = game.expedition
	_check(run.secret.memory_id == second.id and run.graph.rooms[run.secret.room_id].definition.id == "triad_hall", "A new Resource is discoverable in its authored compatible room")
	await _advance_until(run.secret.room_id)
	await _clear()
	await _at(game.level.get_node("MemorySecret"))
	_check(run.carried_memory_id == second.id and game.hud.memory_slot.text.contains(second.artifact_name), "New story uses the shared discovery and custody UI")
	await _close_dialogue()
	refuge = -1
	for id: int in range(run.graph.rooms.size()):
		if run.graph.rooms[id].definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
			refuge = id
	await _advance_until(refuge)
	await _at(game.level.get_node("Extract"))
	await _at(game.level.get_node("InteractionArtisan"))
	_check(not game.hud.decision.visible, "A different owner cannot receive the new story")
	await _close_dialogue()
	var owner: InteractionPoint = game.level.get_node("Interaction1")
	owner.memory_owner_id = second.owner_id
	await _at(owner)
	_check(game.hud.decision.visible and game.hud.decision.title_label.text.contains(second.artifact_name), "Any configured NPC can offer the correct story without carillon-specific logic")
	game.hud.decision.buttons[0].pressed.emit()
	await _frames(4)
	_check(game.progress.memories.restored_ids.has(second.id) and game.progress.memories.restored_ids.has(MemoryCatalog.CARILLON), "Two independent stories restore without overwriting each other")
	_check(owner.visual.resonant and owner.visual.memory_restoration_color == second.restoration_color, "The second owner gains the data-defined restorative accent")
	var saved: GearProfile = game.profile_store.load_or_new(game.gear_catalog)
	_check(saved.story.memories.restored_ids.has(second.id), "New story persists using the existing memory ledger schema")

func _discover(run: ExpeditionState) -> void:
	var point: InteractionPoint = game.level.get_node("MemorySecret")
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	_check(game._secret_clue_played and game.hud.notice.text.contains("note"), "Proximity reveals the authored clue")
	var dust: int = run.loot.dust
	var items: int = run.loot.items.size()
	await _at(point)
	_check(run.secret.discovered and run.carried_memory_id == MemoryCatalog.CARILLON and run.loot.pending_memories.is_empty(), "Explicit interaction puts memory in the separate carried slot")
	_check(run.loot.dust == dust and run.loot.items.size() == items and not point.available, "Discovery is idempotent and grants no ordinary loot")
	_check(game.hud.is_dialogue_open() and game.hud.memory_slot.text.contains("Carillon"), "Discovery fragment and separate HUD custody slot appear")
	await _close_dialogue()
	game._interact(point)
	_check(not game.hud.is_dialogue_open(), "Consumed secret cannot be interacted with twice")
	await _action("memory_journal")
	_check(game.hud.is_dialogue_open() and game.hud.line.text.contains("Custodito durante il viaggio"), "Journal displays actual carried state")
	await _close_dialogue()

func _advance_until(id: int) -> void:
	while game.expedition != null and game.expedition.current_id != id:
		await _clear()
		var room: ExpeditionGraph.Room = game.expedition.current_room()
		if room.next_ids.is_empty():
			_check(false, "Requested target is reachable")
			return
		await _at(game.level.get_node("Route0"))

func _clear() -> void:
	for child: Node in game.level.get_children():
		if child is MemoryEnemy:
			child.health.receive(HitData.new(100, Vector2.ZERO, 0, game.player))
	await _frames(7)

func _ritual() -> void:
	await _at(game.level.get_node("InteractionRitual"))
	game.hud.decision.buttons[0].pressed.emit()
	await create_timer(1.05, true, false, true).timeout
	_check(game.progress.pending_ritual_run_id.is_empty(), "A restored or missed story does not block the next incarnation")

func _close_dialogue() -> void:
	for index: int in range(12):
		if not game.hud.is_dialogue_open():
			return
		await _action("interact")

func _at(point: InteractionPoint) -> void:
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(4)
	await _action("interact")

func _action(name: String) -> void:
	var event := InputEventAction.new()
	event.action = name
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventAction.new()
	event.action = name
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
	await _frames(5)

func _frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + description)
	else:
		failures += 1
		printerr("FAIL  " + description)
