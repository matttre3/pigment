class_name PlanarEnemyVisual
extends EnemyVisual

func _draw() -> void:
	if _health <= 0:
		super._draw()
		return
	var ink := Color("#3d3c36")
	var pale := Color("#e8e4d8")
	var radius: float = 34.0 if form == Form.CUSTODIAN else 24.0
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(0.13,0.12,0.10,0.26))
	draw_set_transform(Vector2.ZERO)
	if _winding_up:
		var ratio: float = clampf(1.0 - _remaining / maxf(_windup,0.01),0.0,1.0)
		var aim: Vector2 = _aim if not _aim.is_zero_approx() else Vector2(_facing,0)
		var reach: float = _reach + 34.0
		var width: float = 64.0 if form != Form.CUSTODIAN else 90.0
		if form == Form.RANGED:
			width = 17.0
			reach += 30.0
		elif _charge_attack:
			reach += 140.0
		draw_set_transform(aim * reach * 0.5, aim.angle())
		draw_rect(Rect2(-reach*0.5, -width*0.5, reach, width), Color(0.36,0.31,0.25,0.2 + ratio * 0.32))
		draw_rect(Rect2(-reach*0.5, -width*0.5, reach, width), ink, false, 2)
		draw_line(Vector2(-reach*0.5,0), Vector2(-reach*0.5+reach*ratio,0), pale, 3)
		draw_set_transform(Vector2.ZERO)
	if _runner != null and _runner.active():
		var a: AttackDefinition = _runner.attack
		var direction: Vector2 = _runner.direction_vector
		draw_set_transform(direction * a.hitbox_offset.x,direction.angle())
		draw_rect(Rect2(-a.hitbox_size*0.5,a.hitbox_size),Color(pale,0.82))
		draw_rect(Rect2(-a.hitbox_size*0.5,a.hitbox_size),ink,false,2)
		draw_set_transform(Vector2.ZERO)
	var stride: float = sin(_time*13.0)*5 if _walking else 0
	var color: Color = pale if _flash > 0 else ink
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_facing,0.9 if _recovering else 1.0))
	match form:
		Form.MELEE: _draw_melee(color,pale,stride)
		Form.RANGED: _draw_ranged(color,pale)
		Form.CHARGER: _draw_charger(color,pale,stride)
		Form.CUSTODIAN: _draw_custodian(color,pale,stride)
	draw_set_transform(Vector2.ZERO)
	if _health < _maximum:
		var bar_y: float = -104.0 if form == Form.CUSTODIAN else -70.0
		for i: int in range(_maximum):
			draw_rect(Rect2(-_maximum*5+i*10,bar_y,7,3),ink if i < _health else Color("#aea99d"))
	if _winding_up:
		_draw_telegraph(clampf(1.0-_remaining/maxf(_windup,0.01),0.0,1.0),ink,pale)
