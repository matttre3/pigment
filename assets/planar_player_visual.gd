class_name PlanarPlayerVisual
extends PlayerVisual
## Upright ink silhouette projected above a ground-plane shadow.

var _aim_on_plane: Vector2 = Vector2.DOWN

func present_on_plane(delta: float, aim: Vector2, velocity: Vector2, dash: bool, attack: AttackRunner, weapon: WeaponDefinition, invincible: float, dead: bool) -> void:
	_aim_on_plane = aim
	var moving: int = 1 if aim.x >= 0.0 else -1
	present(delta, moving, velocity, true, dash, false, attack, weapon, invincible, dead)
	_stride_phase += delta * absf(velocity.y) * 0.064

func _draw() -> void:
	if _dead or _ritual_age >= 0.0:
		super._draw()
		return
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 23, Color(0.13,0.12,0.10,0.28))
	draw_set_transform(Vector2.ZERO)
	if _dash:
		var trail: Vector2 = -_velocity.normalized()
		for i: int in range(3, 0, -1):
			draw_set_transform(trail * i * 22, 0.0, Vector2(_facing * 1.12, 0.82))
			_draw_silhouette(Color(_pigment_color(INK), 0.25 / i), Color.TRANSPARENT, 0.0, 0.6, true)
		draw_set_transform(Vector2.ZERO)
	if _attack != null and _attack.busy():
		var a: AttackDefinition = _attack.attack
		var forward: Vector2 = _attack.direction_vector
		var center: Vector2 = forward * a.hitbox_offset.x
		var size: Vector2 = a.hitbox_size
		draw_set_transform(center, forward.angle())
		draw_rect(Rect2(-size * 0.5, size), Color(_pigment_color(IVORY), 0.38 if _attack.active() else 0.15))
		draw_rect(Rect2(-size * 0.5, size), Color(INK, 0.52), false, 1)
		draw_set_transform(Vector2.ZERO)
		if _attack.active():
			var extent: float = a.hitbox_offset.x + a.hitbox_size.x * 0.5
			draw_arc(Vector2.ZERO, extent * 0.8, forward.angle() - 0.7, forward.angle() + 0.7, 24, _pigment_color(IVORY), 8, true)
			draw_arc(Vector2.ZERO, extent * 0.8, forward.angle() - 0.7, forward.angle() + 0.7, 24, INK, 1.5, true)
	var moving: bool = _velocity.length() > 25
	var stride: float = sin(_stride_phase) * 9.0 if moving else 0.0
	var bob: float = absf(stride) * 0.18 if moving else sin(_clock * 2.5) * 0.7
	var flash: bool = _invincible > 0.0 and int(_clock * 24.0) % 2 == 0
	var body: Color = IVORY if flash else INK
	draw_set_transform(Vector2(0, -bob), 0.08 * _aim_on_plane.x if _dash else 0.0, Vector2(_facing, 0.88 if _dash else 1.0))
	_draw_silhouette(body, RIM, stride, _velocity.length() / 310.0, _dash)
	# A face turned away loses the bright inset, making north distinct from south.
	if _aim_on_plane.y < -0.5:
		draw_colored_polygon(PackedVector2Array([Vector2(-13,-49),Vector2(-3,-59),Vector2(12,-49),Vector2(13,-37),Vector2(-10,-34)]),body)
		draw_line(Vector2(-10,-47),Vector2(0,-54),RIM,1.3)
	draw_set_transform(Vector2.ZERO)
	var hand: Vector2 = Vector2(_aim_on_plane.x * 11, -25 + _aim_on_plane.y * 6)
	var tip: Vector2 = hand + _aim_on_plane * (43 if _weapon != null and _weapon.form == WeaponDefinition.Form.SCYTHE else 31)
	if _weapon != null and _weapon.form == WeaponDefinition.Form.SCYTHE:
		draw_line(hand,tip,INK,4,true)
		draw_arc(tip,14,_aim_on_plane.angle()-1.6,_aim_on_plane.angle()+1.3,18,_pigment_color(IVORY),4,true)
	else:
		draw_line(hand,tip,INK,6,true)
		draw_line(hand,tip,_pigment_color(IVORY),3,true)
	draw_line(_aim_on_plane * 17, _aim_on_plane * 26, _pigment_color(INK), 3, true)
