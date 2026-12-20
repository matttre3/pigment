class_name EnemyVisual
extends Node2D

var _ranged: bool
var _walking: bool
var _winding_up: bool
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

func present(delta: float, ranged: bool, walking: bool, winding_up: bool, facing: int, health: int, maximum: int, flash: float, aim: Vector2, windup: float, remaining: float, runner: AttackRunner, death: float) -> void:
	_time += delta
	_ranged = ranged
	_walking = walking
	_winding_up = winding_up
	_facing = facing
	_health = health
	_maximum = maximum
	_flash = flash
	_aim = aim
	_windup = windup
	_remaining = remaining
	_runner = runner
	_death = death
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_facing, 1))
	if not _ranged:
		draw_colored_polygon(PackedVector2Array([Vector2(-18,0), Vector2(-22,-29), Vector2(-7,-51), Vector2(15,-46), Vector2(27,-22), Vector2(17,0), Vector2(3,-9)]), ink)
		draw_line(Vector2(-8,-10),Vector2(-11+stride,0),ink,7)
		draw_line(Vector2(10,-10),Vector2(12-stride,0),ink,7)
		draw_colored_polygon(PackedVector2Array([Vector2(-8,-42),Vector2(18,-43),Vector2(23,-33),Vector2(2,-32)]), pale)
		draw_line(Vector2(10,-26),Vector2(31,-22),ink,6)
		draw_line(Vector2(28,-27),Vector2(37,-34),pale,3)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-22,0),Vector2(-13,-37),Vector2(-3,-44),Vector2(12,-36),Vector2(23,0),Vector2(3,-7)]), ink)
		draw_circle(Vector2(0,-48),13,ink)
		draw_arc(Vector2(0,-48),9,0,TAU,22,pale,2,true)
		draw_rect(Rect2(10,-36,25,5),ink)
		draw_circle(Vector2(28,-33),5,pale)
	draw_set_transform(Vector2.ZERO)
	if _health < _maximum:
		for i: int in range(_maximum):
			draw_rect(Rect2(-_maximum * 5 + i * 10,-72,7,3),ink if i < _health else Color("#aea99d"))
	if _winding_up:
		var ratio: float = clampf(1.0 - _remaining / maxf(_windup,0.01),0.0,1.0)
		var center := Vector2(0,-79)
		draw_circle(center,11,pale)
		draw_arc(center,11,-PI/2,-PI/2+TAU*ratio,24,ink,3,true)
		draw_line(center+Vector2(0,-5),center+Vector2(0,2),ink,2)
		draw_circle(center+Vector2(0,6),1.5,ink)
		if _ranged:
			draw_dashed_line(Vector2(_facing*22,-32),Vector2(_facing*22,-32)+_aim*270,ink,2,10,true)
		else:
			draw_arc(Vector2(0,-27),69,-0.75 if _facing>0 else PI-0.75,0.75 if _facing>0 else PI+0.75,20,ink,2,true)
	if _runner != null and _runner.active():
		var direction: int = _runner.direction
		draw_colored_polygon(PackedVector2Array([Vector2(10*direction,-37),Vector2(72*direction,-63),Vector2(87*direction,-23),Vector2(28*direction,-9)]),Color(0.87,0.84,0.76,0.78))
