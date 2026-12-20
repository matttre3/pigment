class_name PrototypeLevel
extends Node2D

@export var title: String
@export var level_id: String
@export var bounds: Rect2i = Rect2i(0, -180, 2500, 900)
@export var fall_limit: float = 950.0

@onready var spawn: Marker2D = $Spawn

func spawn_position(arrival: String) -> Vector2:
	if not arrival.is_empty():
		var marker: Marker2D = get_node_or_null(NodePath(arrival)) as Marker2D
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
