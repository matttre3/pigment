class_name PigmentGame
extends Node2D

@export_enum("archive", "sandbox", "village", "arena") var initial_level: String = "archive"
@export var player_scene: PackedScene
@export var archive_scene: PackedScene
@export var sandbox_scene: PackedScene
@export var village_scene: PackedScene
@export var arena_scene: PackedScene
@export var weapon_options: Array[WeaponDefinition] = []

@onready var level_holder: Node2D = $Level
@onready var hud: PigmentHUD = $HUD

var progress: HubProgress = HubProgress.new()
var level: PrototypeLevel
var player: PigmentPlayer
var feedback: CombatFeedback
var _weapon_index: int = 0
var _sandbox_arrival: String = ""
var _transitioning: bool = false
var _dialogue_point: InteractionPoint
var _hitstop_deadline: int = 0
var _last_enemies: int = -1

func _ready() -> void:
	hud.dialogue_closed.connect(_on_dialogue_closed)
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
	if event.is_action_pressed("sandbox"):
		load_level("sandbox")
	elif event.is_action_pressed("combat_sandbox"):
		load_level("sandbox", "CombatSpawn")
	elif event.is_action_pressed("prologue"):
		progress = HubProgress.new()
		load_level("archive")
	elif event.is_action_pressed("restart"):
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
	_transitioning = true
	_sandbox_arrival = arrival if id == "sandbox" else ""
	if id == "archive":
		_weapon_index = 0
	Engine.time_scale = 1.0
	_hitstop_deadline = 0
	_dialogue_point = null
	hud.abort_dialogue()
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
	if not weapon_options.is_empty():
		_weapon_index = clampi(_weapon_index, 0, weapon_options.size() - 1)
		player.equip_weapon(weapon_options[_weapon_index])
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
	player.defeated.connect(_on_defeated)
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: MemoryEnemy = node as MemoryEnemy
		if enemy != null and level.is_ancestor_of(enemy):
			enemy.target = player
			enemy.attack_telegraphed.connect(feedback.play_telegraph)
			enemy.projectile_fired.connect(feedback.play_projectile)
			enemy.runner.active_started.connect(feedback.play_enemy_swing.bind(enemy))
			enemy.health.died.connect(feedback.play_dissolve.bind(enemy))
	hud.update_health(player.health.current, player.health.maximum)
	hud.update_weapon(player.blade.definition.display_name, _can_change_weapon())
	hud.update_dash(player.dash_available(), player.dash_recharge_fraction())
	hud.show_level(level.title)
	_last_enemies = level.remaining_enemies()
	_update_objective(_last_enemies)
	_transitioning = false

func _can_change_weapon() -> bool:
	return level.level_id == "sandbox" or level.level_id == "village"

func _switch_weapon() -> void:
	if hud.is_dialogue_open() or not player.input_enabled or weapon_options.size() < 2:
		return
	if not _can_change_weapon():
		hud.show_notice("Cambia arma nel villaggio o nella sandbox.", 2.0)
		return
	_weapon_index = (_weapon_index + 1) % weapon_options.size()
	var definition: WeaponDefinition = weapon_options[_weapon_index]
	player.equip_weapon(definition)
	feedback.play_equip()
	hud.update_weapon(definition.display_name, true)
	hud.show_notice(definition.display_name + " · " + definition.description, 2.5)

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
			if progress.trial_completed:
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
		load_level("village" if id == "arena" else id, _sandbox_arrival)
