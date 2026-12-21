class_name AttackDefinition
extends Resource

@export_range(0.02, 2.0) var startup: float = 0.075
@export_range(0.03, 2.0) var active: float = 0.12
@export_range(0.02, 2.0) var recovery: float = 0.18
@export_range(1, 100) var damage: int = 1
@export var hitbox_size: Vector2 = Vector2(70, 56)
@export var hitbox_offset: Vector2 = Vector2(42, -27)
@export_range(0.0, 360.0) var radial_radius: float = 0.0
@export var knockback: Vector2 = Vector2(210, -100)
@export_range(0.0, 0.15) var hitstop: float = 0.05
@export_range(0.0, 1.0) var movement_multiplier: float = 1.0
@export_category("Presentation")
@export var swing_from_degrees: float = -110.0
@export var swing_to_degrees: float = 54.0
@export var swing_sound: AudioStream

func total_duration() -> float:
	return startup + active + recovery
