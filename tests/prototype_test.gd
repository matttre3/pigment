extends SceneTree
## Integration checks against the actual game scenes and InputMap.
## Run with: godot --headless --path . --script res://tests/prototype_test.gd

const GAME: PackedScene = preload("res://world/game.tscn")
var game: PigmentGame
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = GAME.instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = ""
	root.add_child(game)
	await _frames(8)
	_check(game.level.level_id == "archive", "F5 starts the playable prologue")
	_check(game.player.is_on_floor(), "Player spawns grounded in Archive")
	_check(game.player.health.current == 5, "HUD/player initial health")
	_check(game.player.blade.runner == game.player.attack_runner, "Weapon node is wired to local runner")
	_check(game.player.blade.definition.ground_combo.size() == 2, "Two authored combo attacks")
	for action: String in ["move_left", "move_right", "jump", "dash", "attack", "interact", "switch_weapon"]:
		_check(InputMap.action_get_events(action).size() >= 2, "InputMap: " + action)

	await _movement()
	await _combat()
	await _game_feel()
	await _adventure()
	Engine.time_scale = 1.0
	# Tear down the real scene and let the audio mixer release active one-shots.
	game.queue_free()
	await process_frame
	await create_timer(0.12, true, false, true).timeout
	print("PIGMENT TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _movement() -> void:
	game.load_level("sandbox")
	await _frames(8)
	var p: PigmentPlayer = game.player
	_check(p.is_on_floor(), "Sandbox spawn grounded")
	var start_x: float = p.position.x
	Input.action_press("move_right")
	await _frames(20)
	_check(p.position.x > start_x + 60 and p.velocity.x >= 290, "Acceleration reaches run speed")
	Input.action_release("move_right")
	await _frames(12)
	_check(absf(p.velocity.x) < 1, "Deceleration stops movement")

	var floor_y: float = p.position.y
	var short_peak: float = floor_y
	Input.action_press("jump")
	await _frames(4)
	Input.action_release("jump")
	for i: int in range(45):
		await physics_frame
		short_peak = minf(short_peak, p.position.y)
	_check(short_peak < floor_y - 20 and p.is_on_floor(), "Short jump and landing")
	var long_peak: float = p.position.y
	Input.action_press("jump")
	for i: int in range(60):
		await physics_frame
		long_peak = minf(long_peak, p.position.y)
	Input.action_release("jump")
	_check(long_peak < short_peak - 35, "Holding jump increases height")
	_check(p.is_on_floor(), "Full jump lands reliably")

	# Step off an actual ledge, then use the remaining coyote window.
	p.position = Vector2(492, 560)
	p.velocity = Vector2.ZERO
	await _frames(4)
	Input.action_press("move_right")
	for i: int in range(20):
		await physics_frame
		if not p.is_on_floor():
			break
	_check(not p.is_on_floor(), "Actual ledge exit detected")
	Input.action_press("jump")
	await _frames(3)
	_check(p.velocity.y < -350, "Coyote jump succeeds just after ledge")
	Input.action_release("jump")
	Input.action_release("move_right")

	# Buffer a press before contact.
	p.position = Vector2(280, 525)
	p.velocity = Vector2(0, 330)
	Input.action_press("jump")
	await _frames(12)
	_check(p.velocity.y < -200 and p.position.y < 555, "Buffered jump launches on landing")
	Input.action_release("jump")

	game.load_level("sandbox")
	await _frames(8)
	p = game.player
	start_x = p.position.x
	Input.action_press("dash")
	await _frames(5)
	_check(p.dashing and p.health.evasive, "Ground dash starts with temporary evasion")
	Input.action_release("dash")
	await _frames(12)
	_check(p.position.x > start_x + 100 and not p.dashing, "Dash covers distance and terminates")
	await _frames(20)

	p.position = Vector2(900, 155)
	p.velocity = Vector2.ZERO
	await _frames(2)
	Input.action_press("dash")
	await _frames(4)
	_check(p.dashing, "Air dash starts while airborne")
	Input.action_release("dash")
	await _frames(27)
	_check(not p.dashing, "Air dash finishes")
	p.position = Vector2(940, -100)
	p.velocity = Vector2.ZERO
	await _frames(2)
	Input.action_press("dash")
	await _frames(3)
	_check(not p.dashing, "Second air dash denied before ground contact")
	Input.action_release("dash")

	# Touch the left side of the first tall sandbox wall.
	p.position = Vector2(1283, 399)
	p.velocity = Vector2(0, 300)
	Input.action_press("move_right")
	await _frames(9)
	_check(p.is_on_wall() and p.wall_sliding and p.velocity.y <= p.wall_slide_speed + 1, "Wall slide clamps descent")
	Input.action_press("jump")
	await _frames(4)
	_check(p.velocity.x < -300 and p.velocity.y < -300, "Wall jump pushes away and up")
	Input.action_release("move_right")
	Input.action_release("jump")
	p.position = Vector2(560, 870)
	await _frames(3)
	_check(p.health.current == 0, "Falling out of bounds defeats the actor")
	await create_timer(1.05, true, false, true).timeout
	_check(game.level.level_id == "sandbox" and game.player.health.current == 5, "Out-of-bounds fall resets sandbox safely")

func _combat() -> void:
	game.load_level("sandbox")
	await _frames(6)
	var p: PigmentPlayer = game.player
	var melee: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	p.position = Vector2(230, 560)
	melee.position = Vector2(295, 560)
	p.facing = 1
	await _frames(3)
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(11)
	_check(melee.health.current == 2, "Real melee hitbox damages opposing hurtbox once")
	_check(melee.state == MemoryEnemy.State.STAGGER, "Hit interrupts enemy and triggers stagger")
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(50)
	_check(not melee.health.is_alive() if is_instance_valid(melee) else true, "Buffered combo delivers finishing hit")

	var hit := HitData.new(1, Vector2(-285, -190), 0.02, null)
	var hp: int = p.health.current
	_check(p.health.receive(hit), "Player accepts damage")
	_check(p.health.current == hp-1 and p.velocity.x < 0, "Damage and knockback applied")
	_check(not p.health.receive(hit) and p.health.current == hp-1, "Invulnerability rejects immediate repeat")
	await _frames(65)
	_check(p.health.receive(hit), "Invulnerability expires")

	game.load_level("sandbox")
	await _frames(5)
	p = game.player
	melee = game.level.get_node("Echo0") as MemoryEnemy
	var ranged: MemoryEnemy = game.level.get_node("Echo1") as MemoryEnemy
	melee.position = Vector2(1900,560)
	p.position = Vector2(225, 560)
	ranged.position = Vector2(460, 560)
	await _frames(20)
	_check(ranged.state == MemoryEnemy.State.WINDUP, "Ranged enemy telegraphs before firing")
	await _frames(100)
	_check(p.health.current < p.health.maximum, "Ranged projectile reaches and damages player")

	game.load_level("sandbox")
	await _frames(5)
	p = game.player
	var airborne_enemy: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	p.position = Vector2(790, 442)
	airborne_enemy.position = Vector2(854, 470)
	p.facing = 1
	p.velocity = Vector2.ZERO
	await _frames(2)
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(18)
	_check(airborne_enemy.health.current < airborne_enemy.health.maximum, "Aerial blade attack reaches nearby enemy")

func _game_feel() -> void:
	game.load_level("sandbox")
	await _frames(8)
	var p: PigmentPlayer = game.player
	_check(p.dash_available(), "Dash meter starts ready on ground")
	Input.action_press("dash")
	await _frames(5)
	Input.action_release("dash")
	Input.action_press("jump")
	await _frames(4)
	_check(not p.dashing and p.velocity.y < -300.0, "Ground dash cancels into a responsive jump")
	_check(not p.health.evasive, "Dash evasion ends on jump cancel")
	Input.action_release("jump")

	game.load_level("sandbox")
	await _frames(6)
	p = game.player
	Input.action_press("dash")
	await _frames(1)
	Input.action_release("dash")
	await _frames(20)
	_check(not p.dash_available() and p.dash_recharge_fraction() > 0.5, "Dash cooldown is reflected in the HUD state")
	Input.action_press("dash")
	await _frames(1)
	Input.action_release("dash")
	await _frames(8)
	_check(p.dashing, "A dash pressed just before cooldown finishes is buffered")

	game.load_level("sandbox")
	await _frames(6)
	p = game.player
	Input.action_press("dash")
	await _frames(6)
	Input.action_release("dash")
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(7)
	_check(p.attack_runner.busy(), "Attack pressed near dash end starts without another press")

	await _action("combat_sandbox")
	await _frames(6)
	p = game.player
	_check(game.level.level_id == "sandbox" and p.position.x >= 1700.0, "F3 lands directly in combat practice")
	_check(game.level.remaining_enemies() == 3, "Expanded sandbox exercises three enemy types")
	await _action("switch_weapon")
	_check(p.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Q equips the scythe in the sandbox")
	_check(p.blade.definition.ground_combo[0].startup > 0.15 and p.blade.definition.ground_combo[0].damage == 2, "Scythe has deliberate timing and heavier damage")
	await _action("restart")
	await _frames(6)
	p = game.player
	_check(p.position.x >= 1700.0 and p.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Combat reset preserves practice spawn and equipped weapon")

	var echo: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	p.position = Vector2(225, 560)
	echo.position = Vector2(340, 560)
	echo.set_physics_process(false)
	p.facing = 1
	await _frames(3)
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(5)
	_check(echo.health.current == 3 and p.attack_runner.busy(), "Heavy swing has a readable windup")
	await _frames(19)
	_check(echo.health.current == 1, "Scythe reaches farther and deals two damage")
	await _frames(12)
	_check(echo.health.current == 1, "One heavy swing cannot repeatedly damage the same target")
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(50)
	_check(not is_instance_valid(echo) or not echo.health.is_alive(), "Heavy follow-up finishes the echo")

	game.load_level("sandbox", "CombatSpawn")
	await _frames(6)
	p = game.player
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _action("switch_weapon")
	_check(p.blade.definition.form == WeaponDefinition.Form.SWORD and not p.attack_runner.busy(), "Changing weapon cancels the previous attack")

	# Both sides of a solid sandbox pillar are within scythe reach.
	await _action("switch_weapon")
	p.position = Vector2(1283, 399)
	p.velocity = Vector2.ZERO
	p.facing = 1
	echo = game.level.get_node("Echo0") as MemoryEnemy
	echo.position = Vector2(1368, 399)
	echo.set_physics_process(false)
	await _frames(3)
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")
	await _frames(25)
	_check(echo.health.current == echo.health.maximum, "Solid terrain blocks overlapping weapon hitboxes")
	await _action("switch_weapon")

	game.load_level("sandbox")
	await _frames(6)
	p = game.player
	var charger: MemoryEnemy = game.level.get_node("Echo2") as MemoryEnemy
	p.position = Vector2(230, 560)
	charger.position = Vector2(460, 560)
	await _frames(15)
	_check(charger.state == MemoryEnemy.State.WINDUP and absf(charger.velocity.x) < 1.0, "Charge enemy clearly winds up while stationary")
	await _frames(32)
	_check(charger.state == MemoryEnemy.State.ATTACK and charger.velocity.x < -400.0, "Charge enemy commits to a fast directional attack")
	await _frames(45)
	_check(p.health.current == 3, "A charge causes two damage, once per attack")
	_check(charger.state == MemoryEnemy.State.RECOVERY, "Charge exposes a recovery window")

	game.load_level("sandbox")
	await _frames(6)
	p = game.player
	charger = game.level.get_node("Echo2") as MemoryEnemy
	p.position = Vector2(215, 560)
	p.facing = 1
	charger.position = Vector2(370, 560)
	await _frames(41)
	Input.action_press("dash")
	await _frames(1)
	Input.action_release("dash")
	await _frames(48)
	_check(p.health.current == 5, "A well-timed dash evades the charging echo")

	game.load_level("village")
	await _frames(6)
	await _action("switch_weapon")
	_check(game.player.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Weapon change is available in the village")
	game.load_level("arena")
	await _frames(6)
	_check(game.player.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Expedition retains the chosen moveset")
	await _action("switch_weapon")
	_check(game.player.blade.definition.form == WeaponDefinition.Form.SCYTHE, "Weapon cannot change during an expedition")
	await _action("prologue")
	await _frames(6)
	_check(game.player.blade.definition.form == WeaponDefinition.Form.SWORD, "New prologue restores the starting blade")

func _adventure() -> void:
	game.progress = HubProgress.new()
	game.load_level("archive")
	await _frames(6)
	var p: PigmentPlayer = game.player
	# Cross the authored first gap using normal inputs.
	var enemy: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	# Combat is covered independently. Keep the echo stationary for the route check.
	enemy.set_physics_process(false)
	await _walk_to(p, 495)
	await _jump_right(48)
	await _frames(6)
	_check(p.position.x > 715 and p.is_on_floor(), "Archive tutorial gap traversable by ordinary jump")
	await _walk_to(p, 1085)
	await _jump_right(42)
	await _frames(6)
	_check(p.position.x > 1165 and p.position.y < 480, "Archive raised ledge reachable with basic jump")
	await _walk_to(p, 1790)
	await _jump_right(48)
	await _frames(6)
	_check(p.position.x > 1980 and p.is_on_floor(), "Archive second gap traversable with basic jump")
	var gate: InteractionPoint = game.level.get_node("Interaction0") as InteractionPoint
	await _walk_to(p, gate.position.x - 42)
	await _frames(6)
	_check(gate.is_near(p.global_position), "Entire Archive tutorial route reaches exit")
	await _interact()
	_check(game.level.level_id == "archive", "Archive exit requires defeating echo")
	enemy.health.receive(HitData.new(99, Vector2.ZERO, 0, p))
	await _frames(3)
	await _interact()
	_check(game.level.level_id == "village", "Exit enters village after combat")
	p = game.player
	var portal: InteractionPoint = game.level.get_node("Interaction2") as InteractionPoint
	p.position = portal.position
	await _frames(3)
	await _interact()
	_check(game.level.level_id == "village", "Village portal awaits first flower dialogue")
	var child: InteractionPoint = game.level.get_node("Interaction0") as InteractionPoint
	p.position = child.position
	await _frames(3)
	await _interact()
	_check(game.hud.is_dialogue_open() and not p.input_enabled, "Child opens dialogue and locks input")
	for i: int in range(child.dialogue.lines.size()):
		await _interact()
	_check(game.progress.flower_met and p.input_enabled and not game.hud.is_dialogue_open(), "Flower dialogue completes, unlocking portal")
	p.position = portal.position
	await _frames(3)
	await _interact()
	_check(game.level.level_id == "expedition" and game.expedition != null, "Village portal opens a seeded expedition")
	game.load_level("arena")
	await _frames(4)
	_check(game.level.remaining_enemies() == 3, "Dedicated arena still spawns mixed encounter")
	p = game.player
	for node: Node in get_nodes_in_group("enemies"):
		var echo: MemoryEnemy = node as MemoryEnemy
		echo.health.receive(HitData.new(99, Vector2.ZERO, 0, p))
	await _frames(4)
	_check(game.progress.trial_completed and game.level.remaining_enemies() == 0, "Arena detects completed encounter")
	var exit: InteractionPoint = game.level.get_node("Interaction1") as InteractionPoint
	p.position = exit.position
	await _frames(3)
	await _interact()
	_check(game.level.level_id == "village" and game.progress.flower_met, "Return preserves session narrative progress")
	game.load_level("arena")
	await _frames(4)
	game.player.health.receive(HitData.new(99, Vector2.ZERO, 0, null))
	await create_timer(1.05, true, false, true).timeout
	_check(game.level.level_id == "village" and game.player.health.current == 5, "Arena defeat returns to safe village")
	_check(game.progress.flower_met, "Defeat preserves first encounter")

func _walk_to(p: PigmentPlayer, destination: float) -> void:
	Input.action_press("move_right")
	for i: int in range(250):
		await physics_frame
		if p.position.x >= destination:
			break
	Input.action_release("move_right")

func _jump_right(count: int) -> void:
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(count)
	Input.action_release("jump")
	Input.action_release("move_right")

func _interact() -> void:
	await _action("interact")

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
