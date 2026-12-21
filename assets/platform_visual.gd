@tool
extends Node2D

@export var size: Vector2 = Vector2(200, 30):
	set(value):
		size = value
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	var body := Color("#403d36")
	var top := Color("#292722")
	draw_rect(rect, body)
	draw_rect(Rect2(rect.position, Vector2(size.x, minf(size.y, 7.0))),top)
	# A high-contrast uninterrupted outline indicates where the player can stand.
	draw_line(rect.position,rect.position+Vector2(size.x,0),Color("#eee9d9"),2)
	var blocks: int = mini(180, int(size.x / 38.0))
	for i: int in range(blocks):
		var x: float = rect.position.x + i*38 + 11
		var length: float = minf(size.y-8.0, 13.0 + float(posmod(i*17,23)))
		if length > 0:
			draw_line(Vector2(x, rect.position.y + 8),Vector2(x-8,rect.position.y+8+length),Color("#777165"),1)
			draw_line(Vector2(x+5, rect.position.y + 10),Vector2(x-4,rect.position.y+8+length),Color("#57534a"),1)
	if size.y >= 34:
		for i: int in range(mini(12,int(size.y/31.0))):
			var y: float = rect.position.y + 21.0 + i*31.0
			draw_line(Vector2(rect.position.x+1,y),Vector2(rect.end.x-1,y),Color("#4f4b43"),1.0)
			for j: int in range(blocks):
				var x: float = rect.position.x + j*38.0 + (19.0 if i%2==0 else 4.0)
				draw_line(Vector2(x,y),Vector2(x-2,minf(y+31,rect.end.y)),Color("#34312c"),1.0)
