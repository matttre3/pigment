class_name PigmentCombat
extends Node2D
## Runtime effects of the equipped infusion. All delayed effects belong to this body.

signal impact(point: Vector2, color: Color, damage: int)

class Echo:
	extends RefCounted
	var target: Hurtbox
	var point: Vector2
	var remaining: float
	var duration: float
	var damage: int
	var area: bool

	func _init(victim: Hurtbox, origin: Vector2, delay: float, amount: int, is_area: bool) -> void:
		target = victim
		point = origin
		remaining = delay
		duration = delay
		damage = amount
		area = is_area

@onready var actor: CharacterBody2D = get_parent() as CharacterBody2D
@onready var health: HealthComponent = actor.get_node("Health") as HealthComponent
@onready var runner: AttackRunner = actor.get_node("AttackRunner") as AttackRunner

var _weapon: WeaponDefinition
var _infusion: PigmentDefinition
var _echoes: Array[Echo] = []
var _dash_targets: Array[Hurtbox] = []
var _dash_active: bool = false
var _echo_used: bool = false
var _finisher: bool = false
var _dash_shape := RectangleShape2D.new()
var _echo_shape := CircleShape2D.new()

func _ready() -> void:
	z_index = 6
	_dash_shape.size = Vector2(52, 60)
	_echo_shape.radius = 72.0
	runner.active_started.connect(_on_active)
	runner.target_hit.connect(_on_hit)

func configure(weapon: WeaponDefinition) -> void:
	clear_transient()
	_weapon = weapon
	_infusion = weapon.infusion if weapon != null else null

func clear_transient() -> void:
	_dash_active = false
	_dash_targets.clear()
	_echoes.clear()
	queue_redraw()

func stop_dash() -> void:
	_dash_active = false
	_dash_targets.clear()

func begin_dash() -> void:
	if _infusion == null:
		return
	_dash_active = true
	_dash_targets.clear()
	if _infusion.effect == PigmentDefinition.Effect.ECHO:
		var point: Vector2 = _combat_center()
		_echoes.append(Echo.new(null, point, 0.32, 1, true))
	queue_redraw()

func step(delta: float, moving_dash: bool) -> void:
	if _infusion == null:
		return
	if _dash_active and _infusion.effect != PigmentDefinition.Effect.ECHO:
		var origin: Vector2 = _combat_center()
		for target: Hurtbox in _targets_at(origin, _dash_shape):
			if _dash_targets.has(target) or not _unobstructed(origin, target.hit_center()):
				continue
			_dash_targets.append(target)
			if _infusion.effect == PigmentDefinition.Effect.VITALITY:
				_deal_damage(target, 1)
			else:
				_echoes.append(Echo.new(target, target.hit_center(), 0.24, 1, false))
	if not moving_dash:
		stop_dash()
	for i: int in range(_echoes.size()-1, -1, -1):
		var echo: Echo = _echoes[i]
		echo.remaining -= delta
		if echo.remaining > 0.0:
			continue
		_echoes.remove_at(i)
		if echo.area:
			for target: Hurtbox in _targets_at(echo.point, _echo_shape):
				if _unobstructed(echo.point, target.hit_center()):
					_deal_damage(target, echo.damage)
		elif is_instance_valid(echo.target) and echo.target.is_inside_tree() and _unobstructed(echo.point, echo.target.hit_center()):
			_deal_damage(echo.target, echo.damage)
	queue_redraw()

func _on_active(attack: AttackDefinition) -> void:
	_echo_used = false
	_finisher = _weapon != null and _weapon.ground_combo.size() > 1 and attack == _weapon.ground_combo.back()

func _on_hit(target: Hurtbox, _hit: HitData) -> void:
	if _infusion == null:
		return
	if _infusion.effect == PigmentDefinition.Effect.VITALITY:
		if not target.health.is_alive() and health.heal(1):
			impact.emit(_combat_center(), _infusion.color, 0)
		return
	if _echo_used or not target.health.is_alive():
		return
	var echo_hit: bool = _infusion.effect == PigmentDefinition.Effect.ECHO
	if echo_hit or _finisher:
		_echo_used = true
		_echoes.append(Echo.new(target, target.hit_center(), 0.34 if echo_hit else 0.24, 1 if echo_hit else 2, false))

func _combat_center() -> Vector2:
	return actor.global_position + (Vector2.ZERO if runner.planar else Vector2(0, -28))

func _targets_at(point: Vector2, shape: Shape2D) -> Array[Hurtbox]:
	var targets: Array[Hurtbox] = []
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0, point)
	query.collision_mask = 4
	query.collide_with_bodies = false
	query.collide_with_areas = true
	for result: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var target: Hurtbox = result.get("collider") as Hurtbox
		if target != null and not targets.has(target):
			targets.append(target)
	return targets

func _unobstructed(origin: Vector2, point: Vector2) -> bool:
	if origin.distance_squared_to(point) < 0.01:
		return true
	var query := PhysicsRayQueryParameters2D.create(origin, point, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _deal_damage(target: Hurtbox, amount: int) -> void:
	if not health.is_alive() or not is_instance_valid(target) or not target.health.is_alive():
		return
	var point: Vector2 = target.hit_center()
	if target.receive(HitData.new(amount, Vector2.ZERO, 0.035, actor)):
		impact.emit(point, _infusion.color, amount)

func _draw() -> void:
	if _infusion == null:
		return
	for echo: Echo in _echoes:
		var point: Vector2 = echo.point
		if is_instance_valid(echo.target) and echo.target.is_inside_tree():
			point = echo.target.hit_center()
		var progress: float = 1.0 - clampf(echo.remaining / echo.duration, 0.0, 1.0)
		var center: Vector2 = to_local(point)
		var radius: float = lerpf(28.0 if echo.area else 17.0, 72.0 if echo.area else 29.0, progress)
		draw_arc(center, radius, -PI/2, -PI/2 + TAU * progress, 32, _infusion.color, 3.0, true)
		draw_circle(center, 3.0, _infusion.color)
