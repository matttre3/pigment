extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-13,0), Vector2(0,-6), Vector2(11,0), Vector2(0,6)]), Color("#292824"))
	draw_line(Vector2(-19,0),Vector2(-2,0),Color("#eeeadf"),2,true)
	draw_circle(Vector2(0,0),3,Color("#d7d2c4"))
