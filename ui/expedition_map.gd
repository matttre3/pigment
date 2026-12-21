class_name ExpeditionMap
extends Control
## Shows visited footprints and marked doors leading to undiscovered spaces.

var journey: ExpeditionState

func present(expedition: ExpeditionState) -> void:
	journey = expedition
	visible = journey != null and journey.graph.spatial
	queue_redraw()

func _draw() -> void:
	if journey == null or not journey.graph.spatial:
		return
	var graph: ExpeditionGraph = journey.graph
	var ink := Color("#27251f")
	var paper := Color("#ded7c6")
	var dim := Color("#847d6e")
	draw_rect(Rect2(Vector2.ZERO,size),Color(ink,0.88))
	draw_rect(Rect2(Vector2.ZERO,size),Color(paper,0.65),false,1)
	var font: Font = ThemeDB.fallback_font
	draw_string(font,Vector2(12,21),"MAPPA  ·  M",HORIZONTAL_ALIGNMENT_LEFT,-1,13,paper)
	var minimum := Vector2i(99999,99999)
	var maximum := Vector2i(-99999,-99999)
	for id: int in journey.visited_ids:
		var room: ExpeditionGraph.Room = graph.rooms[id]
		for local_cell: Vector2i in room.definition.footprint:
			var cell: Vector2i = room.origin + local_cell
			minimum = minimum.min(cell)
			maximum = maximum.max(cell)
		for index: int in range(room.next_ids.size()):
			if room.next_ids[index] < 0:
				continue
			var socket: Vector3i = room.definition.connectors[index]
			var neighbor_cell: Vector2i = room.origin + Vector2i(socket.x,socket.y) + ExpeditionRoomDefinition.DIRECTIONS[socket.z]
			minimum = minimum.min(neighbor_cell)
			maximum = maximum.max(neighbor_cell)
	var extent := Vector2(maximum-minimum+Vector2i.ONE)
	var view := Vector2(size.x-22,size.y-52)
	var cell_size: float = minf(26.0,minf(view.x/extent.x,view.y/extent.y))
	var origin: Vector2 = Vector2(11,30) + (view-extent*cell_size)*0.5
	for id: int in journey.visited_ids:
		var room: ExpeditionGraph.Room = graph.rooms[id]
		var current: bool = id == journey.current_id
		var fill: Color = paper if current else dim
		for local_cell: Vector2i in room.definition.footprint:
			var cell: Vector2 = Vector2(room.origin+local_cell-minimum)
			draw_rect(Rect2(origin+cell*cell_size,Vector2.ONE*cell_size).grow(-1),fill)
		for index: int in range(room.next_ids.size()):
			var neighbor: int = room.next_ids[index]
			if neighbor < 0:
				continue
			var socket: Vector3i = room.definition.connectors[index]
			var direction := Vector2(ExpeditionRoomDefinition.DIRECTIONS[socket.z])
			var center: Vector2 = origin+(Vector2(room.origin+Vector2i(socket.x,socket.y)-minimum)+Vector2(0.5,0.5))*cell_size
			var endpoint: Vector2 = center+direction*cell_size*0.68
			draw_line(center,endpoint,paper,2)
			if not journey.visited_ids.has(neighbor):
				draw_circle(endpoint,2.4,paper)
		var center: Vector2 = origin+(Vector2(room.origin+room.definition.footprint[0]-minimum)+Vector2(0.5,0.5))*cell_size
		if current:
			draw_circle(center,cell_size*0.22,ink)
		elif room.definition.kind == ExpeditionRoomDefinition.Kind.REFUGE:
			draw_string(font,center-Vector2(4,-4),"R",HORIZONTAL_ALIGNMENT_LEFT,-1,12,paper)
		elif room.definition.kind == ExpeditionRoomDefinition.Kind.BOSS:
			draw_string(font,center-Vector2(4,-4),"C",HORIZONTAL_ALIGNMENT_LEFT,-1,12,paper)
	draw_string(font,Vector2(12,size.y-9),"%d esplorate" % journey.visited_ids.size(),HORIZONTAL_ALIGNMENT_LEFT,-1,12,paper)
