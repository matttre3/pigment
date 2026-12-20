class_name CustodianEnemy
extends MemoryEnemy
## Alternates a wide sweep and a directional rush. Committed attacks cannot be
## interrupted by ordinary stagger; the recovery window rewards a counterattack.

@export var sweep: AttackDefinition
@export var rush: AttackDefinition
var _next_rush: bool = false

func _patrol() -> void:
	if _next_rush:
		kind = Kind.CHARGER
		melee_definition = rush
		melee_range = 265.0
		windup_time = 0.78
		recovery_time = 0.92
	else:
		kind = Kind.MELEE
		melee_definition = sweep
		melee_range = 115.0
		windup_time = 0.57
		recovery_time = 0.81
	super._patrol()

func _begin_windup() -> void:
	super._begin_windup()
	_next_rush = not _next_rush

func _on_damaged(hit: HitData) -> void:
	if state == State.WINDUP or state == State.ATTACK:
		# The hit deals damage, but the committed boss action remains readable.
		return
	var reduced := HitData.new(hit.damage, hit.impulse * 0.35, hit.hitstop, hit.source)
	super._on_damaged(reduced)
