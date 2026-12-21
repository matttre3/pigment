class_name PlanarEnemyVisual
extends EnemyVisual
## Ground warnings follow the collision geometry and committed directions.

const WARNING := Color(0.39, 0.32, 0.22, 0.35)

func _draw() -> void:
	var enemy: MemoryEnemy = get_parent() as MemoryEnemy
	var ink := Color("#3d3c36")
	var pale := Color("#e8e4d8")
	if enemy.state == MemoryEnemy.State.DORMANT:
		draw_circle(Vector2.ZERO, 23.0, Color(ink, 0.25))
		draw_arc(Vector2.ZERO, 30.0 + sin(_time*4.0)*3.0, 0, TAU, 30, ink, 2.0, true)
		return
	if _health <= 0:
		super._draw()
		return
	var radius: float = 34.0 if form == Form.CUSTODIAN else 24.0
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius, Color(0.13,0.12,0.10,0.26))
	draw_set_transform(Vector2.ZERO)
	if enemy.state == MemoryEnemy.State.AWAKENING:
		var ratio: float = 1.0 - clampf(enemy._remaining / maxf(enemy.ambush_wake_time,0.01),0.0,1.0)
		draw_arc(Vector2.ZERO, 35.0 + ratio*22.0, -PI/2, -PI/2+TAU*ratio, 40, ink, 4.0, true)
	if _winding_up:
		_draw_planar_warning(enemy, ink, pale)
	if _runner != null and _runner.active():
		_draw_active(ink, pale)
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
		var ratio: float = clampf(1.0-_remaining/maxf(_windup,0.01),0.0,1.0)
		var center := Vector2(0,-118 if form == Form.CUSTODIAN else -83)
		draw_circle(center,10,pale)
		draw_arc(center,10,-PI/2,-PI/2+TAU*ratio,24,ink,3,true)

func _draw_planar_warning(enemy: MemoryEnemy, ink: Color, pale: Color) -> void:
	var ratio: float = clampf(1.0 - _remaining / maxf(_windup,0.01),0.0,1.0)
	var warning := Color(WARNING, 0.17 + ratio*0.36)
	var aim: Vector2 = _aim if not _aim.is_zero_approx() else Vector2(_facing,0)
	if enemy.kind == MemoryEnemy.Kind.RANGED:
		for angle: float in enemy.shot_angles:
			var direction: Vector2 = aim.rotated(angle)
			var extent: float = enemy.ranged_range + 145.0
			draw_set_transform(direction*extent*0.5,direction.angle())
			draw_rect(Rect2(-extent*0.5,-10,extent,20),warning)
			draw_rect(Rect2(-extent*0.5,-10,extent,20),ink,false,1)
			draw_line(Vector2(-extent*0.5,0),Vector2(-extent*0.5+extent*ratio,0),pale,2)
			draw_set_transform(Vector2.ZERO)
		return
	var attack: AttackDefinition = enemy.melee_definition
	if attack == null:
		return
	if attack.radial_radius > 0.0:
		draw_circle(Vector2.ZERO,attack.radial_radius,warning)
		draw_arc(Vector2.ZERO,attack.radial_radius,0,TAU,64,ink,2,true)
		draw_arc(Vector2.ZERO,attack.radial_radius,-PI/2,-PI/2+TAU*ratio,64,pale,5,true)
		return
	var travel: float = (enemy.charge_speed if enemy.kind == MemoryEnemy.Kind.CHARGER else enemy.planar_lunge_speed) * attack.active
	var extent: float = attack.hitbox_size.x + travel
	var center: float = attack.hitbox_offset.x + travel*0.5
	draw_set_transform(aim*center,aim.angle())
	draw_rect(Rect2(-extent*0.5, -attack.hitbox_size.y*0.5, extent, attack.hitbox_size.y),warning)
	draw_rect(Rect2(-extent*0.5, -attack.hitbox_size.y*0.5, extent, attack.hitbox_size.y),ink,false,2)
	draw_line(Vector2(-extent*0.5,0),Vector2(-extent*0.5+extent*ratio,0),pale,3)
	draw_set_transform(Vector2.ZERO)

func _draw_active(ink: Color, pale: Color) -> void:
	var attack: AttackDefinition = _runner.attack
	if attack.radial_radius > 0.0:
		draw_circle(Vector2.ZERO,attack.radial_radius,Color(pale,0.65))
		draw_arc(Vector2.ZERO,attack.radial_radius,0,TAU,64,ink,5,true)
		return
	var direction: Vector2 = _runner.direction_vector
	draw_set_transform(direction*attack.hitbox_offset.x,direction.angle())
	draw_rect(Rect2(-attack.hitbox_size*0.5,attack.hitbox_size),Color(pale,0.82))
	draw_rect(Rect2(-attack.hitbox_size*0.5,attack.hitbox_size),ink,false,2)
	draw_set_transform(Vector2.ZERO)
