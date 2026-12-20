class_name ImpactBurst
extends Node2D
## Short, neutral ink/chalk burst at a confirmed hit position.

var strength: float = 1.0
var tint: Color = Color(0.98, 0.96, 0.88)
var _age: float = 0.0
const DURATION: float = 0.22

func _ready() -> void:
	z_index = 9
	queue_redraw()

func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var progress: float = clampf(_age / DURATION, 0.0, 1.0)
	var alpha: float = 1.0 - progress
	var spread: float = lerpf(8.0, 38.0 * strength, progress)
	var ink := Color(0.13, 0.12, 0.11, alpha)
	var ivory := Color(tint, alpha)
	draw_arc(Vector2.ZERO, maxf(3.0, spread * 0.7), 0.0, TAU, 22, ivory, 2.5 * alpha, true)
	for i: int in range(7):
		var direction: Vector2 = Vector2.from_angle(i * TAU / 7.0 + strength * 0.36)
		var start: Vector2 = direction * (spread * 0.4)
		var end: Vector2 = direction * spread
		draw_line(start, end, ink, 4.0 * alpha, true)
		draw_line(start, end, ivory, 1.5 * alpha, true)
