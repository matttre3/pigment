class_name AttackDefinition
extends Resource

@export_range(0.02, 2.0) var startup: float = 0.075
@export_range(0.03, 2.0) var active: float = 0.12
@export_range(0.02, 2.0) var recovery: float = 0.18
@export_range(1, 100) var damage: int = 1
@export var hitbox_size: Vector2 = Vector2(70, 56)
@export var hitbox_offset: Vector2 = Vector2(42, -27)
@export var knockback: Vector2 = Vector2(210, -100)
@export_range(0.0, 0.15) var hitstop: float = 0.05

func total_duration() -> float:
	return startup + active + recovery
