extends SceneTree
const CATALOG: GearCatalog = preload("res://data/gear/catalog.tres")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var profile: GearProfile = GearProfile.starting(CATALOG)
	_check(profile.items.size() == 2 and profile.equipped().definition_id == "archive_blade", "Starting stash contains both base movesets")
	var a: LootDropData = LootRoller.roll(CATALOG, 12, "one", 3, 0, 2, false)
	var b: LootDropData = LootRoller.roll(CATALOG, 12, "two", 3, 0, 2, false)
	_check(a.item != null and b.item != null, "First enemy in a room guarantees an item")
	_check(a.uid != b.uid and a.item.definition_id == b.item.definition_id and a.item.rarity == b.item.rarity, "Seed reproduces base and rarity, run IDs remain unique")
	var same_affixes: bool = a.item.affixes.size() == b.item.affixes.size()
	for i: int in range(a.item.affixes.size()):
		same_affixes = same_affixes and a.item.affixes[i].id == b.item.affixes[i].id and a.item.affixes[i].value == b.item.affixes[i].value
	_check(same_affixes, "Affix rolls reproduce independently of run identity")
	var valid_rolls: bool = true
	var rarities := PackedInt32Array()
	for seed: int in range(64):
		var roll: LootDropData = LootRoller.roll(CATALOG, seed, "boss", 4, 0, 5, true)
		valid_rolls = valid_rolls and CATALOG.validates(roll.item) and roll.dust == 4
		if roll.item != null and not rarities.has(int(roll.item.rarity)):
			rarities.append(int(roll.item.rarity))
	_check(valid_rolls and rarities.size() == 3, "Boss drops are valid and cover all rarity tiers across seeds")

	var run_loot := RunLoot.new()
	_check(run_loot.collect(a) and not run_loot.collect(a), "Duplicate pickup cannot add loot twice")
	_check(run_loot.items.size() == 1 and run_loot.dust == 1, "Volatile inventory accumulates item and dust")
	var candidate: GearProfile = profile.copy(CATALOG)
	_check(candidate.claim("one", run_loot, CATALOG) and not candidate.claim("one", run_loot, CATALOG), "Extraction claim is idempotent by run ID")
	_check(profile.items.size() == 2 and candidate.items.size() == 3, "Candidate profile isolates pending transaction")
	_check(candidate.equip(a.uid) and candidate.equipped_uid == a.uid, "Collected weapon can be equipped")
	_check(not candidate.upgrade(a.uid) and candidate.dust == 1, "Insufficient dust cannot partially upgrade")
	candidate.dust = 12
	var before: WeaponDefinition = CATALOG.resolve_weapon(candidate.equipped())
	_check(candidate.upgrade(a.uid) and candidate.dust == 9, "Upgrade spends exact dust and increases level")
	var after: WeaponDefinition = CATALOG.resolve_weapon(candidate.equipped())
	_check(after.ground_combo[0].damage == before.ground_combo[0].damage+1, "Upgrade modifies actual weapon damage")
	_check(CATALOG.get_definition(a.item.definition_id).weapon.ground_combo[0].damage < after.ground_combo[0].damage, "Resolved moveset never mutates shared definition")

	var path: String = "user://gear-test-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	var store := GearProfileStore.new(path)
	_check(store.save(candidate), "Profile saves locally")
	var restored: GearProfile = store.load_or_new(CATALOG)
	_check(restored.items.size() == 3 and restored.dust == 9 and restored.equipped_uid == a.uid, "Profile restores item identity, dust and equipment")
	_check(restored.claimed_run_ids.has("one") and not restored.claim("one", run_loot, CATALOG), "Claim ledger persists across save/load")
	_check(restored.upgrade(a.uid) and store.save(restored), "Existing profile can be atomically replaced")
	_check(store.load_or_new(CATALOG).equipped().upgrade_level == 2, "Replacement recovers latest upgrade")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var bad: Dictionary = candidate.to_data()
	bad["dust"] = -1
	_check(GearProfile.from_data(CATALOG, bad) == null, "Invalid profile data is rejected")
	await _live_loot()
	print("GEAR TESTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _live_loot() -> void:
	var game: PigmentGame = load("res://world/game.tscn").instantiate()
	var path: String = "user://gear-live-%s.json" % Crypto.new().generate_random_bytes(8).hex_encode()
	game.profile_path = path
	game.settings_path = ""
	root.add_child(game)
	await _frames(5)
	game.start_expedition(11)
	await _frames(5)
	await _portal(game, 0)
	var run: ExpeditionState = game.expedition
	await _harvest(game)
	_check(run.loot.items.size() > 0 and run.loot.dust >= 2, "Defeated echoes spawn collectable volatile loot")
	_check(game.gear_profile.items.size() == 2 and game.gear_profile.dust == 0, "Pickup stays volatile during expedition")
	var branch: int = 0
	for i: int in range(run.current_room().next_ids.size()):
		if run.graph.rooms[run.current_room().next_ids[i]].definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
			branch = i
	await _portal(game, branch)
	await _harvest(game)
	await _portal(game, 0)
	_check(run.current_room().definition.kind == ExpeditionRoomDefinition.Kind.REFUGE, "Loot can be stabilized at refuge")
	var acquired_uid: String = run.loot.items[0].uid
	var collected_items: int = run.loot.items.size()
	var dust: int = run.loot.dust
	await _portal(game, 0, true)
	_check(game.level.level_id == "village" and game.gear_profile.items.size() == 2 + collected_items, "Extraction transfers collected weapons once to stash")
	_check(game.gear_profile.dust == dust and game.gear_profile.claimed_run_ids.has(run.run_id), "Extraction transfers dust and records claim")
	await _action("inventory")
	_check(game.hud.inventory.visible and not game.player.input_enabled, "I opens the real village stash and locks movement")
	var selected: GearItem = game.gear_profile.find_item(acquired_uid)
	var selected_index: int = game.gear_profile.items.find(selected)
	game.hud.inventory.items.select(selected_index)
	game.hud.inventory._on_selected(selected_index)
	game.hud.inventory.equip_selected()
	_check(game.gear_profile.equipped_uid == acquired_uid, "Inventory equip updates persistent loadout")
	var before_damage: int = game.player.blade.definition.ground_combo[0].damage
	game.hud.inventory.upgrade_selected()
	_check(game.gear_profile.equipped().upgrade_level == 1 and game.player.blade.definition.ground_combo[0].damage == before_damage+1, "Inventory upgrade affects actual combat moveset")
	await _action("inventory")
	_check(not game.hud.inventory.visible and game.player.input_enabled, "Closing stash restores gameplay")
	var restored: GearProfile = game.profile_store.load_or_new(CATALOG)
	_check(restored.equipped_uid == acquired_uid and restored.equipped().upgrade_level == 1, "Live transaction survives reload")
	var stable_count: int = restored.items.size()
	var stable_dust: int = restored.dust
	game.progress.flower_met = true
	var ritual: InteractionPoint = game.level.get_node("InteractionRitual") as InteractionPoint
	game.player.position = ritual.position
	game.player.velocity = Vector2.ZERO
	await _frames(3)
	await _action("interact")
	game.hud.decision.buttons[0].pressed.emit()
	await create_timer(1.1, true, false, true).timeout
	game.start_expedition(11)
	await _frames(4)
	await _portal(game, 0)
	await _harvest(game)
	_check(game.expedition.loot.items.size() > 0, "Next expedition creates new volatile inventory")
	game.player.health.receive(HitData.new(99, Vector2.ZERO, 0, null))
	await create_timer(1.05, true, false, true).timeout
	_check(game.level.level_id == "village" and not game.progress.last_expedition.extracted, "Defeat closes run with lost loot")
	_check(game.gear_profile.items.size() == stable_count and game.gear_profile.dust == stable_dust, "Defeat preserves stable profile and loses volatile drops")
	game.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _harvest(game: PigmentGame) -> void:
	for child: Node in game.level.get_children():
		var echo: MemoryEnemy = child as MemoryEnemy
		if echo != null:
			echo.health.receive(HitData.new(99, Vector2.ZERO, 0, game.player))
	await _frames(6)
	for child: Node in game.level.get_children():
		var drop: LootPickup = child as LootPickup
		if drop != null:
			game.player.position = drop.position + Vector2(0, 12)
			game.player.velocity = Vector2.ZERO
			await _frames(5)

func _portal(game: PigmentGame, index: int, extraction: bool = false) -> void:
	var action: InteractionPoint.ExpeditionAction = InteractionPoint.ExpeditionAction.EXTRACT if extraction else InteractionPoint.ExpeditionAction.NEXT
	for child: Node in game.level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null and point.expedition_action == action and point.route_index == index:
			game.player.position = point.position
			game.player.velocity = Vector2.ZERO
			await _frames(3)
			await _action("interact")
			await _frames(4)
			return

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
