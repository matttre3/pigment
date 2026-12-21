class_name Blade
extends Node

@export var definition: WeaponDefinition
@export var runner: AttackRunner

var _combo_index: int = 0
var _buffer_remaining: float = 0.0
var _previous_ground: bool = false

func equip(weapon: WeaponDefinition) -> void:
	cancel()
	definition = weapon

func request(grounded: bool, facing: int, aim: Vector2 = Vector2.ZERO) -> void:
	if definition == null:
		return
	if runner.busy():
		# Buffer one follow-up during the end of the swing.
		_buffer_remaining = definition.combo_buffer
		return
	_start(grounded, facing, 0, aim)

func step(delta: float, grounded: bool, facing: int, aim: Vector2 = Vector2.ZERO) -> void:
	var was_busy: bool = runner.busy()
	runner.step(delta)
	if was_busy and not runner.busy():
		if _buffer_remaining > 0.0:
			var next_index: int = _combo_index + 1 if _previous_ground and grounded else 0
			_start(grounded, facing, next_index, aim)
		_buffer_remaining = 0.0
	else:
		_buffer_remaining = maxf(0.0, _buffer_remaining - delta)

func cancel() -> void:
	runner.cancel()
	_buffer_remaining = 0.0
	_combo_index = 0

func _start(grounded: bool, facing: int, index: int, aim: Vector2) -> void:
	_previous_ground = grounded
	if grounded and not definition.ground_combo.is_empty():
		_combo_index = index % definition.ground_combo.size()
		runner.begin(definition.ground_combo[_combo_index], facing, aim)
	elif definition.air_attack != null:
		_combo_index = 0
		runner.begin(definition.air_attack, facing, aim)
