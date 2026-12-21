extends SceneTree

const GAME: PackedScene = preload("res://world/planar_spatial_game.tscn")
var game: PigmentGame
var profile_path: String
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	profile_path = "user://planar-test-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	game = GAME.instantiate() as PigmentGame
	game.profile_path = profile_path
	game.settings_path = ""
	game.expedition_seed_override = 11
	root.add_child(game)
	await _frames(8)
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://world/isometric_game.tscn", "The isometric adventure is the project's default")
	_check(game.level.planar and game.player is PlanarPlayer and game.player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING, "Fresh hero and Archive use ground-plane movement")
	await _movement()
	await _directional_combat()
	await _opening()
	if game.expedition != null:
		await _expedition()
	if game.expedition == null and game.progress.last_expedition != null and game.progress.last_expedition.extracted:
		await _restitution()
		if game.progress.incarnation_number == 2:
			await _infused_dash_and_defeat()
	game.queue_free()
	await process_frame
	await _frames(3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
	print("PLANAR SLICE TESTS: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)

func _movement() -> void:
	var player: PlanarPlayer = game.player as PlanarPlayer
	var start: Vector2 = player.position
	Input.action_press("move_up")
	await _frames(18)
	Input.action_release("move_up")
	await _frames(6)
	_check(player.position.y < start.y - 60 and absf(player.position.x-start.x) < 1.0, "North movement uses the same responsive ground controller")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	Input.action_press("move_down")
	await _frames(22)
	_check(player.velocity.length() <= player.max_speed + 0.1 and player.position.x > before.x+50 and player.position.y > before.y+50, "Diagonal movement is normalized")
	Input.action_release("move_right")
	Input.action_release("move_down")
	await _frames(12)
	_check(player.velocity.length() < 1.0, "Ground acceleration and deceleration settle cleanly")
	player.position = Vector2(260, 320)
	player.velocity = Vector2.ZERO
	Input.action_press("move_down")
	Input.action_press("planar_dash")
	await _frames(4)
	_check(player.dashing and player.health.evasive and player.velocity.y > 500, "Planar dash follows movement direction with evasiveness")
	var hp: int = player.health.current
	_check(not player.health.receive(HitData.new(1,Vector2.ZERO,0,null)) and player.health.current == hp, "Dash evades damage")
	Input.action_release("planar_dash")
	Input.action_release("move_down")
	await _frames(40)
	_check(player.position.y > 410 and player.dash_available(), "Dash travels in depth and recharges")
	player.position = Vector2(125, 230)
	player.velocity = Vector2.ZERO
	Input.action_press("move_left")
	Input.action_press("planar_dash")
	await _frames(18)
	Input.action_release("move_left")
	Input.action_release("planar_dash")
	_check(player.position.x >= 46.0 and player.position.x < 100.0, "Dash stops at collision with a perimeter wall")
	await _frames(38)

func _directional_combat() -> void:
	var player: PlanarPlayer = game.player as PlanarPlayer
	var enemy: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	enemy.set_physics_process(false)
	var aims: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	var actions: PackedStringArray = ["aim_up","aim_right","aim_down","aim_left"]
	for i: int in range(aims.size()):
		player.position = Vector2(290,320)
		player.velocity = Vector2.ZERO
		enemy.position = player.position + aims[i] * 67
		enemy.health.restore()
		await _frames(5)
		Input.action_press(actions[i])
		Input.action_press("attack")
		await _frames(3)
		Input.action_release("attack")
		Input.action_release(actions[i])
		await _frames(34)
		_check(enemy.health.current < enemy.health.maximum and player.attack_runner.direction_vector.dot(aims[i]) > 0.98, "Melee connects and rotates toward " + actions[i])
	enemy.health.receive(HitData.new(99, Vector2.ZERO, 0, player))
	await _frames(5)

func _opening() -> void:
	await _interact_at(game.level.get_node("Interaction0") as InteractionPoint)
	_check(game.level.level_id == "village" and game.level.planar, "Archive exit enters the planar village")
	await _interact_at(game.level.get_node("Interaction0") as InteractionPoint)
	for i: int in range(6):
		await _action("interact")
	_check(game.progress.flower_met and not game.hud.is_dialogue_open(), "Flower dialogue remains playable in the new view")
	await _action("switch_weapon")
	_check(game.player.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Safe hub still supports weapon changes")
	await _interact_at(game.level.get_node("Interaction2") as InteractionPoint)
	_check(game.expedition != null and game.expedition.graph.spatial and game.hud.map.visible, "Village portal begins a spatial expedition and reveals its map")
	await _action("map_toggle")
	_check(not game.hud.map.visible, "The map can be hidden while exploring")
	await _action("map_toggle")
	_check(game.hud.map.visible, "The map can be reopened")

func _expedition() -> void:
	var run: ExpeditionState = game.expedition
	var graph: ExpeditionGraph = run.graph
	var path: PackedInt32Array = graph.main_path
	var cache: InteractionPoint = game.level.get_node("Cache0") as InteractionPoint
	await _interact_at(cache)
	_check(run.loot.dust == 2 and cache.visual.resonant, "Optional cache grants volatile resources")
	await _travel(path[1])
	var first: int = run.current_id
	var before: PrototypeLevel = game.level
	var next_port: InteractionPoint = game.level.get_node("Route%d" % graph.route_to(first,path[2])) as InteractionPoint
	await _interact_at(next_port)
	_check(game.level == before and not run.can_leave(), "Living enemies lock combat doors")
	game.player.health.receive(HitData.new(2,Vector2.ZERO,0,null))
	await _clear_room()
	var pickups: Array[LootPickup] = _pickups()
	_check(pickups.size() >= 2, "Defeated chamber leaves physical planar pickups")
	if pickups.is_empty():
		return
	var uid: String = pickups[0].drop.uid
	game.player.position = pickups[0].position
	game.player.velocity = Vector2.ZERO
	await _frames(8)
	_check(run.loot.has_collected(uid), "Walking over a physical pickup records its stable identity")
	var pending: int = run.current_drops().size()
	var dust: int = run.loot.dust
	await _travel(0)
	var reopened: InteractionPoint = game.level.get_node("Cache0") as InteractionPoint
	_check(reopened.visual.resonant and run.visited_ids.size() == 2, "Returning restores cache state and visit count stays unique")
	await _interact_at(reopened)
	_check(run.loot.dust == dust, "Revisited cache cannot grant duplicate loot")
	await _travel(first)
	_check(game.level.remaining_enemies() == 0 and _pickups().size() == pending, "Cleared room restores only uncollected enemy drops")
	var seen_collected: bool = false
	for pickup: LootPickup in _pickups():
		seen_collected = seen_collected or pickup.drop.uid == uid
	_check(not seen_collected and game.player.health.current == 3, "Collected loot never respawns and health is conserved")
	var visited_treasure: bool = false
	for i: int in range(2,path.size()-1):
		await _travel(path[i])
		await _clear_room()
		var current: int = run.current_id
		for neighbor: int in graph.rooms[current].next_ids:
			if neighbor >= 0 and graph.rooms[neighbor].definition.kind == ExpeditionRoomDefinition.Kind.TREASURE:
				await _travel(neighbor)
				await _interact_at(game.level.get_node("Cache0") as InteractionPoint)
				_check(run.visited_ids.has(neighbor), "Optional treasure room is discoverable off the main route")
				await _travel(current)
				visited_treasure = true
				break
	_check(visited_treasure, "A seeded optional branch can be explored and reversed")
	_check(game.player.health.current == 5 and run.refuge_healed, "Refuge restores health only on its first visit")
	await _travel(path[-3])
	game.player.health.receive(HitData.new(2,Vector2.ZERO,0,null))
	await _travel(path[-2])
	_check(game.player.health.current == 3, "Backtracking cannot farm refuge healing")
	await _travel(graph.boss_id)
	var boss: CustodianEnemy = game.level.get_node("Echo0") as CustodianEnemy
	_check(boss != null and boss.planar and boss.health.maximum == 12, "Custodian uses the phased planar combat profile")
	game.player.position = boss.position + Vector2(0,-95)
	game.player.velocity = Vector2.ZERO
	await _frames(8)
	_check(boss.state == MemoryEnemy.State.WINDUP and boss._aim.y < -0.8, "Boss commits to a north-facing telegraph")
	await _clear_room()
	_check(run.loot.pending_cores.has(PigmentCatalog.CRIMSON) and run.loot.pending_memories.has(MemoryCatalog.CARILLON), "Boss releases the red core and named memory")
	await _interact_at(game.level.get_node("Extract") as InteractionPoint)
	_check(game.expedition == null and game.level.level_id == "village", "Successful extraction closes spatial journey")

func _restitution() -> void:
	_check(game.gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON), "Extraction stabilizes the red core")
	await _interact_at(game.level.get_node("InteractionBlue") as InteractionPoint)
	_check(game.gear_profile.unlocked_cores.has(PigmentCatalog.AZURE), "Blue trial works from the planar village")
	await _interact_at(game.level.get_node("InteractionLab") as InteractionPoint)
	await _action("ui_down")
	await _action("ui_down")
	await _action("ui_accept")
	_check(game.gear_profile.equipped().infusion_id == PigmentCatalog.VIOLET, "Planar laboratory applies the violet fusion")
	await _action("ui_cancel")
	await _interact_at(game.level.get_node("InteractionArtisan") as InteractionPoint)
	_check(game.hud.decision.visible, "Recovered memory offers consent choices in the planar hub")
	game.hud.decision.buttons[0].pressed.emit()
	for i: int in range(3):
		await _action("interact")
	await _interact_at(game.level.get_node("InteractionRitual") as InteractionPoint)
	_check(game.hud.decision.visible, "Ritual remains a separate intentional choice")
	game.hud.decision.buttons[0].pressed.emit()
	await create_timer(1.1,true,false,true).timeout
	var saved: GearProfile = game.profile_store.load_or_new(game.gear_catalog)
	_check(saved.story.incarnation_number == 2 and saved.story.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.RESTORED and saved.equipped().infusion_id == PigmentCatalog.VIOLET, "Second incarnation, restored memory and infusion persist after reload")

func _infused_dash_and_defeat() -> void:
	game.load_level("sandbox", "CombatSpawn")
	await _frames(5)
	var enemy: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	for child: Node in game.level.get_children():
		if child is MemoryEnemy:
			child.set_physics_process(false)
	game.player.position = Vector2(1020, 320)
	enemy.position = Vector2(1120,320)
	Input.action_press("move_right")
	Input.action_press("planar_dash")
	await _frames(12)
	Input.action_release("planar_dash")
	Input.action_release("move_right")
	_check(enemy.health.current == enemy.health.maximum, "Violet planar dash marks a crossed target without immediate damage")
	await _frames(30)
	_check(enemy.health.current == enemy.health.maximum - 1, "Delayed violet echo strikes on the ground plane")
	var saved_dust: int = game.gear_profile.dust
	game.start_expedition(8)
	await _frames(5)
	await _interact_at(game.level.get_node("Cache0") as InteractionPoint)
	_check(game.expedition.loot.dust == 2, "New planar seed begins with a fresh volatile cache")
	game.player.health.force_defeat()
	await create_timer(1.1,true,false,true).timeout
	_check(game.expedition == null and game.level.level_id == "village" and not game.progress.last_expedition.extracted and game.gear_profile.dust == saved_dust, "Spatial defeat discards volatile resources and preserves the stable profile")

func _travel(id: int) -> void:
	var run: ExpeditionState = game.expedition
	var route: int = run.graph.route_to(run.current_id,id)
	if route < 0:
		_check(false,"Route exists")
		return
	var reverse: int = run.current_room().return_sockets[route]
	var point: InteractionPoint = game.level.get_node("Route%d" % route) as InteractionPoint
	await _interact_at(point)
	var arrival: InteractionPoint = game.level.get_node_or_null("Route%d" % reverse) as InteractionPoint
	_check(run.current_id == id and arrival != null and game.player.position.distance_to(arrival.position) < 3, "Transition spawns at the reciprocal physical door")

func _pickups() -> Array[LootPickup]:
	var pickups: Array[LootPickup] = []
	for child: Node in game.level.get_children():
		if child is LootPickup:
			pickups.append(child as LootPickup)
	return pickups

func _clear_room() -> void:
	for child: Node in game.level.get_children():
		var echo: MemoryEnemy = child as MemoryEnemy
		if echo != null:
			echo.health.receive(HitData.new(99,Vector2.ZERO,0,game.player))
	await _frames(6)

func _interact_at(point: InteractionPoint) -> void:
	if point == null:
		_check(false,"Interaction exists")
		return
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	await _action("interact")
	await _frames(5)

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
