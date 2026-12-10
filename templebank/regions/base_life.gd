extends RefCounted
## Inset streets in the vertical bank base. Foundation owns their carved envelope;
## this region supplies rear-wall shops, supported switchbacks and real edge walls.
## Five upper front streets connect through four alternating stair halls. Quieter
## side courts and service bays stay inset, with no added platforms or engine lights.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Shopfronts = preload("res://templebank/shopfronts.gd")
const FRONT_Z := 71.0
const BACK_Z := 63.2
const FLIGHT_W := 4.1
const STAIR_WALL := 0.35
const STAIR_CAP := 0.45


func build(b) -> void:
	b.fog=1.0
	var galleries := Plan.base_galleries()
	for i in galleries.size():
		var g: Dictionary=galleries[i]
		for shop in _shop_row(g,i):
			var at := Plan.base_point(g.face,shop.a,g.y,g.depth)
			Shopfronts.new().build(b,at,Plan.base_normal(g.face),shop)
		_gallery_boundary(b,g)
		if i>=14:
			_service_pipes(b,g,i)
	for stair in Plan.base_stairs():
		_stair_hall(b,stair)


## Unequal shop plots mix large anchors with slender specialist fronts. The
## alternating stair voids remain empty; each shop's rear wall is actual stone.
func _shop_row(g: Dictionary,index: int) -> Array:
	var intervals: Array=[Vector2(g.a0+2.0,g.a1-2.0)]
	if int(g.face)==0 and float(g.y)>-100.0:
		for stair in Plan.base_stairs():
			if float(g.y)>=float(stair.y) and float(g.y)<float(stair.y)+float(stair.rise)+16.0:
				intervals=_subtract(intervals,float(stair.x0),float(stair.x1))
	# [family, nominal frontage, lighting: 0 closed, 1 glass, 2 sign, 3 both].
	var patterns := [
		[[0,26.0,3],[1,17.0,0],[2,11.0,2],[3,26.0,1]],
		[[4,18.0,1],[5,21.0,2],[3,28.0,0]],
		[[2,12.0,0],[0,28.0,1],[4,18.0,2],[1,17.0,3],[5,20.0,0]],
		[[3,28.0,2],[2,11.0,1],[1,19.0,0],[0,26.0,1]],
		[[5,21.0,1],[4,18.0,0],[0,30.0,2],[1,18.0,1]],
	]
	var pattern: Array
	if index<5:
		pattern=patterns[index]
	elif index<14:
		pattern=[[index%6,22.0,1],[(index+3)%6,28.0,0]] if index%3==0 else \
			[[index%6,24.0,1],[(index+2)%6,14.0,0],[(index+4)%6,19.0,2]]
	else:
		pattern=[[index%6,24.0,1 if index%3!=0 else 0],[6,19.0+float(index%3)*3.0,0]]
	var names := [["CAFE","BOULANGER","BRASSERIE"],["BIJOUX","ORFEVRE"],
		["TAILOR","ATELIER"],["LIBRAIRIE","PRESSE"],["FLEURS"],["RADIO","MUSIQUE"],
		["ARCHIVE","POSTE","DEPOT","ATELIER"]]
	var row: Array=[]
	for span: Vector2 in intervals:
		var frontage := 0.0
		for item in pattern: frontage+=float(item[1])
		var gap := 3.2
		var total := frontage+gap*float(pattern.size()-1)
		var scale := minf(1.0,(span.y-span.x-1.0)/total)
		var cursor := (span.x+span.y-total*scale)*0.5
		for i in pattern.size():
			var item: Array=pattern[i]
			var kind: int=item[0]
			var width: float=item[1]*scale
			var title: String=names[kind][(index+i)%names[kind].size()]
			row.append({"a":cursor+width*0.5,"kind":kind,"w":width,"glow":item[2],
				"name":title,"variant":index+i,"lit":int(item[2])>0})
			cursor+=(float(item[1])+gap)*scale
	return row


func _service_pipes(b,g: Dictionary,index: int) -> void:
	var a: float=g.a0+3.0 if index%2==0 else g.a1-3.0
	# Two broad dark runs beside the service group, wholly within the carved court.
	for offset in [-0.75,0.75]:
		_face_box(b,g.face,a+offset-0.25,a+offset+0.25,g.y+0.1,g.y+13.4,g.depth-0.85,g.depth-0.35,Kit.pier)
	_face_box(b,g.face,a-1.0,a+1.0,g.y+12.6,g.y+13.1,g.depth-0.9,g.depth-0.35,Kit.edge)


func _gallery_boundary(b,g: Dictionary) -> void:
	var spans: Array=[Vector2(g.a0,g.a1)]
	if int(g.face)==0 and float(g.y)>-100.0:
		for stair in Plan.base_stairs():
			var floor_y: float=g.y
			var inner: float=stair.x1 if float(stair.x0)<0.0 else stair.x0
			var direction := -1.0 if inner<0.0 else 1.0
			if is_equal_approx(floor_y,float(stair.y)):
				# The bottom of the stair room is solid; include its full front edge.
				spans.append(Vector2(stair.x0,stair.x1))
			elif floor_y>float(stair.y) and floor_y<float(stair.y)+float(stair.rise)+16.0:
				# Above it, only the four-metre approach landing is a floor.
				spans=_subtract(spans,float(stair.x0),float(stair.x1))
				if is_equal_approx(floor_y,float(stair.y)+float(stair.rise)):
					spans.append(Vector2(minf(inner,inner+direction*4.0),maxf(inner,inner+direction*4.0)))
	spans=_merge(spans)
	for span: Vector2 in spans:
		var path := Plan.base_boundary(g.face,span.x,span.y,g.y,0.4)
		for i in path.size()-1:
			var a := path[i]
			var c := path[i+1]
			var direction := (c-a).normalized()
			# Shared facet corners overlap by 8cm, keeping solid coping closed.
			if i>0: a-=direction*0.08
			if i<path.size()-2: c+=direction*0.08
			_parapet(b,a,c,0.5,0.65,true)


## Two half-rise flights, with an unobstructed approach at each gallery and a
## deep turning landing. All three slabs sit INSIDE the carved solid envelope.
func _stair_hall(b,s: Dictionary) -> void:
	var inner: float=s.x1 if float(s.x0)<0.0 else s.x0
	var direction := -1.0 if inner<0.0 else 1.0
	var near_x := inner+direction*4.0
	var far_x := inner+direction*24.0
	var outer_x := inner+direction*28.0
	var y: float=s.y
	var half_rise: float=s.rise*0.5
	var upper_y: float=s.y+s.rise
	# Closed 0.6m slabs reconnect the upper gallery floor removed by the stair void.
	_slab(b,minf(inner,near_x),maxf(inner,near_x),y,s.z0,s.z1)
	_slab(b,minf(inner,near_x),maxf(inner,near_x),upper_y,s.z0,s.z1)
	_slab(b,minf(far_x,outer_x),maxf(far_x,outer_x),y+half_rise,BACK_Z-FLIGHT_W*0.5,FRONT_Z+FLIGHT_W*0.5)
	_flight(b,Vector3(near_x,y,FRONT_Z),Vector3(far_x,y+half_rise,FRONT_Z))
	_flight(b,Vector3(far_x,y+half_rise,BACK_Z),Vector3(near_x,upper_y,BACK_Z))
	var front_outer := FRONT_Z+FLIGHT_W*0.5-STAIR_WALL*0.5
	var back_outer := BACK_Z-FLIGHT_W*0.5+STAIR_WALL*0.5
	var front_inner := FRONT_Z-FLIGHT_W*0.5+STAIR_WALL*0.5
	var back_inner := BACK_Z+FLIGHT_W*0.5-STAIR_WALL*0.5
	# Far landing: front and rear exposed edges join the flight walls. The far
	# masonry wall already encloses its last side. Close only the well between flights.
	_parapet(b,Vector3(far_x,y+half_rise,front_outer),Vector3(outer_x,y+half_rise,front_outer),STAIR_WALL,STAIR_CAP)
	_parapet(b,Vector3(far_x,y+half_rise,back_outer),Vector3(outer_x,y+half_rise,back_outer),STAIR_WALL,STAIR_CAP)
	var turn_edge := far_x+direction*STAIR_WALL*0.5
	_parapet(b,Vector3(turn_edge,y+half_rise,back_inner),Vector3(turn_edge,y+half_rise,front_inner),STAIR_WALL,STAIR_CAP)
	# Upper landing's void edge stays open exactly at the return-flight arrival.
	var arrival_edge := near_x-direction*STAIR_WALL*0.5
	_parapet(b,Vector3(arrival_edge,upper_y,s.z0),Vector3(arrival_edge,upper_y,back_outer),STAIR_WALL,STAIR_CAP)
	_parapet(b,Vector3(arrival_edge,upper_y,back_inner),Vector3(arrival_edge,upper_y,75.6),STAIR_WALL,STAIR_CAP)


func _flight(b,a: Vector3,c: Vector3) -> void:
	# Forty-four 25cm risers over twenty metres; collision is one continuous ramp.
	# Both the underside and every tread are closed, with explicit outward normals.
	_slope_band(b,a-Vector3.UP*0.8,c-Vector3.UP*0.8,FLIGHT_W,0.8,Kit.pier,true)
	var steps := 44
	for i in steps:
		var p := a.lerp(c,float(i)/steps)
		var q := a.lerp(c,float(i+1)/steps)
		Kit.box(b,minf(p.x,q.x),maxf(p.x,q.x),p.y-0.02,q.y,a.z-FLIGHT_W*0.5,a.z+FLIGHT_W*0.5,Kit.pier)
	for side in [-1.0,1.0]:
		var z: float=a.z+side*(FLIGHT_W*0.5-STAIR_WALL*0.5)
		_parapet(b,Vector3(a.x,a.y,z),Vector3(c.x,c.y,z),STAIR_WALL,STAIR_CAP)


func _slab(b,x0: float,x1: float,y: float,z0: float,z1: float) -> void:
	Kit.box(b,x0,x1,y-0.6,y,z0,z1,Kit.pier)
	b.solid_box(Vector3((x0+x1)*0.5,y-0.3,(z0+z1)*0.5),Vector3(x1-x0,0.6,z1-z0))


## A thick stone wall with a broad coping; common vertices drive visible solids
## and collision. The slope is vertical shear, not a tilted box leaving open ends.
func _parapet(b,a: Vector3,c: Vector3,wall_w: float,cap_w: float,ornament := false) -> void:
	if a.distance_to(c)<0.01: return
	_slope_band(b,a,c,wall_w,1.13,Kit.pier,true)
	_slope_band(b,a+Vector3.UP*1.13,c+Vector3.UP*1.13,cap_w,0.22,Kit.edge,true)
	if not ornament: return
	var delta := c-a
	var tangent := Vector3(delta.x,0,delta.z).normalized()
	var n := tangent.cross(Vector3.UP)
	var count := maxi(1,roundi(delta.length()/9.0))
	for i in count:
		var at := a.lerp(c,(float(i)+0.5)/count)+n*(wall_w*0.5+0.03)+Vector3.UP*0.62
		_slope_band(b,at-tangent*0.45-Vector3.UP*0.36,at+tangent*0.45-Vector3.UP*0.36,0.08,0.72,Kit.edge,true)


func _slope_band(b,a: Vector3,c: Vector3,w: float,h: float,shade,collision: bool) -> void:
	var delta := c-a
	var tangent := Vector3(delta.x,0,delta.z).normalized()
	var side := tangent.cross(Vector3.UP)
	var q := PackedVector3Array([a-side*w*0.5,a+side*w*0.5,c+side*w*0.5,c-side*w*0.5])
	var up := Vector3.UP*h
	var top_n := side.cross(delta).normalized()
	if top_n.y<0.0: top_n=-top_n
	b.quad(q[0],q[1],q[1]+up,q[0]+up,shade,-tangent)
	b.quad(q[2],q[3],q[3]+up,q[2]+up,shade,tangent)
	b.quad(q[1],q[2],q[2]+up,q[1]+up,shade,side)
	b.quad(q[3],q[0],q[0]+up,q[3]+up,shade,-side)
	b.quad(q[0]+up,q[1]+up,q[2]+up,q[3]+up,Plan.DEEP,top_n)
	b.quad(q[3],q[2],q[1],q[0],Plan.DEEP,-top_n)
	if collision:
		var hull := q.duplicate()
		for p in q: hull.append(p+up)
		Kit.convex(b,hull)


func _face_box(b,face: int,a0: float,a1: float,y0: float,y1: float,inset0: float,inset1: float,shade) -> void:
	var p := Plan.base_point(face,a0,y0,inset0)
	var q := Plan.base_point(face,a1,y1,inset1)
	var low := p.min(q)
	var high := p.max(q)
	Kit.box(b,low.x,high.x,low.y,high.y,low.z,high.z,shade,2.0)
	b.solid_box((low+high)*0.5,high-low)


func _subtract(spans: Array,cut0: float,cut1: float) -> Array:
	var out: Array=[]
	for span: Vector2 in spans:
		if cut1<=span.x or cut0>=span.y:
			out.append(span)
		else:
			if cut0>span.x: out.append(Vector2(span.x,cut0))
			if cut1<span.y: out.append(Vector2(cut1,span.y))
	return out


func _merge(spans: Array) -> Array:
	spans.sort_custom(func(a: Vector2,c: Vector2) -> bool: return a.x<c.x)
	var out: Array=[]
	for span: Vector2 in spans:
		if out.is_empty() or span.x>(out[-1] as Vector2).y+0.001:
			out.append(span)
		else:
			var prev: Vector2=out[-1]
			out[-1]=Vector2(prev.x,maxf(prev.y,span.y))
	return out
