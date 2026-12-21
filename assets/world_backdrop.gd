@tool
extends Node2D
## Hand-authored room geometry remains independent from these ink-print decorations.

@export_enum("Archive","Village","Arena","Sandbox","Custodian","Refuge") var style: int = 0:
	set(value):
		style = value
		queue_redraw()
@export var region: Rect2 = Rect2(0,-400,3000,1200):
	set(value):
		region = value
		queue_redraw()
@export var ground_y: float = 560.0:
	set(value):
		ground_y = value
		queue_redraw()

const PAPER := Color("#d6d1c3")
const PALE := Color("#c4bfb1")
const FAR := Color("#b5b0a2")
const STONE := Color("#a49f91")
const SEAM := Color("#918c80")

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 713 + style * 17 + int(region.size.x)
	var paper: Color = PAPER
	if style == 1 or style == 5:
		paper = Color("#e1ddcf")
	elif style == 4:
		paper = Color("#c6c0b2")
	draw_rect(region.grow(900), paper)
	_draw_depth(rng, paper)
	match style:
		1:
			_draw_village(rng)
		4:
			_draw_custodian_apse()
			_draw_archives(rng, paper, true)
		5:
			_draw_refuge(rng)
		3:
			_draw_sandbox(rng)
		_:
			_draw_archives(rng, paper, false)
	_draw_paper(rng)
	# Behind the collision surfaces, pits remain distinctly lighter than solid masonry.
	draw_rect(Rect2(region.position.x - 20, ground_y, region.size.x + 40, 900), Color("#aaa497"))
	for i: int in range(int(region.size.x / 44.0) + 1):
		var x: float = region.position.x + i * 44.0
		draw_line(Vector2(x, ground_y+10),Vector2(x-8, ground_y+62),Color(0.28,0.27,0.24,0.10),1)

func _draw_depth(rng: RandomNumberGenerator, paper: Color) -> void:
	var base: float = ground_y - 40.0
	var far_ink: Color = paper.darkened(0.08)
	for i: int in range(int(region.size.x / 240.0)+4):
		var x: float = region.position.x + i * 240.0 - 120
		var height: float = rng.randf_range(250,500)
		var points := PackedVector2Array([
			Vector2(x,base), Vector2(x,base-height*0.68),Vector2(x+42,base-height*0.68),
			Vector2(x+42,base-height),Vector2(x+141,base-height),Vector2(x+141,base-height*0.42),
			Vector2(x+223,base-height*0.42),Vector2(x+223,base)
		])
		draw_colored_polygon(points,far_ink)
	draw_rect(Rect2(region.position.x-70, base-45, region.size.x+140, 50),Color(paper,0.50))

func _draw_archives(rng: RandomNumberGenerator, paper: Color, apse: bool) -> void:
	var base: float = ground_y - 14.0
	var bay: float = 245.0
	for i: int in range(int(region.size.x / bay) + 2):
		var x: float = region.position.x + i * bay
		var height: float = rng.randf_range(295.0,430.0)
		var arch_top: float = base - height
		var floor: float = base
		# Tall niches and the suggestions of shelves sit behind the playable plane.
		var left: float = x + 34
		var right: float = x + bay - 27
		var middle: float = (left+right)*0.5
		draw_colored_polygon(PackedVector2Array([
			Vector2(left,floor),Vector2(left,arch_top+90),Vector2(left+22,arch_top+40),
			Vector2(middle,arch_top),Vector2(right-22,arch_top+40),Vector2(right,arch_top+90),Vector2(right,floor)
		]),paper.darkened(0.12))
		for row: int in range(3):
			var shelf_y: float = floor - 60.0 - row * 74.0
			draw_rect(Rect2(left+13,shelf_y,right-left-26,5),Color(STONE,0.65))
			for j: int in range(5):
				var bottle_x: float = left + 22 + j*25.0
				var book_height: float = rng.randf_range(12,30)
				draw_rect(Rect2(bottle_x,shelf_y-book_height,11+rng.randf_range(0,4),book_height),Color(FAR,0.76))
		var arch := PackedVector2Array([
			Vector2(left,floor),Vector2(left,arch_top+90),Vector2(left+22,arch_top+40),
			Vector2(middle,arch_top),Vector2(right-22,arch_top+40),Vector2(right,arch_top+90),Vector2(right,floor)
		])
		draw_polyline(arch, Color(STONE,0.83), 10.0, true)
		draw_polyline(arch, Color(PALE,0.75), 2.0, true)
		_draw_pillar(Vector2(x,base),height+140.0)
		if i % 2 == 0 and not apse:
			_urn(Vector2(x+63,base-4), Color("#aaa598"),0.84)
			_urn(Vector2(x+110,base-4), Color("#a19b8e"),1.08)
	draw_rect(Rect2(region.position.x-30,base-12,region.size.x+60,11),Color(STONE,0.65))
	draw_line(Vector2(region.position.x,base-14),Vector2(region.end.x,base-14),Color(PALE,0.8),2.0)

func _draw_pillar(at: Vector2, height: float) -> void:
	draw_rect(Rect2(at+Vector2(-13,-height),Vector2(26,height)),STONE)
	draw_rect(Rect2(at+Vector2(-7,-height),Vector2(7,height)),PALE)
	draw_rect(Rect2(at+Vector2(-22,-29),Vector2(44,29)),Color("#969184"))
	draw_rect(Rect2(at+Vector2(-21,-height),Vector2(42,14)),Color("#999486"))
	for i: int in range(int(height/48.0)):
		var y: float = at.y - 20 - i*48.0
		draw_line(Vector2(at.x-12,y),Vector2(at.x+12,y),Color(SEAM,0.4),1)

func _draw_village(rng: RandomNumberGenerator) -> void:
	var base: float = ground_y - 26
	var ridge := PackedVector2Array([Vector2(region.position.x-70,base)])
	for i: int in range(int(region.size.x/180.0)+3):
		ridge.append(Vector2(region.position.x + i*180-100, base-rng.randf_range(190,360)))
	ridge.append(Vector2(region.end.x+240,base))
	draw_colored_polygon(ridge,Color("#c6c1b4"))
	for i: int in range(int(region.size.x/182.0)+3):
		var x: float = region.position.x + i*182
		var w: float = rng.randf_range(132,173)
		var h: float = rng.randf_range(160,235)
		var roof_h: float = rng.randf_range(60,95)
		var eave: float = base - h
		draw_rect(Rect2(x,eave,w,h),Color("#bbb5a7"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x-11,eave),Vector2(x+w*0.52,eave-roof_h),Vector2(x+w+11,eave)
		]),Color("#a39d90"))
		for j: int in range(7):
			var t: float = (j+1)/8.0
			draw_line(Vector2(x-11+w*t,eave-2),Vector2(x+w*0.52+(t-0.5)*w*0.23,eave-roof_h*0.76),Color("#b8b2a4"),1.0)
		draw_rect(Rect2(x+25,eave+39,24,46),Color("#908b7e"))
		draw_rect(Rect2(x+w-50,eave+39,24,46),Color("#908b7e"))
		for dx: float in [25.0,w-50.0]:
			draw_line(Vector2(x+dx+12,eave+39),Vector2(x+dx+12,eave+85),Color("#c1bbad"),2.0)
			draw_line(Vector2(x+dx,eave+62),Vector2(x+dx+24,eave+62),Color("#c1bbad"),2.0)
		draw_rect(Rect2(x+w*0.42,base-72,27,72),Color("#8f8a7d"))
		draw_line(Vector2(x+8,eave+100),Vector2(x+w-8,eave+100),Color("#a7a194"),3.0)
		if i % 3 == 0:
			_draw_bare_tree(Vector2(x+w+8,ground_y - 8),rng.randf_range(98,145))
	draw_rect(Rect2(region.position.x,base,region.size.x,16),Color("#b6b0a3"))

func _draw_bare_tree(at: Vector2, height: float) -> void:
	var branch := Color("#969184")
	draw_line(at,at+Vector2(7,-height),branch,5.0,true)
	for j: int in range(3):
		var direction: float = -1.0 if j%2==0 else 1.0
		var root: Vector2 = at+Vector2(3,-height*(0.36+j*0.19))
		var tip: Vector2 = root+Vector2(direction*(23+j*7),-height*0.22)
		draw_line(root,tip,branch,3.0,true)
		draw_line(tip,tip+Vector2(direction*7,-18),branch,1.3,true)

func _draw_custodian_apse() -> void:
	var center := Vector2(region.position.x+region.size.x*0.58,ground_y-240)
	draw_circle(center,183,Color("#b4ad9e"))
	draw_arc(center,186,0,TAU,64,Color("#a49d90"),13,true)
	draw_arc(center,164,0,TAU,64,Color("#d2cbbc"),2,true)
	for i: int in range(16):
		var direction: Vector2 = Vector2.from_angle(i*TAU/16.0)
		draw_line(center+direction*165,center+direction*183,Color("#938c7f"),2)
	draw_colored_polygon(PackedVector2Array([
		center+Vector2(-67,-106),center+Vector2(-86,-56),center+Vector2(-63,90),
		center+Vector2(63,90),center+Vector2(86,-56),center+Vector2(67,-106)
	]),Color("#bfb8a9"))
	draw_line(center+Vector2(-66,-103),center+Vector2(66,-103),Color("#a29b8d"),7)

func _draw_refuge(rng: RandomNumberGenerator) -> void:
	var base: float = ground_y-12
	for i: int in range(int(region.size.x / 270.0)+2):
		var x: float = region.position.x+i*270.0
		var h: float = rng.randf_range(240,320)
		_draw_pillar(Vector2(x,base),h+40)
		draw_arc(Vector2(x+135,base-h),133,PI,TAU,33,Color("#b9b3a5"),12,true)
		draw_rect(Rect2(x+65,base-25,140,25),Color("#aaa496"))
		_urn(Vector2(x+112,base-25),Color("#aaa597"),0.9)
		_urn(Vector2(x+161,base-25),Color("#a29d91"),0.7)
		draw_line(Vector2(x+20,base-106),Vector2(x+250,base-106),Color("#c9c3b5"),2)

func _draw_sandbox(rng: RandomNumberGenerator) -> void:
	for i: int in range(int(region.size.x / 260.0)+2):
		var x: float = region.position.x+i*260.0
		draw_line(Vector2(x,region.position.y),Vector2(x,ground_y-12),Color("#b9b3a5"),2)
		for j: int in range(4):
			var y: float = ground_y - j*135.0
			draw_line(Vector2(x,y),Vector2(x+20,y),Color("#b9b3a5"),2)
		if rng.randf() > 0.6:
			_draw_pillar(Vector2(x,ground_y-14),400)

func _draw_paper(rng: RandomNumberGenerator) -> void:
	for i: int in range(clampi(int(region.size.x/4),150,1050)):
		var point := Vector2(rng.randf_range(region.position.x,region.end.x),rng.randf_range(region.position.y,ground_y-5))
		draw_line(point,point+Vector2(rng.randf_range(2,13),-rng.randf_range(1,5)),Color(0.29,0.27,0.23,0.05),1)

func _urn(at: Vector2, color: Color, scale_factor: float) -> void:
	var shape := PackedVector2Array()
	for point: Vector2 in [Vector2(-19,0),Vector2(-22,-29),Vector2(-12,-44),Vector2(-15,-49),Vector2(15,-49),Vector2(12,-44),Vector2(22,-29),Vector2(19,0)]:
		shape.append(at + point * scale_factor)
	draw_colored_polygon(shape,color)
	draw_line(at+Vector2(-15,-49)*scale_factor,at+Vector2(15,-49)*scale_factor,Color("#8d877a"),3)
	draw_line(at+Vector2(-20,-28)*scale_factor,at+Vector2(20,-28)*scale_factor,Color("#b8b3a6"),2)
	draw_line(at+Vector2(-18,-24)*scale_factor,at+Vector2(18,-24)*scale_factor,Color("#8d877a"),1)
