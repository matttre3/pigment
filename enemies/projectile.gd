class_name InkProjectile
extends Area2D

@export var speed: float = 365.0
@export var lifetime: float = 2.7
var direction: Vector2 = Vector2.RIGHT
var planar: bool = false
var source: Node2D
var _remaining: float
var _spent: bool = false

func _ready() -> void:
	_remaining = lifetime
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta

func _on_area_entered(area: Area2D) -> void:
	if _spent:
		return
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox == null:
		return
	_spent = true
	var impulse: Vector2 = direction * 295.0 if planar else Vector2(direction.x * 295.0, -180)
	hurtbox.receive(HitData.new(1, impulse, 0.055, source if is_instance_valid(source) else null))
	queue_free()

func _on_body_entered(_body: Node2D) -> void:
	_spent = true
	queue_free()
