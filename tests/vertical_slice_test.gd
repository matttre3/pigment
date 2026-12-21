extends SceneTree

const GAME: PackedScene = preload("res://world/game.tscn")
var game: PigmentGame
var settings_file: String
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	settings_file = "user://slice-settings-%s.cfg" % Crypto.new().generate_random_bytes(8).hex_encode()
	game = GAME.instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = settings_file
	root.add_child(game)
	await _frames(8)
	_check(game.level.level_id == "archive", "Fresh profile starts in the Archive")
	await _action("pause")
	_check(paused and game.pause_panel.visible, "Pause opens from normal play")
	var position_before: Vector2 = game.player.position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(game.player.position.is_equal_approx(position_before), "Paused world does not advance under input")
	game.pause_panel.effects.value = 0.0
	game.pause_panel.ambience.value = 0.45
	game.pause_panel.shake.value = 0.0
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")), "Effects can be muted independently")
	game.player.camera.kick(1.0)
	_check(game.player.camera.shake_multiplier == 0.0 and game.player.camera.offset == Vector2.ZERO, "Camera impact can be disabled")
	await _action("pause")
	_check(not paused and not game.pause_panel.visible, "Pause action resumes")
	var loaded := PlaySettings.new()
	loaded.load_from(settings_file)
	_check(is_zero_approx(loaded.effects) and is_equal_approx(loaded.ambience, 0.45) and is_zero_approx(loaded.shake), "Resume persists accessibility settings")
	game.expedition_seed_override = 11
	await _action("expedition_test")
	await _frames(6)
	_check(game.expedition != null and game.level.level_id == "expedition", "Expedition starts through debug input")
	_check(game.player.camera.shake_multiplier == 0.0, "Settings follow player across rooms")
	var cache: InteractionPoint = game.level.get_node("Cache0") as InteractionPoint
	_check(cache != null and cache.kind == InteractionPoint.Kind.CACHE, "Elevated vestibule contains an optional cache")
	await _walk_right(422.0)
	await _jump_to(565.0)
	_check(game.player.is_on_floor() and absf(game.player.position.y - 470.0) < 3.0, "First upper platform reached using jump")
	await _walk_right(620.0)
	await _jump_to(830.0)
	_check(game.player.is_on_floor() and game.player.position.distance_to(cache.position) < cache.radius, "Cache reached with movement and jumping")
	await _action("interact")
	_check(cache.visual.resonant and game.expedition.loot.dust == 2 and game.expedition.loot.fragments.crimson == 1, "Cache grants volatile materials")
	await _action("interact")
	_check(game.expedition.loot.dust == 2 and game.expedition.loot.fragments.crimson == 1, "Opened cache cannot grant materials twice")
	_check(game.gear_profile.dust == 0 and game.gear_profile.fragments.crimson == 0, "Cache is not deposited before extraction")
	game.player.health.force_defeat()
	await create_timer(1.1, true, false, true).timeout
	_check(game.level.level_id == "village" and game.expedition == null, "Defeat completes the return even with reduced effects")
	_check(game.gear_profile.dust == 0 and game.gear_profile.fragments.crimson == 0, "Defeat loses voluntary exploration reward")
	await _cache_extraction()
	game.queue_free()
	await process_frame
	await _frames(3)
	game = (load("res://world/sandbox_game.tscn") as PackedScene).instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = settings_file
	root.add_child(game)
	await _frames(5)
	_check(game.level.level_id == "sandbox" and game.player.camera.shake_multiplier == 0.0, "Standalone sandbox loads saved settings")
	await _action("pause")
	_check(paused and game.pause_panel.visible, "Standalone sandbox supports pause")
	game.queue_free()
	await process_frame
	_check(not paused, "Stopping a paused game releases the SceneTree")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_file))
	print("VERTICAL SLICE TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _cache_extraction() -> void:
	await _action("expedition_test")
	await _frames(5)
	var cache: InteractionPoint = game.level.get_node("Cache0") as InteractionPoint
	_check(not cache.visual.resonant, "Repeating the seed creates a fresh cache in a new journey")
	await _interact_at(cache)
	_check(game.expedition.loot.dust == 2, "New journey can recover its own cache")
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	while game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
		for child: Node in game.level.get_children():
			var enemy: MemoryEnemy = child as MemoryEnemy
			if enemy != null:
				enemy.health.receive(HitData.new(100, Vector2.ZERO, 0, game.player))
		await _frames(5)
		var route: int = 0
		for i: int in range(game.expedition.current_room().next_ids.size()):
			var destination: ExpeditionRoomDefinition = game.expedition.graph.rooms[game.expedition.current_room().next_ids[i]].definition
			if destination.kind == ExpeditionRoomDefinition.Kind.TRAVERSAL:
				route = i
		await _portal(InteractionPoint.ExpeditionAction.NEXT, route)
	await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
	_check(game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.REFUGE, "The voluntary cache does not alter the route contract")
	var dust: int = game.expedition.loot.dust
	var red: int = game.expedition.loot.fragments.crimson
	await _portal(InteractionPoint.ExpeditionAction.EXTRACT, 0)
	_check(game.expedition == null and game.progress.last_expedition.extracted and game.gear_profile.dust == dust and game.gear_profile.fragments.crimson == red, "Extraction stabilizes cache materials with the rest of the loot")

func _portal(action: InteractionPoint.ExpeditionAction, index: int) -> void:
	for child: Node in game.level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null and point.expedition_action == action and point.route_index == index:
			await _interact_at(point)
			return

func _interact_at(point: InteractionPoint) -> void:
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(4)
	await _action("interact")
	await _frames(5)

func _walk_right(x: float) -> void:
	Input.action_press("move_right")
	for i: int in range(150):
		await physics_frame
		if game.player.position.x >= x:
			break
	Input.action_release("move_right")
	await _frames(6)

func _jump_to(x: float) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	for i: int in range(60):
		await physics_frame
		if game.player.position.x >= x:
			break
	Input.action_release("move_right")
	await _frames(20)
	Input.action_release("jump")
	await _frames(16)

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
