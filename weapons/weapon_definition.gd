class_name WeaponDefinition
extends Resource

@export var display_name: String = "Lama d'archivio"
@export var ground_combo: Array[AttackDefinition] = []
@export var air_attack: AttackDefinition
@export_range(0.0, 0.5) var combo_buffer: float = 0.2
