extends SceneTree

const CATALOG: GearCatalog = preload("res://data/gear/catalog.tres")
var game: PigmentGame
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_migration_and_rules()
	game = load("res://world/game.tscn").instantiate() as PigmentGame
	game.profile_path = ""
	game.settings_path = ""
	root.add_child(game)
	await _frames(5)
	await _live_unlocks()
	await _combat_effects()
	game.queue_free()
	await process_frame
	await create_timer(0.15, true, false, true).timeout
	print("PIGMENT SYSTEM TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _migration_and_rules() -> void:
	var old: GearProfile = GearProfile.starting(CATALOG)
	old.dust = 12
	old.claimed_run_ids.append("legacy-run")
	old.equip(old.items[1].uid)
	var data: Dictionary = old.to_data()
	data["save_version"] = 1
	for key: String in ["unlocked_cores", "learned_recipes", "fragments"]:
		data.erase(key)
	for item: Dictionary in data["items"]:
		item.erase("infusion_id")
	var path: String = "user://pigment-migration-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var store := GearProfileStore.new(path)
	var profile: GearProfile = store.load_or_new(CATALOG)
	_check(profile.dust == 12 and profile.equipped().definition_id == "urn_scythe" and profile.claimed_run_ids.has("legacy-run"), "Version-one save retains loot, weapon and claims")
	_check(profile.fragments.crimson == 0 and profile.unlocked_cores.is_empty(), "Migration starts pigment progress cleanly")
	_check(not profile.learn_blue_trial(), "Blue altar requires first core")
	var loot := RunLoot.new()
	loot.discover_core(PigmentCatalog.CRIMSON)
	loot.discover_core(PigmentCatalog.CRIMSON)
	loot.fragments.crimson = 4
	_check(profile.claim("red-run", loot, CATALOG) and not profile.claim("red-run", loot, CATALOG), "Core and pigment payout share idempotent extraction transaction")
	_check(profile.unlocked_cores.size() == 1 and profile.fragments.crimson == 4, "Core and fragments remain distinct")
	_check(profile.learn_blue_trial() and not profile.learn_blue_trial() and profile.fragments.azure == 4, "Blue trial gives its grant once")
	var uid: String = profile.items[0].uid
	_check(profile.infuse(uid, PigmentCatalog.CRIMSON, CATALOG) and profile.fragments.crimson == 2, "Crimson infusion consumes fragments")
	_check(not profile.infuse(uid, PigmentCatalog.CRIMSON, CATALOG) and profile.fragments.crimson == 2, "Identical infusion cannot spend twice")
	var copy: GearProfile = profile.copy(CATALOG)
	_check(profile.fuse(uid, PigmentCatalog.CRIMSON, PigmentCatalog.AZURE, CATALOG), "Red plus blue fuses to violet")
	_check(copy.fuse(uid, PigmentCatalog.AZURE, PigmentCatalog.CRIMSON, CATALOG), "Blue plus red uses same recipe")
	_check(profile.find_item(uid).infusion_id == copy.find_item(uid).infusion_id and profile.fragments.crimson == 0 and profile.fragments.azure == 2 and copy.fragments.to_data() == profile.fragments.to_data(), "Fusion is commutative with identical costs")
	_check(profile.learned_recipes.has(PigmentCatalog.VIOLET), "Fusion discovery is conserved separately")
	_check(not profile.infuse(uid, PigmentCatalog.CRIMSON, CATALOG) and profile.find_item(uid).infusion_id == PigmentCatalog.VIOLET, "Insufficient fragments cannot replace an infusion")
	_check(CATALOG.resolve_weapon(profile.find_item(uid)).infusion.id == PigmentCatalog.VIOLET and CATALOG.get_definition(profile.find_item(uid).definition_id).weapon.infusion == null, "Resolved moveset retains own infusion, shared archetype neutral")
	_check(store.save(profile) and store.load_or_new(CATALOG).find_item(uid).infusion_id == PigmentCatalog.VIOLET, "Migration saves and restores v2 infusions")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(profile.infuse(uid, "", CATALOG) and profile.fragments.crimson == 0, "Neutral removal does not mint fragments")

func _live_unlocks() -> void:
	# Two boss victories, the first lost at death and the second stabilized.
	for attempt: int in range(2):
		game.start_expedition(11)
		await _frames(5)
		await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
		while game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
			var branch: int = 0
			for i: int in range(game.expedition.current_room().next_ids.size()):
				if game.expedition.graph.rooms[game.expedition.current_room().next_ids[i]].definition.kind == ExpeditionRoomDefinition.Kind.TRAVERSAL:
					branch = i
			await _clear_room()
			await _portal(InteractionPoint.ExpeditionAction.NEXT, branch)
		await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
		await _portal(InteractionPoint.ExpeditionAction.NEXT, 0)
		_check(game.expedition.current_room().definition.kind == ExpeditionRoomDefinition.Kind.BOSS, "Reaches boss in live expedition")
		await _clear_room()
		_check(game.expedition.loot.pending_cores.has(PigmentCatalog.CRIMSON) and game.gear_profile.unlocked_cores.is_empty(), "Boss gives pending stateless red core")
		var pickup: LootPickup
		for child: Node in game.level.get_children():
			if child is LootPickup:
				pickup = child
				break
		_check(pickup != null and pickup.drop.fragments.crimson == 4, "Boss drops physical crimson fragments")
		if pickup != null:
			game.player.position = pickup.position + Vector2(0,12)
			game.player.velocity = Vector2.ZERO
			await _frames(6)
		_check(game.expedition.loot.fragments.crimson == 4 and game.gear_profile.fragments.crimson == 0, "Pickup remains volatile before extraction")
		if attempt == 0:
			game.player.health.receive(HitData.new(20, Vector2.ZERO, 0, null))
			await create_timer(1.05, true, false, true).timeout
			_check(game.gear_profile.unlocked_cores.is_empty() and game.gear_profile.fragments.crimson == 0, "Defeat before extraction loses pending core and fragments")
		else:
			await _portal(InteractionPoint.ExpeditionAction.EXTRACT, 0)
			_check(game.gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON) and game.gear_profile.fragments.crimson == 4, "Boss extraction stabilizes crimson core and fragments")
	game.progress.flower_met = true
	await _interact_at(game.level.get_node("InteractionBlue") as InteractionPoint)
	_check(game.gear_profile.unlocked_cores.has(PigmentCatalog.AZURE) and game.gear_profile.fragments.azure == 4, "Physical altar unlocks blue once")
	await _interact_at(game.level.get_node("InteractionBlue") as InteractionPoint)
	_check(game.gear_profile.fragments.azure == 4, "Repeated altar interaction cannot duplicate grant")
	await _interact_at(game.level.get_node("InteractionLab") as InteractionPoint)
	_check(game.hud.lab.visible and not game.player.input_enabled, "Laboratory opens through actual village interaction")
	game.hud.lab._select_formula(1)
	game.hud.lab.apply_selected()
	_check(game.gear_profile.equipped().infusion_id == PigmentCatalog.CRIMSON and game.gear_profile.fragments.crimson == 2, "Lab applies crimson to the chosen instance")
	game.hud.lab._select_formula(3)
	game.hud.lab.apply_selected()
	_check(game.player.blade.definition.infusion.id == PigmentCatalog.VIOLET and game.gear_profile.fragments.crimson == 0 and game.gear_profile.fragments.azure == 2, "Lab fuses and equips violet effect")
	game._close_lab()
	_check(game.player.input_enabled and not game.hud.lab.visible, "Closing lab restores movement")

func _combat_effects() -> void:
	# A fresh sandbox for each effect. Stationary enemies isolate timing.
	var p: PigmentPlayer = await _prepare(PigmentCatalog.CRIMSON)
	var target: MemoryEnemy = game.level.get_node("Echo0") as MemoryEnemy
	target.position = Vector2(340,560)
	await _frames(3)
	Input.action_press("dash")
	await _frames(8)
	Input.action_release("dash")
	_check(target.health.current == 2, "Crimson dash damages a crossed enemy once")
	await _frames(18)

	p = await _prepare(PigmentCatalog.CRIMSON)
	target = game.level.get_node("Echo0") as MemoryEnemy
	target.position = Vector2(296,560)
	target.health.restore_to(1)
	p.health.receive(HitData.new(1, Vector2.ZERO, 0, null))
	await _frames(12)
	await _attack()
	await _frames(23)
	_check(p.health.current == 5, "Crimson weapon kill recovers one health")

	p = await _prepare(PigmentCatalog.AZURE)
	target = game.level.get_node("Echo0") as MemoryEnemy
	target.position = Vector2(296,560)
	await _frames(3)
	await _attack()
	await _frames(12)
	_check(target.health.current == 2, "Azure direct strike before delayed echo")
	await _frames(30)
	_check(target.health.current == 1, "Azure echo repeats one damage after a delay")

	p = await _prepare(PigmentCatalog.AZURE)
	target = game.level.get_node("Echo0") as MemoryEnemy
	target.position = Vector2(255,560)
	await _frames(3)
	Input.action_press("dash")
	await _frames(9)
	Input.action_release("dash")
	_check(target.health.current == 3, "Azure dash does not deal immediate crossing damage")
	await _frames(26)
	_check(target.health.current == 2, "Azure dash echo fires at its departure point")

	p = await _prepare(PigmentCatalog.VIOLET)
	target = game.level.get_node("Echo0") as MemoryEnemy
	target.position = Vector2(296,560)
	target.health.maximum = 10
	target.health.restore()
	await _frames(3)
	await _attack()
	await _frames(12)
	await _attack()
	await _frames(57)
	_check(target.health.current == 5, "Violet finisher deals combo damage plus its two-point echo")

	p = await _prepare(PigmentCatalog.VIOLET)
	target = game.level.get_node("Echo0") as MemoryEnemy
	target.position = Vector2(340,560)
	await _frames(3)
	Input.action_press("dash")
	await _frames(9)
	Input.action_release("dash")
	_check(target.health.current == 3, "Violet dash marks without instant damage")
	await _frames(30)
	_check(target.health.current == 2, "Violet echo strikes the marked crossed target")

func _prepare(id: String) -> PigmentPlayer:
	game.load_level("sandbox")
	await _frames(6)
	var p: PigmentPlayer = game.player
	var item := GearItem.new("test:" + id, "archive_blade")
	item.infusion_id = id
	p.equip_weapon(CATALOG.resolve_weapon(item))
	p.position = Vector2(230,560)
	p.facing = 1
	(game.level.get_node("Echo0") as MemoryEnemy).set_physics_process(false)
	return p

func _attack() -> void:
	Input.action_press("attack")
	await _frames(1)
	Input.action_release("attack")

func _clear_room() -> void:
	for child: Node in game.level.get_children():
		var echo: MemoryEnemy = child as MemoryEnemy
		if echo != null:
			echo.health.receive(HitData.new(99, Vector2.ZERO, 0, game.player))
	await _frames(6)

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
	await _frames(4)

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
