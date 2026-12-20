class_name GearAffixDefinition
extends Resource

enum Stat { DAMAGE, ATTACK_SPEED, KNOCKBACK }

@export var id: String
@export var display_name: String
@export var stat: Stat
@export var minimum: int = 1
@export var maximum: int = 1
@export var weight: int = 1

func accepts(value: int) -> bool:
	return value >= minimum and value <= maximum
