class_name AdventureProjectionView
extends IsometricView
## Adventure-specific framing and interaction presentation. Compact chambers remain fixed.

@export_range(0.5, 1.1) var travel_zoom: float = 0.84

func refresh_projection() -> void:
	if not is_instance_valid(room) or not is_instance_valid(player):
		return
	if room.chamber:
		super.refresh_projection()
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	var area := Rect2(Vector2(40, 135), viewport_size - Vector2(80, 190))
	projection = GroundProjection.fit(_bounds, area, yaw_degrees, vertical_ratio, maximum_zoom)
	var multiplier: float = maxf(1.0, travel_zoom / zoom_factor())
	projection.x *= multiplier
	projection.y *= multiplier
	projection.origin = Vector2.ZERO
	var points: PackedVector2Array = projection * GroundProjection.corners(_bounds)
	var extents := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		extents = extents.expand(point)
	var center: Vector2 = projection * player.global_position
	var half: Vector2 = area.size * 0.5
	center.x = clampf(center.x, extents.position.x + half.x, extents.end.x - half.x) if extents.size.x > area.size.x else extents.get_center().x
	center.y = clampf(center.y, extents.position.y + half.y, extents.end.y - half.y) if extents.size.y > area.size.y else extents.get_center().y
	projection.origin = area.get_center() - center + player.camera.offset
	player.screen_to_plane = projection.affine_inverse()
	queue_redraw()

func _gate_label(gate: InteractionPoint) -> String:
	return gate.route_label.text if gate.route_label.visible else gate.action_name

func _draw_gate(gate: InteractionPoint) -> void:
	if gate.kind == InteractionPoint.Kind.PORTAL:
		super._draw_gate(gate)
		return
	# Upright, localized silhouettes retain the identifying cues of the original interactions.
	_shadow(gate.global_position, 23.0)
	draw_set_transform(screen_point(gate.global_position), 0.0, Vector2.ONE * zoom_factor())
	match gate.kind:
		InteractionPoint.Kind.SECRET:
			var pulse: float = sin(_clock * 3.0) * 2.0
			# Broken archive fragments mark the optional alcove, without blocking navigation.
			for x: float in [-23.0, 10.0, 24.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(x-8,3),Vector2(x-4,-6),Vector2(x+8,-2),Vector2(x+5,6)]), STONE.darkened(0.18))
			draw_arc(Vector2.ZERO, 16, 0, TAU, 26, STONE, 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-29-pulse),Vector2(7,-20-pulse),Vector2(0,-11-pulse),Vector2(-7,-20-pulse)]), PAPER)
			draw_circle(Vector2(0,-20-pulse),3,INK)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			return
		InteractionPoint.Kind.CHILD:
			draw_circle(Vector2(0, -37), 11, STONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-28), Vector2(-16,-3), Vector2(15,-3), Vector2(7,-28)]), INK)
			draw_line(Vector2(8,-21), Vector2(23,-42), INK, 3.0, true)
			for i: int in range(5):
				draw_circle(Vector2(23,-43) + Vector2.from_angle(i * TAU / 5.0) * 5, 4.5, PigmentCatalog.CRIMSON_COLOR)
			if gate.visual.flower_blue:
				draw_circle(Vector2(32,-51), 4, PigmentCatalog.AZURE_COLOR)
			if gate.visual.flower_traces > 0:
				draw_circle(Vector2(15,-51), 4, Color("#b94438"))
			if gate.visual.flower_red:
				draw_circle(Vector2(27,-52),4,PigmentCatalog.CRIMSON_COLOR)
			if gate.visual.flower_violet:
				draw_circle(Vector2(32,-37),4,Color("#8542bf"))
		InteractionPoint.Kind.ARCHIVIST, InteractionPoint.Kind.ARTISAN:
			draw_circle(Vector2(0,-54), 11, STONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-10,-44),Vector2(-20,-24),Vector2(-22,0),Vector2(22,0),Vector2(17,-24),Vector2(10,-44)]), INK)
			draw_rect(Rect2(-13,-31,26,10), gate.visual.memory_restoration_color if gate.visual.resonant else STONE)
		InteractionPoint.Kind.CACHE:
			draw_rect(Rect2(-22,-25,44,25), INK)
			draw_rect(Rect2(-20,-31 if not gate.visual.resonant else -21,40,9), STONE)
			draw_rect(Rect2(-4,-21,8,7), PAPER)
		_:
			draw_rect(Rect2(-24,-15,48,15), INK)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-64),Vector2(16,-40),Vector2(0,-16),Vector2(-16,-40)]), PigmentCatalog.AZURE_COLOR if gate.kind == InteractionPoint.Kind.BLUE_ALTAR and gate.visual.resonant else (PigmentCatalog.CRIMSON_COLOR if gate.kind == InteractionPoint.Kind.RITUAL and gate.visual.resonant else STONE))
	var label_text: String = gate.action_name
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_rect(Rect2(-width * 0.5 - 4,-84,width + 8,22), PAPER)
	draw_string(font, Vector2(-width * 0.5,-68), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw() -> void:
	super._draw()
	if not is_instance_valid(room):
		return
	# Preserve authored tutorial and village text, in screen coordinates above its anchor.
	for node: Node in room.get_children():
		if not node is Node2D or not node.has_node("Heading") or not node.has_node("Description"):
			continue
		var point: Vector2 = screen_point(node.global_position) - Vector2(0, 10)
		var heading: Label = node.get_node("Heading")
		var description: Label = node.get_node("Description")
		var font: Font = ThemeDB.fallback_font
		var width: float = maxf(font.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x, font.get_string_size(description.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
		draw_rect(Rect2(point - Vector2(4,23), Vector2(width + 8,43)), Color(PAPER,0.9))
		draw_string(font, point - Vector2(0,6), heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
		draw_string(font, point + Vector2(0,13), description.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,INK)
