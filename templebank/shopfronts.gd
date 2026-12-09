extends RefCounted
## Six distinct Art Deco shop families, reused by the upper passage and inset streets.
## Local x follows the shopfront, z projects from its solid rear wall, y starts at floor.
## All low dressing stays within 1.6m; canopies and projecting signs begin above 6m.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
const GREEN := Color("#294a43")
const GREEN_EDGE := Color("#42635b")
var origin := Vector3.ZERO
var normal := Vector3.BACK
var tangent := Vector3.RIGHT
var lights: Array=[]
var panes: Array=[]
var spec: Dictionary={}


func build(b,at: Vector3,n: Vector3,definition: Dictionary) -> void:
	origin=at
	normal=n
	tangent=Vector3(n.z,0,-n.x)
	spec=definition
	lights=[]
	panes=_windows()
	for pane in panes:
		if pane[4]:
			var source := Paint.segment(_at(pane[0],pane[1]+0.3,1.05),
				_at(pane[0],pane[1]+pane[3]-0.3,1.05),8.5,0.82,Plan.LIT)
			source.d0=2.8
			lights.append(source)
	if _sign_lit():
		var span: float=float(spec.w)*0.32 if int(spec.kind) in [0,3] else 0.0
		var source := Paint.segment(_at(-span,8.0,2.7),_at(span,8.0,2.7),7.0,0.8,Plan.LIT_HOT)
		source.d0=2.4
		lights.append(source)
	match int(spec.kind):
		0: _cafe(b)
		1: _jewel(b)
		2: _tailor(b)
		3: _books(b)
		4: _flowers(b)
		5: _radio(b)
		_: _utility(b)
	for pane in panes:
		_window(b,pane)
	if not lights.is_empty():
		# Every painted patch fades inside this shop's supported wall/floor footprint.
		var width: float=spec.w
		_spill(b,_at(-width*0.5,0.0,0.75),tangent*width,normal*8.0,Vector3.UP)
		_spill(b,_at(-width*0.5,0.02,0.02),tangent*width,Vector3.UP*12.7,normal)


func _windows() -> Array:
	var w: float=spec.w
	var lit := int(spec.glow)==1 or int(spec.glow)==3
	match int(spec.kind):
		0: return [[-w*0.28,0.65,w*0.31,4.6,lit],[w*0.28,0.65,w*0.31,4.6,lit]]
		1: return [[-w*0.32,1.2,w*0.22,5.1,false],[w*0.32,1.2,w*0.22,5.1,lit]]
		2: return [[-w*0.21,0.7,w*0.34,6.6,lit]]
		3: return [[w*0.12,0.65,w*0.61,4.4,lit]]
		4: return [[-w*0.08,0.8,w*0.47,5.1,lit]]
		5: return [[-w*0.25,1.0,w*0.28,3.8,lit],[w*0.14,1.0,w*0.22,5.7,false]]
	return []


func _sign_lit() -> bool:
	return int(spec.glow)==2 or int(spec.glow)==3


func _cafe(b) -> void:
	var w: float=spec.w
	_box(b,-w*0.5,w*0.5,0,6.0,0.02,0.36,Plan.DEEP)
	for side in [-1.0,1.0]:
		var x: float=side*(w*0.5-0.42)
		_box(b,x-0.42,x+0.42,0,6.1,0.32,1.0,Callable(self,"stone"))
	_door(b,0.0,2.8,5.5)
	# A low, broad cantilever canopy with a stepped front fascia, not a tall box.
	_box(b,-w*0.51,w*0.51,6.0,6.55,0.32,2.55,Callable(self,"stone"))
	_box(b,-w*0.45,w*0.45,6.55,8.65,1.9,2.45,Callable(self,"stone"))
	_box(b,-w*0.31,w*0.31,8.65,9.3,1.9,2.45,Callable(self,"stone"))
	_label(b,String(spec.name),0,7.0,2.52,1.65,w*0.83,_sign_lit())
	if _sign_lit():
		_box(b,-w*0.35,w*0.35,6.10,6.28,2.57,2.65,Plan.LIT)
		_spill(b,_at(-w*0.48,6.55,2.46),tangent*w*0.96,Vector3.UP*2.7,normal)


func _jewel(b) -> void:
	var w: float=spec.w
	_box(b,-w*0.5,w*0.5,0,8.0,0.02,0.36,Plan.DEEP)
	for side in [-1.0,1.0]:
		var x: float=side*(w*0.5-0.55)
		_box(b,x-0.55,x+0.55,0,9.0,0.34,0.92,Callable(self,"stone"))
	_door(b,0,3.25,6.0)
	# A broad fan arch above the portal gives the jewellery shop its own silhouette.
	var fan := PackedVector2Array()
	for i in 13:
		var angle := PI-float(i)*PI/12.0
		fan.append(Vector2(cos(angle)*w*0.48,7.1+sin(angle)*3.2))
	_profile(b,fan,0.38,0.9,Callable(self,"stone"))
	for angle in [-60.0,-30.0,0.0,30.0,60.0]:
		var a := deg_to_rad(angle)
		var start := Vector2(sin(a)*1.1,7.15+cos(a)*0.45)
		var end := Vector2(sin(a)*w*0.43,7.15+cos(a)*2.8)
		var offset := Vector2((end-start).y,-(end-start).x).normalized()*0.10
		_profile(b,PackedVector2Array([start-offset,end-offset,end+offset,start+offset]),0.91,1.02,
			Plan.LIT if _sign_lit() and absf(angle)<=30 else Kit.edge)
	_label(b,String(spec.name),0,10.8,0.63,1.35,w*0.92,_sign_lit())
	if _sign_lit():
		_spill(b,_at(-w*0.48,7.1,1.04),tangent*w*0.96,Vector3.UP*3.1,normal)


func _tailor(b) -> void:
	var w: float=spec.w
	_box(b,-w*0.5,w*0.5,0,11.8,0.02,0.36,Plan.DEEP)
	_box(b,-w*0.5,-w*0.5+0.8,0,12.3,0.32,1.0,Callable(self,"stone"))
	_box(b,w*0.5-1.05,w*0.5,0,11.2,0.32,0.9,Callable(self,"stone"))
	_door(b,w*0.27,2.25,5.3)
	_box(b,-w*0.5+0.8,w*0.5-1.05,8.1,9.35,0.33,0.8,Callable(self,"stone"))
	_label(b,String(spec.name),-0.2,8.35,0.86,1.0,w*0.72,false)
	_blade(b,w*0.5-0.5,7.0,5.1,"MODE",_sign_lit())
	# One long side flute reinforces the narrow vertical composition.
	_box(b,-w*0.5+0.25,-w*0.5+0.43,1.2,11.7,1.01,1.08,Kit.edge)


func _books(b) -> void:
	var w: float=spec.w
	_box(b,-w*0.5,w*0.5,0,6.1,0.02,0.36,Plan.DEEP)
	_door(b,-w*0.36,2.9,5.3)
	for side in [-1.0,1.0]:
		var x: float=side*(w*0.5-0.3)
		_box(b,x-0.3,x+0.3,0,6.1,0.32,0.85,Callable(self,"stone"))
	_box(b,-w*0.52,w*0.52,6.0,6.45,0.32,2.3,Callable(self,"stone"))
	# Wide low lettering sits on the canopy's street-facing apron.
	_box(b,-w*0.52,w*0.52,6.45,8.1,1.8,2.3,Callable(self,"stone"))
	_label(b,String(spec.name),0,6.8,2.37,1.15,w*0.94,_sign_lit())
	if _sign_lit():
		_spill(b,_at(-w*0.51,6.45,2.32),tangent*w*1.02,Vector3.UP*1.65,normal)


func _flowers(b) -> void:
	var w: float=spec.w
	_box(b,-w*0.5,w*0.5,0,8.3,0.02,0.36,Plan.DEEP)
	_box(b,-w*0.5,-w*0.5+1.15,0,8.7,0.32,0.9,Callable(self,"stone"))
	_door(b,w*0.34,2.45,5.6)
	_box(b,-w*0.5,w*0.5,6.4,7.0,0.32,1.65,Callable(self,"stone"))
	_label(b,String(spec.name),0,7.55,0.64,1.5,w*0.9,_sign_lit())
	# The plants stand outside the clean glass, in one supported low stone trough.
	_box(b,-w*0.48,-w*0.25,0,0.75,0.4,1.45,Callable(self,"stone"))
	for i in 3:
		var x := lerpf(-w*0.45,-w*0.28,float(i)/2.0)
		for lean in [-1.0,0.0,1.0]:
			var tip := Vector2(x+float(lean)*0.65,2.7-absf(lean)*0.35)
			_profile(b,PackedVector2Array([Vector2(x-0.07,0.73),tip+Vector2(-0.2,-0.45),
				tip,tip+Vector2(0.2,-0.45),Vector2(x+0.07,0.73)]),1.02,1.08,GREEN_EDGE if i==1 else GREEN)
	if int(spec.get("variant",0))%2==0:
		_blade(b,w*0.47,7.0,5.1,"FLORA",_sign_lit())


func _radio(b) -> void:
	var w: float=spec.w
	if _sign_lit():
		var source := Paint.point(_at(-w*0.31,9.0,1.3),4.8,0.8,Plan.LIT)
		source.d0=1.8
		lights.append(source)
	_box(b,-w*0.5,w*0.5,0,7.3,0.02,0.36,Plan.DEEP)
	_door(b,w*0.39,2.1,5.3)
	_box(b,-w*0.5,-w*0.5+0.7,0,7.0,0.35,0.9,Callable(self,"stone"))
	_box(b,-w*0.45,w*0.5,7.0,8.55,0.35,1.1,Callable(self,"stone"))
	_label(b,String(spec.name),w*0.14,7.35,1.16,1.35,w*0.65,_sign_lit())
	# A closed circular badge and a large lightning mark replace another box fascia.
	var cx := -w*0.31
	var circle := PackedVector2Array()
	for i in 24:
		var a := TAU*float(i)/24.0
		circle.append(Vector2(cx+cos(a)*2.3,9.0+sin(a)*2.3))
	_profile(b,circle,0.4,0.9,Callable(self,"stone"))
	var bolt := PackedVector2Array([Vector2(cx+0.5,10.7),Vector2(cx-0.95,8.8),
		Vector2(cx-0.1,8.8),Vector2(cx-0.55,7.4),Vector2(cx+1.0,9.35),Vector2(cx+0.2,9.35)])
	_profile(b,bolt,0.93,1.0,Plan.LIT_HOT if _sign_lit() else Kit.edge)
	if _sign_lit():
		_spill(b,_at(cx-2.25,6.75,1.02),tangent*4.5,Vector3.UP*4.5,normal)


func _utility(b) -> void:
	var w: float=spec.w
	_box(b,-w*0.5,w*0.5,0,9.7,0.02,0.36,Plan.DEEP)
	for x in [-w*0.5+0.4,w*0.5-0.4]:
		_box(b,x-0.4,x+0.4,0,9.7,0.32,0.85,Kit.pier)
	_box(b,-w*0.44,w*0.44,0.1,7.1,0.37,0.44,Plan.GLASS)
	for h in [2.4,4.8]:
		_box(b,-w*0.44,w*0.44,h,h+0.15,0.45,0.51,Kit.pier)
	_box(b,-w*0.5,w*0.5,7.6,9.7,0.32,0.7,Kit.pier)
	_label(b,String(spec.name),0,8.2,0.76,1.1,w*0.86,false)


func _window(b,pane: Array) -> void:
	var x: float=pane[0]
	var y: float=pane[1]
	var w: float=pane[2]
	var h: float=pane[3]
	for edge in [x-w*0.5-0.18,x+w*0.5+0.18]:
		_box(b,edge-0.18,edge+0.18,y-0.25,y+h+0.25,0.35,0.86,Callable(self,"stone"))
	for level in [y-0.25,y+h]:
		_box(b,x-w*0.5,x+w*0.5,level,level+0.25,0.35,0.88,Callable(self,"stone"))
	var p := _at(x-w*0.5,y,0.45)
	b.view_origin=p+normal*1000.0
	if pane[4]:
		b.window(p,p+tangent*w,p+tangent*w+Vector3.UP*h,p+Vector3.UP*h,
			{"color":Plan.LIT,"cols":2 if w>8.0 else 1,"rows":1,"bar":0.017,"intensity":0.9,
			"bottom_boost":0.15,"top_dim":0.23,"mullion":0.14,"fog":1.0})
	else:
		Kit.face(b,p,tangent*w,Vector3.UP*h,normal,Plan.GLASS)


func _door(b,x: float,w: float,h: float) -> void:
	for edge in [x-w*0.5-0.16,x+w*0.5+0.16]:
		_box(b,edge-0.16,edge+0.16,0,h+0.3,0.35,0.9,Callable(self,"stone"))
	_box(b,x-w*0.5,x+w*0.5,h,h+0.3,0.35,0.9,Callable(self,"stone"))
	Kit.face(b,_at(x-w*0.5,0.06,0.45),tangent*w,Vector3.UP*(h-0.06),normal,Plan.GLASS)
	_box(b,x-0.07,x+0.07,0.06,h,0.46,0.54,Kit.pier)


func _label(b,title: String,x: float,y: float,z: float,h: float,max_w: float,lit: bool) -> void:
	var height := minf(h,h*max_w/maxf(0.01,Letters.width(title,h)))
	Letters.emit(b,title,_at(x,y,z),normal,height,Plan.LIT_HOT if lit else Plan.EDGE.lerp(Plan.PIER,0.25),
		{"depth":0.055,"side":Plan.DEEP,"track":0.17})


func _blade(b,x: float,y: float,h: float,title: String,lit: bool) -> void:
	# Two real faces, closed panel and supporting brackets: legible from either side.
	if lit:
		for side in [-1.0,1.0]:
			var hot := Paint.point(_at(x+float(side)*0.4,y+h*0.5,1.85),4.0,0.7,Plan.LIT)
			hot.d0=1.5
			lights.append(hot)
	_box(b,x-0.14,x+0.14,y,y+h,0.7,3.0,Callable(self,"stone"))
	for level in [y+0.25,y+h-0.25]:
		_box(b,x-0.21,x+0.21,level,level+0.18,0.3,3.0,Kit.pier)
	for side in [-1.0,1.0]:
		var n := tangent*float(side)
		var anchor := _at(x+float(side)*0.19,y+h-0.6,1.85)
		Letters.emit_column(b,title,anchor,n,0.74,Plan.LIT_HOT if lit else Plan.EDGE,
			{"depth":0.045,"side":Plan.DEEP,"gap":0.2,"wide":1.5})


func stone(p: Vector3,n: Vector3) -> Color:
	return Plan.DEEP if absf(n.y)>0.5 else Paint.shade(Plan.stone_col(Plan.PIER,p,n),1.0,lights,p,n)


func _at(x: float,y: float,z: float) -> Vector3:
	return origin+tangent*x+Vector3.UP*y+normal*z


func _box(b,x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,shade) -> void:
	var a := _at(x0,y0,z0)
	var c := _at(x1,y1,z1)
	var low := a.min(c)
	var high := a.max(c)
	Kit.box(b,low.x,high.x,low.y,high.y,low.z,high.z,shade,1.5)
	b.solid_box((low+high)*0.5,high-low)


func _profile(b,input: PackedVector2Array,z0: float,z1: float,shade) -> void:
	var pts := input.duplicate()
	var area := 0.0
	for i in pts.size(): area+=pts[i].cross(pts[(i+1)%pts.size()])
	if area<0: pts.reverse()
	var back := PackedVector3Array()
	var front := PackedVector3Array()
	for p in pts:
		back.append(_at(p.x,p.y,z0))
		front.append(_at(p.x,p.y,z1))
	b.poly(back,Plan.DEEP,-normal)
	b.poly(front,shade,normal)
	for i in pts.size():
		var j := (i+1)%pts.size()
		var edge := pts[j]-pts[i]
		var n := (tangent*edge.y-Vector3.UP*edge.x).normalized()
		b.quad(back[i],back[j],front[j],front[i],Plan.DEEP if absf(n.y)>0.5 else shade,n)
	var hull := back.duplicate()
	hull.append_array(front)
	Kit.convex(b,hull)


func _spill(b,o: Vector3,u: Vector3,v: Vector3,n: Vector3) -> void:
	var nx := maxi(2,ceili(u.length()/1.2))
	var ny := maxi(2,ceili(v.length()/1.2))
	var grid: Array=[]
	for j in ny+1:
		var row: Array=[]
		for i in nx+1:
			var sx := float(i)/nx
			var sy := float(j)/ny
			var p := o+u*sx+v*sy
			var warm := Paint.warm(lights,p,n)
			var amount := maxf(warm.r,maxf(warm.g,warm.b))
			var feather := smoothstep(0.0,0.1,sx)*smoothstep(0.0,0.1,1.0-sx)
			feather*=smoothstep(0.0,0.1,sy)*smoothstep(0.0,0.1,1.0-sy)
			var color := Color(0,0,0,0)
			if amount>0.0001:
				color=Color(warm.r/amount,warm.g/amount,warm.b/amount).linear_to_srgb()
				color.a=amount*feather
			row.append([p+n*0.045,color])
		grid.append(row)
	for j in ny:
		for i in nx:
			var p: Array=grid[j][i]
			var q: Array=grid[j][i+1]
			var r: Array=grid[j+1][i+1]
			var s: Array=grid[j+1][i]
			for tri in [[p,q,r],[p,r,s]]:
				for vertex in tri:
					b.glowbuf.add_vertex(vertex[0],n,vertex[1],Vector2.ZERO,Vector2.ZERO,Color(1,0,1,1))
