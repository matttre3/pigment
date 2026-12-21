class_name InteractionPoint
extends Node2D

enum Kind { CHILD, PORTAL, ARCHIVIST, SIGN, LAB, BLUE_ALTAR, ARTISAN, RITUAL, CACHE, SECRET }
enum ExpeditionAction { NONE, START, NEXT, EXTRACT }

@export var kind: Kind = Kind.PORTAL
@export var memory_owner_id: String = ""
@export var action_name: String = "Attraversa"
@export var radius: float = 100.0
@export var dialogue: DialogueDefinition
@export var repeat_dialogue: DialogueDefinition
@export var destination: String
@export var needs_flower: bool = false
@export var needs_clear: bool = false
@export var arrival: String = ""
@export var expedition_action: ExpeditionAction = ExpeditionAction.NONE
@export var route_index: int = 0
var available: bool = true
@onready var visual: InteractionVisual = $Visual
@onready var route_label: Label = $RouteLabel

func _ready() -> void:
	visual.kind = kind

func show_route(text: String) -> void:
	route_label.text = text
	route_label.visible = not text.is_empty()

func is_near(point: Vector2) -> bool:
	return available and global_position.distance_to(point) <= radius

func memory_owner_key() -> String:
	return MemoryCatalog.ARTISAN if memory_owner_id.is_empty() and kind == Kind.ARTISAN else memory_owner_id

func set_available(value: bool) -> void:
	available = value
	visible = value
