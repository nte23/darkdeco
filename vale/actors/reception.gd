extends Node3D
## Pairs foxtrot through small turns while the other guests converse at the rail.
## All figures and poses use the existing game rig and simulation clock.
const Rig = preload("res://scripts/actors/person_rig.gd")
const Guests = preload("res://tower/actors/terrace_people.gd")
const Sim = preload("res://scripts/sim.gd")
const P = preload("res://vale/plan.gd")
const Band = preload("res://vale/regions/music.gd")
var pianist: Rig
var bassist: Rig
var dancers: Array = []
var conversations: Array = []

func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var shared := Rig.person_material(world)
	var rim: ShaderMaterial = shared.duplicate()
	rim.set_shader_parameter("key_edge",0.48)
	rim.set_shader_parameter("lit_add",Vector3(0.31,0.18,0.07))
	world.mats["person"] = rim
	for upper: bool in [false,true]:
		var edge := P.terrace_edge(upper)
		var floor_y := edge[0].y
		var z := edge[0].z
		var groups := [Vector2(-7,4.9),Vector2(4,4.1)] if upper else [Vector2(-11,5),Vector2(-1.5,6.7),Vector2(9,4.5)]
		for group in groups:
			var center := Vector3(group.x,floor_y,z+group.y)
			for partner in 2:
				var rig := _guest(world,partner==0)
				dancers.append([rig,center,1.33+center.x*0.06,partner])
		var table_x := 14.0 if upper else 20.0
		for sign_value: float in [-1,1]:
			for j in 3:
				var rig := _guest(world,j==1)
				var a := TAU*j/3.0+0.4
				rig.position = Vector3(sign_value*table_x+sin(a)*1.3,floor_y,z+4+cos(a)*1.3)
				rig.rotation.y = a+PI
				conversations.append(rig)
	pianist = _guest(world,false)
	pianist.position = Vector3(Band.PIANO_X,P.ballroom(),P.BALLROOM_DEPTH+3.83)
	pianist.rotation.y = PI
	pianist.cfg["seat_h"] = 0.50
	bassist = _guest(world,false)
	bassist.position = Vector3(Band.BASS_X+0.29,P.ballroom(),P.BALLROOM_DEPTH+3.64)
	bassist.rotation.y = -0.5
	world.mats["person"] = shared
	_pose(Sim.t)

func _guest(world, dress: bool) -> Node3D:
	var cfg: Dictionary = (Guests.WOMAN if dress else Guests.MAN).duplicate()
	cfg["detail"] = 1
	cfg["key"] = Vector3(0.35,0.45,-0.8)
	var rig := Rig.new()
	rig.setup(world,cfg)
	add_child(rig)
	return rig

func _process(_delta: float) -> void:
	_pose(Sim.t)

func _pose(t: float) -> void:
	if pianist != null:
		# Use the rig's seated base and play above the keyboard with both hands.
		pianist.pose_sit(0)
		for hand in 2:
			pianist.elbows[hand].rotation.x -= 0.07*sin(t*6.4+hand*PI)
		bassist.pose_walk(0,0,0,{"arms":39+3*sin(t*4),"lean":1.5+sin(t*2)})
	for pair in dancers:
		var rig: Rig = pair[0]
		var phase: float = t*0.19+pair[2]
		var a: float = phase+int(pair[3])*PI
		var center: Vector3 = pair[1]
		rig.position = center+Vector3(sin(phase*1.7)*0.55+sin(a)*0.49,0,cos(a)*0.49)
		rig.rotation.y = a+PI
		rig.pose_walk(t*0.72+pair[2]+float(pair[3])*0.5,0.27,0.5,{"arms":45,"bank":sin(phase)*2.5})
	for i in conversations.size():
		var rig: Rig = conversations[i]
		rig.pose_walk(0,0,0,{"breath":sin(t*1.2+i),"arms":-8.0-6.0*sin(t*0.7+i)})
