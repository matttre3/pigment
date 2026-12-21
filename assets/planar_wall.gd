@tool
extends Node2D
## The collision rectangle remains on the floor plane; the material rises above it.

@export var size: Vector2 = Vector2(100, 54):
	set(value):
		size = value
		queue_redraw()
@export var height: float = 45.0:
	set(value):
		height = value
		queue_redraw()

func _draw() -> void:
	var footprint := Rect2(-size * 0.5, size)
	var top := Rect2(footprint.position - Vector2(0,height),size)
	draw_rect(Rect2(footprint.position + Vector2(8,7), size),Color(0.15,0.14,0.12,0.19))
	draw_rect(Rect2(top.position,Vector2(size.x,size.y+height)),Color("#524d43"))
	draw_rect(top,Color("#8b8576"))
	draw_rect(top.grow(-2),Color("#aaa393"),false,2)
	draw_rect(Rect2(top.position.x,top.end.y,size.x,height),Color("#3e3a32"))
	draw_line(Vector2(top.position.x,top.end.y),Vector2(top.end.x,top.end.y),Color("#b8af9e"),2)
	for x: int in range(0,int(size.x),38):
		var p := Vector2(top.position.x+x,top.end.y)
		draw_line(p,p+Vector2(0,height),Color("#5c5649"),1.0)
