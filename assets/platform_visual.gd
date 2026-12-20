@tool
extends Node2D

@export var size: Vector2 = Vector2(200, 30):
	set(value):
		size = value
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	draw_rect(rect, Color("#4c4a43"))
	draw_rect(Rect2(rect.position, Vector2(size.x, minf(size.y, 7.0))),Color("#262520"))
	draw_line(rect.position,rect.position+Vector2(size.x,0),Color("#ede9da"),2)
	var blocks: int = mini(180, int(size.x / 34))
	for i: int in range(blocks):
		var x: float = rect.position.x + i*34 + 11
		var length: float = minf(size.y-8.0, 13.0 + float(posmod(i*17,23)))
		if length > 0:
			draw_line(Vector2(x, rect.position.y + 8),Vector2(x-8,rect.position.y+8+length),Color("#666359"),1)
