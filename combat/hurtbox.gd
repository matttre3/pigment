class_name Hurtbox
extends Area2D

@export var health: HealthComponent

func receive(hit: HitData) -> bool:
	return health != null and health.receive(hit)
