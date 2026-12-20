@tool
extends Node2D

@export_enum("Archive","Village","Arena","Sandbox") var style: int = 0:
	set(value):
		style = value
		queue_redraw()
@export var region: Rect2 = Rect2(0,-400,3000,1200):
	set(value):
		region = value
		queue_redraw()
@export var ground_y: float = 560.0:
	set(value):
		ground_y = value
		queue_redraw()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713 + style * 17
	var paper := Color("#c4c0b3") if style == 0 or style == 2 else Color("#ddd9cd")
	draw_rect(region.grow(900),paper)
	for i: int in range(int(region.size.x/180.0)+3):
		var x: float = region.position.x + i*180
		var height: float = rng.randf_range(250,520)
		if style == 1:
			var base: float = ground_y - 50
			var w: float = rng.randf_range(100,160)
			draw_colored_polygon(PackedVector2Array([Vector2(x,base),Vector2(x,base-height*0.52),Vector2(x+w*0.53,base-height*0.76),Vector2(x+w,base-height*0.52),Vector2(x+w,base)]),Color("#b5b1a5"))
			draw_rect(Rect2(x+20,base-height*0.40,26,height*0.20),Color("#9a978b"))
			draw_rect(Rect2(x+w*0.60,base-height*0.40,22,height*0.20),Color("#9a978b"))
			draw_rect(Rect2(x+w*0.42,base-72,27,72),Color("#8f8b80"))
		else:
			var base: float = ground_y - 10
			draw_rect(Rect2(x,base-height-120,24,height+120),Color("#a6a296"))
			draw_rect(Rect2(x-12,base-42,48,42),Color("#989589"))
			draw_arc(Vector2(x+92,base-height),88,PI,TAU,32,Color("#a19d91"),12,true)
			draw_line(Vector2(x+4,base-height),Vector2(x+4,base),Color("#b9b5a8"),8)
			if i % 2 == 0 and style != 3:
				_urn(Vector2(x+87,base-4), Color("#aaa69a"))
				_urn(Vector2(x+123,base-4), Color("#a49f92"))
	for i: int in range(160):
		var point := Vector2(rng.randf_range(region.position.x,region.end.x),rng.randf_range(region.position.y,ground_y))
		draw_line(point,point+Vector2(rng.randf_range(4,17),-3),Color(0.35,0.33,0.28,0.08),1)
	draw_rect(Rect2(region.position.x,ground_y,region.size.x,900),Color("#aba69a"))
	if style == 1:
		for i: int in range(9):
			var x: float = i*245.0 + 105.0
			draw_line(Vector2(x,ground_y),Vector2(x+4,ground_y-73),Color("#9a9689"),5)
			draw_line(Vector2(x+4,ground_y-16),Vector2(x-11,ground_y-30),Color("#a4a093"),3)

func _urn(at: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(-19,0),at+Vector2(-22,-29),at+Vector2(-12,-44),at+Vector2(-15,-49),at+Vector2(15,-49),at+Vector2(12,-44),at+Vector2(22,-29),at+Vector2(19,0)]),color)
	draw_line(at+Vector2(-15,-49),at+Vector2(15,-49),Color("#827f75"),3)
