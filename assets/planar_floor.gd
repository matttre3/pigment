@tool
extends Node2D
## Ink-and-ivory floor plane. Grid spaces correspond to map footprints, not tiles generated at runtime.

@export var footprint: Array[Vector2i] = [Vector2i.ZERO]:
	set(value):
		footprint = value
		queue_redraw()
@export var compact_size: Vector2i = Vector2i.ZERO:
	set(value):
		compact_size = value
		queue_redraw()
@export_enum("Archive","Village","Refuge","Custodian","Sandbox") var style: int = 0:
	set(value):
		style = value
		queue_redraw()

func _draw() -> void:
	var cell_size := Vector2(compact_size if compact_size != Vector2i.ZERO else ExpeditionRoomDefinition.CELL_SIZE)
	var base: Color = Color("#d0cbbd")
	if style == 1 or style == 2:
		base = Color("#e0d9c9")
	elif style == 3:
		base = Color("#beb8a9")
	var rng := RandomNumberGenerator.new()
	rng.seed = 713 + style * 17 + footprint.size()
	for cell: Vector2i in footprint:
		var origin := Vector2(cell) * cell_size
		var cell_rect := Rect2(origin, cell_size)
		draw_rect(cell_rect, base)
		for y: int in range(0, int(cell_size.y), 64):
			draw_line(origin + Vector2(0,y), origin + Vector2(cell_size.x,y), base.darkened(0.13),1)
			var offset: float = 0.0 if (y/64)%2 == 0 else 48.0
			for x: int in range(0,int(cell_size.x),96):
				var seam: float = x + offset
				if seam < cell_size.x:
					draw_line(origin+Vector2(seam,y),origin+Vector2(seam,minf(y+64,cell_size.y)),base.darkened(0.13),1)
		for i: int in range(95):
			var mark := origin + Vector2(rng.randf_range(3,cell_size.x-3),rng.randf_range(3,cell_size.y-3))
			draw_line(mark,mark+Vector2(rng.randf_range(2,13),rng.randf_range(-4,1)),Color(0.3,0.28,0.24,0.14),1)
		if style == 3:
			var center: Vector2 = cell_rect.get_center()
			draw_arc(center,190,0,TAU,64,base.darkened(0.12),3,true)
			draw_arc(center,165,0,TAU,64,base.darkened(0.10),1.5,true)
		if style == 1:
			draw_rect(cell_rect.grow(-54),base.darkened(0.1),false,2)
