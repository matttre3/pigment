class_name IsometricView
extends Node2D
## Draws the physics plane and upright silhouettes independently. No collision transforms.

const INK := Color("#302e29")
const PAPER := Color("#e8e2d4")
const STONE := Color("#b9b2a1")
const FLOOR := Color("#d2cabb")
const SHADOW := Color(0.13, 0.12, 0.1, 0.23)

@export_range(0.0, 90.0) var yaw_degrees: float = 45.0
@export_range(0.35, 1.0) var vertical_ratio: float = 0.58
@export_range(0.5, 1.5) var maximum_zoom: float = 1.10
@export_range(0.1, 0.8) var occlusion_alpha: float = 0.23
var planar_preview: bool = false
var projection: Transform2D = Transform2D.IDENTITY
var room: PrototypeLevel
var player: PlanarPlayer
var _clock: float = 0.0
var _walls: Array[Dictionary] = []
var _bounds: Rect2

func attach(level: PrototypeLevel, actor: PlanarPlayer) -> void:
	room = level
	player = actor
	_bounds = Rect2(room.bounds)
	_bounds.position += room.global_position
	_walls.clear()
	for child: Node in room.get_node("Terrain").get_children():
		var body := child as StaticBody2D
		if body == null:
			continue
		var collider := body.get_node("CollisionShape2D") as CollisionShape2D
		var size: Vector2 = (collider.shape as RectangleShape2D).size
		var surface: Node = body.get_node_or_null("Surface")
		var height: float = float(surface.get("height")) if surface != null else 42.0
		_walls.append({"rect": Rect2(collider.global_position - size * 0.5, size), "height": height})
	refresh_projection()

func detach() -> void:
	room = null
	player = null
	_walls.clear()
	queue_redraw()

func refresh_projection() -> void:
	if not is_instance_valid(room) or not is_instance_valid(player):
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	# Leave an upper margin for tall scenery and HUD, plus a lower margin for prompts.
	var area := Rect2(Vector2(40, 151), viewport_size - Vector2(80, 195))
	projection = GroundProjection.fit(_bounds, area, 0.0 if planar_preview else yaw_degrees, 1.0 if planar_preview else vertical_ratio, maximum_zoom)
	projection.origin += player.camera.offset
	player.screen_to_plane = projection.affine_inverse()
	queue_redraw()

func _process(delta: float) -> void:
	_clock += delta
	refresh_projection()

func screen_point(point: Vector2) -> Vector2:
	return projection * point

func zoom_factor() -> float:
	return sqrt(projection.x.x * projection.x.x + projection.y.x * projection.y.x)

func _draw() -> void:
	if not is_instance_valid(room) or not is_instance_valid(player):
		return
	_draw_floor()
	var entries: Array[Dictionary] = []
	for wall: Dictionary in _walls:
		var rect: Rect2 = wall.rect
		# The two far perimeter walls are behind the entire playable interior.
		if (rect.position.x == _bounds.position.x and rect.size.x < rect.size.y) or (rect.position.y == _bounds.position.y and rect.size.y < rect.size.x):
			_draw_wall(rect, wall.height, false)
		else:
			entries.append({"depth": _depth(screen_corners(rect)), "wall": wall})
	for node: Node in room.get_children():
		if node is MemoryEnemy:
			_draw_enemy_warning(node)
			entries.append({"depth": screen_point(node.global_position).y, "actor": node})
		elif node is InteractionPoint and node.available:
			entries.append({"depth": screen_point(node.global_position).y, "actor": node})
		elif node is InkHazard:
			_draw_hazard(node)
		elif node is MemoryWorkshop:
			entries.append({"depth": screen_point(node.global_position).y, "actor": node})
		elif node is InkProjectile:
			entries.append({"depth": screen_point(node.global_position).y, "actor": node})
	_draw_runner(player.attack_runner, true)
	entries.append({"depth": screen_point(player.global_position).y, "actor": player})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
	for entry: Dictionary in entries:
		if entry.has("wall"):
			_draw_wall(entry.wall.rect, entry.wall.height)
			continue
		var actor: Node2D = entry.actor
		if actor is PlanarPlayer:
			_draw_player(actor)
		elif actor is MemoryEnemy:
			_draw_enemy(actor)
		elif actor is InteractionPoint:
			_draw_gate(actor)
		elif actor is InkProjectile:
			_draw_projectile(actor)
		elif actor is MemoryWorkshop:
			_draw_workshop(actor)
	for child: Node in room.get_children():
		if child is CombatFeedback:
			for effect: Node in child.get_children():
				if effect is ImpactBurst:
					_draw_impact(effect)

func screen_corners(rect: Rect2) -> PackedVector2Array:
	return projection * GroundProjection.corners(rect)

func _depth(points: PackedVector2Array) -> float:
	var result: float = -INF
	for point: Vector2 in points:
		result = maxf(result, point.y)
	return result

func _draw_floor() -> void:
	draw_set_transform_matrix(projection)
	draw_rect(_bounds, FLOOR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 712
	for x: int in range(int(_bounds.position.x), int(_bounds.end.x), 64):
		for y: int in range(int(_bounds.position.y), int(_bounds.end.y), 64):
			var tile := Rect2(Vector2(x, y), Vector2(minf(64, _bounds.end.x - x), minf(64, _bounds.end.y - y)))
			draw_rect(tile, FLOOR.darkened(rng.randf_range(0.0, 0.055)))
			draw_rect(tile, Color(0.32, 0.29, 0.24, 0.18), false, 1.2)
			var mark: Vector2 = tile.position + Vector2(9, 15)
			draw_line(mark, mark + Vector2(12, 0), Color(0.32, 0.29, 0.24, 0.11), 1.0)
	draw_rect(_bounds.grow(-37), STONE.darkened(0.15), false, 2.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _colored_face(points: PackedVector2Array, color: Color, alpha: float) -> void:
	draw_colored_polygon(points, Color(color, alpha))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(INK, alpha * 0.74), 1.2, true)

func wall_opacity(rect: Rect2, height: float) -> float:
	var base: PackedVector2Array = screen_corners(rect)
	var feet: Vector2 = screen_point(player.global_position)
	if _depth(base) <= feet.y:
		return 1.0
	var silhouette := base.duplicate()
	for corner: Vector2 in base:
		silhouette.append(corner - Vector2(0, height * zoom_factor()))
	var hull: PackedVector2Array = Geometry2D.convex_hull(silhouette)
	for rise: float in [5.0, 24.0, 46.0]:
		if Geometry2D.is_point_in_polygon(feet - Vector2(0, rise * zoom_factor()), hull):
			return occlusion_alpha
	return 1.0

func _draw_wall(rect: Rect2, height: float, can_occlude: bool = true) -> void:
	var base: PackedVector2Array = screen_corners(rect)
	var top := PackedVector2Array()
	var lift := Vector2(0, height * zoom_factor())
	for corner: Vector2 in base:
		top.append(corner - lift)
	var alpha: float = wall_opacity(rect, height) if can_occlude else 1.0
	# Visible east and south faces. At yaw zero the east face degenerates to a line.
	if absf(base[2].x - base[1].x) > 0.5:
		_colored_face(PackedVector2Array([top[1], top[2], base[2], base[1]]), Color("#797263"), alpha)
	if absf(base[3].x - base[2].x) > 0.5:
		_colored_face(PackedVector2Array([top[2], top[3], base[3], base[2]]), Color("#514c41"), alpha)
		for n: int in range(1, 4):
			var t: float = n / 4.0
			draw_line(top[2].lerp(top[3], t), base[2].lerp(base[3], t), Color(INK, alpha * 0.35), 1.0, true)
	_colored_face(top, STONE, alpha)
	draw_line(top[2], top[3], Color(PAPER, alpha), 2.0, true)

func _draw_runner(runner: AttackRunner, friendly: bool) -> void:
	if not runner.busy():
		return
	var infusion: PigmentDefinition = player.blade.definition.infusion if friendly else null
	var pigment_color: Color = infusion.color if infusion != null else PAPER
	var color := Color(pigment_color, 0.72 if runner.active() else 0.20) if friendly else Color(INK, 0.50 if runner.active() else 0.25)
	draw_set_transform_matrix(projection * runner.collider.global_transform)
	if runner.collider.shape is RectangleShape2D:
		var size: Vector2 = (runner.collider.shape as RectangleShape2D).size
		draw_rect(Rect2(-size * 0.5, size), color)
		draw_rect(Rect2(-size * 0.5, size), INK, false, 2.0)
	elif runner.collider.shape is CircleShape2D:
		var radius: float = (runner.collider.shape as CircleShape2D).radius
		draw_circle(Vector2.ZERO, radius, color)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, INK, 2.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if friendly and runner.active():
		var attack: AttackDefinition = runner.attack
		var origin: Vector2 = (runner.get_parent() as Node2D).global_position
		var extent: float = attack.hitbox_offset.x + attack.hitbox_size.x * 0.5
		var swing: float = lerpf(-0.65, 0.65, clampf((runner.elapsed - attack.startup) / attack.active, 0.0, 1.0))
		draw_set_transform_matrix(projection * Transform2D(runner.direction_vector.angle(), origin))
		draw_arc(Vector2.ZERO, extent * 0.83, swing - 0.31, swing + 0.31, 16, pigment_color, 8.0, true)
		draw_arc(Vector2.ZERO, extent * 0.83, swing - 0.31, swing + 0.31, 16, INK, 1.5, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_enemy_warning(enemy: MemoryEnemy) -> void:
	if enemy.state == MemoryEnemy.State.DORMANT or enemy.state == MemoryEnemy.State.AWAKENING:
		_draw_ground_ring(enemy.global_position, enemy.ambush_radius, Color(INK, 0.07), INK)
	if enemy.state == MemoryEnemy.State.WINDUP and enemy.melee_definition != null and enemy.melee_definition.radial_radius > 0.0:
		_draw_ground_ring(enemy.global_position, enemy.melee_definition.radial_radius, Color(INK, 0.30), PAPER)
	elif enemy.state == MemoryEnemy.State.WINDUP:
		var progress: float = 1.0 - clampf(enemy._remaining / maxf(enemy.windup_time, 0.01), 0.0, 1.0)
		var directions: PackedFloat32Array = enemy.shot_angles if enemy.kind == MemoryEnemy.Kind.RANGED else PackedFloat32Array([0.0])
		for angle: float in directions:
			var aim: Vector2 = enemy._aim.rotated(angle)
			var length: float = enemy.ranged_range + 145.0 if enemy.kind == MemoryEnemy.Kind.RANGED else enemy.melee_definition.hitbox_size.x + (enemy.charge_speed if enemy.kind == MemoryEnemy.Kind.CHARGER else enemy.planar_lunge_speed) * enemy.melee_definition.active
			var width: float = 20.0 if enemy.kind == MemoryEnemy.Kind.RANGED else enemy.melee_definition.hitbox_size.y
			var center: float = length * 0.5 if enemy.kind == MemoryEnemy.Kind.RANGED else enemy.melee_definition.hitbox_offset.x + (enemy.charge_speed if enemy.kind == MemoryEnemy.Kind.CHARGER else enemy.planar_lunge_speed) * enemy.melee_definition.active * 0.5
			draw_set_transform_matrix(projection * Transform2D(aim.angle(), enemy.global_position + aim * center))
			var area := Rect2(-length * 0.5, -width * 0.5, length, width)
			draw_rect(area, Color(INK, 0.13 + progress * 0.27))
			draw_rect(area, INK, false, 2.0)
			draw_line(Vector2(area.position.x, 0), Vector2(area.position.x + length * progress, 0), PAPER, 3.0, true)
			draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_runner(enemy.runner, false)

func _draw_ground_ring(point: Vector2, radius: float, fill: Color, outline: Color) -> void:
	draw_set_transform_matrix(projection * Transform2D(0.0, point))
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, outline, 2.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_hazard(hazard: InkHazard) -> void:
	var fill := Color(INK, 0.08)
	if hazard.state == InkHazard.State.WARNING:
		fill = Color(INK, 0.30)
	elif hazard.state == InkHazard.State.ACTIVE:
		fill = Color(PAPER, 0.8)
	_draw_ground_ring(hazard.global_position, hazard.radius + 15.0, fill, INK)
	if hazard.state == InkHazard.State.WARNING:
		draw_set_transform_matrix(projection * Transform2D(0.0, hazard.global_position))
		var progress: float = 1.0 - clampf(hazard._remaining / hazard.warning_time, 0.0, 1.0)
		draw_arc(Vector2.ZERO, hazard.radius + 15.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, PAPER, 5.0, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)

func _shadow(point: Vector2, radius: float) -> void:
	draw_set_transform_matrix(projection * Transform2D(0.0, point))
	draw_circle(Vector2.ZERO, radius, SHADOW)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_player(actor: PlanarPlayer) -> void:
	var feet: Vector2 = screen_point(actor.global_position)
	var direction: Vector2 = projection.basis_xform(actor.attack_runner.direction_vector if actor.attack_runner.busy() else actor.aim_direction).normalized()
	var scale: float = zoom_factor()
	if actor.dashing:
		for i: int in range(3, 0, -1):
			_shadow(actor.global_position - actor.velocity.normalized() * i * 19.0, 24.0)
	_shadow(actor.global_position, 23.0)
	var bob: float = absf(sin(_clock * 15.0)) * 3.0 if actor.velocity.length() > 25.0 else 0.0
	var color: Color = PAPER if actor.health.invulnerability_remaining > 0.0 and int(_clock * 23) % 2 == 0 else INK
	var opacity: float = 1.0 if actor.health.is_alive() else 0.35
	draw_set_transform(feet + Vector2(0, -bob * scale), 0.0, Vector2.ONE * scale)
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(-16, -24), Vector2(-9, -38), Vector2(10, -37), Vector2(20, -23), Vector2(22, 0), Vector2(4, -6)]), Color(color, opacity))
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -34), Vector2(-19, -46), Vector2(-4, -62), Vector2(15, -48), Vector2(18, -35), Vector2(2, -29)]), Color(color, opacity))
	draw_line(Vector2(-17, -36), Vector2(-4, -59), Color(STONE, opacity), 2, true)
	if direction.y >= -0.5:
		draw_line(Vector2(-5, -43), Vector2(9, -43), Color(PAPER, opacity), 2.5, true)
	var hand := Vector2(direction.x * 12.0, -22.0 + direction.y * 5.0)
	var heavy: bool = actor.blade.definition.form == WeaponDefinition.Form.SCYTHE
	var infusion: PigmentDefinition = actor.blade.definition.infusion
	var weapon_color: Color = infusion.color if infusion != null else PAPER
	var tip: Vector2 = hand + direction * (40.0 if heavy else 30.0)
	draw_line(hand, tip, INK, 6, true)
	if heavy:
		draw_arc(tip, 12, direction.angle() - 1.6, direction.angle() + 1.2, 20, weapon_color, 4, true)
	else:
		draw_line(hand, tip, weapon_color, 3, true)
	draw_line(direction * 18.0, direction * 27.0, INK, 2.5, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_enemy(enemy: MemoryEnemy) -> void:
	if enemy.state == MemoryEnemy.State.DORMANT:
		_draw_ground_ring(enemy.global_position, 23.0, SHADOW, INK)
		return
	_shadow(enemy.global_position, 25.0)
	var scale: float = zoom_factor() * (1.55 if enemy is CustodianEnemy else 1.0)
	var feet: Vector2 = screen_point(enemy.global_position)
	var opacity: float = clampf(1.0 - enemy._death_time / 0.35, 0.1, 1.0)
	var body: Color = Color(PAPER if enemy.health.invulnerability_remaining > 0.0 else Color("#524e43"), opacity)
	var direction: Vector2 = projection.basis_xform(enemy._aim if not enemy._aim.is_zero_approx() else Vector2(enemy.facing, 0)).normalized()
	draw_set_transform(feet, 0.0, Vector2.ONE * scale)
	if enemy.kind == MemoryEnemy.Kind.RANGED:
		draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(-13, -35), Vector2(0, -44), Vector2(13, -35), Vector2(22, 0), Vector2(0, -8)]), body)
		draw_circle(Vector2(0, -46), 13, body)
		draw_arc(Vector2(0, -46), 9, 0, TAU, 24, PAPER, 2, true)
		draw_line(Vector2(0, -29), Vector2(0, -29) + direction * 31, INK, 5, true)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-24, -23), Vector2(-9, -48), Vector2(13, -45), Vector2(28, -22), Vector2(19, 0), Vector2(0, -8)]), body)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -39), Vector2(18, -40), Vector2(22, -32), Vector2(3, -28)]), Color(PAPER, opacity))
		draw_line(Vector2(9, -20), Vector2(9, -20) + direction * 28, INK, 7, true)
	for index: int in range(enemy.health.maximum):
		draw_rect(Rect2(-enemy.health.maximum * 5 + index * 10, -67, 7, 3), INK if index < enemy.health.current else STONE)
	if enemy.state == MemoryEnemy.State.WINDUP:
		var progress: float = 1.0 - clampf(enemy._remaining / enemy.windup_time, 0.0, 1.0)
		draw_circle(Vector2(0, -77), 8, PAPER)
		draw_arc(Vector2(0, -77), 8, -PI / 2.0, -PI / 2.0 + TAU * progress, 24, INK, 3, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_gate(gate: InteractionPoint) -> void:
	_shadow(gate.global_position, 31.0)
	var feet: Vector2 = screen_point(gate.global_position)
	var scale: float = zoom_factor()
	var locked: bool = gate.needs_clear and room.remaining_enemies() > 0
	draw_set_transform(feet, 0.0, Vector2.ONE * scale)
	draw_rect(Rect2(-24, -63, 48, 63), INK)
	draw_circle(Vector2(0, -63), 24, INK)
	draw_rect(Rect2(-18, -63, 36, 61), STONE)
	draw_circle(Vector2(0, -63), 18, STONE)
	draw_rect(Rect2(-13, -61, 26, 59), Color("#423e34") if locked else PAPER)
	draw_circle(Vector2(0, -61), 13, Color("#423e34") if locked else PAPER)
	if locked:
		draw_line(Vector2(-12, -48), Vector2(12, -12), PAPER, 2, true)
		draw_line(Vector2(12, -48), Vector2(-12, -12), PAPER, 2, true)
	var label_text: String = _gate_label(gate)
	var font: Font = ThemeDB.fallback_font
	var label_size: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	draw_rect(Rect2(Vector2(-label_size.x / 2 - 7, -111), Vector2(label_size.x + 14, 24)), PAPER)
	draw_string(font, Vector2(-label_size.x / 2, -93), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_workshop(workshop: MemoryWorkshop) -> void:
	var warmth: Color = Color("#b94438") if workshop.restored else STONE
	draw_set_transform(screen_point(workshop.global_position),0.0,Vector2.ONE * zoom_factor())
	draw_rect(Rect2(-78,-132,156,132), STONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-91,-132),Vector2(-58,-172),Vector2(58,-172),Vector2(91,-132)]),INK)
	draw_rect(Rect2(-34,-83,68,83),INK)
	draw_rect(Rect2(-63,-117,20,24),warmth)
	draw_rect(Rect2(43,-117,20,24),warmth)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _gate_label(gate: InteractionPoint) -> String:
	return "Ripeti" if gate.route_index == 0 else "Cambia arma"

func _draw_projectile(projectile: InkProjectile) -> void:
	draw_set_transform_matrix(projection * projectile.global_transform)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, 0), Vector2(0, -6), Vector2(11, 0), Vector2(0, 6)]), INK)
	draw_line(Vector2(-19, 0), Vector2(-2, 0), PAPER, 2.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_impact(effect: ImpactBurst) -> void:
	var progress: float = clampf(effect._age / ImpactBurst.DURATION, 0, 1)
	draw_set_transform_matrix(projection * Transform2D(0.0, effect.global_position))
	draw_arc(Vector2.ZERO, lerpf(8.0, 38.0 * effect.strength, progress), 0, TAU, 36, Color(effect.tint, 1.0 - progress), 3.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
