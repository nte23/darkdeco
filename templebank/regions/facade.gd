extends RefCounted
## Deco dress follows each battered wall plane. Broad stepped reliefs, a monumental
## portal and grouped glazing keep the temple silhouette clear; no projecting decks.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
var portal_sources: Array = []
var corner_sources: Array = []


func build(b) -> void:
	b.fog = 1.0
	var tiers := Plan.tiers()
	_base(b,Plan.base_tier())
	_shopping_tier(b,tiers[4])
	_sanctuary(b,tiers[5])
	var t: Array=tiers[6]
	for f in 4:
		var half: float=t[4] if f%2==0 else t[5]
		for sign_side in [-1.0,1.0]:
			_panel(b,t,f,sign_side*half*0.62,1.5,t[0],t[1]-0.7,0.35,Kit.pier)
		_window(b,t,f,0,t[0]+3.0,2.1,14.0,f==0)


func _base(b,t: Array) -> void:
	# Broad ribs sit on the rounded perimeter itself. Straight pinned-on corner fins
	# and a rectangular brow would float outside the new outline, so neither is used.
	_rounded_base_ribs(b,t[0]+5.0,t[1]-3.0)
	for f in 4:
		var half: float=t[4] if f%2==0 else t[5]
		# Long dark strips inhabit solid intervals between the deep gallery clusters.
		# The upper street district is kept wholly free for its actual cut openings.
		for side in [-1.0,1.0]:
			var along: float=side*half*0.32
			var width := 2.4 if side<0 else 1.8
			for band in [[0.08,0.21],[0.31,0.47],[0.59,0.75],[0.82,0.88]]:
				var y0 := lerpf(Plan.ground_y(),Plan.service_y(),band[0])
				var y1 := minf(Plan.service_y()-54.0,lerpf(Plan.ground_y(),Plan.service_y(),band[1]))
				for span in _base_clear(f,along,width,y0,y1):
					if span[1]-span[0]>=16.0:
						_window(b,t,f,along,span[0],width,span[1]-span[0],false)


func _rounded_base_ribs(b,y0: float,y1: float) -> void:
	var outline := Plan.base_outline()
	for i in outline.size():
		var a := outline[i]
		var c := outline[(i+1)%outline.size()]
		var edge := c-a
		var n := Vector2(edge.y,-edge.x).normalized()
		var angle := rad_to_deg(atan2(absf(n.y),absf(n.x)))
		# Two full arc facets per corner, almost five metres wide. They lie clear of
		# the gallery ends and stair atria; the intervening curved stone stays plain.
		if absf(angle-28.125)>0.1 and absf(angle-61.875)>0.1:
			continue
		var section := PackedVector2Array([a+n*0.55,c+n*0.55,c-n*0.05,a-n*0.05])
		Kit.extrude(b,section,y0,y1,Kit.pier,14.0)
		var hull := PackedVector3Array()
		for point in section:
			hull.append(Vector3(point.x,y0,point.y))
			hull.append(Vector3(point.x,y1,point.y))
		Kit.convex(b,hull)


func _base_clear(face: int,along: float,width: float,y0: float,y1: float) -> Array:
	var clear: Array=[[y0,y1]]
	for gallery in Plan.base_galleries():
		if gallery.face!=face or along+width*0.5<gallery.a0-1.0 or along-width*0.5>gallery.a1+1.0:
			continue
		var result: Array=[]
		var low: float=gallery.y-2.0
		var high: float=gallery.y+gallery.h+2.0
		for span in clear:
			if span[1]<=low or span[0]>=high:
				result.append(span)
			else:
				if span[0]<low:
					result.append([span[0],low])
				if span[1]>high:
					result.append([high,span[1]])
		clear=result
	return clear


func _shopping_tier(b,t: Array) -> void:
	var y: float=t[0]
	for f in 4:
		var low := y+19.0
		var top: float=t[1]-3.0
		for side in [-1.0,1.0]:
			var corner_edge: bool= (f==0 and side>0) or (f==1 and side<0)
			var a: float=side*(_span(t,f,low)-20.5) if corner_edge else side*_span(t,f,low)*0.82
			var c: float=side*(_span(t,f,top)-20.5) if corner_edge else side*_span(t,f,top)*0.82
			_panel(b,t,f,a,3.8,low,top,0.65,Kit.pier,c)
			_panel(b,t,f,a-side*1.3,0.32,low+3.0,top-1.0,0.71,Kit.edge,c-side*1.3)
		var half: float=t[4] if f%2==0 else t[5]
		_panel(b,t,f,0,half*2.0-8.0,t[1]-2.0,t[1]-0.8,0.24,Kit.pier)
		# Six intentional strips, unequal in width and height: no grid of small panes.
		var offsets := [-0.55,-0.34,-0.14,0.14,0.34,0.55]
		var lows := [23.0,18.0,30.0,21.0,28.0,19.0]
		var heights := [28.0,39.0,24.0,33.0,26.0,38.0]
		var widths := [2.2,3.8,1.8,1.8,3.8,2.2]
		for i in offsets.size():
			var along: float=_span(t,f,y+57.0)*offsets[i]
			_window(b,t,f,along,y+lows[i],widths[i],heights[i],false)
			if (f==0 and i==1) or (f==2 and i==4) or (f==3 and i==0):
				var start: float=y+lows[i]+(4.0 if f==0 else 10.0)
				_window(b,t,f,along,start,widths[i],11.0,true,0.07)
		_step_mark(b,t,f,0,t[1]-23.0,5.0,11.0)
	_glass_corner(b,t)


## A substantial southeast curtain wall wraps the real sloping corner. All panes,
## broad mullions and end caps follow both the wall batter and the converging edges.
func _glass_corner(b,t: Array) -> void:
	var y0: float=t[0]+21.0
	var y1: float=t[0]+57.0
	corner_sources=[]
	for f in [0,1]:
		var side := 1.0 if f==0 else -1.0
		var low := y0+2.0 if f==0 else y0+20.0
		var high := low+14.0
		var n := _normal(t,f)
		var a := _at(t,f,side*(_span(t,f,low)-15.0),low)+n*0.85
		var c := _at(t,f,side*(_span(t,f,high)-15.0),high)+n*0.85
		corner_sources.append(Paint.segment(a,c,8.0,0.48,Plan.LIT))
	for f in [0,1]:
		var side := 1.0 if f==0 else -1.0
		var glass := Plan.GLASS.lerp(Plan.EDGE,0.24 if f==0 else 0.28)
		_corner_panel(b,t,f,side,9.16,18.0,y0,y1,0.08,glass)
		# One warm large pane on each face; the remaining wrap stays clean cool glass.
		var low := y0+2.0 if f==0 else y0+20.0
		_corner_pane(b,t,f,side,15.0,5.5,low,low+14.0)
		var frame := Callable(self,"_corner_frame")
		for inset in [0.35,6.15,12.15,18.15]:
			_corner_panel(b,t,f,side,inset,0.38,y0-0.4,y1+0.4,0.25,frame)
		for h in [y0,y0+18.0,y1]:
			_corner_panel(b,t,f,side,9.16,18.4,h-0.22,h+0.22,0.25,frame)
		# Clip the painted falloff to real stone beside the glazing, never over the edge.
		var n := _normal(t,f)
		var u := Vector3(_cardinal(f).z,0,-_cardinal(f).x)
		var along0 := side*(_span(t,f,y0)-21.0)
		var along1 := side*(_span(t,f,y1)-21.0)
		var up := _up(t,f)+u*(along1-along0)/(y1-y0)
		Kit.spill(b,_at(t,f,along0-2.0,y0)+n*0.03,u*4.0,up*(y1-y0),n,corner_sources)
	var a := _at(t,0,_span(t,0,y0),y0)+Vector3(0.08,0,0.08)
	var c := _at(t,0,_span(t,0,y1),y1)+Vector3(0.08,0,0.08)
	Kit.beam(b,a,c,0.34,0.34,Callable(self,"_corner_frame"))


func _corner_panel(b,t: Array,face: int,side: float,inset: float,width: float,y0: float,y1: float,depth: float,shade) -> void:
	_panel(b,t,face,side*(_span(t,face,y0)-inset),width,y0,y1,depth,shade,side*(_span(t,face,y1)-inset))


func _corner_pane(b,t: Array,face: int,side: float,inset: float,width: float,y0: float,y1: float) -> void:
	var n := _normal(t,face)
	var u := Vector3(_cardinal(face).z,0,-_cardinal(face).x)
	var a := _at(t,face,side*(_span(t,face,y0)-inset)-width*0.5,y0)+n*0.10
	var d := _at(t,face,side*(_span(t,face,y1)-inset)-width*0.5,y1)+n*0.10
	b.view_origin=a+n*1000.0
	b.window(a,a+u*width,d+u*width,d,{"color":Plan.LIT,"cols":1,"rows":1,
		"bar":0.018,"intensity":0.84,"bottom_boost":0.16,"top_dim":0.20,"fog":1.0})


func _corner_frame(p: Vector3,n: Vector3) -> Color:
	return Plan.DEEP if absf(n.y)>0.5 else Paint.shade(Plan.stone_col(Plan.PIER,p,n),1.0,corner_sources,p,n)


func _sanctuary(b,t: Array) -> void:
	var y := Plan.garden_y()
	var face_n := _normal(t,0)
	portal_sources = []
	for side in [-1.0,1.0]:
		var low := _at(t,0,side*3.5,y+1.0)+face_n*1.6
		portal_sources.append(Paint.segment(low,low+_up(t,0)*23.0,11.0,0.48,Plan.LIT))
	for f in 4:
		var half: float = t[4] if f%2==0 else t[5]
		for sign_side in [-1.0,1.0]:
			_panel(b,t,f,sign_side*(_span(t,f,y)-5.0),2.6,y,y+57.0,0.55,Kit.pier,sign_side*(_span(t,f,y+57.0)-4.0))
			_panel(b,t,f,sign_side*(_span(t,f,y+2.0)-6.0),0.28,y+2.0,y+54.0,0.61,Kit.edge,sign_side*(_span(t,f,y+54.0)-5.0))
		if f!=0:
			for k in [-1.0,1.0]:
				_window(b,t,f,k*half*0.43,y+9.0,2.0,31.0,f==1 and k<0)
			_step_mark(b,t,f,0,y+37.0,4.0,13.0)
	# Extra sanctuary windows stay clear of the great portal and its name above.
	for side in [-1.0,1.0]:
		_window(b,t,0,side*20.0,y+7.0,3.0,28.0,false)
	_window(b,t,0,20.0,y+13.0,3.0,8.0,true,0.07)
	for f in [1,2,3]:
		var half: float=t[4] if f%2==0 else t[5]
		_window(b,t,f,0,y+5.0,2.6,26.0,false)
		for side in [-1.0,1.0]:
			_window(b,t,f,side*half*0.72,y+8.0,1.6,20.0,false)
	# Nested, stepped portal: the dark centre reads as a deep opening in the mass.
	_panel(b,t,0,0,22.0,y+0.02,y+30.0,0.08,Callable(self,"_portal_dark"))
	_panel(b,t,0,0,15.0,y+30.0,y+35.0,0.08,Callable(self,"_portal_dark"))
	for side in [-1.0,1.0]:
		_panel(b,t,0,side*11.7,2.2,y,y+31.0,1.0,Callable(self,"_portal_stone"))
		_panel(b,t,0,side*8.15,2.2,y+30.0,y+36.2,1.0,Callable(self,"_portal_stone"))
		_panel(b,t,0,side*9.15,0.36,y+1.0,y+29.0,0.8,Kit.edge)
	_panel(b,t,0,0,18.5,y+35.0,y+37.2,1.0,Callable(self,"_portal_stone"))
	for side in [-1.0,1.0]:
		_panel(b,t,0,side*10.0,5.6,y+29.2,y+31.4,1.0,Callable(self,"_portal_stone"))
	_window(b,t,0,0,y+1.0,7.0,24.0,true,0.15)
	# A human-scale pair of doors under the tall glazed bank hall.
	_panel(b,t,0,0,0.26,y+1.0,y+7.0,0.28,Plan.DEEP)
	_panel(b,t,0,0,7.0,y+7.0,y+7.28,0.28,Plan.DEEP)
	var n := _normal(t,0)
	var up := _up(t,0)
	var anchor := _at(t,0,0,y+43.5)+n*0.12
	Letters.emit(b,"AUREL BANK",anchor,n,5.4,Plan.LIT_HOT,
		{"up":up.normalized(),"depth":0.12,"side":Plan.PIER,"track":0.12,"stroke":0.105})
	var glow := Paint.segment(anchor-Vector3.RIGHT*17.0+n*0.4,anchor+Vector3.RIGHT*17.0+n*0.4,7.0,0.24,Plan.LIT)
	Kit.spill(b,_at(t,0,-21.0,y+39.0),Vector3.RIGHT*42.0,up*16.0,n,[glow])
	# Entry light belongs on the solid roof in front of the portal, never beyond its edge.
	var floor_src := Paint.segment(Vector3(0,y+1,34.8),Vector3(0,y+5,34.8),8.0,0.58,Plan.LIT)
	Kit.spill(b,Vector3(-8,y+0.01,34.5),Vector3.RIGHT*16.0,Vector3.BACK*9.0,Vector3.UP,[floor_src])


func _portal_dark(p: Vector3,n: Vector3) -> Color:
	return Paint.shade(Plan.DEEP,1.0,portal_sources,p,n)
func _portal_stone(p: Vector3,n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.PIER,p,n),1.0,portal_sources,p,n)


## The four actual wall planes: all detail follows the batter rather than floating
## in front of it. Explicit extrusion normals close every raised stone panel.
func _cardinal(face: int) -> Vector3:
	return [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][face]
func _slope(t: Array,face: int) -> float:
	var ix := 3 if face%2==0 else 2
	return float(t[ix+2]-t[ix])/float(t[1]-t[0])
func _up(t: Array,face: int) -> Vector3:
	return Vector3.UP+_cardinal(face)*_slope(t,face)
func _normal(t: Array,face: int) -> Vector3:
	return (_cardinal(face)-Vector3.UP*_slope(t,face)).normalized()
func _at(t: Array,face: int,along: float,y: float) -> Vector3:
	# South/north depth is z; east/west depth is x.
	var ix := 3 if face%2==0 else 2
	var half := lerpf(t[ix],t[ix+2],(y-float(t[0]))/float(t[1]-t[0]))
	var n := _cardinal(face)
	return n*half+Vector3(n.z,0,-n.x)*along+Vector3.UP*y


func _span(t: Array,face: int,y: float) -> float:
	var ix := 2 if face%2==0 else 3
	return lerpf(t[ix],t[ix+2],(y-float(t[0]))/float(t[1]-t[0]))


func _panel(b,t: Array,face: int,along: float,w: float,y0: float,y1: float,depth: float,shade,along_top := INF) -> void:
	var n := _normal(t,face)
	var c := _cardinal(face)
	var u := Vector3(c.z,0,-c.x)
	var upper_along := along if is_inf(along_top) else along_top
	var a := _at(t,face,along-w*0.5,y0)-n*0.03
	var d := _at(t,face,upper_along-w*0.5,y1)-n*0.03
	var q := [a,a+u*w,d+u*w,d]
	var e := n*(depth+0.03)
	var count := maxi(1,ceili((y1-y0)/8.0))
	for j in count:
		var low: Vector3=q[0].lerp(q[3],float(j)/count)+e
		var high: Vector3=q[0].lerp(q[3],float(j+1)/count)+e
		b.quad(low,low+u*w,high+u*w,high,shade,n)
	b.quad(q[0],q[1],q[2],q[3],shade,-n)
	for j in 4:
		var k := (j+1)%4
		var side_n: Vector3=(q[k]-q[j]).cross(n).normalized()
		b.quad(q[j],q[k],q[k]+e,q[j]+e,Plan.DEEP if absf(side_n.y)>0.5 else shade,side_n)
	# Any relief meeting an occupied terrace must block exactly where its visible
	# stone projects: notably portal jambs and the upper sanctuary's corner ribs.
	if absf(y0-Plan.garden_y())<0.05 or absf(y0-Plan.street_y())<0.05:
		var hull := PackedVector3Array()
		for p in q:
			hull.append(p)
			hull.append(p+e)
		Kit.convex(b,hull)


func _window(b,t: Array,face: int,along: float,y: float,w: float,h: float,lit: bool,offset := 0.06) -> void:
	var n := _normal(t,face)
	var c := _cardinal(face)
	var u := Vector3(c.z,0,-c.x)
	var up := _up(t,face)
	var o := _at(t,face,along-w*0.5,y)+n*offset
	b.view_origin=o+n*1000.0
	if lit:
		b.window(o,o+u*w,o+u*w+up*h,o+up*h,
			{"color":Plan.LIT,"cols":1,"rows":3,"bar":0.018,"intensity":1.0,
			"bottom_boost":0.20,"top_dim":0.24,"mullion":0.16,"fog":1.0})
		var centre := _at(t,face,along,y)+n*(offset+0.45)
		var src := Paint.segment(centre+up*0.4,centre+up*(h-0.4),5.0,0.5,Plan.LIT)
		Kit.spill(b,_at(t,face,along-w*0.5-4.5,y-3.5)+n*(offset+0.01),u*(w+9.0),up*(h+7.0),n,[src])
	else:
		Kit.face(b,o,u*w,up*h,n,Plan.GLASS)


func _step_mark(b,t: Array,face: int,along: float,y: float,w: float,h: float) -> void:
	# A single stair-step emblem is shared by the roof-comb and the lower banks.
	for side in [-1.0,1.0]:
		_panel(b,t,face,along+side*w*0.5,0.65,y,y+h*0.5,0.20,Kit.pier)
		_panel(b,t,face,along+side*w*0.25,0.65,y+h*0.5,y+h,0.20,Kit.pier)
		_panel(b,t,face,along+side*w*0.375,w*0.25+0.6,y+h*0.5-0.4,y+h*0.5+0.4,0.20,Kit.pier)
	_panel(b,t,face,along,w*0.5+0.65,y+h-0.4,y+h+0.4,0.20,Kit.pier)
