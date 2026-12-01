extends RefCounted
## A small house band on the deeper supper terrace. Positions are shared with
## the performers so the instruments, bench and rigs stay together as L7 moves.
const P = preload("res://vale/plan.gd")
const Kit = preload("res://vale/stonework.gd")
const PIANO_X := -6.8
const BASS_X := -4.7
const EBONY := Color("#12191c")
const KEY := Color("#a8a398")

func build(b) -> void:
	var y := P.ballroom()
	var z := P.BALLROOM_DEPTH + 3.2
	# A baby grand with a single curved flank and a low, raised lid.
	var outline := PackedVector2Array([Vector2(-0.74,0.0), Vector2(0.74,0),
		Vector2(0.74,-0.46), Vector2(0.63,-0.62), Vector2(0.26,-0.81),
		Vector2(0.04,-1.30), Vector2(-0.14,-1.47), Vector2(-0.53,-1.52),
		Vector2(-0.71,-1.37), Vector2(-0.74,-1.18)])
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	var rim := PackedVector3Array()
	for q in outline:
		var p := Vector3(PIANO_X+q.x,y+1,z+q.y)
		upper.append(p)
		lower.append(p-Vector3.UP*0.27)
		rim.append(p+Vector3.UP*(0.05+0.38*(q.x+0.74)))
	b.loft(upper,lower,EBONY)
	var under_lid := PackedVector3Array()
	for p in rim:
		under_lid.append(p-Vector3.UP*0.028)
	b.loft(rim,under_lid,Kit.Metal)
	for q in [Vector2(-0.56,-0.13), Vector2(0.56,-0.13), Vector2(-0.35,-1.32)]:
		b.post(Vector3(PIANO_X+q.x,y,z+q.y),0.74,0.10,EBONY)
	b.box(Vector3(PIANO_X-0.64,y+0.75,z),Vector3(PIANO_X+0.64,y+0.80,z+0.20),KEY)
	for i in 12:
		var x := PIANO_X-0.57+0.10*i
		b.box(Vector3(x,y+0.80,z),Vector3(x+0.04,y+0.83,z+0.11),EBONY)
	b.box(Vector3(PIANO_X-0.36,y+0.42,z+0.43),Vector3(PIANO_X+0.36,y+0.50,z+0.83),EBONY)
	b.post(Vector3(PIANO_X,y,z+0.63),0.43,0.14,EBONY)
	# Double bass in profile. The two curved bouts and long fingerboard read at guest scale.
	var k := Kit.new(b)
	var instrument_z := z+0.86
	var bouts := PackedVector2Array([Vector2(-0.09,0.19), Vector2(-0.24,0.24), Vector2(-0.32,0.40),
		Vector2(-0.30,0.58), Vector2(-0.17,0.72), Vector2(-0.15,0.82), Vector2(-0.23,0.94),
		Vector2(-0.23,1.08), Vector2(-0.14,1.18), Vector2(-0.06,1.24), Vector2(0.06,1.24),
		Vector2(0.15,1.18), Vector2(0.24,1.08), Vector2(0.24,0.94), Vector2(0.15,0.81),
		Vector2(0.17,0.72), Vector2(0.30,0.59), Vector2(0.32,0.42), Vector2(0.24,0.25), Vector2(0.09,0.19)])
	k.profile(Vector3.BACK,Vector2(BASS_X,y),bouts,instrument_z-0.16,instrument_z,k.trim)
	b.post(Vector3(BASS_X,y,instrument_z-0.06),0.23,0.035,Kit.Metal)
	b.beam(Vector3(BASS_X,y+0.74,instrument_z+0.02),Vector3(BASS_X+0.12,y+1.93,instrument_z),0.065,0.055,EBONY)
