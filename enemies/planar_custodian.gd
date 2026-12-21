class_name PlanarCustodian
extends CustodianEnemy
## A second phase introduces a radial collapse and faster committed rushes.

signal phase_changed(phase: int)

@export var pulse: AttackDefinition
var phase: int = 1
var _pattern: int = 0

func _ready() -> void:
	super._ready()
	health.changed.connect(_on_phase_health)

func _patrol() -> void:
	if phase == 1:
		if _pattern % 2 == 0:
			_set_sweep()
		else:
			_set_rush()
	else:
		match _pattern % 3:
			0:
				kind = Kind.MELEE
				melee_definition = pulse
				melee_range = 156.0
				windup_time = 0.84
				recovery_time = 0.9
			1:
				_set_rush()
			2:
				_set_sweep()
	_patrol_on_plane()

func _begin_windup() -> void:
	super._begin_windup()
	_pattern += 1

func _set_sweep() -> void:
	kind = Kind.MELEE
	melee_definition = sweep
	melee_range = 115.0
	windup_time = 0.57 if phase == 1 else 0.49
	recovery_time = 0.81 if phase == 1 else 0.69

func _set_rush() -> void:
	kind = Kind.CHARGER
	melee_definition = rush
	melee_range = 265.0
	windup_time = 0.78 if phase == 1 else 0.65
	recovery_time = 0.92 if phase == 1 else 0.79
	charge_speed = 535.0 if phase == 1 else 620.0

func _on_phase_health(current: int, maximum: int) -> void:
	if phase == 1 and current > 0 and current * 2 <= maximum:
		phase = 2
		_pattern = 0
		phase_changed.emit(phase)
