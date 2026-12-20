class_name PigmentGame
extends Node2D

@export_enum("archive", "sandbox", "village", "arena") var initial_level: String = "archive"
@export var player_scene: PackedScene
@export var archive_scene: PackedScene
@export var sandbox_scene: PackedScene
@export var village_scene: PackedScene
@export var arena_scene: PackedScene
@export var gear_catalog: GearCatalog
@export var profile_path: String = "user://pigment_gear_v1.json"
@export var expedition_catalog: ExpeditionCatalog
@export var expedition_seed_override: int = -1

@onready var level_holder: Node2D = $Level
@onready var hud: PigmentHUD = $HUD

var progress: HubProgress = HubProgress.new()
var level: PrototypeLevel
var player: PigmentPlayer
var feedback: CombatFeedback
var expedition: ExpeditionState
var gear_profile: GearProfile
var profile_store: GearProfileStore
var _sandbox_arrival: String = ""
var _transitioning: bool = false
var _dialogue_point: InteractionPoint
var _hitstop_deadline: int = 0
var _last_enemies: int = -1

func _ready() -> void:
	profile_store = GearProfileStore.new(profile_path)
	gear_profile = profile_store.load_or_new(gear_catalog)
	hud.dialogue_closed.connect(_on_dialogue_closed)
	hud.inventory.equip_requested.connect(_equip_gear)
	hud.inventory.upgrade_requested.connect(_upgrade_gear)
	hud.inventory.closed.connect(_close_inventory)
	hud.lab.infusion_requested.connect(_infuse_gear)
	hud.lab.closed.connect(_close_lab)
	load_level(initial_level)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _process(_delta: float) -> void:
	if _hitstop_deadline > 0 and Time.get_ticks_msec() >= _hitstop_deadline:
		Engine.time_scale = 1.0
		_hitstop_deadline = 0
	if _transitioning or not is_instance_valid(player) or not is_instance_valid(level):
		return
	var count: int = level.remaining_enemies()
	if count != _last_enemies:
		_last_enemies = count
		_update_objective(count)
	hud.update_dash(player.dash_available(), player.dash_recharge_fraction())
	if not hud.is_dialogue_open():
		var point: InteractionPoint = level.closest_interaction(player.global_position)
		hud.show_prompt(_prompt_for(point))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or _transitioning:
		return
	if hud.lab.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_lab()
		return
	if hud.inventory.visible:
		if event.is_action_pressed("inventory") or event.is_action_pressed("ui_cancel"):
			_close_inventory()
		elif event.is_action_pressed("upgrade_item"):
			hud.inventory.upgrade_selected()
		return
	if event.is_action_pressed("inventory"):
		_open_inventory()
	elif event.is_action_pressed("sandbox"):
		load_level("sandbox")
	elif event.is_action_pressed("combat_sandbox"):
		load_level("sandbox", "CombatSpawn")
	elif event.is_action_pressed("expedition_test"):
		start_expedition(expedition_seed_override)
	elif event.is_action_pressed("arena_test"):
		load_level("arena")
	elif event.is_action_pressed("prologue"):
		expedition = null
		progress = HubProgress.new()
		load_level("archive")
	elif event.is_action_pressed("restart"):
		if expedition != null:
			hud.show_notice("La spedizione termina con l'estrazione o la sconfitta.", 2.5)
		else:
			load_level(level.level_id, _sandbox_arrival)
	elif event.is_action_pressed("switch_weapon"):
		_switch_weapon()
	elif event.is_action_pressed("interact"):
		if hud.is_dialogue_open():
			hud.advance_dialogue()
		elif is_instance_valid(player):
			_interact(level.closest_interaction(player.global_position))

func load_level(id: String, arrival: String = "") -> void:
	var scene: PackedScene
	match id:
		"archive": scene = archive_scene
		"sandbox": scene = sandbox_scene
		"village": scene = village_scene
		"arena": scene = arena_scene
	if scene == null:
		return
	# Developer shortcuts abandon an unfinished run without recording a success.
	if expedition != null:
		expedition.record_health(player.health.current)
		_store_expedition_result(expedition.finish(false))
		expedition = null
	_sandbox_arrival = arrival if id == "sandbox" else ""
	_load_scene(scene, arrival)

func _load_scene(scene: PackedScene, arrival: String = "") -> void:
	_transitioning = true
	Engine.time_scale = 1.0
	_hitstop_deadline = 0
	_dialogue_point = null
	hud.abort_dialogue()
	hud.inventory.hide()
	hud.lab.hide()
	hud.show_prompt("")
	if is_instance_valid(level):
		level_holder.remove_child(level)
		level.queue_free()
	level = scene.instantiate() as PrototypeLevel
	level_holder.add_child(level)
	player = player_scene.instantiate() as PigmentPlayer
	player.position = level.to_local(level.spawn_position(arrival))
	player.fall_limit = level.fall_limit
	level.add_child(player)
	if expedition != null and level.level_id == "expedition":
		player.health.restore_to(expedition.health)
		player.health.changed.connect(_on_expedition_health)
	var weapon: WeaponDefinition = gear_catalog.get_definition("archive_blade").weapon if level.level_id == "archive" else gear_catalog.resolve_weapon(gear_profile.equipped())
	player.equip_weapon(weapon)
	player.configure_camera(level.bounds)
	feedback = CombatFeedback.new()
	level.add_child(feedback)
	player.jumped.connect(feedback.play_jump)
	player.landed.connect(feedback.play_landing)
	player.dash_started.connect(feedback.play_dash)
	player.attack_runner.active_started.connect(feedback.play_swing)
	player.attack_runner.hit_confirmed.connect(feedback.play_impact)
	player.health.damaged.connect(feedback.play_hurt.bind(player))
	player.health.changed.connect(hud.update_health)
	player.hit_confirmed.connect(_hitstop)
	player.pigment_impact.connect(feedback.play_pigment_impact)
	player.defeated.connect(_on_defeated)
	var enemy_slot: int = 0
	for node: Node in level.get_children():
		var enemy: MemoryEnemy = node as MemoryEnemy
		if enemy != null and level.is_ancestor_of(enemy):
			enemy.target = player
			enemy.attack_telegraphed.connect(feedback.play_telegraph)
			enemy.projectile_fired.connect(feedback.play_projectile)
			enemy.runner.active_started.connect(feedback.play_enemy_swing.bind(enemy))
			enemy.health.died.connect(feedback.play_dissolve.bind(enemy))
			if enemy is CustodianEnemy:
				enemy.health.changed.connect(_on_custodian_health)
			if expedition != null:
				enemy.health.died.connect(_queue_loot_drop.bind(enemy, enemy_slot))
			enemy_slot += 1
	if expedition != null and level.level_id == "expedition":
		_configure_expedition_portals()
	_refresh_altar()
	hud.update_health(player.health.current, player.health.maximum)
	hud.update_weapon(player.blade.definition, _can_change_weapon())
	hud.update_dash(player.dash_available(), player.dash_recharge_fraction())
	_update_loot_hud()
	hud.show_level(level.title)
	_last_enemies = level.remaining_enemies()
	_update_objective(_last_enemies)
	_transitioning = false

func _can_change_weapon() -> bool:
	return level.level_id == "sandbox" or level.level_id == "village"

func _switch_weapon() -> void:
	if hud.is_dialogue_open() or not player.input_enabled or gear_profile.items.size() < 2:
		return
	if not _can_change_weapon():
		hud.show_notice("Cambia arma nel villaggio o nella sandbox.", 2.0)
		return
	var index: int = gear_profile.items.find(gear_profile.equipped())
	_equip_gear(gear_profile.items[(index + 1) % gear_profile.items.size()].uid)

func _equip_gear(uid: String) -> void:
	if not _can_change_weapon():
		return
	var candidate: GearProfile = gear_profile.copy(gear_catalog)
	if candidate == null or not candidate.equip(uid) or not _commit_profile(candidate):
		return
	var definition: WeaponDefinition = gear_catalog.resolve_weapon(gear_profile.equipped())
	player.equip_weapon(definition)
	feedback.play_equip()
	hud.update_weapon(definition, true)
	hud.show_notice(definition.display_name + " · " + definition.description, 2.5)
	if hud.inventory.visible:
		hud.inventory.refresh(gear_profile, gear_catalog)
		hud.inventory.set_status("Equipaggiata " + definition.display_name)

func _open_inventory() -> void:
	if level.level_id != "village" or hud.is_dialogue_open() or hud.lab.visible:
		hud.show_notice("Il deposito è disponibile al villaggio.", 2.0)
		return
	player.lock_input(true)
	hud.show_prompt("")
	hud.inventory.set_status("Seleziona un oggetto. Invio/A equipaggia · U/RB potenzia.")
	hud.inventory.open(gear_profile, gear_catalog)

func _open_lab() -> void:
	if level.level_id != "village" or hud.is_dialogue_open() or hud.inventory.visible:
		return
	player.lock_input(true)
	hud.show_prompt("")
	hud.lab.open(gear_profile, gear_catalog)
	hud.lab.set_status("Seleziona un'arma e una formula. Invio/A conferma.")

func _close_lab() -> void:
	hud.lab.hide()
	player.lock_input(false)

func _infuse_gear(uid: String, pigment_id: String) -> void:
	if level.level_id != "village" or not hud.lab.visible:
		return
	var candidate: GearProfile = gear_profile.copy(gear_catalog)
	if candidate == null:
		return
	var recipe: PigmentRecipe = gear_catalog.pigments.recipe_for(pigment_id)
	var applied: bool = candidate.fuse(uid, recipe.first, recipe.second, gear_catalog) if recipe != null else candidate.infuse(uid, pigment_id, gear_catalog)
	if not applied:
		hud.lab.set_status("Formula non disponibile o frammenti insufficienti.")
		return
	if not _commit_profile(candidate):
		hud.lab.set_status("Salvataggio non riuscito. Riprova.")
		return
	player.equip_weapon(gear_catalog.resolve_weapon(gear_profile.equipped()))
	hud.update_weapon(player.blade.definition, true)
	feedback.play_equip()
	hud.lab.refresh(gear_profile, gear_catalog)
	hud.lab.set_status("Fusione stabilizzata." if recipe != null else "Infusione aggiornata.")

func _blue_trial() -> void:
	if level.level_id != "village":
		return
	if gear_profile.unlocked_cores.has(PigmentCatalog.AZURE):
		hud.show_notice("Il nucleo blu è già tuo. Altri frammenti si trovano negli Archivi.")
		return
	var candidate: GearProfile = gear_profile.copy(gear_catalog)
	if candidate == null or not candidate.learn_blue_trial():
		hud.show_notice("L'altare reagisce al primo nucleo rosso stabilizzato.")
		return
	if _commit_profile(candidate):
		feedback.play_equip()
		hud.show_notice("Nucleo blu di prova sbloccato · 4 frammenti blu.", 4.0)

func _close_inventory() -> void:
	hud.inventory.hide()
	player.lock_input(false)

func _upgrade_gear(uid: String) -> void:
	if not hud.inventory.visible or level.level_id != "village":
		return
	var candidate: GearProfile = gear_profile.copy(gear_catalog)
	if candidate == null or not candidate.upgrade(uid):
		hud.inventory.set_status("Polvere insufficiente o livello massimo raggiunto.")
		return
	if not _commit_profile(candidate):
		hud.inventory.set_status("Salvataggio non riuscito.")
		return
	player.equip_weapon(gear_catalog.resolve_weapon(gear_profile.equipped()))
	hud.update_weapon(player.blade.definition, true)
	feedback.play_equip()
	hud.inventory.refresh(gear_profile, gear_catalog)
	hud.inventory.set_status("Potenziamento riuscito.")

func _commit_profile(candidate: GearProfile) -> bool:
	if not profile_store.save(candidate):
		hud.show_notice("Salvataggio non riuscito. Riprova prima di proseguire.")
		return false
	gear_profile = candidate
	_refresh_altar()
	_update_loot_hud()
	return true

func _refresh_altar() -> void:
	if not is_instance_valid(level):
		return
	var altar: InteractionPoint = level.get_node_or_null("InteractionBlue") as InteractionPoint
	if altar != null:
		altar.visual.resonant = gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON)

func _update_loot_hud() -> void:
	if expedition != null:
		hud.update_loot("Ogg %d · P%d R%d B%d" % [expedition.loot.items.size(), expedition.loot.dust, expedition.loot.fragments.crimson, expedition.loot.fragments.azure])
	elif is_instance_valid(level) and level.level_id == "village":
		hud.update_loot("P%d · R%d B%d" % [gear_profile.dust, gear_profile.fragments.crimson, gear_profile.fragments.azure])
	else:
		hud.update_loot("")

func _queue_loot_drop(enemy: MemoryEnemy, enemy_slot: int) -> void:
	if expedition == null:
		return
	var is_boss: bool = enemy is CustodianEnemy
	if is_boss and not gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON):
		expedition.loot.discover_core(PigmentCatalog.CRIMSON)
		hud.show_notice("Nucleo rosso recuperato. Estrai per stabilizzarlo.", 4.0)
	var data: LootDropData = LootRoller.roll(gear_catalog, expedition.graph.seed, expedition.run_id, expedition.current_id, enemy_slot, expedition.visited_ids.size(), is_boss, gear_profile.unlocked_cores.has(PigmentCatalog.AZURE))
	_spawn_loot.call_deferred(level, data, enemy.position + Vector2(0,-20))

func _spawn_loot(room: PrototypeLevel, data: LootDropData, point: Vector2) -> void:
	if not is_instance_valid(room) or room != level or expedition == null:
		return
	var pickup := LootPickup.new()
	pickup.drop = data
	pickup.position = point
	pickup.collected.connect(_collect_loot)
	room.add_child(pickup)

func _collect_loot(data: LootDropData) -> void:
	if expedition == null or not expedition.loot.collect(data):
		return
	feedback.play_equip()
	_update_loot_hud()
	if data.item != null:
		var name: String = gear_catalog.get_definition(data.item.definition_id).weapon.display_name
		hud.show_notice("Raccolto: " + name + " · " + gear_catalog.rarity_name(data.item.rarity), 2.2)


func _prompt_for(point: InteractionPoint) -> String:
	if point == null:
		return ""
	if point.needs_flower and not progress.flower_met:
		return "Parla prima con la bambina del fiore."
	if point.needs_clear and level.remaining_enemies() > 0:
		return "Gli echi bloccano il passaggio."
	return "E / Y  ·  " + point.action_name

func _interact(point: InteractionPoint) -> void:
	if point == null:
		return
	if point.needs_flower and not progress.flower_met:
		hud.show_notice("Il fiore ti attende presso il santuario.")
		return
	if point.needs_clear and level.remaining_enemies() > 0:
		hud.show_notice("Dissolvi gli echi rimasti.")
		return
	if point.kind == InteractionPoint.Kind.LAB:
		_open_lab()
		return
	if point.kind == InteractionPoint.Kind.BLUE_ALTAR:
		_blue_trial()
		return
	match point.expedition_action:
		InteractionPoint.ExpeditionAction.START:
			start_expedition(expedition_seed_override)
			return
		InteractionPoint.ExpeditionAction.NEXT:
			_advance_expedition(point.route_index)
			return
		InteractionPoint.ExpeditionAction.EXTRACT:
			_end_expedition(true)
			return
	if not point.destination.is_empty():
		if level.level_id == "arena" and level.remaining_enemies() == 0:
			progress.trial_completed = true
		load_level(point.destination, point.arrival)
		return
	if point.dialogue != null:
		_dialogue_point = point
		var definition: DialogueDefinition = point.dialogue
		if point.kind == InteractionPoint.Kind.CHILD and progress.flower_met and point.repeat_dialogue != null:
			definition = point.repeat_dialogue
		player.lock_input(true)
		hud.start_dialogue(definition)

func _on_dialogue_closed() -> void:
	if is_instance_valid(_dialogue_point) and _dialogue_point.kind == InteractionPoint.Kind.CHILD:
		if not progress.flower_met:
			progress.flower_met = true
			hud.show_notice("Una risonanza. Il varco è ora accessibile.", 4.0)
	_dialogue_point = null
	player.lock_input(false)
	_update_objective(level.remaining_enemies())

func _update_objective(count: int) -> void:
	match level.level_id:
		"archive":
			hud.update_objective("Trova l'uscita dall'Archivio" if count > 0 else "Raggiungi il varco verso la superficie")
		"village":
			if progress.last_expedition != null and progress.flower_met:
				hud.update_objective("Ultima spedizione conclusa · Raggiungi il varco")
			elif progress.trial_completed:
				hud.update_objective("La prova è compiuta. Esplora la piazza o ripeti la spedizione.")
			else:
				hud.update_objective("Esplora la piazza. Raggiungi il varco." if progress.flower_met else "Parla con la bambina del fiore")
		"arena":
			if count == 0:
				if not progress.trial_completed:
					hud.show_notice("Gli echi si sono dissolti.", 3.5)
				progress.trial_completed = true
				hud.update_objective("Prova completata · Raggiungi il varco di ritorno")
			else:
				hud.update_objective("Echi rimasti  " + str(count))
		"sandbox":
			hud.update_objective("Percorso movimento · F3 per il combattimento" if _sandbox_arrival.is_empty() else "Arena di prova · Echi " + str(count))
		"expedition":
			_update_expedition_objective(count)

func _hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hitstop_deadline = maxi(_hitstop_deadline, Time.get_ticks_msec() + int(duration * 1000.0))
	Engine.time_scale = 0.08

func _on_defeated() -> void:
	if _transitioning:
		return
	_transitioning = true
	hud.show_notice("Il corpo d'inchiostro si disgrega.", 2.0)
	Engine.time_scale = 1.0
	_hitstop_deadline = 0
	var id: String = level.level_id
	await get_tree().create_timer(0.85, true, false, true).timeout
	if is_inside_tree():
		if id == "expedition" and expedition != null:
			_end_expedition(false)
		else:
			load_level("village" if id == "arena" else id, _sandbox_arrival)

func start_expedition(requested_seed: int = -1) -> void:
	if expedition != null:
		hud.show_notice("Una spedizione è già in corso.", 2.0)
		return
	var seed_value: int = requested_seed if requested_seed >= 0 else int(randi() & 0x7fffffff)
	var graph: ExpeditionGraph = ExpeditionGenerator.generate(expedition_catalog, seed_value)
	if graph == null:
		push_error("Expedition catalog or graph failed validation.")
		hud.show_notice("Impossibile aprire il varco. Catalogo da verificare.")
		return
	expedition = ExpeditionState.new(graph, player.health.maximum)
	_sandbox_arrival = ""
	_enter_expedition_room()

func _enter_expedition_room() -> void:
	var definition: ExpeditionRoomDefinition = expedition.current_room().definition
	_load_scene(definition.scene)
	if definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
		hud.show_notice("Riparo · Fino a 2 salute recuperata. Puoi estrarre oppure continuare.", 4.0)

func _configure_expedition_portals() -> void:
	var routes: PackedInt32Array = expedition.current_room().next_ids
	for child: Node in level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point == null:
			continue
		if point.expedition_action == InteractionPoint.ExpeditionAction.NEXT:
			var destination: ExpeditionRoomDefinition = expedition.graph.rooms[routes[point.route_index]].definition
			point.action_name = "Verso " + destination.display_name
			point.show_route(destination.display_name)
		elif point.expedition_action == InteractionPoint.ExpeditionAction.EXTRACT:
			point.action_name = "Rientra alla Soglia"
			point.show_route("Estrazione")

func _on_expedition_health(current: int, _maximum: int) -> void:
	if expedition != null:
		expedition.record_health(current)

func _on_custodian_health(_current: int, _maximum: int) -> void:
	if expedition != null:
		_update_expedition_objective(level.remaining_enemies())

func _record_room_clear() -> void:
	if expedition != null and level.remaining_enemies() == 0:
		expedition.mark_cleared()

func _advance_expedition(route_index: int) -> void:
	if expedition == null:
		return
	_record_room_clear()
	expedition.record_health(player.health.current)
	if expedition.advance(route_index):
		_enter_expedition_room()
	else:
		hud.show_notice("Il passaggio non è ancora accessibile.")

func _store_expedition_result(result: ExpeditionResult) -> void:
	if result == null:
		return
	progress.last_expedition = result
	if result.extracted:
		progress.completed_expeditions += 1
		if result.boss_defeated:
			progress.trial_completed = true

func _end_expedition(extracted: bool) -> void:
	if expedition == null:
		return
	_record_room_clear()
	expedition.record_health(player.health.current)
	if extracted and expedition.can_extract() and not gear_profile.claimed_run_ids.has(expedition.run_id):
		var candidate: GearProfile = gear_profile.copy(gear_catalog)
		if candidate == null or not candidate.claim(expedition.run_id, expedition.loot, gear_catalog):
			hud.show_notice("Il bottino non è valido. Estrazione sospesa.")
			return
		if not _commit_profile(candidate):
			return
	var result: ExpeditionResult = expedition.finish(extracted)
	if result == null:
		hud.show_notice("L'estrazione non è ancora disponibile.")
		return
	_store_expedition_result(result)
	expedition = null
	load_level("village", "ReturnSpawn")
	var notice: String = result.summary() + "  ·  Seed " + str(result.seed)
	if result.extracted and result.pending_cores.has(PigmentCatalog.CRIMSON):
		notice = "Nucleo rosso stabilizzato. " + notice
	hud.show_notice(notice, 5.0)

func _update_expedition_objective(count: int) -> void:
	if expedition == null:
		return
	var definition: ExpeditionRoomDefinition = expedition.current_room().definition
	var objective: String = ""
	if count > 0:
		objective = "Echi rimasti " + str(count)
		if definition.kind == ExpeditionRoomDefinition.Kind.BOSS:
			var boss: CustodianEnemy = level.get_node_or_null("Echo0") as CustodianEnemy
			if boss != null:
				objective = "Custode del Lutto  %d/%d" % [boss.health.current, boss.health.maximum]
	else:
		_record_room_clear()
		match definition.kind:
			ExpeditionRoomDefinition.Kind.REFUGE: objective = "Estrai oppure affronta il Custode"
			ExpeditionRoomDefinition.Kind.BOSS: objective = "Custode sconfitto · Raggiungi l'estrazione"
			ExpeditionRoomDefinition.Kind.COMBAT: objective = "Scontro concluso · Scegli un varco"
			_: objective = "Raggiungi il prossimo varco"
	hud.update_objective("Seed %d · Stanza %d\n%s" % [expedition.graph.seed, expedition.visited_ids.size(), objective])
