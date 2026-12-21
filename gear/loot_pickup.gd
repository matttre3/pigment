class_name LootPickup
extends CharacterBody2D

signal collected(drop: LootDropData)
var drop: LootDropData
var planar: bool = false
var _claimed: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.0 if planar else 4.0
	if planar:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	z_index = 0 if planar else 3
	var body_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(16, 16)
	body_shape.shape = rectangle
	add_child(body_shape)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 8
	area.monitorable = false
	var pickup_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 23.0
	pickup_shape.shape = circle
	area.add_child(pickup_shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if planar:
		return
	velocity.y = minf(720.0, velocity.y + 1450.0 * delta)
	move_and_slide()
	if position.y > 1050.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if _claimed or not body is PigmentPlayer:
		return
	_claimed = true
	collected.emit(drop)
	queue_free()

func _draw() -> void:
	var ink := Color("#34322d")
	var ivory := Color("#f5f0df")
	var diamond := PackedVector2Array([Vector2(0,-12), Vector2(12,0), Vector2(0,12), Vector2(-12,0)])
	draw_colored_polygon(diamond, ivory)
	var outline: PackedVector2Array = diamond.duplicate()
	outline.append(diamond[0])
	draw_polyline(outline, ink, 2.0, true)
	if drop != null and drop.item != null:
		draw_line(Vector2(-4,5),Vector2(5,-5),ink,2.4,true)
		for i: int in range(int(drop.item.rarity)+1):
			draw_circle(Vector2(-6+i*6,-17),2.0,ink)
	else:
		draw_circle(Vector2.ZERO,3.0,ink)

	if drop != null:
		if drop.fragments.crimson > 0:
			draw_circle(Vector2(-9, 10), 4, PigmentCatalog.CRIMSON_COLOR)
		if drop.fragments.azure > 0:
			draw_circle(Vector2(9, 10), 4, PigmentCatalog.AZURE_COLOR)
