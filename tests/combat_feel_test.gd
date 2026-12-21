extends SceneTree

const GAME: PackedScene = preload("res://world/planar_spatial_game.tscn")
var game: PigmentGame
var checks: int = 0
var failures: int = 0
var dodges: int = 0
var phases: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = GAME.instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = ""
	root.add_child(game)
	await _frames(8)
	await _controller()
	await _navigation()
	await _group()
	await _ranged()
	await _ambush()
	await _hazards()
	await _variants()
	await _custodian()
	game.queue_free()
	await process_frame
	await _frames(3)
	print("COMBAT FEEL TESTS: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)

func _controller() -> void:
	var player: PlanarPlayer = game.player as PlanarPlayer
	var enemy: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	enemy.set_physics_process(false)
	player.perfect_dodged.connect(func(_point: Vector2) -> void: dodges += 1)
	player.position = Vector2(220,320)
	Input.action_press("move_right")
	Input.action_press("planar_dash")
	await _frames(3)
	var before: int = player.health.current
	player.health.receive(HitData.new(1,Vector2.ZERO,0.0,enemy))
	player.health.receive(HitData.new(1,Vector2.ZERO,0.0,enemy))
	_check(player.dashing and player.health.current == before and dodges == 1, "Overlapping hazards trigger perfect-dodge feedback once per evasive dash")
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	Input.action_release("planar_dash")
	Input.action_release("move_right")
	var buffered: bool = false
	for i: int in range(20):
		await physics_frame
		if not player.dashing and player.attack_runner.busy():
			buffered = true
			break
	_check(buffered, "Attack buffered during dash starts immediately after recovery")
	await _frames(38)
	Input.action_press("planar_dash")
	await _frames(3)
	player.health.receive(HitData.new(1,Vector2.ZERO,0.0,enemy))
	_check(dodges == 2, "A later dodge can trigger feedback again")
	Input.action_release("planar_dash")
	await _frames(36)
	_check(is_equal_approx(player.camera.zoom.x,player.camera.wide_zoom), "Wide archive uses contextual camera zoom")

func _navigation() -> void:
	game.load_level("archive")
	await _frames(6)
	var enemy: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	var player: PigmentPlayer = game.player
	player.position = Vector2(500,70)
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.health.evasive = true
	enemy.position = Vector2(500,315)
	enemy.velocity = Vector2.ZERO
	var navigation: PlanarNavigation = enemy.encounter.navigation
	_check(not navigation.clear_segment(enemy.position,player.position), "Pillar blocks a direct ground path")
	var waypoint: Vector2 = navigation.waypoint(enemy.position,player.position)
	_check(absf(waypoint.x-500)>75, "The clearance grid computes a route around the obstacle")
	var detour: float = 0.0
	for i: int in range(330):
		await physics_frame
		detour = maxf(detour,absf(enemy.position.x-500))
		if enemy.state == MemoryEnemy.State.WINDUP:
			break
	_check(detour >= 85.0 and enemy.state == MemoryEnemy.State.WINDUP, "Enemy physically navigates around the pillar and reacquires the target")

func _group() -> void:
	game.load_level("arena")
	await _frames(6)
	var player: PigmentPlayer = game.player
	player.position = Vector2(620,320)
	player.set_physics_process(false)
	player.health.evasive = true
	var melee: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	var ranged: MemoryEnemy = game.level.get_node("Echo1") as MemoryEnemy
	var charger: MemoryEnemy = game.level.get_node("Echo2") as MemoryEnemy
	melee.position = Vector2(535,320)
	ranged.position = Vector2(620,150)
	charger.position = Vector2(850,320)
	var peak: int = 0
	var committed_ids: Dictionary = {}
	for i: int in range(120):
		await physics_frame
		var committed: int = 0
		for enemy: MemoryEnemy in [melee,ranged,charger]:
			if enemy.state == MemoryEnemy.State.WINDUP or enemy.state == MemoryEnemy.State.ATTACK:
				committed += 1
				committed_ids[enemy.name] = true
		peak = maxi(peak,committed)
	_check(peak == 2, "Group combat limits simultaneous attack commitments to two")
	_check(committed_ids.size() == 3, "All three group members can take a turn attacking")
	var extra: MemoryEnemy = (load("res://enemies/planar_charger.tscn") as PackedScene).instantiate()
	extra.position = Vector2(400,370)
	game.level.add_child(extra)
	extra.target = player
	extra.encounter = charger.encounter
	charger.encounter.enemies.append(extra)
	charger.state = MemoryEnemy.State.WINDUP
	_check(not extra.encounter.can_commit(extra), "Two chargers cannot commit simultaneously")
	charger.state = MemoryEnemy.State.PATROL
	extra.queue_free()

func _ranged() -> void:
	game.load_level("arena")
	await _frames(6)
	var player: PigmentPlayer = game.player
	player.position = Vector2(980,200)
	player.set_physics_process(false)
	player.health.evasive = true
	var ranged: MemoryEnemy = game.level.get_node("Echo1") as MemoryEnemy
	for child: Node in game.level.get_children():
		var enemy: MemoryEnemy = child as MemoryEnemy
		if enemy != null and enemy != ranged:
			enemy.set_physics_process(false)
	ranged.position = Vector2(740,200)
	var first: bool = false
	for i: int in range(90):
		await physics_frame
		if ranged.state == MemoryEnemy.State.WINDUP:
			first = true
			break
	_check(first and ranged.shot_angles.size() == 1, "Ranged enemy announces a single projectile first")
	var fan: bool = false
	for i: int in range(210):
		await physics_frame
		if ranged.state == MemoryEnemy.State.WINDUP and ranged.shot_angles.size() == 3:
			fan = true
			break
	_check(fan and ranged.shot_angles[0] < 0 and ranged.shot_angles[2] > 0, "Second windup telegraphs a three-projectile fan")
	for i: int in range(90):
		await physics_frame
		if ranged.state == MemoryEnemy.State.RECOVERY:
			break
	var shots: int = 0
	for node: Node in game.level.get_children():
		if node is InkProjectile:
			shots += 1
	_check(shots >= 3, "Fan creates three distinct physical projectiles at the announced angles")

func _ambush() -> void:
	var room: PackedScene = load("res://world/planar/rooms/broken_vault.tscn")
	game._load_scene(room)
	await _frames(6)
	var ambusher: MemoryEnemy = game.level.get_node("Echo1") as MemoryEnemy
	_check(ambusher.state == MemoryEnemy.State.DORMANT and not ambusher.hurtbox.monitorable, "Ambush begins as a visible dormant seal, with hurtbox disabled")
	game.player.position = ambusher.position + Vector2(-190,0)
	await _frames(5)
	_check(ambusher.state == MemoryEnemy.State.AWAKENING and not ambusher.hurtbox.monitorable, "Approach starts a readable awakening warning")
	await _frames(42)
	_check(ambusher.is_awake() and ambusher.hurtbox.monitorable, "Awakened enemy becomes a regular combat target")

func _hazards() -> void:
	game.load_level("sandbox")
	await _frames(6)
	for node: Node in game.level.get_children():
		if node is MemoryEnemy:
			(node as MemoryEnemy).set_physics_process(false)
	var hazard: InkHazard = game.level.get_node("Hazard0") as InkHazard
	var player: PlanarPlayer = game.player as PlanarPlayer
	player.position = hazard.position
	await _frames(10)
	_check(hazard.state == InkHazard.State.WARNING and player.health.current == 5, "Entering a trap triggers a harmless warning")
	for i: int in range(80):
		await physics_frame
		if hazard.state == InkHazard.State.ACTIVE:
			break
	_check(player.health.current == 4, "An active ink pulse deals one ground-plane hit")
	await _frames(20)
	_check(player.health.current == 4, "One hazard pulse cannot damage repeatedly")
	game.load_level("sandbox")
	await _frames(6)
	for node: Node in game.level.get_children():
		if node is MemoryEnemy:
			(node as MemoryEnemy).set_physics_process(false)
	hazard = game.level.get_node("Hazard0")
	player = game.player as PlanarPlayer
	player.position = hazard.position - Vector2(114,0)
	var count: int = dodges
	player.perfect_dodged.connect(func(_point: Vector2) -> void: dodges += 1)
	for i: int in range(90):
		await physics_frame
		if hazard.state == InkHazard.State.WARNING and hazard._remaining < 0.105:
			break
	Input.action_press("move_right")
	Input.action_press("planar_dash")
	await _frames(10)
	Input.action_release("planar_dash")
	Input.action_release("move_right")
	_check(player.health.current == 5 and dodges == count+1, "A correctly timed dash avoids a live hazard and confirms the dodge")

func _variants() -> void:
	var first: String = await _first_combat_signature(8)
	var repeat: String = await _first_combat_signature(8)
	_check(first == repeat and not first.is_empty(), "Same seed recreates the exact enemy variants in its first combat chamber")
	var distinct: Dictionary = {}
	var fixed_slot: bool = true
	for seed: int in range(64):
		var graph: ExpeditionGraph = ExpeditionGenerator.generate(game.expedition_catalog,seed)
		for room_id: int in range(graph.rooms.size()):
			var definition: ExpeditionRoomDefinition = graph.rooms[room_id].definition
			if definition.id != "gallery":
				continue
			game.expedition = ExpeditionState.new(graph,5)
			game.expedition.current_id = room_id
			game.expedition.visited_ids.append(room_id)
			game._load_scene(definition.scene)
			await _frames(2)
			var alternate: MemoryEnemy = game.level.get_node("Echo1") as MemoryEnemy
			var fixed: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
			distinct[alternate.kind] = true
			fixed_slot = fixed_slot and fixed.kind == MemoryEnemy.Kind.MELEE
			break
		if distinct.size() >= 2:
			break
	_check(distinct.size() >= 2 and fixed_slot, "Distinct seeds vary the authored gallery slot while preserving its fixed encounter")
	game.expedition = null

func _first_combat_signature(seed: int) -> String:
	game.load_level("village")
	game.start_expedition(seed)
	await _frames(5)
	var route: int = game.expedition.graph.route_to(0,game.expedition.graph.main_path[1])
	var door: InteractionPoint = game.level.get_node("Route%d" % route)
	game.player.position = door.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	await _action("interact")
	await _frames(5)
	return _enemy_signature()

func _enemy_signature() -> String:
	var entries := PackedStringArray()
	for child: Node in game.level.get_children():
		var enemy: MemoryEnemy = child as MemoryEnemy
		if enemy != null:
			entries.append("%s:%d:%s" % [enemy.name,enemy.kind,str(enemy.ambush_radius)])
	return "|".join(entries)

func _custodian() -> void:
	game._load_scene(load("res://world/planar/rooms/custodian.tscn"))
	await _frames(5)
	var boss: PlanarCustodian = game.level.get_node("Echo0") as PlanarCustodian
	var player: PigmentPlayer = game.player
	player.position = boss.position + Vector2(0,-95)
	player.set_physics_process(false)
	player.health.evasive = true
	boss.phase_changed.connect(func(_phase: int) -> void: phases += 1)
	await _frames(8)
	_check(boss.phase == 1 and boss.state == MemoryEnemy.State.WINDUP and boss.melee_definition == boss.sweep,"Custodian opens with the committed sweep")
	boss.health.receive(HitData.new(6,Vector2.ZERO,0,player))
	_check(boss.phase == 2 and phases == 1 and boss.state == MemoryEnemy.State.WINDUP and boss.melee_definition == boss.sweep, "Threshold changes phase exactly once without interrupting an announced attack")
	for i: int in range(270):
		await physics_frame
		if boss.state == MemoryEnemy.State.WINDUP and boss.melee_definition == boss.pulse:
			break
	_check(boss.state == MemoryEnemy.State.WINDUP and boss.melee_definition == boss.pulse, "Second phase introduces the radial collapse")
	player.position = boss.position + Vector2(0,105)
	player.health.restore()
	player.health.evasive = false
	for i: int in range(120):
		await physics_frame
		if boss.runner.active():
			break
	_check(boss.runner.collider.shape is CircleShape2D, "Radial attack uses an actual circle collider")
	await _frames(5)
	_check(player.health.current == 3 and player.velocity.y > 0, "Radial collapse hits behind the enemy and knocks outward")
	player.health.evasive = true
	for i: int in range(250):
		await physics_frame
		if boss.runner.active() and boss.melee_definition == boss.rush:
			break
	_check(boss.melee_definition == boss.rush and boss.runner.collider.shape is RectangleShape2D, "Next rush returns to a directional hitbox")
	_check(phases == 1, "Phase notification is idempotent")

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
