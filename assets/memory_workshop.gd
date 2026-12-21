class_name MemoryWorkshop
extends Node2D
## Selective narrative restoration. Geometry stays independent of collisions.

var restored: bool = false:
	set(value):
		restored = value
		queue_redraw()

func _draw() -> void:
	var ink := Color("#6a665b")
	var body := Color("#9e9a8d")
	var light := Color("#c4c0b3")
	var warmth := Color("#b94438") if restored else Color("#8b877a")
	draw_rect(Rect2(-78,-132,156,132),body)
	draw_colored_polygon(PackedVector2Array([Vector2(-91,-132),Vector2(-58,-172),Vector2(58,-172),Vector2(91,-132)]),ink)
	draw_rect(Rect2(-44,-100,88,22),ink)
	draw_rect(Rect2(-34,-83,68,83),Color("#535149"))
	draw_rect(Rect2(-63,-117,20,24),warmth)
	draw_rect(Rect2(43,-117,20,24),warmth)
	draw_line(Vector2(-53,-117),Vector2(-53,-93),light,2)
	draw_line(Vector2(53,-117),Vector2(53,-93),light,2)
	draw_rect(Rect2(-83,-4,166,4),ink)
	if restored:
		draw_line(Vector2(-62,-60),Vector2(-62,-23),warmth,3)
		draw_arc(Vector2(-62,-22),9,PI,TAU,16,warmth,2,true)
		draw_circle(Vector2(-62,-22),3,warmth)
