class_name HealthComponent
extends Node

signal changed(current: int, maximum: int)
signal damaged(hit: HitData)
signal evaded(hit: HitData)
signal died

@export_range(1, 1000) var maximum: int = 5
@export_range(0.0, 3.0) var invulnerability_duration: float = 0.65

var current: int
var invulnerability_remaining: float = 0.0
var evasive: bool = false

func _ready() -> void:
	current = maximum

func _physics_process(delta: float) -> void:
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)

func is_alive() -> bool:
	return current > 0

func receive(hit: HitData) -> bool:
	if not is_alive() or hit.damage <= 0 or invulnerability_remaining > 0.0:
		return false
	if evasive:
		evaded.emit(hit)
		return false
	current = maxi(0, current - hit.damage)
	invulnerability_remaining = invulnerability_duration
	changed.emit(current, maximum)
	damaged.emit(hit)
	if current == 0:
		died.emit()
	return true

func force_defeat() -> void:
	if not is_alive():
		return
	current = 0
	changed.emit(current, maximum)
	died.emit()

func heal(amount: int) -> bool:
	if not is_alive() or amount <= 0 or current >= maximum:
		return false
	current = mini(maximum, current + amount)
	changed.emit(current, maximum)
	return true

func restore() -> void:
	restore_to(maximum)

func restore_to(value: int) -> void:
	current = clampi(value, 1, maximum)
	invulnerability_remaining = 0.0
	evasive = false
	changed.emit(current, maximum)
