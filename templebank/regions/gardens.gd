extends RefCounted
## Supported terrace gardens: low stone beds, flat palm silhouettes and quiet furniture.
## The foliage uses closed thin profiles in crossed planes, like the casino's painted palm.
## All objects stay inside the solid roof footprints; boundaries.gd owns the parapets.
## The passage exits at x +/-84 and the inner circulation strips remain clear.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Paint = preload("res://tower/paint.gd")
const LEAF := Color("#1c3734")
const LEAF_EDGE := Color("#34544d")
const TRUNK := Color("#16272b")
var sources: Array = []


func build(b) -> void:
	b.fog = 1.0
	var terraces := Plan.terraces()
	var lamps := [Vector3(-84,Plan.street_y(),68),Vector3(84,Plan.street_y(),68),
		Vector3(-52,Plan.garden_y(),39),Vector3(52,Plan.garden_y(),39)]
	sources.clear()
	for at in lamps:
		var source := Paint.point(at+Vector3.UP*3.55,8.5,0.8,Plan.LIT)
		source.d0 = 3.2
		sources.append(source)
	for bed in Plan.garden_beds():
		var tier: Dictionary = terraces[int(bed[2])]
		_planter(b,Vector3(bed[0],tier["y"],bed[1]),float(bed[3]),float(bed[4]),bool(bed[5]))
	_bench(b,Vector3(-90,Plan.street_y(),-48),false)
	_bench(b,Vector3(90,Plan.street_y(),-48),false)
	_bench(b,Vector3(0,Plan.street_y(),-70),true)
	_bench(b,Vector3(-52,Plan.garden_y(),20),false)
	_bench(b,Vector3(52,Plan.garden_y(),20),false)
	_bench(b,Vector3(0,Plan.garden_y(),-39),true)
	for i in lamps.size():
		_lantern(b,lamps[i],sources[i],5.0 if i<2 else 4.5)


func stone(p: Vector3,n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.PIER,p,n),1.0,sources,p,n)


func _planter(b,at: Vector3,w: float,d: float,tall: bool) -> void:
	# One calm stone tub, dark soil top, no modeled individual leaves or masonry blocks.
	var hx := w*0.5
	var hz := d*0.5
	var y := at.y
	Kit.box(b,at.x-hx,at.x+hx,y,y+0.95,at.z-hz,at.z+hz,Callable(self,"stone"),1.0)
	b.solid_box(at+Vector3.UP*0.475,Vector3(w,0.95,d))
	Kit.box(b,at.x-hx,at.x+hx,y+0.95,y+1.12,at.z-hz,at.z+hz,Kit.edge)
	b.solid_box(at+Vector3.UP*1.035,Vector3(w,0.17,d))
	var along_x := w>d
	var long_side := maxf(w,d)
	var short_side := minf(w,d)
	if tall:
		# Two or three tall palms form one readable grove, rooted inside the long bed.
		var count := 3 if long_side>=21 else 2
		var crown_long := minf(9.0,long_side/float(count)*0.85)
		for i in count:
			var offset := lerpf(-long_side*0.28,long_side*0.28,float(i)/float(count-1))
			var feet := at+Vector3(offset,1.12,0) if along_x else at+Vector3(0,1.12,offset)
			var palm_w := crown_long if along_x else short_side*0.88
			var palm_d := short_side*0.88 if along_x else crown_long
			_palm(b,feet,palm_w,palm_d,12.0 if i==1 else 10.5)
	# Broad, overlapping flat fans make a planted band instead of isolated tiny pots.
	var shrubs := clampi(ceili(long_side/5.0),3,6)
	var shrub_long := long_side/float(shrubs)*0.98
	for i in shrubs:
		var offset := lerpf(-long_side*0.36,long_side*0.36,float(i)/float(shrubs-1))
		var feet := at+Vector3(offset,1.12,0) if along_x else at+Vector3(0,1.12,offset)
		var shrub_w := shrub_long if along_x else short_side*0.78
		var shrub_d := short_side*0.78 if along_x else shrub_long
		_shrub(b,feet,shrub_w,shrub_d,2.7+0.5*float(i%2))


func _palm(b,at: Vector3,w: float,d: float,h: float) -> void:
	var hub := at+Vector3.UP*(h*0.66)
	Kit.box(b,at.x-0.18,at.x+0.18,at.y,hub.y+0.35,at.z-0.18,at.z+0.18,TRUNK)
	# Tall foliage stays within the planter in plan, preserving the walking clearances.
	for plane in 2:
		var side := Vector3.RIGHT if plane==0 else Vector3.BACK
		var spread := (w if plane==0 else d)*0.43
		for angle in [-78.0,-52.0,-27.0,0.0,27.0,52.0,78.0]:
			var a := deg_to_rad(angle)
			var pts := PackedVector2Array()
			var back := PackedVector2Array()
			for k in 5:
				var t := float(k)*0.25
				var bend := a*(1.0+0.6*t)
				var centre := Vector2(sin(bend)*spread*t,cos(bend)*h*0.35*t)
				var half_w := 0.34*sin(PI*t)+0.018
				var offset := Vector2(cos(bend),-sin(bend))*half_w
				pts.append(centre+offset)
				back.append(centre-offset)
			back.reverse()
			pts.append_array(back)
			_profile(b,hub,side,pts,LEAF_EDGE if plane==0 else LEAF)


func _shrub(b,at: Vector3,w: float,d: float,h: float) -> void:
	# A small fan of broad blades reads as one planted silhouette at city scale.
	for plane in 2:
		var side := Vector3.RIGHT if plane==0 else Vector3.BACK
		var spread := (w if plane==0 else d)*0.5
		for lean in [-1.0,-0.5,0.0,0.5,1.0]:
			var tip := Vector2(lean*spread,h*(1.0-absf(lean)*0.3))
			var width := 0.32+0.09*(1.0-absf(lean))
			var pts := PackedVector2Array([Vector2(-0.06,0),tip*0.56+Vector2(-width,0),
				tip,tip*0.56+Vector2(width,0),Vector2(0.06,0)])
			_profile(b,at,side,pts,LEAF if plane==0 else LEAF_EDGE)


## Extrude a flat leaf profile 6cm. Explicit normals make every silhouette closed.
func _profile(b,at: Vector3,side: Vector3,input: PackedVector2Array,col: Color) -> void:
	var pts := input.duplicate()
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i+1)%pts.size()])
	if area<0:
		pts.reverse()
	var n := side.cross(Vector3.UP).normalized()
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for p in pts:
		front.append(at+side*p.x+Vector3.UP*p.y+n*0.03)
		back.append(at+side*p.x+Vector3.UP*p.y-n*0.03)
	b.poly(front,col,n)
	b.poly(back,col,-n)
	for i in pts.size():
		var j := (i+1)%pts.size()
		var delta := pts[j]-pts[i]
		var outward := (side*delta.y-Vector3.UP*delta.x).normalized()
		b.quad(back[i],back[j],front[j],front[i],LEAF,outward)


func _bench(b,at: Vector3,along_x: bool) -> void:
	var size := Vector3(3.4,0.24,0.8) if along_x else Vector3(0.8,0.24,3.4)
	_furniture_box(b,at+Vector3.UP*0.58,size)
	for side in [-1.0,1.0]:
		var offset := Vector3(side*1.25,0.25,0) if along_x else Vector3(0,0.25,side*1.25)
		_furniture_box(b,at+offset,Vector3(0.42,0.5,0.66) if along_x else Vector3(0.66,0.5,0.42))
	var back := Vector3(0,1.04,-0.33) if along_x else Vector3(0.33,1.04,0)
	_furniture_box(b,at+back,Vector3(3.4,0.68,0.16) if along_x else Vector3(0.16,0.68,3.4))


func _furniture_box(b,centre: Vector3,size: Vector3) -> void:
	var a := centre-size*0.5
	var c := centre+size*0.5
	Kit.box(b,a.x,c.x,a.y,c.y,a.z,c.z,Callable(self,"stone"),1.0)
	b.solid_box(centre,size)


func _lantern(b,at: Vector3,source,spread: float) -> void:
	_furniture_box(b,at+Vector3.UP*0.2,Vector3(0.9,0.4,0.9))
	_furniture_box(b,at+Vector3.UP*1.73,Vector3(0.32,2.7,0.32))
	_furniture_box(b,at+Vector3.UP*3.04,Vector3(0.9,0.18,0.9))
	Kit.box(b,at.x-0.30,at.x+0.30,at.y+3.13,at.y+4.0,at.z-0.30,at.z+0.30,Plan.LIT)
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			Kit.box(b,at.x+sx*0.3-0.035,at.x+sx*0.3+0.035,at.y+3.13,at.y+4.0,
				at.z+sz*0.3-0.035,at.z+sz*0.3+0.035,Plan.DEEP)
	_furniture_box(b,at+Vector3.UP*4.08,Vector3(0.9,0.16,0.9))
	b.solid_box(at+Vector3.UP*3.56,Vector3(0.6,0.87,0.6))
	_floor_light(b,at,source,spread)


func _floor_light(b,at: Vector3,source,spread: float) -> void:
	# Feather the painted light and clip it to the real floor inside the parapet.
	# The lower corner lamps sit beside a curved roof edge, not a square platform.
	b.view_origin=at+Vector3.UP*1000
	var rounded := is_equal_approx(at.y,Plan.street_y())
	var outline := Plan.base_outline(0.8) if rounded else PackedVector2Array()
	for j in 12:
		var z0 := at.z+lerpf(-spread,spread,float(j)/12.0)
		var z1 := at.z+lerpf(-spread,spread,float(j+1)/12.0)
		for i in 12:
			var x0 := at.x+lerpf(-spread,spread,float(i)/12.0)
			var x1 := at.x+lerpf(-spread,spread,float(i+1)/12.0)
			var cell := PackedVector2Array([Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)])
			var pieces: Array=[cell]
			if rounded:
				pieces=Geometry2D.intersect_polygons(cell,outline)
			for piece: PackedVector2Array in pieces:
				if piece.size()<3:
					continue
				var points := PackedVector3Array()
				var colors: Array=[]
				for point in piece:
					var p := Vector3(point.x,at.y+0.055,point.y)
					points.append(p)
					colors.append(_floor_tint(at,p,source,spread))
				b.glow_poly(points,colors,1.0,1.0)


func _floor_tint(at: Vector3,p: Vector3,source,spread: float) -> Color:
	var dx := absf(p.x-at.x)
	var dz := absf(p.z-at.z)
	var warm := Paint.warm([source],p,Vector3.UP)
	var peak := maxf(warm.r,maxf(warm.g,warm.b))
	var fade := (1-smoothstep(spread*0.5,spread,dx))*(1-smoothstep(spread*0.5,spread,dz))
	if peak<=0.00001:
		return Color(0,0,0,0)
	var color := Color(warm.r/peak,warm.g/peak,warm.b/peak).linear_to_srgb()
	color.a=peak*fade
	return color
