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
@export var settings_path: String = "user://pigment_settings.cfg"
@export var expedition_catalog: ExpeditionCatalog
@export var expedition_seed_override: int = -1

@onready var level_holder: Node2D = $Level
@onready var hud: PigmentHUD = $HUD
@onready var pause_panel: PausePanel = $Pause

enum NarrativeDecision { NONE, MEMORY_OWNER, RITUAL }

const FLOWER_REBIRTH: DialogueDefinition = preload("res://data/flower_rebirth.tres")

var progress: HubProgress:
	get:
		return gear_profile.story
	set(value):
		gear_profile.story = value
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
var settings := PlaySettings.new()
var ambient := AmbientDirector.new()
var _decision_context: NarrativeDecision = NarrativeDecision.NONE
var _decision_memory_id: String = ""
var _decision_memory_owner: InteractionPoint
var _secret_point: InteractionPoint
var _secret_clue_played: bool = false

func _ready() -> void:
	settings.load_from(settings_path)
	settings.apply_audio()
	add_child(ambient)
	pause_panel.resume_requested.connect(_resume)
	pause_panel.settings_changed.connect(_apply_settings)
	profile_store = GearProfileStore.new(profile_path)
	gear_profile = profile_store.load_or_new(gear_catalog)
	hud.dialogue_closed.connect(_on_dialogue_closed)
	hud.inventory.equip_requested.connect(_equip_gear)
	hud.inventory.upgrade_requested.connect(_upgrade_gear)
	hud.inventory.closed.connect(_close_inventory)
	hud.lab.infusion_requested.connect(_infuse_gear)
	hud.lab.closed.connect(_close_lab)
	hud.decision.chosen.connect(_on_narrative_choice)
	if initial_level == "archive" and (progress.flower_met or progress.last_expedition != null):
		load_level("village", "ReturnSpawn" if not progress.pending_ritual_run_id.is_empty() else "RebirthSpawn")
	else:
		load_level(initial_level)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if get_tree().paused and pause_panel.visible:
		get_tree().paused = false

func _process(_delta: float) -> void:
	if _hitstop_deadline > 0 and Time.get_ticks_msec() >= _hitstop_deadline:
		Engine.time_scale = 1.0
		_hitstop_deadline = 0
	if get_tree().paused or _transitioning or not is_instance_valid(player) or not is_instance_valid(level):
		return
	var count: int = level.remaining_enemies()
	if count != _last_enemies:
		_last_enemies = count
		_update_objective(count)
	hud.update_dash(player.dash_available(), player.dash_recharge_fraction())
	_update_secret_clue()
	if not hud.is_dialogue_open():
		var point: InteractionPoint = level.closest_interaction(player.global_position)
		hud.show_prompt(_prompt_for(point))

func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("pause") or _transitioning:
		return
	if pause_panel.visible:
		_resume()
	elif not hud.inventory.visible and not hud.lab.visible and not hud.decision.visible:
		Engine.time_scale = 1.0
		_hitstop_deadline = 0
		get_tree().paused = true
		pause_panel.open(settings)
	else:
		return
	get_viewport().set_input_as_handled()

func _apply_settings() -> void:
	settings.apply_audio()
	if is_instance_valid(player):
		player.camera.shake_multiplier = settings.shake

func _resume() -> void:
	var saved: bool = settings.save_to(settings_path)
	pause_panel.hide()
	get_tree().paused = false
	if not saved:
		hud.show_notice("Impostazioni applicate. Salvataggio locale non riuscito.")

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or event.is_echo() or _transitioning:
		return
	if expedition != null and not player.health.is_alive():
		if event.is_action_pressed("restart") or event.is_action_pressed("interact"):
			_end_expedition(false)
		return
	if hud.decision.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_decision()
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
	if event.is_action_pressed("memory_journal"):
		_open_memory_journal()
	elif event.is_action_pressed("inventory"):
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
		load_level("archive")
	elif event.is_action_pressed("restart"):
		if expedition != null:
			hud.show_notice("La spedizione termina con l'estrazione o la sconfitta.", 2.5)
		else:
			load_level(level.level_id, _sandbox_arrival)
	elif event.is_action_pressed("map_toggle") and expedition != null and expedition.graph.spatial:
		hud.toggle_map()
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
		expedition.finish(false)
		expedition = null
	_sandbox_arrival = arrival if id == "sandbox" else ""
	_load_scene(scene, arrival)

func _load_scene(scene: PackedScene, arrival: String = "") -> void:
	_transitioning = true
	Engine.time_scale = 1.0
	_hitstop_deadline = 0
	_dialogue_point = null
	_decision_memory_id = ""
	_decision_memory_owner = null
	_secret_point = null
	_secret_clue_played = false
	hud.abort_dialogue()
	hud.inventory.hide()
	hud.lab.hide()
	hud.decision.hide()
	_decision_context = NarrativeDecision.NONE
	hud.show_prompt("")
	if is_instance_valid(level):
		level_holder.remove_child(level)
		level.queue_free()
	level = scene.instantiate() as PrototypeLevel
	if expedition != null and (expedition.graph.spatial or expedition.graph.chambers):
		if expedition.cleared_ids.has(expedition.current_id):
			for child: Node in level.get_children():
				if child is MemoryEnemy:
					child.free()
		else:
			_resolve_planar_encounter(level)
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
	if level.chamber and player is PlanarPlayer:
		player.camera.configure_chamber_bounds(level.bounds)
	else:
		player.configure_camera(level.bounds)
	_apply_settings()
	var kind: int = expedition.current_room().definition.kind if expedition != null else -1
	ambient.enter(level.level_id, kind == ExpeditionRoomDefinition.Kind.BOSS, kind == ExpeditionRoomDefinition.Kind.REFUGE)
	feedback = CombatFeedback.new()
	level.add_child(feedback)
	player.jumped.connect(feedback.play_jump)
	player.landed.connect(feedback.play_landing)
	player.dash_started.connect(feedback.play_dash)
	if player is PlanarPlayer:
		(player as PlanarPlayer).perfect_dodged.connect(feedback.play_perfect_dodge)
	player.attack_runner.active_started.connect(feedback.play_swing)
	player.attack_runner.hit_confirmed.connect(feedback.play_impact)
	player.health.damaged.connect(feedback.play_hurt.bind(player))
	player.health.changed.connect(hud.update_health)
	player.hit_confirmed.connect(_hitstop)
	player.pigment_impact.connect(feedback.play_pigment_impact)
	player.defeated.connect(_on_defeated)
	var encounter: PlanarEncounter = null
	if level.planar and level.remaining_enemies() > 0:
		encounter = PlanarEncounter.new(level)
	var enemy_slot: int = 0
	for node: Node in level.get_children():
		var enemy: MemoryEnemy = node as MemoryEnemy
		if enemy != null and level.is_ancestor_of(enemy):
			enemy.target = player
			enemy.encounter = encounter
			enemy.attack_telegraphed.connect(feedback.play_telegraph)
			enemy.projectile_fired.connect(feedback.play_projectile)
			enemy.runner.active_started.connect(feedback.play_enemy_swing.bind(enemy))
			enemy.health.died.connect(feedback.play_dissolve.bind(enemy))
			if enemy is CustodianEnemy:
				enemy.health.changed.connect(_on_custodian_health)
			if enemy is PlanarCustodian:
				(enemy as PlanarCustodian).phase_changed.connect(_on_boss_phase.bind(enemy))
			if expedition != null:
				enemy.health.died.connect(_queue_loot_drop.bind(enemy, enemy_slot))
			enemy_slot += 1
		elif node is InkHazard:
			var hazard: InkHazard = node as InkHazard
			hazard.target = player
			hazard.telegraphed.connect(feedback.play_telegraph)
			hazard.pulsed.connect(feedback.play_hazard_pulse)
	if expedition != null and level.level_id == "expedition":
		_configure_expedition_portals()
		_spawn_memory_secret()
		if expedition.graph.spatial:
			for record: Dictionary in expedition.current_drops():
				_spawn_loot(level, record["data"], record["position"])
	_refresh_village_visuals()
	hud.update_health(player.health.current, player.health.maximum)
	hud.update_weapon(player.blade.definition, _can_change_weapon())
	hud.update_dash(player.dash_available(), player.dash_recharge_fraction())
	_update_loot_hud()
	hud.update_controls(level.level_id, level.planar, expedition != null and expedition.graph.spatial)
	hud.update_map(expedition)
	pause_panel.set_planar_controls(level.planar, expedition != null and expedition.graph.spatial)
	hud.show_level(level.title + (" · I%d" % progress.incarnation_number if level.level_id in ["village","expedition"] else ""))
	_last_enemies = level.remaining_enemies()
	_update_objective(_last_enemies)
	_transitioning = false

func _resolve_planar_encounter(room: PrototypeLevel) -> void:
	var enemy_slot: int = 0
	for child: Node in room.get_children():
		var base: MemoryEnemy = child as MemoryEnemy
		if base == null:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = expedition.graph.seed ^ ((expedition.current_id + 1) * 83492791) ^ ((enemy_slot + 1) * 1234577)
		var choice: int = rng.randi_range(0,base.planar_variants.size())
		if choice > 0:
			var scene: PackedScene = base.planar_variants[choice-1]
			var instance: Node = scene.instantiate() if scene != null else null
			var replacement: MemoryEnemy = instance as MemoryEnemy
			if replacement == null or not replacement.planar:
				if instance != null:
					instance.free()
				push_error("Invalid planar enemy variant in " + room.title)
				enemy_slot += 1
				continue
			replacement.position = base.position
			replacement.ambush_radius = base.ambush_radius
			replacement.ambush_wake_time = base.ambush_wake_time
			var index: int = base.get_index()
			var actor_name: StringName = base.name
			room.remove_child(base)
			base.free()
			replacement.name = actor_name
			room.add_child(replacement)
			room.move_child(replacement,index)
		enemy_slot += 1

func _on_boss_phase(phase: int, boss: MemoryEnemy) -> void:
	feedback.play_boss_phase(boss.global_position)
	hud.show_notice("Custode del Lutto · Fase %d" % phase,2.0)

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
	_refresh_village_visuals()
	_update_loot_hud()
	return true

func _refresh_village_visuals() -> void:
	if not is_instance_valid(level):
		return
	var altar: InteractionPoint = level.get_node_or_null("InteractionBlue") as InteractionPoint
	if altar != null:
		altar.visual.resonant = gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON)
	var restored: bool = progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.RESTORED
	var workshop: MemoryWorkshop = level.get_node_or_null("Workshop") as MemoryWorkshop
	if workshop != null:
		workshop.restored = restored
	for node: Node in level.get_children():
		var owner: InteractionPoint = node as InteractionPoint
		if owner == null or owner.memory_owner_key().is_empty():
			continue
		var memory: MemoryDefinition = gear_catalog.memories.restored_for_owner(owner.memory_owner_key(), progress.memories)
		owner.visual.resonant = memory != null
		if memory != null:
			owner.visual.memory_restoration_color = memory.restoration_color
	var shrine: InteractionPoint = level.get_node_or_null("InteractionRitual") as InteractionPoint
	if shrine != null:
		shrine.visual.resonant = not progress.pending_ritual_run_id.is_empty()
	var child: InteractionPoint = level.get_node_or_null("Interaction0") as InteractionPoint
	if child != null and child.kind == InteractionPoint.Kind.CHILD:
		child.visual.flower_traces = progress.flower_traces
		child.visual.flower_red = gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON)
		child.visual.flower_blue = gear_profile.unlocked_cores.has(PigmentCatalog.AZURE)
		child.visual.flower_violet = gear_profile.learned_recipes.has(PigmentCatalog.VIOLET)

func _update_loot_hud() -> void:
	_update_memory_slot()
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
	if is_boss and not expedition.graph.chambers and progress.memories.state(MemoryCatalog.CARILLON) == MemoryLedger.State.UNKNOWN:
		expedition.loot.discover_memory(MemoryCatalog.CARILLON)
		hud.show_notice("Ritrovato un carillon. Riportalo alla Soglia.", 4.0)
	if is_boss and not gear_profile.unlocked_cores.has(PigmentCatalog.CRIMSON):
		expedition.loot.discover_core(PigmentCatalog.CRIMSON)
		hud.show_notice("Nucleo rosso recuperato.", 4.0)
	var depth: int = expedition.current_room().depth + 1 if expedition.graph.spatial or expedition.graph.chambers else expedition.visited_ids.size()
	var data: LootDropData = LootRoller.roll(gear_catalog, expedition.graph.seed, expedition.run_id, expedition.current_id, enemy_slot, depth, is_boss, gear_profile.unlocked_cores.has(PigmentCatalog.AZURE))
	var point: Vector2 = enemy.position if level.planar else enemy.position + Vector2(0,-20)
	if expedition.graph.spatial or expedition.graph.chambers:
		expedition.remember_drop(data,point)
	if not expedition.graph.chambers:
		_spawn_loot.call_deferred(level, data, point)

func _spawn_memory_secret() -> void:
	if expedition.secret == null or expedition.secret.discovered or expedition.secret.room_id != expedition.current_id:
		return
	var point: InteractionPoint = preload("res://world/planar_interaction.tscn").instantiate() as InteractionPoint
	point.name = "MemorySecret"
	point.position = expedition.current_room().definition.secret_anchor
	point.kind = InteractionPoint.Kind.SECRET
	point.action_name = "Esamina la risonanza"
	point.radius = 58.0
	point.needs_clear = expedition.current_room().definition.is_combat()
	level.add_child(point)
	_secret_point = point

func _secret_definition() -> MemoryDefinition:
	if expedition == null or expedition.secret == null:
		return null
	return gear_catalog.memories.find(expedition.secret.memory_id)

func _update_secret_clue() -> void:
	if _secret_clue_played or hud.is_dialogue_open() or not is_instance_valid(_secret_point) or not _secret_point.available:
		return
	if player.global_position.distance_to(_secret_point.global_position) > 180.0:
		return
	_secret_clue_played = true
	var memory: MemoryDefinition = _secret_definition()
	var catalog: MemoryCatalog = gear_catalog.memories
	feedback.play_memory_clue(memory.clue_audio if memory != null else catalog.echo_audio)
	hud.show_notice(memory.clue_text if memory != null else catalog.echo_clue, 3.0, true)

func _discover_memory_secret(point: InteractionPoint) -> void:
	if expedition == null or point != _secret_point or not point.is_near(player.global_position):
		return
	_record_room_clear()
	if not expedition.discover_secret():
		return
	point.set_available(false)
	var memory: MemoryDefinition = _secret_definition()
	var catalog: MemoryCatalog = gear_catalog.memories
	var dialogue := DialogueDefinition.new()
	dialogue.title = memory.artifact_name + " · " + memory.display_name if memory != null else catalog.echo_title
	dialogue.lines = [memory.discovery_text if memory != null else catalog.echo_text]
	if memory != null:
		dialogue.lines.append("Ricordo custodito. Riportalo al villaggio per conservarlo." + (" Proprietario: " + memory.owner_name + "." if not memory.owner_name.is_empty() else ""))
	feedback.play_equip()
	_update_memory_slot()
	_dialogue_point = null
	player.lock_input(true)
	hud.start_dialogue(dialogue)

func _update_memory_slot() -> void:
	if expedition != null and expedition.secret != null:
		var memory: MemoryDefinition = _secret_definition()
		var status: String = "Risonanza da scoprire"
		if expedition.secret.discovered:
			status = memory.artifact_name + " in custodia" if memory != null else "Eco ascoltata"
		hud.update_memory_slot(status + " · N/L3 Diario")
	elif is_instance_valid(level) and level.level_id == "village":
		hud.update_memory_slot("N/L3 · Diario dei ricordi")
	else:
		hud.update_memory_slot("")

func _open_memory_journal() -> void:
	if hud.is_dialogue_open() or not player.input_enabled:
		return
	if level.level_id != "village" and expedition == null:
		return
	if level.remaining_enemies() > 0:
		hud.show_notice("Libera la camera prima di consultare il diario.")
		return
	var dialogue := DialogueDefinition.new()
	dialogue.title = "Diario dei ricordi"
	if expedition != null and expedition.secret != null and expedition.secret.discovered:
		var memory: MemoryDefinition = _secret_definition()
		dialogue.lines.append((_memory_journal_entry(memory, "Custodito durante il viaggio")) if memory != null else gear_catalog.memories.echo_title + "\n" + gear_catalog.memories.echo_text)
	for memory: MemoryDefinition in gear_catalog.memories.definitions:
		var state: MemoryLedger.State = progress.memories.state(memory.id)
		match state:
			MemoryLedger.State.HELD: dialogue.lines.append(_memory_journal_entry(memory, "In custodia"))
			MemoryLedger.State.ARCHIVED: dialogue.lines.append(_memory_journal_entry(memory, "Affidato all’Archivio"))
			MemoryLedger.State.RESTORED: dialogue.lines.append(_memory_journal_entry(memory, "Restituito"))
	if dialogue.lines.is_empty():
		dialogue.lines.append("Nessuna memoria raccolta. Ascolta le risonanze degli Archivi.")
	_dialogue_point = null
	player.lock_input(true)
	hud.start_dialogue(dialogue)

func _memory_journal_entry(memory: MemoryDefinition, state: String) -> String:
	var owner: String = " · " + memory.owner_name if not memory.owner_name.is_empty() else ""
	return memory.artifact_name + " · " + state + owner + "\n" + memory.discovery_text

func _spawn_loot(room: PrototypeLevel, data: LootDropData, point: Vector2) -> void:
	if not is_instance_valid(room) or room != level or expedition == null:
		return
	var pickup := LootPickup.new()
	pickup.drop = data
	pickup.planar = room.planar
	pickup.position = point
	pickup.collected.connect(_collect_loot)
	room.add_child(pickup)

func _collect_loot(data: LootDropData) -> void:
	if expedition == null or not expedition.loot.collect(data):
		return
	expedition.forget_drop(data.uid)
	feedback.play_equip()
	_update_loot_hud()
	if data.item != null:
		var name: String = gear_catalog.get_definition(data.item.definition_id).weapon.display_name
		hud.show_notice("Raccolto: " + name + " · " + gear_catalog.rarity_name(data.item.rarity), 2.2)


func _claim_cache(point: InteractionPoint) -> void:
	if expedition == null or point.visual.resonant or level.level_id != "expedition":
		return
	var uid: String = _cache_uid(point.route_index)
	var definition: ExpeditionRoomDefinition = expedition.current_room().definition
	var chamber_treasure: bool = expedition.graph.chambers and definition.kind == ExpeditionRoomDefinition.Kind.TREASURE
	var dust: int = definition.chamber_dust if chamber_treasure else 2
	var red: int = definition.chamber_crimson if chamber_treasure else 1
	var blue: int = definition.chamber_azure if chamber_treasure else 1
	var drop := LootDropData.new(uid, null, dust)
	drop.fragments = PigmentStock.new(red, blue if gear_profile.unlocked_cores.has(PigmentCatalog.AZURE) else 0)
	if not expedition.loot.collect(drop):
		return
	point.visual.resonant = true
	feedback.play_equip()
	_update_loot_hud()
	hud.show_notice("Reliquiario · %d polvere e %d frammenti rossi volatili." % [drop.dust,drop.fragments.crimson], 3.0, chamber_treasure)


func _cache_uid(index: int) -> String:
	return "%s:cache:%d:%d" % [expedition.run_id, expedition.current_id, index]

func _prompt_for(point: InteractionPoint) -> String:
	if point == null:
		return ""
	if point.kind == InteractionPoint.Kind.CACHE and point.visual.resonant:
		return ""
	if point.needs_flower and not progress.flower_met:
		return "Parla prima con la bambina del fiore."
	if point.needs_clear and level.remaining_enemies() > 0:
		return "Gli echi bloccano il passaggio."
	return "E / Y  ·  " + point.action_name

func _interact(point: InteractionPoint) -> void:
	if point == null or not point.available:
		return
	if point.needs_flower and not progress.flower_met:
		hud.show_notice("Il fiore ti attende presso il santuario.")
		return
	if point.needs_clear and level.remaining_enemies() > 0:
		hud.show_notice("Dissolvi gli echi rimasti.")
		return
	if point.kind == InteractionPoint.Kind.SECRET:
		_discover_memory_secret(point)
		return
	if point.kind == InteractionPoint.Kind.CACHE:
		_claim_cache(point)
		return
	if not point.memory_owner_key().is_empty():
		_open_memory_owner(point)
		return
	if point.kind == InteractionPoint.Kind.RITUAL:
		_open_ritual()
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
		if point.kind == InteractionPoint.Kind.CHILD and progress.flower_met:
			if progress.incarnation_number > 1 and progress.greeted_incarnation_id != progress.incarnation_id:
				definition = FLOWER_REBIRTH
			elif point.repeat_dialogue != null:
				definition = point.repeat_dialogue
		player.lock_input(true)
		hud.start_dialogue(definition)

func _on_dialogue_closed() -> void:
	if is_instance_valid(_dialogue_point) and _dialogue_point.kind == InteractionPoint.Kind.CHILD:
		var first: bool = not progress.flower_met
		if first or progress.greeted_incarnation_id != progress.incarnation_id:
			var candidate: GearProfile = gear_profile.copy(gear_catalog)
			if candidate != null:
				candidate.story.flower_met = true
				candidate.story.greeted_incarnation_id = candidate.story.incarnation_id
				if _commit_profile(candidate) and first:
					hud.show_notice("Una risonanza. Il varco è ora accessibile.", 4.0)
	_dialogue_point = null
	player.lock_input(false)
	_update_objective(level.remaining_enemies())

func _open_memory_owner(point: InteractionPoint) -> void:
	var memory: MemoryDefinition = gear_catalog.memories.pending_for_owner(point.memory_owner_key(), progress.memories)
	if memory == null:
		var dialogue: DialogueDefinition = point.repeat_dialogue if gear_catalog.memories.owner_restored(point.memory_owner_key(), progress.memories) and point.repeat_dialogue != null else point.dialogue
		if dialogue != null and not dialogue.lines.is_empty():
			_dialogue_point = point
			player.lock_input(true)
			hud.start_dialogue(dialogue)
		return
	var state: MemoryLedger.State = progress.memories.state(memory.id)
	_decision_context = NarrativeDecision.MEMORY_OWNER
	_decision_memory_id = memory.id
	_decision_memory_owner = point
	player.lock_input(true)
	hud.show_prompt("")
	var words: String = memory.archive_text if state == MemoryLedger.State.ARCHIVED else memory.offer_text
	var disabled := PackedInt32Array()
	if not memory.owner_consents_return:
		disabled.append(0)
	if not memory.owner_consents_archive or state == MemoryLedger.State.ARCHIVED:
		disabled.append(1)
	hud.decision.present(memory.artifact_name + " · " + memory.display_name, words, PackedStringArray(["Restituisci", "Affida all’Archivio", "Rimanda"]), disabled)

func _open_ritual() -> void:
	if progress.pending_ritual_run_id.is_empty():
		hud.show_notice("Il santuario è quieto. Il rito si apre dopo il ritorno da una spedizione.")
		return
	_decision_context = NarrativeDecision.RITUAL
	player.lock_input(true)
	hud.show_prompt("")
	hud.decision.present(
		"Rito di restituzione",
		"Puoi ancora esplorare il villaggio, affidare o restituire i ricordi e prepararti. Al termine del rito, le memorie che tengono insieme questo corpo si scioglieranno. Il fiore custodirà le tue esperienze; al santuario nascerà un'altra figura.",
		PackedStringArray(["Concludi il rito", "Rimanda"])
	)

func _close_decision() -> void:
	hud.decision.hide()
	_decision_context = NarrativeDecision.NONE
	_decision_memory_id = ""
	_decision_memory_owner = null
	player.lock_input(false)

func _on_narrative_choice(index: int) -> void:
	match _decision_context:
		NarrativeDecision.MEMORY_OWNER:
			if index == 2:
				_close_decision()
				return
			var candidate: GearProfile = gear_profile.copy(gear_catalog)
			var choice: MemoryLedger.Decision = MemoryLedger.Decision.RETURN if index == 0 else MemoryLedger.Decision.ARCHIVE
			var owner: InteractionPoint = _decision_memory_owner
			var memory: MemoryDefinition = gear_catalog.memories.find(_decision_memory_id)
			if candidate == null or memory == null or not is_instance_valid(owner) or not candidate.story.memories.resolve(memory.id, owner.memory_owner_key(), choice, gear_catalog.memories):
				return
			if not _commit_profile(candidate):
				return
			_close_decision()
			_update_objective(level.remaining_enemies())
			if choice == MemoryLedger.Decision.RETURN:
				hud.show_notice(memory.artifact_name + " restituito con consenso.", 4.0)
				if memory.return_dialogue != null and not memory.return_dialogue.lines.is_empty():
					_dialogue_point = owner
					player.lock_input(true)
					hud.start_dialogue(memory.return_dialogue)
			else:
				hud.show_notice(memory.artifact_name + " in custodia nell’Archivio. Potrà essere restituito in seguito.", 4.0)
		NarrativeDecision.RITUAL:
			if index == 0:
				_complete_ritual()
			else:
				_close_decision()

func _complete_ritual() -> void:
	var candidate: GearProfile = gear_profile.copy(gear_catalog)
	if candidate == null or not candidate.story.complete_ritual(progress.pending_ritual_run_id):
		return
	if not _commit_profile(candidate):
		return
	hud.decision.hide()
	_decision_context = NarrativeDecision.NONE
	_transitioning = true
	player.lock_input(true)
	player.visual.play_ritual()
	feedback.play_dissolve(player)
	hud.show_notice("Il corpo d'inchiostro si scioglie. Il fiore custodisce il viaggio.", 2.0)
	await get_tree().create_timer(0.9, true, false, true).timeout
	if is_inside_tree():
		load_level("village", "RebirthSpawn")
		hud.show_notice("Nuova incarnazione %d · Il fiore ricorda." % progress.incarnation_number, 4.0)

func _update_objective(count: int) -> void:
	match level.level_id:
		"archive":
			hud.update_objective("Trova l'uscita dall'Archivio" if count > 0 else "Raggiungi il varco verso la superficie")
		"village":
			if not progress.pending_ritual_run_id.is_empty():
				if not progress.memories.held_ids.is_empty():
					hud.update_objective("Ricordi in custodia · Consulta il diario, poi il santuario")
				else:
					hud.update_objective("Ritorno riuscito · Concludi il rito al santuario")
			elif progress.flower_met and progress.incarnation_number > 1 and progress.greeted_incarnation_id != progress.incarnation_id:
				hud.update_objective("Nuova incarnazione · La bambina ti attende")
			elif progress.last_expedition != null and progress.flower_met:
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
	if not progress.pending_ritual_run_id.is_empty():
		hud.show_notice("Concludi il rito al santuario prima di un nuovo viaggio.", 3.2)
		return
	var seed_value: int = requested_seed if requested_seed >= 0 else int(randi() & 0x7fffffff)
	var graph: ExpeditionGraph = ExpeditionGenerator.generate(expedition_catalog, seed_value)
	if graph == null:
		push_error("Expedition catalog or graph failed validation.")
		hud.show_notice("Impossibile aprire il varco. Catalogo da verificare.")
		return
	expedition = ExpeditionState.new(graph, player.health.maximum, progress.incarnation_id)
	if graph.chambers:
		expedition.secret = ExpeditionSecret.select(graph, gear_catalog.memories, progress.memories)
		if expedition.secret == null:
			expedition = null
			hud.show_notice("Nessuno spazio valido per il ricordo. Catalogo da verificare.")
			return
	_sandbox_arrival = ""
	_enter_expedition_room()

func _enter_expedition_room() -> void:
	var definition: ExpeditionRoomDefinition = expedition.current_room().definition
	var arrival: String = "Route%d" % expedition.arrival_socket if expedition.arrival_socket >= 0 else ""
	_load_scene(definition.scene, arrival)
	if expedition.graph.chambers and definition.kind == ExpeditionRoomDefinition.Kind.TREASURE:
		var chest: InteractionPoint = level.get_node_or_null("Cache0") as InteractionPoint
		if chest != null:
			_claim_cache(chest)
	if definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
		hud.show_notice("Riparo · Cura al primo ingresso. Puoi estrarre oppure continuare.", 4.0)

func _configure_expedition_portals() -> void:
	var routes: PackedInt32Array = expedition.current_room().next_ids
	for child: Node in level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point == null:
			continue
		if point.kind == InteractionPoint.Kind.CACHE:
			point.visual.resonant = expedition.loot.has_collected(_cache_uid(point.route_index))
		elif point.expedition_action == InteractionPoint.ExpeditionAction.NEXT:
			var next_id: int = routes[point.route_index] if point.route_index < routes.size() else -1
			point.set_available(next_id >= 0)
			if next_id < 0:
				continue
			var destination: ExpeditionRoomDefinition = expedition.graph.rooms[next_id].definition
			var prefix: String = ""
			if expedition.graph.spatial:
				var side: int = expedition.current_room().definition.connectors[point.route_index].z
				prefix = ExpeditionRoomDefinition.ARROWS[side] + " "
			point.action_name = "Verso " + prefix + destination.display_name
			if expedition.graph.chambers:
				var label: String = "Avanti"
				match destination.kind:
					ExpeditionRoomDefinition.Kind.TREASURE: label = destination.chamber_reward_label
					ExpeditionRoomDefinition.Kind.REFUGE: label = "Riparo"
					ExpeditionRoomDefinition.Kind.BOSS: label = "Custode"
					ExpeditionRoomDefinition.Kind.COMBAT:
						if routes.size() > 1:
							label = "Equipaggiamento"
				point.show_route(label)
				point.action_name = label
				if routes.size() > 1:
					if destination.kind == ExpeditionRoomDefinition.Kind.TREASURE:
						var blue: int = destination.chamber_azure if gear_profile.unlocked_cores.has(PigmentCatalog.AZURE) else 0
						point.action_name = "%s · P+%d R+%d B+%d" % [label, destination.chamber_dust, destination.chamber_crimson, blue]
					else:
						point.action_name = "Scontro · Equipaggiamento"
			else:
				point.show_route(prefix + destination.display_name)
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
	if expedition == null or level.remaining_enemies() != 0:
		return
	if expedition.mark_cleared() and expedition.graph.chambers:
		_collect_chamber_rewards()

func _collect_chamber_rewards() -> void:
	var dust_before: int = expedition.loot.dust
	var items_before: int = expedition.loot.items.size()
	var red_before: int = expedition.loot.fragments.crimson
	var blue_before: int = expedition.loot.fragments.azure
	for record: Dictionary in expedition.current_drops():
		var drop: LootDropData = record["data"] as LootDropData
		if expedition.loot.collect(drop):
			expedition.forget_drop(drop.uid)
	feedback.play_equip()
	_update_loot_hud()
	var items: int = expedition.loot.items.size() - items_before
	var dust: int = expedition.loot.dust - dust_before
	var red: int = expedition.loot.fragments.crimson - red_before
	var blue: int = expedition.loot.fragments.azure - blue_before
	hud.show_notice("Camera liberata · +%d ogg. · P+%d R+%d B+%d" % [items,dust,red,blue],2.0,true)

func _refresh_chamber_gates(count: int) -> void:
	for child: Node in level.get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null and point.kind == InteractionPoint.Kind.PORTAL:
			point.visual.locked = point.needs_clear and count > 0

func _advance_expedition(route_index: int) -> void:
	if expedition == null:
		return
	_record_room_clear()
	expedition.record_health(player.health.current)
	if expedition.advance(route_index):
		_enter_expedition_room()
	else:
		hud.show_notice("Il passaggio non è ancora accessibile.")

func _end_expedition(extracted: bool) -> void:
	if expedition == null:
		return
	_record_room_clear()
	expedition.record_health(player.health.current)
	var result: ExpeditionResult = expedition.preview_result(extracted)
	if result == null:
		hud.show_notice("L'estrazione non è ancora disponibile.")
		return
	var candidate: GearProfile = gear_profile.copy(gear_catalog)
	var valid: bool = false
	if candidate != null:
		if extracted:
			valid = candidate.claim(expedition.run_id, expedition.loot, gear_catalog, expedition.carried_memory_id) and candidate.story.record_return(result)
		else:
			valid = candidate.story.record_failure(result)
	if not valid or not _commit_profile(candidate):
		_transitioning = false
		hud.show_notice("Salvataggio non riuscito. Riprova il varco; dopo una sconfitta premi R.", 5.0)
		return
	expedition.finish(extracted)
	expedition = null
	load_level("village", "ReturnSpawn" if extracted else "RebirthSpawn")
	var notice: String = result.summary() + "  ·  Seed " + str(result.seed)
	if result.extracted and not result.pending_memories.is_empty():
		var memory: MemoryDefinition = gear_catalog.memories.find(result.pending_memories[0])
		notice = memory.artifact_name + " custodito. Consulta il diario. " + notice
	elif result.extracted and result.pending_cores.has(PigmentCatalog.CRIMSON):
		notice = "Nucleo rosso stabilizzato. " + notice
	elif not result.extracted:
		notice = "Nuova incarnazione %d. " % progress.incarnation_number + notice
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
				if boss is PlanarCustodian:
					objective += " · Fase %d" % (boss as PlanarCustodian).phase
	else:
		_record_room_clear()
		match definition.kind:
			ExpeditionRoomDefinition.Kind.REFUGE: objective = "Estrai oppure affronta il Custode"
			ExpeditionRoomDefinition.Kind.BOSS: objective = "Custode sconfitto · Raggiungi l'estrazione"
			ExpeditionRoomDefinition.Kind.COMBAT: objective = "Scontro concluso · Scegli un varco"
			_: objective = "Raggiungi il prossimo varco"
	if expedition.graph.chambers:
		_refresh_chamber_gates(count)
		if count == 0 and definition.kind == ExpeditionRoomDefinition.Kind.COMBAT:
			objective = "Camera liberata · " + ("Scegli una ricompensa" if expedition.current_room().next_ids.size() > 1 else "Prosegui")
		hud.update_objective("Camera %d/%d · Seed %d\n%s" % [expedition.current_room().depth+1, expedition.graph.rooms[expedition.graph.boss_id].depth+1, expedition.graph.seed, objective])
	else:
		hud.update_objective("Seed %d · Stanza %d\n%s" % [expedition.graph.seed, expedition.visited_ids.size(), objective])
