extends "res://scripts/actors/train.gd"
## openworld/rail/train_sets.gd: BUILDS THE WORLD TRAIN'S CARS (rail build step 4) from the game's
## streamliner, scripts/actors/train.gd, which this script extends: its hull(), build_loco() (the
## bullet-nosed power car), COACH_ROWS / COACH_COLS, gangway(), undercarriage(), the window colour
## WIN2_COL and the window rhythm, and the painted headlight of station/actors/train.gd. Nothing of
## the train is modelled anew. What is new (PLAN.md section 4):
##   - each car is its own node (placed by its two bogie points, openworld/rail/consist.gd);
##   - the power car also runs reversed (the trailing end of a double-ended set);
##   - the window band is lit on BOTH sides, window band and halo with fog weight FOG (0.6);
##   - the headlight (lens and halo, no SpotLight) on the LEADING car only, a dim amber marker on
##     the trailing end, never red;
##   - the MAIL's vans: no windows, one lit door slit per side;
##   - the H set's power cars are lower (Plan.H_TRAIN_H_MAX): a vertical scale H_SCALE on the
##     power car's shape (cowl 5.70 -> about 5.27 m), coaches with the lower roof (COACH2_DY).
## Used only as a builder: it is never added to the tree and never moves anything itself.
##
## Car frame (as scripts/actors/train.gd): +X forward (toward the set's nose), +Y up from the rail
## top, the car's front end at x 0, its rear end at x = -len.

const Builder = preload("res://scripts/builder.gd")
const Plan = preload("res://openworld/rail/plan.gd")
const Consist = preload("res://openworld/rail/consist.gd")
const Station = preload("res://station/plan.gd")

const FOG := 0.6                       ## fog weight of the window band, the slits and the halos
const H_SCALE := 5.27 / 5.7            ## the H power car's vertical scale (cowl top 5.27 <= 5.30)
const GW_REACH := 0.45                 ## the gangway reaches this far into the car ahead (covers the outer side in curves)
const CAM_LAYER := 1 << 3              ## openworld/speeder/collisions.gd FLIGHT_LAYER (station/actors/train.gd)
const CAM_BOX_H := 4.7                 ## the camera box: rail top .. 4.7 m, half width 1.7 (as the adapter)
const CAM_BOX_HW := 1.7
const MARKER_COL := "#a16f4d"          ## the trailing marker's lens: dim amber (the painting's #a16f4d)
const MARKER_HALO := "#c58557"

var mats: Dictionary = {}


func _init(p_mats: Dictionary = {}) -> void:
	mats = p_mats
	fr = Via.frame()
	s_tip0 = Via.fs_at_u(fr, NOSE_TIP_U, W_C)
	# the paint frame of the station's own adapter (station/actors/train.gd xf0 = pose_at(0) on its
	# south track running west): colours are unfogged for the same point, so both trains match
	var fwd := Vector3(-1, 0, 0)
	xf0 = Transform3D(Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP)),
		Vector3(0.0, Station.deck_y() + Station.RAIL_TOP, -float(Station.TRACK_DS[0])))


## Build one car of type ("power", "power_rev", "coach", "van") and length into a new node.
## lead / tail: this car carries the headlight / the trailing marker. kind: "U", "MAIL", "H".
## first: the set's first car (no gangway ahead of it).
func build_car(type: String, length: float, kind: String, lead: bool, tail: bool, first: bool) -> Node3D:
	var car := Node3D.new()
	car.name = type
	var shape := Node3D.new()
	shape.name = "shape"
	car.add_child(shape)
	var h_low := kind == "H"
	b = Builder.new(shape, "rail_train", mats, {})
	b.view_origin = Vector3(0.0, 3.0, -1000.0)
	match type:
		"power", "power_rev":
			build_loco(0.0, -length)
			undercarriage(0.0, -length)
			var bas := Basis.IDENTITY
			var org := Vector3.ZERO
			if type == "power_rev":
				bas = Basis(Vector3.UP, PI)
				org = Vector3(-length, 0.0, 0.0)
			if h_low:
				bas = bas * Basis.from_scale(Vector3(1.0, H_SCALE, 1.0))
			shape.transform = Transform3D(bas, org)
		"coach":
			_coach(0.0, -length, COACH2_DY)
			undercarriage(0.6, -length)
		"van":
			_van(0.0, -length)
			undercarriage(0.6, -length)
	b.commit()
	b = null
	if not first:
		# the gangway ahead of this car, in the car's own frame (it turns with the car)
		var gw := Node3D.new()
		gw.name = "gangway"
		car.add_child(gw)
		b = Builder.new(gw, "rail_train", mats, {})
		b.view_origin = Vector3(0.0, 3.0, -1000.0)
		gangway(Consist.GAP + GW_REACH, -0.05)
		b.commit()
		b = null
	var ky := H_SCALE if (h_low and type.begins_with("power")) else 1.0
	if lead:
		_lamp(car, Vector3(-0.45, 3.2 * ky, 0.0), true)
	if tail:
		if type == "power_rev":
			_lamp(car, Vector3(-length + 0.45, 3.2 * ky, 0.0), false)
		else:
			_lamp(car, Vector3(-length - 0.05, 2.6, 0.0), false)
	_camera_box(car, length)
	return car


## A coach: the streamliner's coach hull (COACH_ROWS / COACH_COLS) and its lit windows on BOTH
## sides, the window rhythm of scripts/actors/train.gd's coaches 2.. (width, pitch, first window
## offset), centred on the coach.
func _coach(x0: float, x1: float, dy: float) -> void:
	var rows: Array = []
	var ys: Array = []
	for r in COACH_ROWS:
		var y: float = r[0] + (dy if r[0] > 1.0 else 0.0)
		rows.append([y, r[1]])
		ys.append(y)
	hull(x0, x1, rows, [], _band_paint(ys), {}, 0.45)
	var g := Consist.geo()
	var pitch: float = g["pitch"]
	var ww: float = g["win_w"]
	var off: float = g["win_off"]
	var span := (x0 - x1) - 2.0 * off
	var n := int(floor((span - ww) / pitch)) + 1
	var first := x0 - ((x0 - x1) - ((n - 1) * pitch + ww)) * 0.5
	var y0: float = 2.17 + dy + 0.02
	var y1: float = 3.5 + dy - 0.02
	for side in [-1.0, 1.0]:
		var z: float = side * (HW + 0.015)
		var zf: float = side * (HW + 0.01)
		b.view_origin = Vector3(0.0, 3.0, side * 1000.0)
		for k in n:
			var xa := first - k * pitch
			var xb := xa - ww
			q(Vector3(xa + 0.12, y0 - 0.1, zf), Vector3(xb - 0.12, y0 - 0.1, zf), Vector3(xb - 0.12, y1 + 0.1, zf),
				Vector3(xa + 0.12, y1 + 0.1, zf), "#1a1610", Vector3(0, 0, side))
			b.window(Vector3(xa, y0, z), Vector3(xb, y0, z), Vector3(xb, y1, z), Vector3(xa, y1, z),
				{"color": WIN2_COL, "bottom_boost": 0.3, "top_dim": 0.32, "fog": FOG, "intensity": 1.0})
	b.view_origin = Vector3(0.0, 3.0, -1000.0)


## A mail van: the coach hull with no windows; one lit door slit on each side, mid van.
func _van(x0: float, x1: float) -> void:
	var rows: Array = []
	var ys: Array = []
	for r in COACH_ROWS:
		var y: float = r[0] + (COACH2_DY if r[0] > 1.0 else 0.0)
		rows.append([y, r[1]])
		ys.append(y)
	hull(x0, x1, rows, [], _band_paint(ys), {}, 0.45)
	var xm := (x0 + x1) * 0.5
	var hw := 0.2
	var y0 := 0.95
	var y1 := 3.25
	for side in [-1.0, 1.0]:
		var z: float = side * (HW + 0.015)
		var zf: float = side * (HW + 0.01)
		b.view_origin = Vector3(0.0, 3.0, side * 1000.0)
		q(Vector3(xm + hw + 0.12, y0 - 0.1, zf), Vector3(xm - hw - 0.12, y0 - 0.1, zf), Vector3(xm - hw - 0.12, y1 + 0.1, zf),
			Vector3(xm + hw + 0.12, y1 + 0.1, zf), "#1a1610", Vector3(0, 0, side))
		b.window(Vector3(xm + hw, y0, z), Vector3(xm - hw, y0, z), Vector3(xm - hw, y1, z), Vector3(xm + hw, y1, z),
			{"color": WIN_COL[0], "bottom_boost": 0.3, "top_dim": 0.32, "fog": FOG, "intensity": 0.9})
	b.view_origin = Vector3(0.0, 3.0, -1000.0)


## scripts/actors/train.gd build_coach()'s strip painting (COACH_COLS by height).
func _band_paint(ys: Array) -> Callable:
	return func(y: float, _x: float, _front: bool) -> Color:
		if y < 0.0:
			return Color("#15232c")
		for i in range(ys.size() - 1):
			if y < ys[i + 1]:
				return Color(COACH_COLS[i])
		return Color(COACH_COLS[COACH_COLS.size() - 1])


## The painted headlight (station/actors/train.gd _headlight: lens and halo, facing forward) or the
## trailing end's dim amber marker (a small lens and a weak halo, facing back).
func _lamp(car: Node3D, at: Vector3, head: bool) -> void:
	var n := Node3D.new()
	n.name = "Headlight" if head else "Marker"
	car.add_child(n)
	if head:
		# local +Z of this node = the car's forward (+X): the halo quads face forward
		n.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), at)
	else:
		n.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), at)
	var g := Builder.new(n, "train_headlight", mats, {})
	g.view_origin = Vector3(0, 0, 1000)
	var lens := PackedVector3Array()
	var rx := 0.31 if head else 0.16
	var ry := 0.47 if head else 0.22
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		lens.append(Vector3(cos(a) * rx, sin(a) * ry, 0.0))
	if head:
		g.poly(lens, {"all": "#ffe7bd", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
		g.glow(Vector3.ZERO, 1.2, "#ffcf8f", 0.5, 2.4, FOG, 0.9, 1.05)
		g.glow(Vector3.ZERO, 0.5, "#fff0d0", 0.9, 1.6, FOG, 0.8, 1.1)
	else:
		g.poly(lens, {"all": MARKER_COL, "fog": FOG, "light": 0.0}, Vector3(0, 0, 1))
		g.glow(Vector3.ZERO, 0.6, MARKER_HALO, 0.3, 2.4, FOG, 1.0, 1.0)
	g.commit()


## The walking camera's stop: a flight-layer box over the car (station/actors/train.gd _camera_box),
## moving with it; the actor switches its layer off while the car is hidden.
func _camera_box(car: Node3D, length: float) -> void:
	var body := AnimatableBody3D.new()
	body.name = "camera_box"
	body.sync_to_physics = false
	body.collision_layer = 0
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length + Consist.GAP, CAM_BOX_H, CAM_BOX_HW * 2.0)
	cs.shape = box
	body.add_child(cs)
	car.add_child(body)
	body.position = Vector3(-length * 0.5 + Consist.GAP * 0.5, CAM_BOX_H * 0.5, 0.0)
