extends RefCounted
## Supper-club loggia and upper winter garden. Each open edge comes from the
## floor outline. The sixth, wall-side edge carries the doors and stays open.
const P = preload("res://vale/plan.gd")
const Kit = preload("res://vale/stonework.gd")
const Paint = preload("res://tower/paint.gd")

func build(b) -> void:
	var k := Kit.new(b)
	k.tier(34,30,4,P.ballroom(),P.garden(),k.wall)
	k.tier(27,21,4,P.garden(),P.penthouse(),k.wall)
	for upper: bool in [false,true]:
		var y := P.garden() if upper else P.ballroom()
		var z := P.UPPER_DEPTH if upper else P.BALLROOM_DEPTH
		var hall_width := 27.0 if upper else 34.0
		var ceiling := P.penthouse() if upper else P.garden()
		for n: Vector3 in P.FACES:
			var face := z if absf(n.z)>0.5 else hall_width
			var spacing := 9.0 if upper else 12.0
			for i: int in [-1,0,1]:
				var lit := n==Vector3.BACK or (i==0 and n==Vector3.RIGHT and upper)
				k.bay(n,i*spacing,y+0.12,4.7 if upper else 6.8,12.0 if upper else 15.0,
					face,lit,0.82 if upper else 0.74)
			var pos_u := hall_width-7.5 if absf(n.z)>0.5 else z-7.0
			for sign_value: float in [-1,1]:
				k.blade(n,pos_u*sign_value,y+2,3.8,ceiling-y-3,face,1.3)
			# Folded frieze ties the two vertical piers into the terrace above.
			var head := ceiling-y
			for i in 3:
				k.v_inlay(n,0,y+head*(0.47+0.055*i),pos_u*1.82,head*0.22,0.8,face+0.16,k.trim)
			for u: float in [-0.46,0.46]:
				k.panel(n,u*pos_u,y+head*0.71,0.8,head*0.26,face+0.15,0.35,k.trim)
		_deck(k,upper)

func _deck(k: Kit, upper: bool) -> void:
	var b = k.b
	var edge := P.terrace_edge(upper)
	var low := PackedVector3Array()
	var corbel := PackedVector3Array()
	var y := edge[0].y
	var wall_z := edge[0].z
	for p in edge:
		low.append(p-Vector3.UP*1.1)
		corbel.append(Vector3(p.x*0.92,y-10.0,wall_z+(p.z-wall_z)*0.22))
	b.loft(edge,low,k.trim)
	b.loft(low,corbel,k.pier)
	var deck_body := StaticBody3D.new()
	var deck_shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = edge + low
	deck_shape.shape = hull
	deck_body.add_child(deck_shape)
	b.root.add_child(deck_body)
	b.railing(edge,Color("#687574"),{"height":1.12,"post_w":0.095,"rail_w":0.12,"rail_h":0.08,"spacing":2.4})
	for i in edge.size()-1:
		var a := edge[i]
		var c := edge[i+1]
		var along := (c-a).normalized()
		b.solid_box((a+c)*0.5+Vector3.UP*0.56,Vector3(0.13,1.12,a.distance_to(c)),
			Basis(Vector3.UP.cross(along),Vector3.UP,along))
	# Three pools of painted window light remain on the floor, within its edges.
	var sources := []
	var spacing := 9.0 if upper else 12.0
	for i: int in [-1,0,1]:
		var lamp := Vector3(i*spacing,y+2.6,wall_z+0.8)
		sources.append(Paint.segment(lamp-Vector3.RIGHT*2.1,lamp+Vector3.RIGHT*2.1,13,1.25,Kit.Palette.LIT,0.5))
	var reach := edge[2].z-wall_z
	var width := edge[2].x*-1
	Paint.spill(b,Vector3(-width,y,wall_z),Vector3.RIGHT*2*width,Vector3.BACK*reach,42,12,Vector3.UP,sources,0.025)
	for sign_value: float in [-1,1]:
		var x := sign_value*(14 if upper else 20)
		var center := Vector3(x,y,wall_z+4.0)
		b.post(center,0.98,0.16,k.trim)
		var polygon := PackedVector2Array()
		for j in 12:
			polygon.append(Vector2(center.x+cos(TAU*j/12)*0.85,-center.z+sin(TAU*j/12)*0.85))
		b.prism_y(polygon,y+0.98,y+1.09,k.trim)
		b.post(center+Vector3.UP*1.09,0.24,0.22,Kit.Palette.LIT)
