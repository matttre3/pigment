class_name InteractionPoint
extends Node2D

enum Kind { CHILD, PORTAL, ARCHIVIST, SIGN }

@export var kind: Kind = Kind.PORTAL
@export var action_name: String = "Attraversa"
@export var radius: float = 100.0
@export var dialogue: DialogueDefinition
@export var repeat_dialogue: DialogueDefinition
@export var destination: String
@export var needs_flower: bool = false
@export var needs_clear: bool = false
@export var arrival: String = ""
@onready var visual: InteractionVisual = $Visual

func _ready() -> void:
	visual.kind = kind

func is_near(point: Vector2) -> bool:
	return global_position.distance_to(point) <= radius
