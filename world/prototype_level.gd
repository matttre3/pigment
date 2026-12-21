class_name PrototypeLevel
extends Node2D

@export var planar: bool = false
@export var chamber: bool = false
@export var title: String
@export var level_id: String
@export var bounds: Rect2i = Rect2i(0, -180, 2500, 900)
@export var fall_limit: float = 950.0

@onready var spawn: Marker2D = $Spawn

func terrain_rectangles() -> Array[Rect2]:
	var solids: Array[Rect2] = []
	var terrain: Node2D = get_node_or_null("Terrain") as Node2D
	if terrain == null:
		return solids
	for child: Node in terrain.get_children():
		var body: StaticBody2D = child as StaticBody2D
		if body == null:
			continue
		var collider: CollisionShape2D = body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collider == null or not collider.shape is RectangleShape2D:
			continue
		var size: Vector2 = (collider.shape as RectangleShape2D).size
		var center: Vector2 = terrain.position + body.position + collider.position
		solids.append(Rect2(center - size * 0.5, size))
	return solids

func spawn_position(arrival: String) -> Vector2:
	if not arrival.is_empty():
		var marker: Node2D = get_node_or_null(NodePath(arrival)) as Node2D
		if marker != null:
			return marker.global_position
	return spawn.global_position

func remaining_enemies() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if is_ancestor_of(node):
			count += 1
	return count

func closest_interaction(player_position: Vector2) -> InteractionPoint:
	var closest: InteractionPoint
	var distance: float = INF
	for node: Node in get_tree().get_nodes_in_group("interactions"):
		var point: InteractionPoint = node as InteractionPoint
		if point == null or not is_ancestor_of(point) or not point.is_near(player_position):
			continue
		var candidate: float = player_position.distance_to(point.global_position)
		if candidate < distance:
			distance = candidate
			closest = point
	return closest


## Check the authored room template before it enters a generated graph.
func validate_room_contract(route_count: int, extraction: bool, combat: bool) -> bool:
	if level_id != "expedition":
		return false
	var marker: Marker2D = get_node_or_null("Spawn") as Marker2D
	var terrain: Node2D = get_node_or_null("Terrain") as Node2D
	if marker == null or terrain == null:
		return false
	var solids: Array[Rect2] = terrain_rectangles()
	if not _safe_ground_point(marker.position, solids, Vector2(32, 53)):
		return false
	var routes := PackedInt32Array()
	var caches := PackedInt32Array()
	var exit_count: int = 0
	var enemy_count: int = 0
	for child: Node in get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null:
			if not _safe_ground_point(point.position, solids, Vector2(32, 53)):
				return false
			if point.kind == InteractionPoint.Kind.CACHE:
				if point.expedition_action != InteractionPoint.ExpeditionAction.NONE or point.route_index < 0 or caches.has(point.route_index) or point.needs_clear:
					return false
				caches.append(point.route_index)
				continue
			if point.needs_clear != combat:
				return false
			match point.expedition_action:
				InteractionPoint.ExpeditionAction.NEXT:
					if point.route_index < 0 or point.route_index >= route_count or routes.has(point.route_index):
						return false
					routes.append(point.route_index)
				InteractionPoint.ExpeditionAction.EXTRACT:
					exit_count += 1
				_:
					return false
		elif child.is_in_group("enemies"):
			var actor: CharacterBody2D = child as CharacterBody2D
			if actor == null or not _safe_ground_point(actor.position, solids, Vector2(32, 53)):
				return false
			if actor.position.distance_to(marker.position) < 280.0:
				return false
			enemy_count += 1
	return routes.size() == route_count and exit_count == int(extraction) and (enemy_count > 0) == combat

func _safe_ground_point(point: Vector2, solids: Array[Rect2], body_size: Vector2) -> bool:
	if not bounds.has_point(Vector2i(point)):
		return false
	var footprint := Rect2(point - Vector2(body_size.x * 0.5, body_size.y), body_size)
	var supported: bool = false
	for solid: Rect2 in solids:
		if footprint.intersects(solid):
			return false
		if absf(solid.position.y - point.y) <= 1.0 and solid.position.x <= footprint.position.x and solid.end.x >= footprint.end.x:
			supported = true
	return supported

## Validate both perimeter portals and traversability on the ground plane.
func validate_planar_contract(definition: ExpeditionRoomDefinition, extraction: bool, combat: bool) -> bool:
	if not planar or level_id != "expedition":
		return false
	var marker: Marker2D = get_node_or_null("Spawn") as Marker2D
	var terrain: Node2D = get_node_or_null("Terrain") as Node2D
	if marker == null or terrain == null:
		return false
	var solids: Array[Rect2] = terrain_rectangles()
	var targets: Array[Vector2] = [marker.position]
	if definition.has_secret_anchor():
		targets.append(definition.secret_anchor)
	var chamber_template: bool = definition.chamber_exits >= 0
	if chamber != chamber_template:
		return false
	var route_count: int = definition.chamber_exits if chamber_template else definition.connectors.size()
	var routes := PackedInt32Array()
	var caches := PackedInt32Array()
	var exits: int = 0
	var actors: int = 0
	var hazards: Array[InkHazard] = []
	for child: Node in get_children():
		var point: InteractionPoint = child as InteractionPoint
		if point != null:
			targets.append(point.position)
			if point.kind == InteractionPoint.Kind.CACHE:
				if caches.has(point.route_index) or point.expedition_action != InteractionPoint.ExpeditionAction.NONE:
					return false
				caches.append(point.route_index)
			elif point.expedition_action == InteractionPoint.ExpeditionAction.NEXT:
				if point.needs_clear != combat or point.route_index < 0 or point.route_index >= route_count or routes.has(point.route_index):
					return false
				if not chamber_template and point.position.distance_to(definition.door_position(point.route_index)) > 1.0:
					return false
				routes.append(point.route_index)
			elif point.expedition_action == InteractionPoint.ExpeditionAction.EXTRACT:
				if point.needs_clear != combat:
					return false
				exits += 1
			else:
				return false
		elif child.is_in_group("enemies"):
			var actor: MemoryEnemy = child as MemoryEnemy
			if actor == null or not actor.planar:
				return false
			for alternative: PackedScene in actor.planar_variants:
				if alternative == null:
					return false
				var instance: Node = alternative.instantiate()
				var variant: MemoryEnemy = instance as MemoryEnemy
				var valid: bool = variant != null and variant.planar and not variant is CustodianEnemy
				instance.free()
				if not valid:
					return false
			targets.append(actor.position)
			actors += 1
		elif child is InkHazard:
			hazards.append(child as InkHazard)
			targets.append((child as InkHazard).position)
	for hazard: InkHazard in hazards:
		if definition.has_secret_anchor() and hazard.position.distance_to(definition.secret_anchor) < hazard.radius + 78.0:
			return false
		if hazard.position.distance_to(marker.position) < hazard.radius + 78.0:
			return false
		for child: Node in get_children():
			var door: InteractionPoint = child as InteractionPoint
			if door != null and door.expedition_action != InteractionPoint.ExpeditionAction.NONE and hazard.position.distance_to(door.position) < hazard.radius + 78.0:
				return false
	if routes.size() != route_count or exits != int(extraction) or (actors > 0) != combat:
		return false
	if chamber_template and definition.kind == ExpeditionRoomDefinition.Kind.TREASURE and (caches.size() != 1 or not caches.has(0)):
		return false
	for point: Vector2 in targets:
		if not _planar_walkable(point, definition, solids):
			return false
	# A conservative 32px flood grid establishes that all destinations can be
	# reached by a body with margin around its collider.
	const STEP: int = 32
	var start := Vector2i((marker.position / STEP).round())
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	var cursor: int = 0
	while cursor < open.size():
		var current: Vector2i = open[cursor]
		cursor += 1
		for direction: Vector2i in ExpeditionRoomDefinition.DIRECTIONS:
			var next: Vector2i = current + direction
			if not reached.has(next) and _planar_walkable(Vector2(next * STEP),definition,solids):
				reached[next] = true
				open.append(next)
	for point: Vector2 in targets:
		var nearest := Vector2i((point / STEP).round())
		if not reached.has(nearest):
			return false
	return true

func _planar_walkable(point: Vector2, definition: ExpeditionRoomDefinition, solids: Array[Rect2]) -> bool:
	if not bounds.has_point(Vector2i(point)):
		return false
	var footprint := Rect2(point - Vector2(19,17),Vector2(38,34))
	for corner: Vector2 in [footprint.position, footprint.end, Vector2(footprint.position.x,footprint.end.y), Vector2(footprint.end.x,footprint.position.y)]:
		var cell := Vector2i(floori(corner.x / ExpeditionRoomDefinition.CELL_SIZE.x), floori(corner.y / ExpeditionRoomDefinition.CELL_SIZE.y))
		if not definition.footprint.has(cell):
			return false
	for solid: Rect2 in solids:
		if footprint.intersects(solid):
			return false
	return true
