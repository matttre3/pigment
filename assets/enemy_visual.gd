class_name EnemyVisual
extends Node2D

enum Form { MELEE, RANGED, CHARGER, CUSTODIAN }
@export var form: Form = Form.MELEE

var _walking: bool
var _winding_up: bool
var _recovering: bool
var _facing: int = -1
var _health: int
var _maximum: int = 1
var _flash: float
var _aim: Vector2
var _windup: float
var _remaining: float
var _runner: AttackRunner
var _death: float
var _time: float
var _reach: float
var _charge_attack: bool

func present(delta: float, walking: bool, winding_up: bool, recovering: bool, facing: int, health: int, maximum: int, flash: float, aim: Vector2, windup: float, remaining: float, runner: AttackRunner, death: float, reach: float, charge_attack: bool) -> void:
	_time += delta
	_walking = walking
	_winding_up = winding_up
	_recovering = recovering
	_facing = facing
	_health = health
	_maximum = maximum
	_flash = flash
	_aim = aim
	_windup = windup
	_remaining = remaining
	_runner = runner
	_death = death
	_reach = reach
	_charge_attack = charge_attack
	queue_redraw()

func _draw() -> void:
	var ink := Color("#3d3c36")
	var pale := Color("#f0eee3")
	if _health <= 0:
		for i: int in range(12):
			var p := Vector2(sin(i * 2.4) * _death * 125, -i * 4 - _death * 40)
			draw_rect(Rect2(p, Vector2(5, 5)), Color(0.2,0.2,0.18,clampf(1.0-_death*2.7,0,1)))
		return
	if _flash > 0.0:
		ink = pale
	var stride: float = sin(_time * 13.0) * 5 if _walking else 0.0
	var charging: bool = _charge_attack and _runner != null and _runner.active()
	var windup_ratio: float = clampf(1.0 - _remaining / maxf(_windup,0.01),0.0,1.0)
	var lean: float = -_facing * 0.11 * windup_ratio if _winding_up else 0.0
	if charging:
		lean = _facing * 0.23
		for i: int in range(3):
			draw_line(Vector2(-_facing*(25+i*14),-45+i*11),Vector2(-_facing*(47+i*16),-45+i*11),Color(0.24,0.23,0.20,0.3),3.0,true)
	var height_scale: float = 0.86 if _recovering else 1.0
	draw_set_transform(Vector2.ZERO, lean, Vector2(_facing, height_scale))
	match form:
		Form.MELEE:
			_draw_melee(ink, pale, stride)
		Form.RANGED:
			_draw_ranged(ink, pale)
		Form.CHARGER:
			_draw_charger(ink, pale, stride)
		Form.CUSTODIAN:
			_draw_custodian(ink, pale, stride)
	draw_set_transform(Vector2.ZERO)
	if _health < _maximum:
		for i: int in range(_maximum):
			draw_rect(Rect2(-_maximum * 5 + i * 10,-104 if form == Form.CUSTODIAN else -72,7,3),ink if i < _health else Color("#aea99d"))
	if _winding_up:
		_draw_telegraph(windup_ratio, ink, pale)
	if _runner != null and _runner.active() and not _charge_attack:
		var direction: int = _runner.direction
		var reach: float = _runner.attack.hitbox_offset.x + _runner.attack.hitbox_size.x * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(10*direction,-37),Vector2(reach*0.83*direction,-63),Vector2(reach*direction,-23),Vector2(28*direction,-9)]),Color(0.87,0.84,0.76,0.78))

func _draw_melee(ink: Color, pale: Color, stride: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-18,0), Vector2(-22,-29), Vector2(-7,-51), Vector2(15,-46), Vector2(27,-22), Vector2(17,0), Vector2(3,-9)]), ink)
	draw_line(Vector2(-8,-10),Vector2(-11+stride,0),ink,7)
	draw_line(Vector2(10,-10),Vector2(12-stride,0),ink,7)
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-42),Vector2(18,-43),Vector2(23,-33),Vector2(2,-32)]), pale)
	draw_line(Vector2(10,-26),Vector2(31,-22),ink,6)
	draw_line(Vector2(28,-27),Vector2(37,-34),pale,3)

func _draw_ranged(ink: Color, pale: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-22,0),Vector2(-13,-37),Vector2(-3,-44),Vector2(12,-36),Vector2(23,0),Vector2(3,-7)]), ink)
	draw_circle(Vector2(0,-48),13,ink)
	draw_arc(Vector2(0,-48),9,0,TAU,22,pale,2,true)
	draw_rect(Rect2(10,-36,25,5),ink)
	draw_circle(Vector2(28,-33),5,pale)

func _draw_charger(ink: Color, pale: Color, stride: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-26,-6),Vector2(-33,-29),Vector2(-20,-47),Vector2(7,-58),Vector2(29,-47),Vector2(36,-17),Vector2(23,-4)]),ink)
	draw_line(Vector2(-13,-13),Vector2(-18+stride,0),ink,10)
	draw_line(Vector2(13,-13),Vector2(17-stride,0),ink,10)
	# Heavy shell and empty wedge of a face, distinct from the smaller echos.
	draw_colored_polygon(PackedVector2Array([Vector2(-18,-42),Vector2(10,-54),Vector2(27,-43),Vector2(32,-22),Vector2(8,-12),Vector2(-3,-23)]),Color("#777268") if _flash <= 0.0 else pale)
	draw_colored_polygon(PackedVector2Array([Vector2(10,-45),Vector2(27,-40),Vector2(30,-29),Vector2(12,-34)]),pale)
	draw_line(Vector2(14,-36),Vector2(24,-36),ink,2.4)
	draw_line(Vector2(-13,-36),Vector2(0,-17),pale,2.0)

func _draw_custodian(ink: Color, pale: Color, stride: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-39,-5),Vector2(-43,-45),Vector2(-27,-76),Vector2(-5,-91),Vector2(22,-79),Vector2(37,-49),Vector2(42,-3),Vector2(12,-10),Vector2(-13,-3)]),ink)
	draw_line(Vector2(-17,-15),Vector2(-21+stride,0),ink,12)
	draw_line(Vector2(17,-15),Vector2(21-stride,0),ink,12)
	draw_colored_polygon(PackedVector2Array([Vector2(-16,-76),Vector2(10,-81),Vector2(23,-64),Vector2(7,-55),Vector2(-12,-63)]),pale)
	draw_line(Vector2(-7,-69),Vector2(13,-69),ink,3)
	# Empty vessel held within the guardian's enclosing arms.
	draw_colored_polygon(PackedVector2Array([Vector2(-15,-46),Vector2(-19,-24),Vector2(-10,-11),Vector2(12,-11),Vector2(18,-24),Vector2(14,-46)]),Color("#8d877a"))
	draw_line(Vector2(-18,-45),Vector2(17,-45),pale,3)
	draw_circle(Vector2(0,-31), 5.5, PigmentCatalog.CRIMSON_COLOR)
	if _winding_up:
		draw_arc(Vector2(0,-31), 10.0, 0, TAU, 22, PigmentCatalog.CRIMSON_COLOR, 2.0, true)
	draw_line(Vector2(-34,-46),Vector2(-15,-23),ink,8)
	draw_line(Vector2(31,-49),Vector2(16,-23),ink,8)

func _draw_telegraph(ratio: float, ink: Color, pale: Color) -> void:
	var center := Vector2(0,-118 if form == Form.CUSTODIAN else -83)
	draw_circle(center,11,pale)
	draw_arc(center,11,-PI/2,-PI/2+TAU*ratio,24,ink,3,true)
	draw_line(center+Vector2(0,-5),center+Vector2(0,2),ink,2)
	draw_circle(center+Vector2(0,6),1.5,ink)
	if form == Form.RANGED:
		draw_dashed_line(Vector2(_facing*22,-32),Vector2(_facing*22,-32)+_aim*270,ink,2,10,true)
	elif _charge_attack:
		var start := Vector2(_facing * 32, -6)
		var end := Vector2(_facing * minf(_reach+28, 310.0), -6)
		draw_dashed_line(start, end, ink, 2.5, 14.0, true)
		for i: int in range(3):
			var x: float = lerpf(start.x,end.x,(i+1.0)/4.0)
			draw_polyline(PackedVector2Array([Vector2(x-_facing*8,-16),Vector2(x,-6),Vector2(x-_facing*8,4)]),ink,2.0,true)
	else:
		draw_arc(Vector2(0,-27),_reach,-0.75 if _facing>0 else PI-0.75,0.75 if _facing>0 else PI+0.75,20,ink,2,true)
