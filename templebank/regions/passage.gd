extends RefCounted
## A shopping arcade carved THROUGH the L2 tier. The foundation owns the floor,
## rear wall and ceiling; this region adds four closed front piers and seven shops.
## The east-west route at z51..55 and both side exits remain completely open.
## Unequal storefronts, local warm signs and high canopies; the walking lane stays open.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Light = preload("res://tower/light.gd")
const Shopfronts = preload("res://templebank/shopfronts.gd")
var sources: Array = []


func build(b) -> void:
	b.fog=1.0
	var y := Plan.street_y()
	var back := Plan.PASSAGE_BACK
	sources=[]
	for i in [0,2,4,6]:
		sources.append(Light.area(Vector3(Plan.SHOP_X[i],y+3.6,back+1.0),Vector3.BACK,
			Vector3(3.2,0,0),Vector3(0,2.4,0),0.7,7.0))
	for x in Plan.PASSAGE_PIERS:
		_pier(b,x,y)
	var definitions := [
		{"kind":0,"w":20.0,"name":"CAFE","glow":3},
		{"kind":2,"w":11.0,"name":"TAILOR","glow":0},
		{"kind":3,"w":20.0,"name":"PRESSE","glow":1},
		{"kind":1,"w":16.0,"name":"BIJOUX","glow":2},
		{"kind":5,"w":18.0,"name":"RADIO","glow":1},
		{"kind":3,"w":18.0,"name":"LIBRAIRIE","glow":0},
		{"kind":4,"w":17.0,"name":"FLEURS","glow":3},
	]
	for i in definitions.size():
		definitions[i]["variant"]=i
		Shopfronts.new().build(b,Vector3(Plan.SHOP_X[i],y,back),Vector3.BACK,definitions[i])


func _pier(b,x: float,y: float) -> void:
	var top := y+Plan.PASSAGE_H
	_battered_box(b,x-1.5,x+1.5,y,top,-3.0,0.0,Callable(self,"pier_col"))
	# The pier, capital and flute all follow the actual pyramid face, including
	# their colliders. Their tops meet the carved ceiling without an upright lip.
	_battered_box(b,x-1.7,x+1.7,top-1.2,top,-3.0,0.0,Callable(self,"pier_col"))
	_battered_box(b,x-0.24,x+0.24,y+1.0,top-1.8,0.0,0.06,Kit.edge)


## A sheared closed prism whose front follows tier 4's south wall exactly.
## Offsets are measured in world z from that wall at each height, not from its base.
func _battered_box(b,x0: float,x1: float,y0: float,y1: float,back: float,front: float,shade) -> void:
	var bottom := _pier_ring(x0,x1,y0,back,front)
	var top := _pier_ring(x0,x1,y1,back,front)
	var slope := (Plan.tier_extents(4,y1).y-Plan.tier_extents(4,y0).y)/(y1-y0)
	var normals := [Vector3(0,slope,-1).normalized(),Vector3.RIGHT,
		Vector3(0,-slope,1).normalized(),Vector3.LEFT]
	b.poly(bottom,Plan.DEEP,Vector3.DOWN)
	b.poly(top,Plan.DEEP,Vector3.UP)
	var count := maxi(1,ceili((y1-y0)/2.0))
	for i in 4:
		var j := (i+1)%4
		for k in count:
			var low := float(k)/count
			var high := float(k+1)/count
			b.quad(bottom[i].lerp(top[i],low),bottom[j].lerp(top[j],low),
				bottom[j].lerp(top[j],high),bottom[i].lerp(top[i],high),shade,normals[i])
	var hull := bottom.duplicate()
	hull.append_array(top)
	Kit.convex(b,hull)


func _pier_ring(x0: float,x1: float,y: float,back: float,front: float) -> PackedVector3Array:
	var z := Plan.tier_extents(4,y).y
	return PackedVector3Array([Vector3(x0,y,z+back),Vector3(x1,y,z+back),
		Vector3(x1,y,z+front),Vector3(x0,y,z+front)])


func pier_col(p: Vector3,n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.PIER,p,n),p,n,sources)
