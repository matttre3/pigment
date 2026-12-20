class_name PlayerVisual
extends Node2D
## Temporary illustration. Its only inputs are the current gameplay presentation.

var _facing: int = 1
var _velocity: Vector2
var _grounded: bool
var _dash: bool
var _slide: bool
var _attack: AttackRunner
var _invincible: float
var _dead: bool
var _clock: float
var _landing: float = 0.0

func play_landing() -> void:
	_landing = 0.21

func present(delta: float, facing: int, velocity: Vector2, grounded: bool, dash: bool, slide: bool, attack: AttackRunner, invincible: float, dead: bool) -> void:
	_clock += delta
	_landing = maxf(0.0, _landing - delta)
	_facing = facing
	_velocity = velocity
	_grounded = grounded
	_dash = dash
	_slide = slide
	_attack = attack
	_invincible = invincible
	_dead = dead
	queue_redraw()

func _draw() -> void:
	var black := Color("#20201e")
	var rim := Color("#bcb7aa")
	var mid := Color("#484640")
	if _dead:
		for i: int in range(10):
			draw_rect(Rect2(Vector2(sin(i * 3.1) * 25, -12 - i * 4), Vector2(5, 5)), black)
		return
	if _landing > 0.0:
		var spread: float = (0.21 - _landing) * 145.0
		for i: int in range(4):
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var offset := Vector2(side * (10.0 + spread + i * 4.0), -3.0 - spread * 0.35)
			draw_rect(Rect2(offset, Vector2(4, 3)), Color(0.4,0.38,0.33,_landing / 0.21))
	if _dash:
		for i: int in range(3):
			var x: float = -_facing * (22.0 + i * 20.0)
			draw_rect(Rect2(x - 7, -47 + i * 6, 26, 34 - i * 5), Color(0.13, 0.13, 0.12, 0.29 - i * 0.07))
	var stride: float = sin(_clock * 19.0) * 9.0 if _grounded and absf(_velocity.x) > 40.0 else 0.0
	var bob: float = absf(stride) * 0.22 if _grounded else -2.0
	var flash: bool = _invincible > 0.0 and int(_clock * 24.0) % 2 == 0
	var body: Color = Color("#e8e4d8") if flash else black
	draw_set_transform(Vector2(0, -bob), 0.0, Vector2(_facing, 1))
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-39),Vector2(-20,-19),Vector2(-31,-3),Vector2(-12,-7),Vector2(-8,0),Vector2(12,-5),Vector2(13,-35)]), body)
	draw_line(Vector2(-6, -16), Vector2(-7 + stride, -1), mid, 6.0)
	draw_line(Vector2(6, -16), Vector2(8 - stride, -1), body, 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-15,-36),Vector2(-16,-51),Vector2(-3,-61),Vector2(13,-50),Vector2(17,-37),Vector2(8,-30),Vector2(-9,-32)]), body)
	draw_polyline(PackedVector2Array([Vector2(-15,-36),Vector2(-16,-51),Vector2(-3,-61),Vector2(13,-50)]), rim, 1.6)
	draw_colored_polygon(PackedVector2Array([Vector2(4,-49),Vector2(13,-46),Vector2(15,-38),Vector2(3,-38)]), mid)
	draw_line(Vector2(-13,-32), Vector2(7,-24), rim, 2.0)
	if _attack == null or not _attack.busy():
		draw_line(Vector2(12,-25),Vector2(28,-9),mid,4.0)
		draw_line(Vector2(25,-12),Vector2(37,1),rim,3.0)
	draw_set_transform(Vector2.ZERO)
	if _slide:
		draw_line(Vector2(_facing * 19,-44),Vector2(_facing * 19,-18),rim,2)
	if _attack != null and _attack.busy():
		var a: AttackDefinition = _attack.attack
		var swing: float = _attack.progress()
		var angle: float = lerpf(-1.35, 1.0, swing)
		var center := Vector2(0,-29)
		var reach: float = a.hitbox_offset.x + a.hitbox_size.x * 0.5
		var tip := center + Vector2(cos(angle) * reach * _attack.direction, sin(angle) * reach * 0.64)
		draw_line(center, tip, Color("#69665e"), 5.0, true)
		if _attack.active():
			var points := PackedVector2Array()
			points.append(center)
			for i: int in range(13):
				var t: float = lerpf(angle - 1.3, angle + 0.18, i / 12.0)
				points.append(center + Vector2(cos(t) * reach * _attack.direction, sin(t) * reach * 0.64))
			draw_colored_polygon(points, Color(0.97,0.96,0.91,0.64))
			draw_polyline(points.slice(1), black, 2.5, true)
