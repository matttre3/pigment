extends InteractionVisual

func _draw() -> void:
	if kind == 1:
		# A portal on the plane, with a luminous threshold and a short upright frame.
		var ink := Color("#34332e")
		var ivory := Color("#e8e4d8")
		draw_set_transform(Vector2.ZERO,0,Vector2(1.0,0.55))
		draw_circle(Vector2.ZERO,43,Color(0.2,0.18,0.15,0.24))
		draw_arc(Vector2.ZERO,38,0,TAU,36,ink,3,true)
		draw_arc(Vector2.ZERO,30,0,TAU,36,ivory,2,true)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(-28,-83,56,60),ink)
		draw_circle(Vector2(0,-83),28,ink)
		draw_rect(Rect2(-20,-82,40,59),Color("#888477"))
		draw_circle(Vector2(0,-83),20,Color("#888477"))
		if locked:
			draw_rect(Rect2(-20,-83,40,60),ink)
			draw_line(Vector2(-17,-78),Vector2(17,-32),Color("#aaa393"),4)
			draw_line(Vector2(17,-78),Vector2(-17,-32),Color("#aaa393"),4)
			return
		for i: int in range(5):
			var x: float = sin(_time*2+i*1.6)*11
			draw_line(Vector2(x,-95+i*15),Vector2(x+4,-82+i*15),ivory,1.3,true)
		return
	draw_set_transform(Vector2(0,3),0,Vector2(1.0,0.45))
	draw_circle(Vector2.ZERO,22,Color(0.13,0.12,0.1,0.22))
	draw_set_transform(Vector2.ZERO)
	super._draw()
