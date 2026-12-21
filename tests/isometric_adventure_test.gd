extends SceneTree

const GAME: PackedScene = preload("res://world/isometric_game.tscn")
var checks: int = 0
var failures: int = 0
var game: IsometricAdventure

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = GAME.instantiate() as IsometricAdventure
	game.profile_path = ""
	game.settings_path = ""
	root.add_child(game)
	await _frames(8)
	await _opening()
	await _play_branch("Frammenti", 8)
	game.load_level("sandbox")
	await _frames(4)
	_check(game.view.room == null and game.player.camera.enabled and (game.player as PlanarPlayer).screen_to_plane.is_equal_approx(Transform2D.IDENTITY), "Legacy sandbox restores original camera and input")
	game.load_level("archive")
	await _frames(4)
	_check(game.view.room == game.level and not game.player.camera.enabled, "Returning to the Archive restores the isometric view")
	game.queue_free()
	await process_frame
	await _frames(3)
	print("ISOMETRIC ADVENTURE TESTS: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)

func _opening() -> void:
	_check(game.level.level_id == "archive" and game.view.room == game.level and not game.player.camera.enabled, "Fresh prologue has a projected view")
	var hero: PlanarPlayer = game.player as PlanarPlayer
	var before: Vector2 = hero.position
	Input.action_press("move_right")
	await _frames(18)
	Input.action_release("move_right")
	var movement: Vector2 = game.view.projection.basis_xform(hero.position - before)
	_check(movement.x > 40 and absf(movement.y) < 1.0, "Screen-right input moves right despite logical axes")
	var enemy: MemoryEnemy = game.level.get_node("Echo0")
	hero.position = Vector2(280,320)
	hero.velocity = Vector2.ZERO
	enemy.position = hero.position + Vector2(65,0)
	enemy.set_physics_process(false)
	await _frames(5)
	var aim: Vector2 = game.view.projection.basis_xform(Vector2.RIGHT).normalized()
	Input.action_press("aim_right", aim.x)
	Input.action_press("aim_down", aim.y)
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	await create_timer(0.7,true,false,true).timeout
	Input.action_release("aim_right")
	Input.action_release("aim_down")
	_check(enemy.health.current < enemy.health.maximum, "Real directional attack hits the Archive enemy")
	enemy.set_physics_process(true)
	await _clear_room()
	await _at(game.level.get_node("Interaction0"))
	_check(game.level.level_id == "village" and game.view.room == game.level, "Archive gate enters projected village")
	await _at(game.level.get_node("Interaction0"))
	for i: int in range(6):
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
		await _frames(3)
	_check(game.progress.flower_met and not game.hud.is_dialogue_open(), "Existing flower dialogue completes in the projected village")

func _play_branch(wanted: String, seed: int) -> void:
	if game.gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON) and not game.gear_profile.unlocked_cores.has(PigmentCatalog.AZURE):
		await _at(game.level.get_node("InteractionBlue"))
	game.expedition_seed_override = seed
	await _at(game.level.get_node("Interaction2"))
	await _frames(6)
	if game.expedition == null:
		_check(false,"Expedition starts")
		return
	var run: ExpeditionState = game.expedition
	_check(game.level.chamber and not game.hud.map.visible,"Expedition opens in a fixed chamber with no navigation map")
	var view: AdventureProjectionView = game.view
	var fitted: Transform2D = view.projection
	var fits: bool = true
	for corner: Vector2 in GroundProjection.corners(Rect2(game.level.bounds)):
		fits = fits and Rect2(0,0,1152,648).has_point(fitted * corner)
	_check(fits and view.room == game.level and not game.player.camera.enabled, "Projected compact chamber fits the viewport")
	game.player.position += Vector2(80,0)
	await _frames(8)
	_check(view.projection.is_equal_approx(fitted), "The projected chamber is fixed while moving")
	var decision_count: int = 0
	var three_gate_count: int = 0
	var wanted_selected: bool = false
	while game.expedition != null and run.current_id != run.graph.boss_id:
		var room: ExpeditionGraph.Room = run.current_room()
		_check(game.view.room == game.level and not game.player.camera.enabled, "Projection reattaches to each chamber")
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
	_check(game.view.room == game.level and game.level.level_id == "village", "Extraction reattaches projected village")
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
