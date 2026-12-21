extends SceneTree

const SANDBOX: PackedScene = preload("res://world/experiments/isometric_sandbox.tscn")
var game: IsometricSandbox
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = SANDBOX.instantiate() as IsometricSandbox
	root.add_child(game)
	await _frames(5)
	_check(game.profile_path.is_empty() and game.settings_path.is_empty(), "Sandbox uses an isolated profile")
	_check(game.player is PlanarPlayer and not game.player.camera.enabled, "Existing planar physics is used with the experimental view")
	_check(game.level.remaining_enemies() == 2, "Two live archetypes are present")
	var melee: MemoryEnemy = game.level.get_node("MeleeEcho")
	var ranged: MemoryEnemy = game.level.get_node("RangedEcho")
	_check(melee.encounter.navigation.walkable(melee.position) and ranged.encounter.navigation.walkable(ranged.position), "Both enemies have shared planar navigation")
	melee.set_physics_process(false)
	ranged.set_physics_process(false)
	await _projection_and_movement()
	await _dash_and_occlusion()
	await _weapons_and_warning(melee, ranged)
	await _gates(ranged)
	game.queue_free()
	await process_frame
	await _frames(3)
	print("ISOMETRIC SANDBOX TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _projection_and_movement() -> void:
	var actor := game.player as PlanarPlayer
	var view: IsometricView = game.view
	var rect := Rect2(game.level.bounds)
	for yaw: float in [0.0, 30.0, 45.0, 60.0, 90.0]:
		var area := Rect2(40, 140, 1072, 450)
		var transform: Transform2D = GroundProjection.fit(rect, area, yaw, 0.58, 1.1)
		var valid: bool = true
		for point: Vector2 in GroundProjection.corners(rect):
			var projected: Vector2 = transform * point
			valid = valid and (transform.affine_inverse() * projected).distance_to(point) < 0.001 and area.grow(0.1).has_point(projected)
		_check(valid, "Ground projection fits and roundtrips the room at yaw %.0f" % yaw)
	var directions: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2(1,1).normalized(), Vector2(-1,1).normalized(), Vector2(-1,-1).normalized(), Vector2(1,-1).normalized()]
	for direction: Vector2 in directions:
		actor.position = Vector2(159, 465)
		actor.velocity = Vector2.ZERO
		var before: Vector2 = actor.position
		_press_vector("move", direction)
		await _frames(13)
		_release_vector("move")
		var delta: Vector2 = view.projection.basis_xform(actor.position - before)
		_check(delta.length() > 8.0 and delta.normalized().dot(direction) > 0.985, "Screen movement follows " + str(direction))
		var analog: Vector2 = actor.map_screen_direction(direction * 0.48)
		_check(absf(analog.length() - 0.48) < 0.001, "Analog magnitude is preserved for " + str(direction))
		await _frames(7)
	actor.velocity = Vector2.ZERO
	var place: Vector2 = actor.position
	var health: int = actor.health.current
	var body: Shape2D = (actor.get_node("BodyShape") as CollisionShape2D).shape
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	_check(view.planar_preview and actor.position == place and actor.health.current == health and (actor.get_node("BodyShape") as CollisionShape2D).shape == body, "Tab changes presentation without replacing physics, health, or actor")
	var target := Vector2(323, 467)
	_check((actor.screen_to_plane * view.screen_point(target)).is_equal_approx(target), "Pointer picking inverts the planar preview")
	game.set_planar_preview(false)
	_check((actor.screen_to_plane * view.screen_point(target)).is_equal_approx(target), "Pointer picking inverts the isometric view")

func _dash_and_occlusion() -> void:
	var actor := game.player as PlanarPlayer
	actor.position = Vector2(80, 460)
	actor.aim_direction = Vector2.LEFT
	actor.velocity = Vector2.ZERO
	Input.action_press("planar_dash")
	await _frames(2)
	Input.action_release("planar_dash")
	_check(actor.dashing and actor.health.evasive, "Dash grants the ordinary evasive window")
	await _frames(20)
	_check(actor.position.x >= 46.0 and not actor.dashing, "Dash stops at the original wall collider")
	var wall := Rect2(Vector2(312.5, 247.5), Vector2(105, 105))
	var found: bool = false
	for x: int in range(250, 480, 10):
		for y: int in range(185, 415, 10):
			var point := Vector2(x, y)
			if wall.grow(18).has_point(point):
				continue
			actor.position = point
			if is_equal_approx(game.view.wall_opacity(wall, 108.0), game.view.occlusion_alpha):
				found = true
				break
		if found:
			break
	_check(found, "A tall obstacle becomes transparent when it would cover a walkable player position")
	actor.position = Vector2(500, 500)
	_check(is_equal_approx(game.view.wall_opacity(wall, 108.0), 1.0), "A distant obstacle stays opaque")
	await _frames(30)

func _weapons_and_warning(melee: MemoryEnemy, ranged: MemoryEnemy) -> void:
	var actor := game.player as PlanarPlayer
	actor.position = Vector2(165, 450)
	actor.velocity = Vector2.ZERO
	melee.position = Vector2(227, 450)
	var hp: int = melee.health.current
	var direction: Vector2 = game.view.projection.basis_xform(Vector2.RIGHT).normalized()
	_press_vector("aim", direction)
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	_check(actor.attack_runner.busy() and actor.attack_runner.direction_vector.dot(Vector2.RIGHT) > 0.99, "Stick aim locks the attack on the logical target")
	var collider: CollisionShape2D = actor.attack_runner.collider
	var vertex: Vector2 = collider.global_transform * Vector2(25, 10)
	_check((actor.screen_to_plane * (game.view.projection * collider.global_transform * Vector2(25, 10))).is_equal_approx(vertex), "Projected attack rectangle follows the actual collider transform")
	await create_timer(0.7, true, false, true).timeout
	_release_vector("aim")
	_check(melee.health.current < hp, "The existing blade damages the aimed enemy in isometric view")
	game._switch_weapon()
	_check(actor.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Second moveset is equipped through the normal gear flow")
	if melee.health.is_alive():
		melee.position = Vector2(237, 450)
		actor.velocity = Vector2.ZERO
		_press_vector("aim", direction)
		Input.action_press("attack")
		await _frames(2)
		Input.action_release("attack")
		await create_timer(0.85, true, false, true).timeout
		_release_vector("aim")
		_check(not melee.health.is_alive(), "Scythe completes the encounter through the same hitbox system")
	else:
		_check(false, "Melee enemy remains for the second weapon check")
	# Enable a real ranged windup and projectile in a clear lane.
	actor.position = Vector2(660, 485)
	actor.velocity = Vector2.ZERO
	ranged.position = Vector2(660, 260)
	ranged.set_physics_process(true)
	var saw_warning: bool = false
	var saw_projectile: bool = false
	for frame: int in range(105):
		if ranged.state == MemoryEnemy.State.WINDUP:
			saw_warning = true
		for node: Node in game.level.get_children():
			if node is InkProjectile:
				saw_projectile = true
		if saw_warning and saw_projectile:
			break
		await _frames(1)
	_check(saw_warning and saw_projectile, "Ranged enemy telegraphs and fires a real projectile")
	ranged.set_physics_process(false)

func _gates(ranged: MemoryEnemy) -> void:
	var old_player: PigmentPlayer = game.player
	var gate: InteractionPoint = game.level.get_node("SwitchAndRepeat")
	game._interact(game.level.get_node("Repeat"))
	game._interact(gate)
	_check(game.player == old_player, "Both gates are locked during the encounter")
	ranged.health.force_defeat()
	await create_timer(0.45, true, false, true).timeout
	# The dead enemy's animation/timer needs its normal physics tick.
	if is_instance_valid(ranged):
		ranged.set_physics_process(true)
	await create_timer(0.45, true, false, true).timeout
	_check(game.level.remaining_enemies() == 0, "Clearing the two enemies unlocks the gates")
	game._interact(gate)
	await _frames(3)
	_check(game.player != old_player and game.level.remaining_enemies() == 2 and game.player.blade.definition.form == WeaponDefinition.Form.SWORD, "Second gate switches weapons and reloads the same encounter")
	_check(not game.view.planar_preview and game.player.screen_to_plane.is_equal_approx(game.view.projection.affine_inverse()), "The new actor keeps the experimental projection after reset")
	var new_player: PigmentPlayer = game.player
	for node: Node in game.level.get_children():
		if node is MemoryEnemy:
			node.health.force_defeat()
	await create_timer(0.45, true, false, true).timeout
	game._interact(game.level.get_node("Repeat"))
	await _frames(3)
	_check(game.player != new_player and game.level.remaining_enemies() == 2 and game.player.blade.definition.form == WeaponDefinition.Form.SWORD, "First gate replays the encounter with the same weapon")

func _press_vector(prefix: String, vector: Vector2) -> void:
	Input.action_press(prefix + ("_right" if vector.x >= 0 else "_left"), absf(vector.x))
	Input.action_press(prefix + ("_down" if vector.y >= 0 else "_up"), absf(vector.y))

func _release_vector(prefix: String) -> void:
	for direction: String in ["_left", "_right", "_up", "_down"]:
		Input.action_release(prefix + direction)

func _frames(count: int) -> void:
	for index: int in range(count):
		await physics_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + description)
	else:
		failures += 1
		printerr("FAIL  " + description)
