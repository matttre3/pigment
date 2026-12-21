class_name InkHazard
extends Node2D
## A floor seal telegraphs before each pulse. Safe to cross during a dash.

signal telegraphed(point: Vector2)
signal pulsed(point: Vector2)

enum State { READY, WARNING, ACTIVE, COOLDOWN }

@export_range(30.0, 160.0) var radius: float = 72.0
@export_range(0.2, 2.0) var warning_time: float = 0.78
@export_range(0.05, 0.5) var active_time: float = 0.19
@export_range(0.3, 5.0) var cooldown: float = 1.55
@export var trigger_radius: float = 145.0

var target: PigmentPlayer
var state: State = State.READY
var _remaining: float = 0.0
var _attempted: bool = false

func _ready() -> void:
	z_index = -1
	queue_redraw()

func _physics_process(delta: float) -> void:
	_remaining -= delta
	if not is_instance_valid(target) or not target.health.is_alive():
		return
	var distance: float = target.global_position.distance_to(global_position)
	match state:
		State.READY:
			if distance <= trigger_radius:
				state = State.WARNING
				_remaining = warning_time
				telegraphed.emit(global_position)
		State.WARNING:
			if _remaining <= 0.0:
				state = State.ACTIVE
				_remaining = active_time
				_attempted = false
				pulsed.emit(global_position)
		State.ACTIVE:
			if _remaining <= 0.0:
				state = State.COOLDOWN
				_remaining = cooldown
		State.COOLDOWN:
			if _remaining <= 0.0:
				state = State.READY
	if state == State.ACTIVE and not _attempted and distance <= radius + 15.0 and _has_line_to_target():
		_attempted = true
		var direction: Vector2 = (target.global_position-global_position).normalized()
		target.health.receive(HitData.new(1, direction*235.0, 0.04, self))
	queue_redraw()

func _has_line_to_target() -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _draw() -> void:
	var ink := Color("#51483a")
	var pale := Color("#f0e5c7")
	draw_circle(Vector2.ZERO,radius,Color(0.25,0.22,0.18,0.08))
	draw_arc(Vector2.ZERO,radius,0,TAU,42,Color(ink,0.65),1.5,true)
	for i: int in range(6):
		var angle: float = i*TAU/6.0
		draw_line(Vector2.from_angle(angle)*(radius-13),Vector2.from_angle(angle)*(radius-5),ink,2,true)
	match state:
		State.WARNING:
			var progress: float = 1.0-clampf(_remaining/warning_time,0.0,1.0)
			draw_circle(Vector2.ZERO,radius,Color(ink,0.10+progress*0.22))
			draw_arc(Vector2.ZERO,radius,-PI/2,-PI/2+TAU*progress,42,pale,5,true)
		State.ACTIVE:
			draw_circle(Vector2.ZERO,radius,Color(pale,0.75))
			draw_arc(Vector2.ZERO,radius,0,TAU,42,ink,4,true)
		State.COOLDOWN:
			draw_arc(Vector2.ZERO,radius-8,0,TAU,42,Color(ink,0.22),2,true)
