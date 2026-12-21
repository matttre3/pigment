class_name ExpeditionRoomDefinition
extends Resource

enum Kind { ENTRY, COMBAT, TRAVERSAL, REFUGE, BOSS, TREASURE }
enum Side { WEST, EAST, NORTH, SOUTH }

const CELL_SIZE := Vector2i(960, 640)
const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const ARROWS: PackedStringArray = ["←", "→", "↑", "↓"]

@export var id: String
@export var display_name: String
@export var kind: Kind = Kind.COMBAT
@export var scene: PackedScene
## Grid coordinates occupied by this authored scene.
@export var footprint: Array[Vector2i] = []
## x/y identify the occupied cell; z is Side. Index corresponds to RouteN.
@export var connectors: Array[Vector3i] = []
## Forward exits in a compact chamber; -1 selects the earlier room contract.
@export_range(-1, 3) var chamber_exits: int = -1
@export var secret_anchor: Vector2 = Vector2(-1, -1)
@export_category("Chamber reward")
@export var chamber_reward_label: String = ""
@export_range(0, 1000) var chamber_dust: int = 0
@export_range(0, 1000) var chamber_crimson: int = 0
@export_range(0, 1000) var chamber_azure: int = 0

func has_secret_anchor() -> bool:
	return secret_anchor.x >= 0.0 and secret_anchor.y >= 0.0

func is_combat() -> bool:
	return kind == Kind.COMBAT or kind == Kind.BOSS

func chamber_valid() -> bool:
	if id.is_empty() or display_name.is_empty() or scene == null or footprint != [Vector2i.ZERO] or not connectors.is_empty():
		return false
	if kind == Kind.BOSS:
		return chamber_exits == 0
	if kind == Kind.COMBAT:
		return chamber_exits >= 1 and chamber_exits <= 3
	if kind == Kind.TREASURE:
		return chamber_exits == 1 and not chamber_reward_label.is_empty() and chamber_dust >= 0 and chamber_crimson >= 0 and chamber_azure >= 0 and chamber_dust + chamber_crimson > 0
	return chamber_exits == 1

func grid_valid() -> bool:
	if footprint.is_empty() or connectors.is_empty():
		return false
	var seen: Array[Vector2i] = []
	for cell: Vector2i in footprint:
		if cell.x < 0 or cell.y < 0 or seen.has(cell):
			return false
		seen.append(cell)
	var reached: Array[Vector2i] = [footprint[0]]
	var index: int = 0
	while index < reached.size():
		for direction: Vector2i in DIRECTIONS:
			var neighbor: Vector2i = reached[index] + direction
			if footprint.has(neighbor) and not reached.has(neighbor):
				reached.append(neighbor)
		index += 1
	if reached.size() != footprint.size():
		return false
	var used: Array[Vector3i] = []
	for connector: Vector3i in connectors:
		var cell := Vector2i(connector.x, connector.y)
		if connector.z < 0 or connector.z >= DIRECTIONS.size() or not footprint.has(cell) or used.has(connector):
			return false
		if footprint.has(cell + DIRECTIONS[connector.z]):
			return false
		used.append(connector)
	return true

func door_position(index: int) -> Vector2:
	var socket: Vector3i = connectors[index]
	var center := Vector2(socket.x * CELL_SIZE.x + CELL_SIZE.x * 0.5, socket.y * CELL_SIZE.y + CELL_SIZE.y * 0.5)
	var direction: Vector2i = DIRECTIONS[socket.z]
	return center + Vector2(direction.x * (CELL_SIZE.x * 0.5 - 86), direction.y * (CELL_SIZE.y * 0.5 - 86))

func validates(route_count: int) -> bool:
	if id.is_empty() or display_name.is_empty() or scene == null:
		return false
	var instance: Node = scene.instantiate()
	var room: PrototypeLevel = instance as PrototypeLevel
	var requires_extraction: bool = kind == Kind.REFUGE or kind == Kind.BOSS
	var valid: bool = false
	if room != null:
		if chamber_exits >= 0:
			valid = chamber_valid() and route_count == chamber_exits and room.validate_planar_contract(self, requires_extraction, is_combat())
		elif footprint.is_empty():
			valid = room.validate_room_contract(route_count, requires_extraction, is_combat())
		elif grid_valid() and route_count == connectors.size():
			valid = room.validate_planar_contract(self, requires_extraction, is_combat())
	instance.free()
	return valid
