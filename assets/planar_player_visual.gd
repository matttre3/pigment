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
			var progress: float = clampf((_attack.elapsed-a.startup)/a.active,0.0,1.0)
			var swing: float = lerpf(-0.75,0.75,progress) if a.swing_to_degrees > a.swing_from_degrees else lerpf(0.75,-0.75,progress)
			var left: float = clampf(swing-0.36,-0.78,0.78)
			var right: float = clampf(swing+0.36,-0.78,0.78)
			draw_arc(Vector2.ZERO, extent * 0.83, forward.angle()+left, forward.angle()+right, 18, _pigment_color(IVORY), 8, true)
			draw_arc(Vector2.ZERO, extent * 0.83, forward.angle()+left, forward.angle()+right, 18, INK, 1.5, true)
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
	var blade_aim: Vector2 = _aim_on_plane
	if _attack != null and _attack.busy():
		var a: AttackDefinition = _attack.attack
		var starting: float = clampf(deg_to_rad(a.swing_from_degrees),-1.3,1.3)
		var ending: float = clampf(deg_to_rad(a.swing_to_degrees),-1.3,1.3)
		var swing: float
		if _attack.elapsed < a.startup:
			swing = lerpf(0.0,starting,_attack.elapsed/a.startup)
		elif _attack.active():
			swing = lerpf(starting,ending,clampf((_attack.elapsed-a.startup)/a.active,0,1))
		else:
			swing = lerpf(ending,0.0,clampf((_attack.elapsed-a.startup-a.active)/a.recovery,0,1))
		blade_aim = _aim_on_plane.rotated(swing)
	var tip: Vector2 = hand + blade_aim * (43 if _weapon != null and _weapon.form == WeaponDefinition.Form.SCYTHE else 31)
	if _weapon != null and _weapon.form == WeaponDefinition.Form.SCYTHE:
		draw_line(hand,tip,INK,4,true)
		draw_arc(tip,14,blade_aim.angle()-1.6,blade_aim.angle()+1.3,18,_pigment_color(IVORY),4,true)
	else:
		draw_line(hand,tip,INK,6,true)
		draw_line(hand,tip,_pigment_color(IVORY),3,true)
	draw_line(_aim_on_plane * 17, _aim_on_plane * 26, _pigment_color(INK), 3, true)
