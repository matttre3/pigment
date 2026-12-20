class_name PigmentDefinition
extends Resource

enum Effect { VITALITY, ECHO, OBSESSION }

@export var id: String
@export var display_name: String
@export var color: Color
@export var effect: Effect
@export_multiline var description: String
@export var required_cores: PackedStringArray = []
@export var crimson_cost: int = 0
@export var azure_cost: int = 0
