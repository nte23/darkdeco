extends RefCounted
## A private lantern suite under a ribbed barrel vault. Four stone eagles
## perch on the shoulder below. Each reads as three broad, faceless masses.
const P = preload("res://vale/plan.gd")
const Kit = preload("res://vale/stonework.gd")

func build(b) -> void:
	var k := Kit.new(b)
	var y := P.penthouse()
	k.tier(27,21,4,y,y+3,k.trim)
	k.tier(24,18,3,y+3,y+46,k.wall)
	for n: Vector3 in P.FACES:
		var front := absf(n.z)>0.5
		var face := 18.0 if front else 24.0
		var sep := 12.0 if front else 8.5
		for i: int in [-1,0,1]:
			var width := (9.5 if front else 6.4) if i==0 else (6.6 if front else 4.6)
			var height := 35.0 if i==0 else 28.0
			var lit := front or i==0
			k.bay(n,i*sep,y+6.3,width,height,face,lit,1.0 if i==0 else 0.89)
		k.v_inlay(n,0,y+1.2,sep*2.5,2.6,0.5,face+0.12,k.trim)
	k.tier(25.5,19.5,3,y+46,y+48,k.trim)
	# A curved roof set into two shouldered end gables. Three graduated roof
	# ribs travel over the barrel and end on both cornices.
	var vault := PackedVector2Array([Vector2(-24,0),Vector2(24,0)])
	for j in 25:
		var a := PI*j/24.0
		vault.append(Vector2(cos(a)*24,1+sin(a)*21))
	k.profile(Vector3.BACK,Vector2(0,y+48),vault,-18,18,k.pier)
	for z in [-17.8,0,17.8]:
		var expanded := PackedVector2Array()
		for q in vault:
			expanded.append(Vector2(q.x*1.035,q.y*1.07))
		k.profile(Vector3.BACK,Vector2(0,y+48),expanded,float(z)-0.58,float(z)+0.58,k.trim)
	# A recessed shell of bronze rays ornaments the front and rear gables.
	for n: Vector3 in [Vector3.BACK,Vector3.FORWARD]:
		var spring := y+49.0
		var field := PackedVector2Array()
		for j in 33:
			var a := PI*j/32.0
			field.append(Vector2(20.3*cos(a),17.0*sin(a)))
		k.profile(n,Vector2(0,spring),field,18.45,18.55,Kit.Palette.DEEP)
		for j in 11:
			var a := deg_to_rad(6.0+16*j)
			var c := a+deg_to_rad(7)
			var ray := PackedVector2Array([Vector2(cos(a)*4.0,sin(a)*3.1),
				Vector2(cos(a)*20.0,sin(a)*16.7),Vector2(cos(c)*20.0,sin(c)*16.7),
				Vector2(cos(c)*4.0,sin(c)*3.1)])
			k.profile(n,Vector2(0,spring),ray,18.56,18.72,k.trim)
		k.v_inlay(n,0,spring-0.8,7.0,2.6,0.55,18.83,k.trim)
	# Shallow crest in place of a needle spire.
	k.tier(6.5,8,2,y+67,y+73,k.pier)
	k.tier(4,5,1.4,y+73,P.summit(),k.trim)
	for sx: float in [-1,1]:
		for sz: float in [-1,1]:
			_eagle(b,k,Vector3(sx*30.7,P.garden()-0.7,sz*26.7),Vector3(sx,0,sz).normalized())

func _eagle(b,k: Kit,foot: Vector3,outward: Vector3) -> void:
	# A blunt brow, downturned beak and one folded wing on each flank; no facial carving.
	var side := Vector3.UP.cross(outward)
	var chest := PackedVector2Array([Vector2(-2,0),Vector2(1.7,0),Vector2(3.2,3.8),
		Vector2(3.42,6.45),Vector2(3.98,7.0),Vector2(4.72,7.0),Vector2(5.0,6.5),
		Vector2(5.38,6.55),Vector2(5.6,7.31),Vector2(5.49,7.79),Vector2(4.8,8.05),
		Vector2(4.55,8.59),Vector2(3.08,8.87),Vector2(2.12,8.82),Vector2(1,8.25),
		Vector2(0.6,6.8),Vector2(-1,5.3),Vector2(-2.2,2)])
	var wing := PackedVector2Array([Vector2(-2.15,0.85),Vector2(-0.9,0.9),Vector2(2.0,4.5),
		Vector2(2.2,5.7),Vector2(1.3,6.0),Vector2(-0.45,5.3),Vector2(-2.0,3.1)])
	for i in 3:
		var shape := chest if i==0 else wing
		var offset := 0.0 if i==0 else (1.35 if i==1 else -1.35)
		var thickness := 1.3 if i==0 else 0.35
		var near := PackedVector3Array()
		var far := PackedVector3Array()
		for q in shape:
			var p := foot+outward*q.x+Vector3.UP*q.y
			near.append(p+side*(offset+thickness))
			far.append(p+side*(offset-thickness))
		b.loft(near,far,k.pier if i==0 else k.wall)
