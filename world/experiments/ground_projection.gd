class_name GroundProjection
extends RefCounted
## Projects an unmodified physics plane into a fitted, orthographic 2D view.

static func corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])

static func fit(bounds: Rect2, area: Rect2, yaw_degrees: float, vertical_ratio: float, maximum_zoom: float) -> Transform2D:
	var angle: float = deg_to_rad(yaw_degrees)
	var ratio: float = maxf(vertical_ratio, 0.1)
	var basis := Transform2D(Vector2(cos(angle), sin(angle) * ratio), Vector2(-sin(angle), cos(angle) * ratio), Vector2.ZERO)
	var projected: PackedVector2Array = basis * corners(bounds)
	var extent := Rect2(projected[0], Vector2.ZERO)
	for point: Vector2 in projected:
		extent = extent.expand(point)
	var zoom: float = minf(maximum_zoom, minf(area.size.x / maxf(extent.size.x, 1.0), area.size.y / maxf(extent.size.y, 1.0)))
	basis.x *= zoom
	basis.y *= zoom
	basis.origin = area.get_center() - basis.basis_xform(bounds.get_center())
	return basis
