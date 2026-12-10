extends RefCounted
## A small classical temple crowns the stepped bank: six front columns, two on
## either side, one closed cella and a triangular roof. All of it rests on tier 6.
## Cool unlit stone only; the bank's main portal and existing slit remain the lights.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")

func build(b) -> void:
	b.fog=1.0
	var floor_y := Plan.garden_y()+82.0
	var cap := floor_y+11.0
	var eave := floor_y+13.0
	var ridge := floor_y+20.0
	# The small temple fits inside the 34 x 28 m supporting roof, including cornices.
	_box(b,-14.0,14.0,floor_y,floor_y+0.65,-11.2,11.2,Kit.edge)
	var y := floor_y+0.65
	_box(b,-10.0,10.0,y,cap,-8.5,4.0,Kit.stone)
	# A quiet closed doorway behind the open central intercolumniation.
	_box(b,-2.0,2.0,y,y+7.4,4.0,4.12,Plan.DEEP)
	for side in [-1.0,1.0]:
		var x: float=side*1.78
		_box(b,x-0.22,x+0.22,y,y+7.5,4.12,4.5,Kit.pier)
	_box(b,-2.0,2.0,y+7.1,y+7.5,4.12,4.5,Kit.pier)
	for x in [-12.0,-7.2,-2.4,2.4,7.2,12.0]:
		_column(b,x,9.3,y,cap)
	for side in [-1.0,1.0]:
		for z in [-7.5,-1.2]:
			_column(b,side*12.0,z,y,cap)
	# Rear pilasters keep the miniature building composed from the north as well.
	for x in [-8.0,0.0,8.0]:
		_box(b,x-0.65,x+0.65,y,cap,-8.85,-8.5,Kit.pier)
	# Broad entablature, two shallow edge courses; no dentils or roof tiles.
	_box(b,-14.8,14.8,cap,eave,-11.8,11.8,Kit.pier)
	_box(b,-15.0,15.0,cap,cap+0.24,-12.1,12.1,Kit.edge)
	_box(b,-15.0,15.0,eave-0.24,eave,-12.1,12.1,Kit.edge)
	var profile := PackedVector2Array([Vector2(-14.8,eave),Vector2(14.8,eave),Vector2(0,ridge)])
	_profile(b,profile,-12.0,12.0,Kit.stone,true)
	for z in [-12.06,12.06]:
		Kit.beam(b,Vector3(-14.8,eave,z),Vector3(0,ridge,z),0.22,0.20,Kit.edge)
		Kit.beam(b,Vector3(0,ridge,z),Vector3(14.8,eave,z),0.22,0.20,Kit.edge)
	_sunrise(b,eave,12.01,12.15)
	_sunrise(b,eave,-12.15,-12.01)

func _column(b,x: float,z: float,y: float,cap: float) -> void:
	_box(b,x-1.25,x+1.25,y,y+0.65,z-1.25,z+1.25,Kit.pier)
	var base := y+0.65
	var top := cap-1.0
	Kit.column(b,x,z,base,top,0.88,Kit.pier)
	var hull := PackedVector3Array()
	for i in 16:
		var a := TAU*float(i)/16.0
		for h in [base,top]:
			hull.append(Vector3(x+cos(a)*0.88,h,z+sin(a)*0.88))
	Kit.convex(b,hull)
	_box(b,x-1.1,x+1.1,cap-1.0,cap-0.45,z-1.1,z+1.1,Kit.pier)
	_box(b,x-1.3,x+1.3,cap-0.45,cap,z-1.3,z+1.3,Kit.edge)

func _box(b,x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,shade) -> void:
	Kit.box(b,x0,x1,y0,y1,z0,z1,shade,2.5)
	b.solid_box(Vector3((x0+x1)*0.5,(y0+y1)*0.5,(z0+z1)*0.5),Vector3(x1-x0,y1-y0,z1-z0))

## Five broad rays echo the original temple pediment, as shallow cool stone relief.
func _sunrise(b,eave: float,z0: float,z1: float) -> void:
	var centre := Vector2(0,eave+0.9)
	for i in 5:
		var a := deg_to_rad(10.0+float(i)*32.0)
		var c := deg_to_rad(34.0+float(i)*32.0)
		var pts := PackedVector2Array([
			centre+Vector2(cos(a)*1.8,sin(a)*0.85),
			centre+Vector2(cos(a)*6.2,sin(a)*3.4),
			centre+Vector2(cos(c)*6.2,sin(c)*3.4),
			centre+Vector2(cos(c)*1.8,sin(c)*0.85)])
		_profile(b,pts,z0,z1,Callable(self,"relief"))
	var sun := PackedVector2Array([centre+Vector2(-1.35,0),centre+Vector2(1.35,0)])
	for i in range(1,8):
		var a := PI*float(i)/8.0
		sun.append(centre+Vector2(cos(a)*1.35,sin(a)*0.65))
	_profile(b,sun,z0,z1,Callable(self,"relief"))

func relief(p: Vector3,n: Vector3) -> Color:
	return Plan.DEEP if absf(n.z)<0.5 else Plan.stone_col(Plan.PIER,p,n).lerp(Plan.EDGE,0.16)

## Closed XY extrusion, explicit outward normals and an optional matching roof hull.
func _profile(b,pts: PackedVector2Array,z0: float,z1: float,shade,collide := false) -> void:
	var north := PackedVector3Array()
	var south := PackedVector3Array()
	var hull := PackedVector3Array()
	for p in pts:
		north.append(Vector3(p.x,p.y,z0))
		south.append(Vector3(p.x,p.y,z1))
		hull.append(north[-1])
		hull.append(south[-1])
	b.poly(north,shade,Vector3.FORWARD)
	b.poly(south,shade,Vector3.BACK)
	for i in pts.size():
		var j := (i+1)%pts.size()
		var delta := pts[j]-pts[i]
		var n := Vector3(delta.y,-delta.x,0).normalized()
		b.quad(north[i],north[j],south[j],south[i],shade,n)
	if collide:
		Kit.convex(b,hull)
