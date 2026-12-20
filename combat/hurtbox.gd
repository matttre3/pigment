class_name Hurtbox
extends Area2D

@export var health: HealthComponent
@onready var collider: CollisionShape2D = $CollisionShape2D

func hit_center() -> Vector2:
	return collider.global_position

func receive(hit: HitData) -> bool:
	return health != null and health.receive(hit)
