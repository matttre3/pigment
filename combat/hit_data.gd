class_name HitData
extends RefCounted

var damage: int
var impulse: Vector2
var hitstop: float
var source: Node2D

func _init(amount: int, force: Vector2, pause: float, attacker: Node2D) -> void:
	damage = amount
	impulse = force
	hitstop = pause
	source = attacker
