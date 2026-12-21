extends SceneTree
## Seed, room contract and live expedition integration tests.
const GAME: PackedScene = preload("res://world/game.tscn")
const CATALOG: ExpeditionCatalog = preload("res://data/expedition/catalog.tres")

var game: PigmentGame
var failures: int = 0
var checks: int = 0
var terrace_seed: int = -1
var span_seed: int = -1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_validate_graphs()
	if terrace_seed < 0 or span_seed < 0:
		quit(1)
		return
	game = GAME.instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = ""
	root.add_child(game)
	await _frames(5)
	await _play_expedition(terrace_seed, true)
	await _play_expedition(span_seed, false)
	await _failure()
	game.queue_free()
	await process_frame
	await create_timer(0.15, true, false, true).timeout
	print("EXPEDITION TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _validate_graphs() -> void:
	var all_valid: bool = true
	var deterministic: bool = true
	var all_branched: bool = true
	var signatures: Dictionary = {}
	for seed: int in range(32):
		var graph: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG, seed)
		var replay: ExpeditionGraph = ExpeditionGenerator.generate(CATALOG, seed)
		if graph == null or replay == null:
			all_valid = false
			continue
		deterministic = deterministic and graph.signature() == replay.signature()
		signatures[graph.signature()] = true
		var fork_count: int = 0
		for room: ExpeditionGraph.Room in graph.rooms:
			if room.next_ids.size() == 2:
				fork_count += 1
			if room.definition.id == "terrace":
				terrace_seed = seed
			elif room.definition.id == "span":
				span_seed = seed
		all_branched = all_branched and fork_count == 1
	_check(all_valid, "32 seeds validate every room contract and reachable graph")
	_check(deterministic, "Repeated seed reproduces identical ordered graph")
	_check(signatures.size() >= 8, "Different seeds vary templates and route ordering")
	_check(all_branched, "Every graph includes a fork")
	_check(terrace_seed >= 0 and span_seed >= 0, "Both traversal templates occur")

func _play_expedition(seed: int, defeat_boss: bool) -> void:
	game.load_level("village")
	game.progress.flower_met = true
	game.expedition_seed_override = seed
	await _frames(5)
	var village_portal: InteractionPoint = game.level.get_node("Interaction2") as InteractionPoint
	await _go_to(village_portal)
	_check(game.expedition != null and game.level.level_id == "expedition", "Village portal begins actual run")
	if game.expedition == null:
		return
	var run: ExpeditionState = game.expedition
	var run_id: String = run.run_id
	_check(run.graph.seed == seed and game.player.health.current == 5, "Seed and starting health are recorded")
	var previous_level: PrototypeLevel = game.level
	await _action("restart")
	_check(game.level == previous_level and game.expedition == run, "R cannot reset an active expedition")
	_check(run.finish(true) == null, "Extraction rejected from entrance")
	game.player.health.receive(HitData.new(2, Vector2.ZERO, 0.0, null))
	await _go_to(_point(InteractionPoint.ExpeditionAction.NEXT, 0))
	_check(game.player.health.current == 3 and game.player.is_on_floor(), "Health carries over to the next safe spawn")

	var checked_locked: bool = false
	var encountered_fork: bool = false
	while game.expedition != null and game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
		var routes: PackedInt32Array = run.current_room().next_ids
		var branch: int = 0
		if routes.size() == 2:
			encountered_fork = true
			for i: int in range(routes.size()):
				if run.graph.rooms[routes[i]].definition.kind == ExpeditionRoomDefinition.Kind.TRAVERSAL:
					branch = i
			_check(_point(InteractionPoint.ExpeditionAction.NEXT, branch).route_label.visible, "Fork portal displays destination")
		var point: InteractionPoint = _point(InteractionPoint.ExpeditionAction.NEXT, branch)
		if not checked_locked:
			previous_level = game.level
			await _go_to(point)
			_check(game.level == previous_level, "Combat exits remain blocked by living echoes")
			checked_locked = true
		await _clear_room()
		await _go_to(point)
		_check(game.player.health.current == 3, "Combat transitions never refill health")
	_check(encountered_fork, "Live run reaches the generated fork")

	if run.current_room().definition.kind != ExpeditionRoomDefinition.Kind.TRAVERSAL:
		_check(false, "Expected traversal route selected")
		return
	await _traverse_room(run.current_room().definition.id)
	_check(run.current_room().definition.kind == ExpeditionRoomDefinition.Kind.REFUGE, "Traversal leads to the refuge")
	_check(game.player.health.current == 5, "Refuge restores two health, capped at maximum")

	if defeat_boss:
		await _go_to(_point(InteractionPoint.ExpeditionAction.NEXT, 0))
		_check(run.current_room().definition.kind == ExpeditionRoomDefinition.Kind.BOSS, "Refuge connects to the custodian")
		var boss: CustodianEnemy = game.level.get_node("Echo0") as CustodianEnemy
		_check(boss.health.maximum == 9, "Custodian is a distinct boss encounter")
		game.player.position = boss.position - Vector2(95,0)
		await _frames(8)
		_check(boss.state == MemoryEnemy.State.WINDUP and boss.kind == MemoryEnemy.Kind.MELEE, "Custodian opens with the wide sweep")
		var old_hp: int = boss.health.current
		boss.health.receive(HitData.new(1, Vector2.ZERO, 0, game.player))
		_check(boss.health.current == old_hp - 1 and boss.state == MemoryEnemy.State.WINDUP, "Committed boss attacks keep their telegraph when hit")
		game.player.position = boss.position - Vector2(205,0)
		for i: int in range(155):
			await physics_frame
			if boss.state == MemoryEnemy.State.WINDUP and boss.kind == MemoryEnemy.Kind.CHARGER:
				break
		_check(boss.kind == MemoryEnemy.Kind.CHARGER and boss.state == MemoryEnemy.State.WINDUP, "Custodian alternates to a rush")
		previous_level = game.level
		await _go_to(_point(InteractionPoint.ExpeditionAction.EXTRACT, 0))
		_check(game.level == previous_level, "Boss extraction remains locked before victory")
		await _clear_room()
		_check(run.cleared_ids.has(run.graph.boss_id), "Boss clear is recorded once")
		await _go_to(_point(InteractionPoint.ExpeditionAction.EXTRACT, 0))
	else:
		await _go_to(_point(InteractionPoint.ExpeditionAction.EXTRACT, 0))
	var result: ExpeditionResult = game.progress.last_expedition
	_check(game.level.level_id == "village" and game.expedition == null, "Extraction returns to village and closes run")
	_check(result != null and result.extracted and result.run_id == run_id and result.seed == seed, "Extraction summary records identity and seed")
	_check(result != null and result.boss_defeated == defeat_boss, "Partial extraction and boss victory remain distinct")
	_check(run.finish(true) == null, "Finished run cannot be extracted twice")
	var ritual: InteractionPoint = game.level.get_node("InteractionRitual") as InteractionPoint
	await _go_to(ritual)
	_check(game.hud.decision.visible, "Successful extraction opens ritual choice")
	game.hud.decision.buttons[0].pressed.emit()
	await create_timer(1.1, true, false, true).timeout
	_check(game.progress.pending_ritual_run_id.is_empty() and game.level.level_id == "village", "Ritual prepares next expedition")

func _traverse_room(id: String) -> void:
	if id == "span":
		await _walk_to(500.0)
		await _jump_right(48)
		_check(game.player.position.x > 700 and game.player.is_on_floor(), "First span gap traversable by unmodified jump")
		await _walk_to(1210.0)
		await _jump_right(48)
		_check(game.player.position.x > 1420 and game.player.is_on_floor(), "Second span gap traversable")
	else:
		await _walk_to(490.0)
		await _jump_right(44)
		_check(game.player.position.x > 645 and game.player.position.y < 480, "Raised terrace is reachable with base jump")
		await _walk_to(1110.0)
		await _jump_right(55)
		_check(game.player.position.x > 1300 and game.player.is_on_floor(), "Terrace descent reaches next landing")
	var exit: InteractionPoint = _point(InteractionPoint.ExpeditionAction.NEXT, 0)
	await _walk_to(exit.position.x - 38.0)
	_check(exit.is_near(game.player.global_position), "Authored route reaches the actual portal")
	await _action("interact")
	await _frames(5)

func _failure() -> void:
	var completed: int = game.progress.completed_expeditions
	game.start_expedition(77)
	await _frames(6)
	_check(game.expedition != null, "Next expedition can start after extraction")
	var failed_id: String = game.expedition.run_id
	game.player.health.receive(HitData.new(99, Vector2.ZERO, 0, null))
	await create_timer(1.05, true, false, true).timeout
	_check(game.expedition == null and game.level.level_id == "village" and game.player.health.current == 5, "Defeat returns to safe village with a new body")
	_check(not game.progress.last_expedition.extracted and game.progress.last_expedition.run_id == failed_id, "Defeat records its own result")
	_check(game.progress.completed_expeditions == completed, "Defeat cannot count as successful extraction")

func _point(action: InteractionPoint.ExpeditionAction, index: int) -> InteractionPoint:
	for child: Node in game.level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null and point.expedition_action == action and point.route_index == index:
			return point
	return null

func _go_to(point: InteractionPoint) -> void:
	if point == null:
		_check(false, "Expected portal exists")
		return
	game.player.position = point.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	await _action("interact")
	await _frames(5)

func _clear_room() -> void:
	for node: Node in get_nodes_in_group("enemies"):
		var enemy: MemoryEnemy = node as MemoryEnemy
		if enemy != null and game.level.is_ancestor_of(enemy):
			enemy.health.receive(HitData.new(99, Vector2.ZERO, 0, game.player))
	await _frames(5)

func _walk_to(x: float) -> void:
	Input.action_press("move_right")
	for i: int in range(340):
		await physics_frame
		if game.player.position.x >= x:
			break
	Input.action_release("move_right")

func _jump_right(frames: int) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(frames)
	Input.action_release("jump")
	Input.action_release("move_right")
	await _frames(8)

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
