extends RefCounted
## The upright base is one closed mass with real streets carved into all four faces.
## A shared void plan makes the visible floors, stair halls and collision agree.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")

func build(b) -> void:
	b.fog=1.0
	var tiers := Plan.tiers()
	_base(b)
	for i in range(5,tiers.size()):
		_tier(b,tiers[i])
	_carved_tier(b,4,Plan.PASSAGE_H,Plan.PASSAGE_BACK)

## Partition only at actual recess boundaries. Exposed cell faces form the exact
## surface of the union; buried faces are omitted. Each footprint is clipped to the
## rounded envelope. Merged collision prisms use the identical clipping operation.
func _base(b) -> void:
	var xs: Array[float]=[-Plan.BASE_HALF_X,Plan.BASE_HALF_X]
	var ys: Array[float]=[Plan.ground_y(),Plan.street_y()]
	var zs: Array[float]=[-Plan.BASE_HALF_Z,Plan.BASE_HALF_Z]
	var voids := Plan.base_voids()
	for box: AABB in voids:
		for p in [box.position,box.end]:
			if not xs.has(p.x): xs.append(p.x)
			if not ys.has(p.y): ys.append(p.y)
			if not zs.has(p.z): zs.append(p.z)
	xs.sort()
	ys.sort()
	zs.sort()
	var nx := xs.size()-1
	var ny := ys.size()-1
	var nz := zs.size()-1
	var outline := Plan.base_outline()
	var footprints: Array[PackedVector2Array]=[]
	for z in nz:
		for x in nx:
			footprints.append(_clip_rectangle(outline,xs[x],xs[x+1],zs[z],zs[z+1]))
	var cells := PackedByteArray()
	cells.resize(nx*ny*nz)
	cells.fill(1)
	for box: AABB in voids:
		for y in range(ys.find(box.position.y),ys.find(box.end.y)):
			for z in range(zs.find(box.position.z),zs.find(box.end.z)):
				for x in range(xs.find(box.position.x),xs.find(box.end.x)):
					cells[(y*nz+z)*nx+x]=0
	for y in ny:
		for z in nz:
			for x in nx:
				var idx := (y*nz+z)*nx+x
				if cells[idx]==0: continue
				var shape := footprints[z*nx+x]
				if shape.size()<3: continue
				for k in shape.size():
					var p := shape[k]
					var q := shape[(k+1)%shape.size()]
					# Axis edges are buried unless the adjoining grid cell is empty;
					# new curved-envelope edges always face outside the building.
					if absf(p.x-xs[x])<0.0001 and absf(q.x-xs[x])<0.0001:
						if x>0 and cells[idx-1]!=0: continue
					elif absf(p.x-xs[x+1])<0.0001 and absf(q.x-xs[x+1])<0.0001:
						if x<nx-1 and cells[idx+1]!=0: continue
					elif absf(p.y-zs[z])<0.0001 and absf(q.y-zs[z])<0.0001:
						if z>0 and cells[idx-nx]!=0: continue
					elif absf(p.y-zs[z+1])<0.0001 and absf(q.y-zs[z+1])<0.0001:
						if z<nz-1 and cells[idx+nx]!=0: continue
					var edge := q-p
					_wall(b,Vector3(p.x,ys[y],p.y),Vector3(q.x,ys[y],q.y),ys[y+1],Vector3(edge.y,0,-edge.x).normalized())
				if y==0 or cells[idx-nx*nz]==0:
					_horizontal(b,shape,ys[y],Vector3.DOWN)
				if y==ny-1 or cells[idx+nx*nz]==0:
					_horizontal(b,shape,ys[y+1],Vector3.UP)
	_base_collisions(b,cells,xs,ys,zs)

func _horizontal(b,shape: PackedVector2Array,y: float,normal: Vector3) -> void:
	var vertices := PackedVector3Array()
	for p in shape: vertices.append(Vector3(p.x,y,p.y))
	b.poly(vertices,Plan.DEEP,normal)

## Sutherland–Hodgman clipping against four axis planes preserves convexity and
## common vertices across adjacent cells, including where a gallery meets a curve.
func _clip_rectangle(outline: PackedVector2Array,x0: float,x1: float,z0: float,z1: float) -> PackedVector2Array:
	var result := outline
	for plane in [[0,x0,1.0],[0,x1,-1.0],[1,z0,1.0],[1,z1,-1.0]]:
		var clipped := PackedVector2Array()
		for k in result.size():
			var p := result[k]
			var q := result[(k+1)%result.size()]
			var dp: float=(p[int(plane[0])]-plane[1])*plane[2]
			var dq: float=(q[int(plane[0])]-plane[1])*plane[2]
			if dp>=0.0: clipped.append(p)
			if (dp<0.0 and dq>0.0) or (dp>0.0 and dq<0.0):
				clipped.append(p.lerp(q,dp/(dp-dq)))
		result=clipped
	var clean := PackedVector2Array()
	for point in result:
		if clean.is_empty() or point.distance_squared_to(clean[-1])>0.0000001:
			clean.append(point)
	if clean.size()>1 and clean[0].distance_squared_to(clean[-1])<0.0000001:
		clean.remove_at(clean.size()-1)
	return clean if clean.size()>=3 else PackedVector2Array()

func _wall(b,a: Vector3,c: Vector3,top: float,n: Vector3) -> void:
	var cuts := maxi(1,ceili((top-a.y)/14.0))
	for k in cuts:
		var low := lerpf(a.y,top,float(k)/cuts)
		var high := lerpf(a.y,top,float(k+1)/cuts)
		b.quad(Vector3(a.x,low,a.z),Vector3(c.x,low,c.z),Vector3(c.x,high,c.z),Vector3(a.x,high,a.z),Kit.stone,n)

func _base_collisions(b,cells: PackedByteArray,xs: Array[float],ys: Array[float],zs: Array[float]) -> void:
	var nx := xs.size()-1
	var ny := ys.size()-1
	var nz := zs.size()-1
	var boxes: Array[AABB]=[]
	var previous: Dictionary={}
	for y in ny:
		var used := PackedByteArray()
		used.resize(nx*nz)
		var current: Dictionary={}
		for z in nz:
			for x in nx:
				if used[z*nx+x] or cells[(y*nz+z)*nx+x]==0: continue
				var ex := x+1
				while ex<nx and not used[z*nx+ex] and cells[(y*nz+z)*nx+ex]!=0: ex+=1
				var ez := z+1
				while ez<nz:
					var clear := true
					for xx in range(x,ex):
						if used[ez*nx+xx] or cells[(y*nz+ez)*nx+xx]==0:
							clear=false
							break
					if not clear: break
					ez+=1
				for zz in range(z,ez):
					for xx in range(x,ex): used[zz*nx+xx]=1
				var key := "%s/%s/%s/%s" % [x,ex,z,ez]
				var box_idx: int
				if previous.has(key):
					box_idx=previous[key]
					var old := boxes[box_idx]
					old.size.y=ys[y+1]-old.position.y
					boxes[box_idx]=old
				else:
					box_idx=boxes.size()
					boxes.append(AABB(Vector3(xs[x],ys[y],zs[z]),Vector3(xs[ex]-xs[x],ys[y+1]-ys[y],zs[ez]-zs[z])))
				current[key]=box_idx
		previous=current
	var outline := Plan.base_outline()
	for box in boxes:
		var shape := _clip_rectangle(outline,box.position.x,box.end.x,box.position.z,box.end.z)
		if shape.size()<3: continue
		var vertices := PackedVector3Array()
		for p in shape:
			vertices.append(Vector3(p.x,box.position.y,p.y))
			vertices.append(Vector3(p.x,box.end.y,p.y))
		Kit.convex(b,vertices)

## The gallery is carved from a true frustum: its ceiling, rear volume and flanks
## share the same sloping outside planes. Nothing is stacked on an upright box.
func _carved_tier(b,index: int,clear_height: float,recess_back: float,half_open := -1.0) -> void:
	var t: Array=Plan.tiers()[index]
	var y0: float=t[0]
	var yc := y0+clear_height
	var lo := Plan.tier_extents(index,y0)
	var hi := Plan.tier_extents(index,yc)
	_tier(b,[yc,t[1],hi.x,hi.y,t[4],t[5],0.0])
	_loft(b,_rect(-lo.x,lo.x,-lo.y,recess_back),_rect(-hi.x,hi.x,-hi.y,recess_back),y0,yc)
	if half_open>0:
		_loft(b,_rect(-lo.x,-half_open,recess_back,lo.y),_rect(-hi.x,-half_open,recess_back,hi.y),y0,yc)
		_loft(b,_rect(half_open,lo.x,recess_back,lo.y),_rect(half_open,hi.x,recess_back,hi.y),y0,yc)

func _rect(x0: float,x1: float,z0: float,z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x1,z1),Vector2(x0,z1),Vector2(x0,z0),Vector2(x1,z0)])

func _outline(hx: float,hz: float,c: float) -> PackedVector2Array:
	if c<0.01:
		return _rect(-hx,hx,-hz,hz)
	return PackedVector2Array([Vector2(hx-c,hz),Vector2(-hx+c,hz),Vector2(-hx,hz-c),Vector2(-hx,-hz+c),
		Vector2(-hx+c,-hz),Vector2(hx-c,-hz),Vector2(hx,-hz+c),Vector2(hx,hz-c)])

func _tier(b,t: Array) -> void:
	var lo := _outline(t[2],t[3],t[6])
	var hi := _outline(t[4],t[5],t[6])
	_loft(b,lo,hi,t[0],t[1])

func _loft(b,lo: PackedVector2Array,hi: PackedVector2Array,y0: float,y1: float) -> void:
	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	var hull := PackedVector3Array()
	for k in lo.size():
		bottom.append(Vector3(lo[k].x,y0,lo[k].y))
		top.append(Vector3(hi[k].x,y1,hi[k].y))
		hull.append(bottom[k])
		hull.append(top[k])
	b.poly(bottom,Plan.DEEP,Vector3.DOWN)
	b.poly(top,Plan.DEEP,Vector3.UP)
	for k in lo.size():
		var j := (k+1)%lo.size()
		var edge := bottom[j]-bottom[k]
		var rise := top[k]-bottom[k]
		var n := rise.cross(edge).normalized()
		# Outlines run counterclockwise in X/Z plan; cross(rise,edge) points outward
		# even for off-centre service wings, unlike a radial-origin normal test.
		var cuts := maxi(1,ceili((y1-y0)/14.0))
		for step in cuts:
			var a := float(step)/cuts
			var c := float(step+1)/cuts
			b.quad(bottom[k].lerp(top[k],a),bottom[j].lerp(top[j],a),bottom[j].lerp(top[j],c),bottom[k].lerp(top[k],c),Kit.stone,n)
	Kit.convex(b,hull)
