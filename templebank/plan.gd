extends RefCounted
## AUREL BANK: inclined temple terraces above a rounded upright Art Deco base.
## DESIGN: three tapering upper masses and a small temple; no flaring lower steps.
## Public places are CUT INTO solid tiers: stacked lower shopping streets, L2 passage
## and gardens, L3 planted terraces and bank portal. Every terrace has solid support.
## Four switchback stair halls join the five front streets inside the vertical base.
## Palette/light: cool slate-teal, dark roof planes, few amber storefronts and slits.
## Axes: world x east, z SOUTH, y up; city levels drive all public floor heights.
const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const GLASS := Color("#132229")
const EDGE := Color("#6f8b93")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const BASE_HALF_X := 96.0
const BASE_HALF_Z := 76.0
const BASE_RADIUS := 24.0
const CORNER_STEPS := 8
const PASSAGE_X := 84.0
const PASSAGE_BACK := 48.0
const PASSAGE_FRONT := 64.0
const PASSAGE_H := 14.0
const PASSAGE_PIERS := [-76.0,-25.0,25.0,76.0]
const SHOP_X := [-66.0,-44.0,-22.0,0.0,22.0,44.0,66.0]

static func ground_y() -> float:
	return OpenPlan.ground_y()
static func street_y() -> float:
	return OpenPlan.layer_y(1)
static func garden_y() -> float:
	return OpenPlan.layer_y(2)
static func sanctuary_y() -> float:
	return garden_y()+60.0
static func crown_y() -> float:
	return garden_y()+102.0
static func service_y() -> float:
	return OpenPlan.layer_y(0)

## [bottom y, top y, bottom half-x/z, top half-x/z, corner chamfer].
## The base is carved around base_voids(); tier 4 contains the upper shopping passage.
## Indices 0..3 are construction height intervals of ONE continuous vertical base.
## They share an identical outline: no exposed ledges or stepped facade courses.
static func tiers() -> Array:
	return [
		[ground_y(),ground_y()*5.0/9.0,BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[ground_y()*5.0/9.0,ground_y()*2.0/9.0,BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[ground_y()*2.0/9.0,service_y(),BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[service_y(),street_y(),BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[street_y(),garden_y(),84.0,64.0,58.0,44.0,0.0],
		[garden_y(),sanctuary_y(),46.0,34.0,24.0,16.0,3.0],
		[sanctuary_y(),garden_y()+82.0,22.0,15.0,17.0,14.0,1.0],
	]

static func base_tier() -> Array:
	# Bounding dimensions for planar facade details; the solid uses base_outline().
	return [ground_y(),street_y(),BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0]

## The upright body has broad rounded corners all the way from ground to L2.
## Counterclockwise in X/Z, shared by the structural envelope and roof barriers.
static func base_outline(inset := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var radius := BASE_RADIUS-inset
	var centers := [Vector2(BASE_HALF_X-BASE_RADIUS,BASE_HALF_Z-BASE_RADIUS),
		Vector2(-BASE_HALF_X+BASE_RADIUS,BASE_HALF_Z-BASE_RADIUS),
		Vector2(-BASE_HALF_X+BASE_RADIUS,-BASE_HALF_Z+BASE_RADIUS),
		Vector2(BASE_HALF_X-BASE_RADIUS,-BASE_HALF_Z+BASE_RADIUS)]
	for corner in 4:
		for i in CORNER_STEPS+1:
			var angle := (float(corner)+float(i)/CORNER_STEPS)*PI*0.5
			points.append(centers[corner]+Vector2(cos(angle),sin(angle))*radius)
	return points

## A gallery's exposed edge bends with the real outer envelope at its ends.
## Rear walls keep their original planes; only the outer boundary uses this path.
static func base_boundary(face: int,a0: float,a1: float,y: float,inset := 0.4) -> PackedVector3Array:
	var outline := base_outline(inset)
	var n := base_normal(face)
	var u := Vector3(n.z,0,-n.x)
	var knots: Array[float]=[a0,a1]
	for point in outline:
		var along := Vector3(point.x,0,point.y).dot(u)
		if along>a0+0.001 and along<a1-0.001 and not knots.has(along):
			knots.append(along)
	knots.sort()
	var path := PackedVector3Array()
	var previous := -INF
	for along in knots:
		if along-previous<0.001: continue
		previous=along
		var outer := -INF
		for i in outline.size():
			var p := Vector3(outline[i].x,0,outline[i].y)
			var q := Vector3(outline[(i+1)%outline.size()].x,0,outline[(i+1)%outline.size()].y)
			var pa := p.dot(u)
			var qa := q.dot(u)
			if absf(qa-pa)<0.0001: continue
			var k := (along-pa)/(qa-pa)
			if k>=-0.0001 and k<=1.0001:
				outer=maxf(outer,p.lerp(q,clampf(k,0.0,1.0)).dot(n))
		path.append(u*along+n*outer+Vector3.UP*y)
	return path

## Inset streets cut into the upright mass. Along coordinates follow each face's
## clockwise tangent; every floor and ceiling is part of the continuous stone body.
## Five front streets form a connected switchback district. Quieter side courts
## and deep service streets break up the full-height base without widening it.
static func base_galleries() -> Array:
	var result: Array=[]
	var front := [[-36.0,-76.0,54.0],[-14.0,-76.0,76.0],[8.0,-54.0,76.0],
		[30.0,-76.0,76.0],[52.0,-76.0,54.0]]
	for f in front:
		result.append({"face":0,"y":f[0],"a0":f[1],"a1":f[2],"depth":16.0,"h":16.0})
	for face in [1,2,3]:
		for i in 3:
			result.append({"face":face,"y":-36.0+i*44.0,"a0":-54.0+float(i%2)*16.0,
				"a1":42.0+float(i%2)*12.0,"depth":14.0,"h":16.0})
	for f in [[0,-142.0,-48.0,60.0],[0,-250.0,-74.0,20.0],[0,-358.0,-32.0,72.0],
		[1,-120.0,-48.0,36.0],[1,-230.0,-24.0,54.0],[1,-340.0,-52.0,28.0],
		[2,-160.0,-60.0,32.0],[2,-285.0,-28.0,62.0],
		[3,-198.0,-48.0,40.0],[3,-320.0,-30.0,52.0]]:
		result.append({"face":int(f[0]),"y":float(f[1]),"a0":float(f[2]),"a1":float(f[3]),"depth":14.0,"h":16.0})
	return result

## Front switchback stair halls join the five upper streets, wholly inside the base.
static func base_stairs() -> Array:
	var result: Array=[]
	for i in 4:
		var left := i%2==0
		result.append({"x0":-80.0 if left else 52.0,"x1":-52.0 if left else 80.0,
			"y":-36.0+i*22.0,"z0":58.0,"z1":76.0,"rise":22.0})
	return result

static func base_normal(face: int) -> Vector3:
	return [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][face]

static func base_point(face: int,along: float,y: float,inset: float) -> Vector3:
	var n := base_normal(face)
	var u := Vector3(n.z,0,-n.x)
	var outer := BASE_HALF_Z if face%2==0 else BASE_HALF_X
	return n*(outer-inset)+u*along+Vector3.UP*y

## Axis-aligned negative volumes shared by structural geometry and route checks.
static func base_voids() -> Array:
	var result: Array=[]
	for g in base_galleries():
		var a := base_point(g.face,g.a0,g.y,g.depth)
		var c := base_point(g.face,g.a1,g.y+g.h,0.0)
		result.append(AABB(a.min(c),a.max(c)-a.min(c)))
	for s in base_stairs():
		result.append(AABB(Vector3(s.x0,s.y,s.z0),Vector3(s.x1-s.x0,s.rise+16.0,s.z1-s.z0)))
	return result

## Occupied terrace outer footprint and inner building, all supported by lower mass.
static func terraces() -> Array:
	return [
		{"y":street_y(),"hx":96.0,"hz":76.0,"inner_x":84.0,"inner_z":64.0},
		{"y":garden_y(),"hx":58.0,"hz":44.0,"inner_x":46.0,"inner_z":34.0},
	]

## [x,z,terrace index,width,depth,tall tree]. Keep the through routes >= 2.5 m wide.
static func garden_beds() -> Array:
	return [[-90,-20,0,5.5,26.0,true],[90,-20,0,5.5,26.0,true],
		[-90,20,0,5.5,18.0,true],[90,20,0,5.5,18.0,true],
		[-56,70,0,30.0,4.0,false],[56,70,0,30.0,4.0,false],
		[-44,-70,0,30.0,4.0,true],[44,-70,0,30.0,4.0,false],
		[-52,-7,1,5.5,22.0,true],[52,-7,1,5.5,22.0,true],
		[-29,39,1,22.0,3.5,false],[29,39,1,22.0,3.5,false],
		[-24,-39,1,22.0,3.5,true],[24,-39,1,22.0,3.5,false]]

static func stone_lift() -> Array:
	return [[ground_y(),-0.35],[service_y(),0.05],[street_y(),0.2],[garden_y(),0.5],[crown_y(),0.8]]
static func stone_col(base: Color,p: Vector3,n: Vector3) -> Color:
	return DEEP if absf(n.y)>0.5 else Light.stone(base,n,p.y,stone_lift(),1.0)
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x)>absf(n.z) else WALL
static func figures() -> Array:
	return [Vector3(-48,street_y(),52),Vector3(-14,street_y(),54),Vector3(14,street_y(),52),
		Vector3(48,street_y(),54),Vector3(18,street_y(),71),Vector3(90,street_y(),42),
		Vector3(-90,street_y(),-42),Vector3(-12,garden_y(),39),Vector3(12,garden_y(),39),
		Vector3(52,garden_y(),-23),Vector3(2,garden_y(),38),
		Vector3(-30,-36,70),Vector3(20,-14,69),Vector3(-14,8,70),Vector3(28,30,70),Vector3(-24,52,70),
		Vector3(-78,-25,67),Vector3(78,-3,67),Vector3(-78,19,67),Vector3(78,41,67),
		Vector3(90,8,-12),Vector3(-90,52,15),Vector3(12,-36,-70),
		Vector3(14,-142,70),Vector3(-20,-250,70)]

static func tier_extents(index: int,y: float) -> Vector2:
	var t: Array=tiers()[index]
	var k := (y-float(t[0]))/float(t[1]-t[0])
	return Vector2(lerpf(t[2],t[4],k),lerpf(t[3],t[5],k))
