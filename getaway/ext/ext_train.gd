extends RefCounted
## EXT TRAIN: the stretch of the viaduct nobody draws (owner: outside; DESIGN.md section 12,
## decision 7). The shared train (scripts/actors/train.gd via cornertest/actors/train.gd, placed
## by openworld/lots/handbuilt.gd) runs toward -s and is drawn only from track s 48 down: before
## that it is hidden and then appears whole over openings 2 to 4 ("pops in"). This stand-in is a
## copy of its Body (the same meshes and materials, no script, no beam light) that runs the same
## timetable on the stretch BEFORE the pop: while the shared train is hidden, the stand-in's nose
## is at s = S_TIP_IN + SPEED * (PERIOD - tau), so it rolls in from the viaduct's far end and
## reaches s 48 exactly when the shared train appears there, which it then hides. A pure function
## of Sim.t (the director sets Sim.t = SIM_T0 + s in the scripted phase), so a still equals live.
## The numbers are the shared train's (scripts/actors/train.gd SPEED, PERIOD, S_TIP_IN,
## S_TAIL_OUT); its length and concept phase are read from the instance.

const Sim = preload("res://scripts/sim.gd")

const SPEED := 12.5
const PERIOD := 32.0
const S_TIP_IN := 48.0
const S_TAIL_OUT := -4.0
## the far end of the stand-in's stretch: the viaduct runs to s 307 (cornertest/regions/
## train_bridge.gd), where it ends in THE COURIER's lot (F3, about x 231, d 129); the stand-in's
## nose comes out there, its coaches still inside. With SIM_T0 28.295 that is at story s 12.4 (the
## hall is on screen); at the glass (s 24.6) the nose is at s 154, and it reaches s 48 at s 33.06.
const S_END := 306.0

var train = null         ## the shared train (untyped: its script methods are called by name)
var holder: Node3D = null
var body: Node3D = null


## find the shared train under the city and copy its body under parent; false if there is none
## (the "tower" city mode builds no Kreuzung)
func setup(city: Node3D, parent: Node3D) -> bool:
	if city == null:
		return false
	for n in city.find_children("Train", "Node3D", true, false):
		if n.has_method("pose_xf") and n.get("body") != null:
			train = n
			break
	if train == null:
		return false
	var src = train.get("body")
	if not (src is Node3D):
		train = null
		return false
	body = (src as Node3D).duplicate(Node.DUPLICATE_GROUPS) as Node3D
	if body == null:
		train = null
		return false
	body.name = "Body"
	for ch in body.find_children("*", "Light3D", true, false):
		ch.get_parent().remove_child(ch)
		ch.free()
	holder = Node3D.new()
	holder.name = "TrainStandIn"
	parent.add_child(holder)
	holder.add_child(body)
	body.visible = false
	return true


## the stand-in's nose s at Sim time t, or NAN while it is not shown
func s_at(t: float) -> float:
	if train == null:
		return NAN
	var length: float = float(train.get("length"))
	var s_tip0: float = float(train.get("s_tip0"))
	var t_move := (S_TIP_IN - (S_TAIL_OUT - length)) / SPEED
	var tau0 := (S_TIP_IN - s_tip0) / SPEED
	var tau := fposmod(t + tau0, PERIOD)
	if tau <= t_move:
		return NAN
	var sv := S_TIP_IN + SPEED * (PERIOD - tau)
	return sv if sv <= S_END else NAN


func update(on: bool) -> void:
	if body == null or not is_instance_valid(train):
		return
	var sv := s_at(Sim.t) if on else NAN
	if is_nan(sv):
		body.visible = false
		return
	holder.global_transform = train.global_transform
	body.transform = train.pose_xf(sv)
	body.visible = true


func hide() -> void:
	if body != null:
		body.visible = false
