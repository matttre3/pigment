class_name PlanarNavigation
extends RefCounted
## Room-local clearance grid for bodies on the floor plane.

const STEP: int = 32
const CLEARANCE: float = 27.0

var _grid := AStarGrid2D.new()
var _obstacles: Array[Rect2] = []
var _cells: Array[Vector2i] = []
var _bounds: Rect2i

func _init(bounds: Rect2i, footprint: Array[Vector2i], obstacles: Array[Rect2]) -> void:
	_bounds = bounds
	_cells.assign(footprint)
	for obstacle: Rect2 in obstacles:
		_obstacles.append(obstacle.grow(CLEARANCE))
	_grid.region = Rect2i(0, 0, ceili(float(bounds.size.x) / STEP) + 1, ceili(float(bounds.size.y) / STEP) + 1)
	_grid.cell_size = Vector2(STEP, STEP)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y: int in range(_grid.region.size.y):
		for x: int in range(_grid.region.size.x):
			var point := Vector2i(x, y)
			_grid.set_point_solid(point, not walkable(Vector2(point * STEP)))

func walkable(point: Vector2) -> bool:
	if not _bounds.has_point(Vector2i(point)):
		return false
	var cell := Vector2i(floori(point.x / ExpeditionRoomDefinition.CELL_SIZE.x), floori(point.y / ExpeditionRoomDefinition.CELL_SIZE.y))
	if not _cells.has(cell):
		return false
	for obstacle: Rect2 in _obstacles:
		if obstacle.has_point(point):
			return false
	return true

func clear_segment(start: Vector2, finish: Vector2) -> bool:
	var steps: int = maxi(1, ceili(start.distance_to(finish) / 16.0))
	for i: int in range(steps + 1):
		if not walkable(start.lerp(finish, float(i) / float(steps))):
			return false
	return true

func waypoint(start: Vector2, destination: Vector2) -> Vector2:
	if clear_segment(start, destination):
		return destination
	var first: Vector2i = _nearest(start)
	var last: Vector2i = _nearest(destination)
	if not _valid_cell(first) or not _valid_cell(last):
		return start
	# Recover a body displaced close to an obstacle before following the path.
	var first_point: Vector2 = Vector2(first * STEP)
	if start.distance_to(first_point) > STEP and not walkable(start):
		return first_point
	var path: PackedVector2Array = _grid.get_point_path(first, last)
	if path.size() < 2:
		return Vector2(last * STEP)
	var target: Vector2 = path[1]
	for i: int in range(2, path.size()):
		if not clear_segment(start, path[i]):
			break
		target = path[i]
	return target

func _valid_cell(cell: Vector2i) -> bool:
	return _grid.region.has_point(cell) and not _grid.is_point_solid(cell)

func _nearest(point: Vector2) -> Vector2i:
	var original := Vector2i((point / STEP).round())
	if _valid_cell(original):
		return original
	var best: Vector2i = original
	var distance: float = INF
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			var candidate: Vector2i = original + Vector2i(x, y)
			if not _valid_cell(candidate):
				continue
			var candidate_distance: float = Vector2(candidate * STEP).distance_to(point)
			if candidate_distance < distance:
				distance = candidate_distance
				best = candidate
	return best
