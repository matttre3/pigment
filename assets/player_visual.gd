class_name PlayerVisual
extends Node2D
## Temporary illustration driven by movement and the equipped attack definition.

const INK := Color("#20201e")
const RIM := Color("#bcb7aa")
const MID := Color("#484640")
const IVORY := Color("#f0eee3")

var _facing: int = 1
var _velocity: Vector2
var _grounded: bool
var _dash: bool
var _slide: bool
var _attack: AttackRunner
var _weapon: WeaponDefinition
var _invincible: float
var _dead: bool
var _clock: float
var _stride_phase: float
var _landing: float = 0.0
var _ritual_age: float = -1.0

func play_ritual() -> void:
	_ritual_age = 0.0
	queue_redraw()

func play_landing() -> void:
	_landing = 0.21

func present(delta: float, facing: int, velocity: Vector2, grounded: bool, dash: bool, slide: bool, attack: AttackRunner, weapon: WeaponDefinition, invincible: float, dead: bool) -> void:
	_clock += delta
	if _ritual_age >= 0.0:
		_ritual_age += delta
	_stride_phase += delta * absf(velocity.x) * 0.064
	_landing = maxf(0.0, _landing - delta)
	_facing = facing
	_velocity = velocity
	_grounded = grounded
	_dash = dash
	_slide = slide
	_attack = attack
	_weapon = weapon
	_invincible = invincible
	_dead = dead
	queue_redraw()

func _draw() -> void:
	if _ritual_age >= 0.0:
		var progress: float = clampf(_ritual_age / 0.8, 0.0, 1.0)
		if progress < 0.5:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(_facing, 1.0))
			_draw_silhouette(Color(INK,1.0-progress*2.0), Color(RIM,1.0-progress*2.0), 0.0,0.0,false)
			draw_set_transform(Vector2.ZERO)
		for i: int in range(24):
			var angle: float = i * 2.4
			var start := Vector2(sin(angle)*16, -i*2.3)
			var spread := Vector2(cos(angle)*65, -35 - sin(angle)*22)
			draw_rect(Rect2(start + spread*progress, Vector2(4,4)), Color(INK,1.0-progress))
		return
	if _dead:
		for i: int in range(10):
			draw_rect(Rect2(Vector2(sin(i * 3.1) * 25, -12 - i * 4), Vector2(5, 5)), INK)
		return
	if _landing > 0.0:
		_draw_landing()
	if _dash:
		for i: int in range(3, 0, -1):
			draw_set_transform(Vector2(-_facing * i * 23.0, 0), 0.0, Vector2(_facing * 1.12, 0.82))
			_draw_silhouette(Color(_pigment_color(INK), (0.36 if _weapon != null and _weapon.infusion != null else 0.18) / i), Color.TRANSPARENT, 0.0, 0.0, true)
		draw_set_transform(Vector2.ZERO)
	var running: bool = _grounded and absf(_velocity.x) > 40.0
	var stride: float = sin(_stride_phase) * 11.0 if running else 0.0
	var bob: float = absf(stride) * 0.16 if running else sin(_clock * 2.5) * 0.8
	var scale_y: float = 1.0
	var lean: float = 0.05 * _facing if running else 0.0
	if not _grounded:
		scale_y = 1.04 if _velocity.y < -70.0 else 0.97
		stride = -5.0 if _velocity.y < 0.0 else 4.0
	if _landing > 0.1 and _grounded:
		scale_y = 0.9 + (0.21 - _landing) * 0.65
	if _dash:
		scale_y = 0.83
		lean = _facing * 0.16
	if _attack != null and _attack.busy() and _attack.elapsed < _attack.attack.startup:
		lean = -_attack.direction * 0.10
	var flash: bool = _invincible > 0.0 and int(_clock * 24.0) % 2 == 0
	var body: Color = IVORY if flash else INK
	draw_set_transform(Vector2(0, -bob), lean, Vector2(_facing, scale_y))
	_draw_silhouette(body, RIM, stride, absf(_velocity.x) / 310.0, _dash)
	draw_set_transform(Vector2.ZERO)
	if _slide:
		for i: int in range(3):
			draw_line(Vector2(_facing * 19, -46 + i * 12), Vector2(_facing * 25, -39 + i * 12), RIM, 2)
	_draw_equipped_weapon()

func _draw_silhouette(body: Color, rim: Color, stride: float, speed: float, dash: bool) -> void:
	var flutter: float = clampf(speed, 0.0, 2.0) * 13.0 + sin(_clock * 8.0) * 2.0
	# Split cloak, angular hood, quiet ink face.
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-39),Vector2(-18,-19),Vector2(-31-flutter,-4),Vector2(-12-flutter*0.4,-7),Vector2(-8,0),Vector2(12,-5),Vector2(13,-35)]), body)
	var rear_foot := Vector2(-7 + stride, -1 - maxf(0.0, stride * 0.22))
	var front_foot := Vector2(8 - stride, -1 - maxf(0.0, -stride * 0.22))
	draw_line(Vector2(-6, -16), rear_foot, MID if rim.a > 0.0 else body, 6.0)
	draw_line(Vector2(6, -16), front_foot, body, 6.0)
	if dash:
		draw_line(Vector2(-10,-20),Vector2(-28,-20),body,5.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-15,-36),Vector2(-16,-51),Vector2(-3,-61),Vector2(13,-50),Vector2(17,-37),Vector2(8,-30),Vector2(-9,-32)]), body)
	if rim.a > 0.0:
		draw_polyline(PackedVector2Array([Vector2(-15,-36),Vector2(-16,-51),Vector2(-3,-61),Vector2(13,-50)]), rim, 1.6)
		draw_colored_polygon(PackedVector2Array([Vector2(4,-49),Vector2(13,-46),Vector2(15,-38),Vector2(3,-38)]), MID)
		draw_line(Vector2(-13,-32), Vector2(7,-24), rim, 2.0)

func _draw_landing() -> void:
	var spread: float = (0.21 - _landing) * 152.0
	for i: int in range(5):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var point := Vector2(side * (10.0 + spread + i * 4.0), -3.0 - spread * 0.3)
		draw_rect(Rect2(point, Vector2(4, 3)), Color(0.4,0.38,0.33,_landing / 0.21))

func _draw_equipped_weapon() -> void:
	if _weapon == null:
		return
	var heavy: bool = _weapon.form == WeaponDefinition.Form.SCYTHE
	var direction: int = _facing
	var center := Vector2(direction * 7.0, -27.0)
	var angle: float = -0.65 if heavy else 0.75
	var reach: float = 40.0 if heavy else 34.0
	if _attack != null and _attack.busy():
		var a: AttackDefinition = _attack.attack
		direction = _attack.direction
		center = Vector2(direction * 4.0, -29.0)
		var starting: float = deg_to_rad(a.swing_from_degrees)
		var ending: float = deg_to_rad(a.swing_to_degrees)
		reach = a.hitbox_offset.x + a.hitbox_size.x * 0.5
		if _attack.elapsed < a.startup:
			angle = lerpf(-0.45 if heavy else 0.3, starting, clampf(_attack.elapsed / a.startup, 0.0, 1.0))
		elif _attack.active():
			var swing: float = clampf((_attack.elapsed - a.startup) / a.active, 0.0, 1.0)
			angle = lerpf(starting, ending, smoothstep(0.0, 1.0, swing))
			_draw_slash(center, angle, starting, ending, reach, direction, heavy)
		else:
			var settle: float = clampf((_attack.elapsed - a.startup - a.active) / a.recovery, 0.0, 1.0)
			angle = lerpf(ending, -0.65 if heavy else 0.75, settle)
			reach = lerpf(reach, 40.0 if heavy else 34.0, settle)
	var axis := Vector2(cos(angle) * direction, sin(angle) * 0.73)
	var basis: Vector2 = axis.normalized()
	var tip: Vector2 = center + axis * (reach - 10.0 if heavy else reach)
	var tangent: Vector2 = basis.orthogonal() * direction
	draw_line(center, tip, MID, 4.0 if heavy else 5.0, true)
	if heavy:
		# Crescent hook on a long shaft, identifiable even in silhouette.
		var hook := PackedVector2Array([
			tip - basis*4 - tangent*4, tip + basis*6 - tangent*3,
			tip + basis*12 + tangent*7, tip + basis*8 + tangent*19,
			tip - basis*3 + tangent*28, tip - basis*17 + tangent*30,
			tip - basis*8 + tangent*23, tip - basis*4 + tangent*13,
			tip - basis*6 + tangent*5, tip - basis*8 - tangent
		])
		draw_colored_polygon(hook, _pigment_color(IVORY))
		hook.append(hook[0])
		draw_polyline(hook, INK, 2.0, true)
	else:
		draw_line(center + axis * 10, tip, _pigment_color(IVORY), 3.0, true)
		draw_line(center + axis * 7 - tangent * 5, center + axis * 7 + tangent * 5, MID, 2.5, true)

func _draw_slash(center: Vector2, angle: float, starting: float, ending: float, reach: float, direction: int, heavy: bool) -> void:
	var sweep_direction: float = signf(ending - starting)
	var tail: float = clampf(angle - sweep_direction * (1.35 if heavy else 1.05), minf(starting, ending), maxf(starting, ending))
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i: int in range(15):
		var t: float = i / 14.0
		var theta: float = lerpf(tail, angle + sweep_direction * 0.15, t)
		var radial := Vector2(cos(theta) * direction, sin(theta) * 0.73)
		outer.append(center + radial * reach)
		inner.append(center + radial * (reach - sin(t * PI) * (31.0 if heavy else 20.0) - 4.0))
	inner.reverse()
	var ribbon: PackedVector2Array = outer.duplicate()
	ribbon.append_array(inner)
	draw_colored_polygon(ribbon, Color(_pigment_color(Color(0.98, 0.97, 0.92)), 0.8))
	draw_polyline(outer, INK, 2.7, true)

func _pigment_color(fallback: Color) -> Color:
	return _weapon.infusion.color if _weapon != null and _weapon.infusion != null else fallback
