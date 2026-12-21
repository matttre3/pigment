extends SceneTree
const CATALOG: GearCatalog = preload("res://data/gear/catalog.tres")
const GAME: PackedScene = preload("res://world/game.tscn")

var game: PigmentGame
var checks: int = 0
var failures: int = 0
var path: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_migration_and_rules()
	path = "user://narrative-test-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	game = GAME.instantiate() as PigmentGame
	game.profile_path = path
	game.settings_path = ""
	root.add_child(game)
	await _frames(5)
	await _meet_flower()
	await _boss_run(false)
	await _boss_run(true)
	await _reload_and_resolve()
	await _next_run()
	game.queue_free()
	await process_frame
	await create_timer(0.15, true, false, true).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("NARRATIVE TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _migration_and_rules() -> void:
	var profile: GearProfile = GearProfile.starting(CATALOG)
	var legacy_loot := RunLoot.new()
	legacy_loot.discover_core(PigmentCatalog.CRIMSON)
	legacy_loot.fragments.crimson = 4
	profile.claim("legacy", legacy_loot, CATALOG)
	profile.infuse(profile.equipped_uid, PigmentCatalog.CRIMSON, CATALOG)
	var old: Dictionary = profile.to_data()
	old["save_version"] = 2
	old.erase("story")
	var migrated: GearProfile = GearProfile.from_data(CATALOG, old)
	_check(migrated != null and migrated.story.completed_expeditions == 1 and migrated.equipped().infusion_id == PigmentCatalog.CRIMSON and migrated.story.incarnation_number == 1, "Version-two profile migrates without losing gear or cores")
	var ledger := MemoryLedger.new()
	_check(ledger.receive(MemoryCatalog.CARILLON, CATALOG.memories) and not ledger.receive(MemoryCatalog.CARILLON, CATALOG.memories), "Named memory cannot be duplicated")
	_check(not ledger.resolve(MemoryCatalog.CARILLON, "wrong-owner", MemoryLedger.Decision.RETURN, CATALOG.memories), "Wrong owner cannot accept the memory")
	_check(ledger.resolve(MemoryCatalog.CARILLON, MemoryCatalog.ARTISAN, MemoryLedger.Decision.ARCHIVE, CATALOG.memories), "Consensual archival preserves memory")
	_check(ledger.resolve(MemoryCatalog.CARILLON, MemoryCatalog.ARTISAN, MemoryLedger.Decision.RETURN, CATALOG.memories), "Archived memory can be returned with consent")
	_check(not ledger.resolve(MemoryCatalog.CARILLON, MemoryCatalog.ARTISAN, MemoryLedger.Decision.RETURN, CATALOG.memories), "Unique restoration cannot repeat")

func _meet_flower() -> void:
	game.load_level("village")
	await _frames(5)
	await _interact_at(game.level.get_node("Interaction0") as InteractionPoint)
	for i: int in range(6):
		await _action("interact")
	_check(game.progress.flower_met and not game.hud.is_dialogue_open(), "First flower encounter saves story flag")
	var loaded: GearProfile = game.profile_store.load_or_new(CATALOG)
	_check(loaded.story.flower_met and loaded.story.greeted_incarnation_id == loaded.story.incarnation_id, "Flower greeting is persistent")

func _boss_run(extract: bool) -> void:
	var body_id: String = game.progress.incarnation_id
	var count: int = game.progress.incarnation_number
	game.start_expedition(11)
	await _frames(5)
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	while game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
		var route: int = 0
		for i: int in range(game.expedition.current_room().next_ids.size()):
			if game.expedition.graph.rooms[game.expedition.current_room().next_ids[i]].definition.kind == ExpeditionRoomDefinition.Kind.TRAVERSAL:
				route = i
		await _clear_room()
		await _portal(InteractionPoint.ExpeditionAction.NEXT, route)
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	_check(game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.BOSS, "Live journey reaches the Custodian")
	await _clear_room()
	_check(game.expedition.loot.pending_memories.has(MemoryCatalog.CARILLON) and game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.UNKNOWN, "Carillon is a volatile named memory")
	if extract:
		await _portal(InteractionPoint.ExpeditionAction.EXTRACT, 0)
		_check(game.progress.incarnation_id == body_id and game.progress.incarnation_number == count, "Extraction retains the returning body")
		_check(not game.progress.pending_ritual_run_id.is_empty() and game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.HELD, "Extraction stabilizes unique memory and opens ritual")
		game.start_expedition(12)
		_check(game.expedition == null, "Next expedition requires intentional rite")
	else:
		game.player.health.receive(HitData.new(100,Vector2.ZERO,0,null))
		await create_timer(1.05, true, false, true).timeout
		_check(game.level.level_id == "village" and game.expedition == null, "Premature death returns to sanctuary")
		_check(game.progress.incarnation_id != body_id and game.progress.incarnation_number == count + 1 and game.progress.flower_traces == 1, "Defeat generates a distinct incarnation and leaves a trace")
		_check(game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.UNKNOWN and game.progress.pending_ritual_run_id.is_empty(), "Failed voyage does not grant memory or a success rite")

func _reload_and_resolve() -> void:
	var pending: String = game.progress.pending_ritual_run_id
	var old_body: String = game.progress.incarnation_id
	game.queue_free()
	await process_frame
	await _frames(3)
	game = GAME.instantiate() as PigmentGame
	game.profile_path = path
	game.settings_path = ""
	root.add_child(game)
	await _frames(6)
	_check(game.level.level_id == "village" and game.progress.pending_ritual_run_id == pending and game.progress.incarnation_id == old_body, "Reload resumes returned body and pending rite")
	_check(game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.HELD, "Named memory survived save/load")
	var workshop: MemoryWorkshop = game.level.get_node("Workshop") as MemoryWorkshop
	var artisan: InteractionPoint = game.level.get_node("InteractionArtisan") as InteractionPoint
	await _interact_at(artisan)
	_check(game.hud.decision.visible and not game.player.input_enabled, "Artisan presents consent and explicit choice")
	game.hud.decision.buttons[1].pressed.emit()
	await _frames(3)
	_check(game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.ARCHIVED and not workshop.restored, "Affidamento preserves memory without restoration")
	await _interact_at(artisan)
	game.hud.decision.buttons[0].pressed.emit()
	await _frames(3)
	_check(game.progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.RESTORED and workshop.restored, "Consent-based return restores workshop")
	for i: int in range(3):
		await _action("interact")
	_check(not game.hud.is_dialogue_open(), "Restored artisan reacts to return")
	var ritual: InteractionPoint = game.level.get_node("InteractionRitual") as InteractionPoint
	await _interact_at(ritual)
	_check(game.hud.decision.visible, "Ritual requires deliberate confirmation")
	game.hud.decision.buttons[1].pressed.emit()
	_check(game.progress.incarnation_id == old_body and game.progress.pending_ritual_run_id == pending, "Deferring rite does not dissolve the body")
	await _interact_at(ritual)
	game.hud.decision.buttons[0].pressed.emit()
	await create_timer(1.1, true, false, true).timeout
	_check(game.progress.pending_ritual_run_id.is_empty() and game.progress.incarnation_id != old_body and game.progress.incarnation_number == 3, "Completed rite dissolves body and creates third incarnation")
	_check(game.progress.concluded_run_ids.has(pending) and not game.progress.complete_ritual(pending), "Ritual terminal cannot be repeated")
	var flower: InteractionPoint = game.level.get_node("Interaction0") as InteractionPoint
	_check(flower.visual.flower_traces == 2 and flower.visual.flower_red, "Flower visibly conserves journey traces and learned core")
	await _interact_at(flower)
	_check(game.hud.is_dialogue_open() and game.hud.speaker.text == "LA BAMBINA" and game.hud.line.text.contains("Sei tornato"), "New incarnation receives distinct greeting")
	for i: int in range(3):
		await _action("interact")
	_check(game.progress.greeted_incarnation_id == game.progress.incarnation_id, "Greeting is saved for this incarnation")
	var restored: GearProfile = game.profile_store.load_or_new(CATALOG)
	_check(restored.story.incarnation_number == 3 and restored.story.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.RESTORED and restored.story.completed_expeditions == 1 and restored.story.failed_expeditions == 1, "Persistent profile restores narrative and distinct outcomes")

func _next_run() -> void:
	game.start_expedition(11)
	await _frames(4)
	_check(game.expedition != null and game.expedition.incarnation_id == game.progress.incarnation_id, "Next run uses new incarnation identity")
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	while game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
		var route: int = 0
		for i: int in range(game.expedition.current_room().next_ids.size()):
			if game.expedition.graph.rooms[game.expedition.current_room().next_ids[i]].definition.kind == ExpeditionRoomDefinition.Kind.TRAVERSAL:
				route = i
		await _clear_room()
		await _portal(InteractionPoint.ExpeditionAction.NEXT, route)
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	await _clear_room()
	_check(game.expedition.loot.pending_memories.is_empty(), "Subsequent Custodian victory cannot duplicate restored memory")

func _clear_room() -> void:
	for child: Node in game.level.get_children():
		var echo: MemoryEnemy = child as MemoryEnemy
		if echo != null:
			echo.health.receive(HitData.new(99, Vector2.ZERO, 0, game.player))
	await _frames(5)

func _portal(action: InteractionPoint.ExpeditionAction, index: int) -> void:
	for child: Node in game.level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null and point.expedition_action == action and point.route_index == index:
			await _interact_at(point)
			return

func _interact_at(point: InteractionPoint) -> void:
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	await _action("interact")
	await _frames(4)

func _action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func _frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + description)
	else:
		failures += 1
		push_error("FAIL  " + description)
