extends SceneTree

const CATALOG: ExpeditionCatalog = preload("res://data/expedition/chamber_catalog.tres")
const GAME: PackedScene = preload("res://world/planar_game.tscn")
var checks: int = 0
var failures: int = 0
var game: PigmentGame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_validate_catalog()
	game = GAME.instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = ""
	root.add_child(game)
	await _frames(5)
	_check(game.expedition_catalog == CATALOG, "The default adventure uses compact encounter chambers")
	await _play_branch("Equipaggiamento",8)
	await _play_branch("Frammenti",11)
	await _play_branch("Polvere",23)
	game.queue_free()
	await process_frame
	await _frames(3)
	print("CHAMBER ROUTE TESTS: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)

func _validate_catalog() -> void:
	_check(CATALOG.is_valid() and CATALOG.definitions().size() == 13, "13 distinct authored compact chambers validate as a catalog")
	var sizes: Dictionary = {}
	for definition: ExpeditionRoomDefinition in CATALOG.definitions():
		_check(definition.validates(definition.chamber_exits), definition.id + " has accessible doors, safe hazards and floor paths")
		var room: PrototypeLevel = definition.scene.instantiate()
		sizes[room.bounds.size] = true
		_check(room.chamber and room.bounds.size.x <= 960 and room.bounds.size.y <= 550,definition.id+" fits within a single view")
		room.free()
	_check(sizes.size() >= 6,"Chambers vary in physical dimensions")
	var signatures: Dictionary = {}
	var valid: bool = true
	var deterministic: bool = true
	var bounded: bool = true
	for seed: int in range(500):
		var graph: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG,seed)
		var replay: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG,seed)
		if graph == null or replay == null or not graph.is_valid():
			valid = false
			continue
		signatures[graph.signature()] = true
		deterministic = deterministic and graph.signature() == replay.signature()
		for i: int in range(graph.rooms.size()):
			var room: ExpeditionGraph.Room = graph.rooms[i]
			bounded = bounded and room.next_ids.size() <= 3
			for next: int in room.next_ids:
				bounded = bounded and next > i and graph.rooms[next].depth == room.depth+1
	_check(valid and deterministic and bounded,"500 seeded runs reproduce forward-only progression with two and three-door choices")
	_check(signatures.size() >= 24,"Seed changes encounter templates, order and reward-door side")

func _play_branch(wanted: String, seed: int) -> void:
	game.load_level("village")
	if game.gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON) and not game.gear_profile.unlocked_cores.has(PigmentCatalog.AZURE):
		await _at(game.level.get_node("InteractionBlue"))
	game.start_expedition(seed)
	await _frames(6)
	if game.expedition == null:
		_check(false,"Expedition starts")
		return
	var run: ExpeditionState = game.expedition
	_check(game.level.chamber and not game.hud.map.visible,"Expedition opens in a fixed chamber with no navigation map")
	var camera_center: Vector2 = game.player.camera.global_position
	var zoom: float = game.player.camera.zoom.x
	var available: Vector2 = game.player.camera.get_viewport_rect().size - Vector2(40,148)
	_check(game.level.bounds.size.x*zoom <= available.x+0.1 and game.level.bounds.size.y*zoom <= available.y+0.1,"Camera fits the whole encounter between HUD margins")
	game.player.position += Vector2(80,0)
	await _frames(8)
	_check(game.player.camera.global_position.distance_to(camera_center) < 0.1,"Maneuvering does not scroll the chamber")
	var decision_count: int = 0
	var three_gate_count: int = 0
	var wanted_selected: bool = false
	while game.expedition != null and run.current_id != run.graph.boss_id:
		var room: ExpeditionGraph.Room = run.current_room()
		if room.definition.is_combat():
			var door: InteractionPoint = game.level.get_node("Route0")
			var old_id: int = run.current_id
			var all_locked: bool = true
			for i: int in range(room.next_ids.size()):
				var gate: InteractionPoint = game.level.get_node("Route%d" % i)
				all_locked = all_locked and gate.visual.locked and gate.available
			_check(all_locked,"Every visible combat door shows its locked state")
			await _at(door)
			_check(run.current_id == old_id,"An uncleared room cannot be skipped")
			var before: int = run.loot.dust
			await _clear_room()
			_check(run.loot.dust > before and run.current_drops().is_empty(),"Clearing a chamber automatically grants its volatile reward")
			var all_open: bool = true
			for i: int in range(room.next_ids.size()):
				var gate: InteractionPoint = game.level.get_node("Route%d" % i)
				all_open = all_open and not gate.visual.locked
			_check(all_open,"Combat clears and unlocks every visible forward gate")
			_check(_pickups() == 0,"Reward collection needs no walk around the room")
		if room.next_ids.size() > 1:
			decision_count += 1
			three_gate_count += int(room.next_ids.size() == 3)
			var selected: int = -1
			var fallback: int = -1
			var labels := PackedStringArray()
			for i: int in range(room.next_ids.size()):
				var point: InteractionPoint = game.level.get_node("Route%d" % i)
				var choice: ExpeditionRoomDefinition = run.graph.rooms[room.next_ids[i]].definition
				var label: String = choice.chamber_reward_label if choice.kind == ExpeditionRoomDefinition.Kind.TREASURE else "Equipaggiamento"
				_check(point.route_label.visible and point.route_label.text == label,"Gate previews its own category: "+label)
				labels.append(label)
				if choice.kind == ExpeditionRoomDefinition.Kind.TREASURE:
					fallback = i
					_check(point.action_name.contains("P+%d" % choice.chamber_dust) and point.action_name.contains("R+%d" % choice.chamber_crimson),"Material gate previews exact dust and red fragment rewards")
				if label == wanted:
					selected = i
					wanted_selected = true
			if room.next_ids.size() == 3:
				_check(labels.has("Frammenti") and labels.has("Polvere") and labels.has("Equipaggiamento"),"Three-door choice displays all three meaningful reward categories")
			if selected < 0:
				selected = fallback
			var choice: ExpeditionRoomDefinition = run.graph.rooms[room.next_ids[selected]].definition
			var old_dust: int = run.loot.dust
			var old_red: int = run.loot.fragments.crimson
			var old_blue: int = run.loot.fragments.azure
			await _at(game.level.get_node("Route%d" % selected))
			if choice.kind == ExpeditionRoomDefinition.Kind.TREASURE:
				var blue: int = choice.chamber_azure if game.gear_profile.unlocked_cores.has(PigmentCatalog.AZURE) else 0
				_check(run.current_room().definition == choice and run.loot.dust == old_dust+choice.chamber_dust and run.loot.fragments.crimson == old_red+choice.chamber_crimson and run.loot.fragments.azure == old_blue+blue,"Chosen "+choice.chamber_reward_label+" auto-grants its defined resources upon entering")
				var cache: InteractionPoint = game.level.get_node("Cache0")
				_check(cache.visual.resonant,"Claimed reliquary visually opens")
				await _at(cache)
				_check(run.loot.dust == old_dust+choice.chamber_dust,"The same reliquary cannot grant loot twice")
			else:
				_check(run.current_room().definition.is_combat(),"Chosen combat reward leads to a bonus encounter")
		else:
			var current: int = run.current_id
			await _at(game.level.get_node("Route0"))
			_check(run.current_id > current,"The single forward gate progresses to the next chamber")
	_check(decision_count == 2 and three_gate_count == 1 and run.visited_ids.size() == 7 and wanted_selected,"A complete run visits seven chambers, two choices and the chosen "+wanted+" path")
	await _clear_room()
	_check(run.loot.pending_cores.has(PigmentCatalog.CRIMSON) or game.gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON),"Boss rewards still include the first core")
	await _at(game.level.get_node("Extract"))
	_check(game.expedition == null and game.progress.last_expedition.boss_defeated and game.progress.last_expedition.rooms_visited == 7,"Successful extraction preserves normal result and progression")
	await _at(game.level.get_node("InteractionRitual"))
	game.hud.decision.buttons[0].pressed.emit()
	await create_timer(1.05,true,false,true).timeout
	_check(game.progress.pending_ritual_run_id.is_empty(),"Ritual opens the next short expedition")

func _clear_room() -> void:
	for child: Node in game.level.get_children():
		var echo: MemoryEnemy = child as MemoryEnemy
		if echo != null:
			echo.health.receive(HitData.new(100,Vector2.ZERO,0,game.player))
	await _frames(6)

func _pickups() -> int:
	var count: int = 0
	for child: Node in game.level.get_children():
		if child is LootPickup:
			count += 1
	return count

func _at(point: InteractionPoint) -> void:
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventAction.new()
	event.action = "interact"
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame
	await _frames(5)

func _frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _check(condition: bool,description: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + description)
	else:
		failures += 1
		push_error("FAIL  " + description)
