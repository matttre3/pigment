class_name InteractionVisual
extends Node2D

var kind: int = 0
var resonant: bool = false
var _time: float

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var ink := Color("#34332e")
	var ivory := Color("#e8e4d8")
	var grey := Color("#888477")
	match kind:
		0:
			# The flower is the only saturated detail in the scene.
			draw_circle(Vector2(0,-37),11,grey)
			draw_arc(Vector2(-1,-39),12,PI,TAU,16,ink,4,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-28),Vector2(-16,-3),Vector2(15,-3),Vector2(7,-28)]),ink)
			draw_line(Vector2(-5,-4),Vector2(-5,0),grey,5)
			draw_line(Vector2(7,-4),Vector2(7,0),grey,5)
			draw_line(Vector2(5,-23),Vector2(19,-25),grey,4)
			draw_line(Vector2(19,-12),Vector2(23,-42),ink,2)
			draw_line(Vector2(21,-26),Vector2(30,-29),ink,2)
			for i: int in range(5):
				var angle: float = i * TAU / 5.0
				draw_circle(Vector2(23,-43)+Vector2.from_angle(angle)*5,4.6,Color("#d52336"))
			draw_circle(Vector2(23,-43),3.0,Color("#8d1323"))
		1:
			draw_rect(Rect2(-44,-104,88,104),grey)
			draw_circle(Vector2(0,-104),44,grey)
			draw_rect(Rect2(-33,-105,66,105),ink)
			draw_circle(Vector2(0,-105),33,ink)
			draw_rect(Rect2(-25,-101,50,101),Color("#77756d"))
			draw_circle(Vector2(0,-102),25,Color("#77756d"))
			for i: int in range(6):
				var offset: float = sin(_time*2.2+i*1.7)*12
				draw_line(Vector2(offset,-133+i*18),Vector2(offset+sin(_time+i)*8,-114+i*18),ivory,1.3,true)
			draw_line(Vector2(-44,-2),Vector2(44,-2),ivory,3)
		2:
			draw_circle(Vector2(0,-55),12,grey)
			draw_colored_polygon(PackedVector2Array([Vector2(-10,-49),Vector2(-24,0),Vector2(19,0),Vector2(11,-49)]),ink)
			draw_rect(Rect2(-17,-31,29,17),ivory)
			draw_line(Vector2(-2,-30),Vector2(-2,-17),grey,2)
		3:
			draw_rect(Rect2(-3,-48,6,48),ink)
			draw_rect(Rect2(-25,-57,50,26),grey)
			draw_line(Vector2(-17,-50),Vector2(18,-50),ink,2)
			draw_line(Vector2(-17,-41),Vector2(10,-41),ink,2)

		4:
			draw_rect(Rect2(-35,-29,70,7),ink)
			draw_rect(Rect2(-30,-22,8,22),grey)
			draw_rect(Rect2(22,-22,8,22),grey)
			draw_colored_polygon(PackedVector2Array([Vector2(-16,-29),Vector2(-12,-54),Vector2(12,-54),Vector2(16,-29)]),ivory)
			draw_arc(Vector2(0,-54),12,PI,TAU,16,ink,3)
		5:
			draw_rect(Rect2(-28,-20,56,20),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-72),Vector2(15,-49),Vector2(0,-26),Vector2(-15,-49)]),PigmentCatalog.AZURE_COLOR if resonant else grey)
			draw_circle(Vector2(0,-49),4,ivory)
