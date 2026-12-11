extends RefCounted
## THE HERO CAR, the director's module "car" (owner: car; getaway/DESIGN.md sections 4, 5;
## notes: getaway/notes/car.md). setup(d) builds the body once (car_body.gd) under d.car_mount
## and registers it (d.set_car_body: the director hides the stand-in, keeps the body on the mount
## through the scripted part and moves it under the speeder's assembly at the hand-over).
## update(c) sets the states (car_state.gd) as a pure function of the frame: c.car_k while
## c.phase is "script"; after the hand-over lamps on, damage as at the hand-over, the lift glows
## from the real speed.

## setup needs no city (d.car_mount, d.world, d.clock, d.stage.fx_hall): set up before the
## city is built, so the hero car (not the stand-in) is in the opening picture
const EARLY := true

const Body = preload("res://getaway/car/car_body.gd")
const State = preload("res://getaway/car/car_state.gd")
const Glow = preload("res://getaway/car/car_glow.gd")

const SPILL_GAIN := 0.11     ## the beams' painted spill on the hall's floor (additive peak)
const SPILL_LEN := 14.0
## the lamps' mid point in the pivot frame (car_body.gd LAMP through the mount: Y -90 deg,
## BODY_PIVOT): x = -z_model, y = y_model - 0.93, z = x_model - 0.3428
const LAMP_PIVOT := Vector3(0.0, -0.13, -3.248)

var d
var body: Node3D
var g2_s := 15.3          ## story time of the gate W (the held picture that breathes)
var warmed := false
var spill: MeshInstance3D      ## the beams' spill on the hall floor (hall-local, floor paint)
var spill_root: Node3D


func setup(p_d) -> void:
	d = p_d
	if d.car_mount == null:
		print("[getaway] car: no car mount, nothing built")
		return
	var t0 := Time.get_ticks_msec()
	body = Body.build(d.world, d.car_mount, 1.0)
	d.set_car_body(body)
	g2_s = _gate_s("G2", g2_s)
	State.apply(body, State.display())
	if d.stage != null and d.stage.fx_hall != null:
		spill_root = Node3D.new()
		spill_root.name = "CarSpill"
		d.stage.fx_hall.add_child(spill_root)
		spill = Glow.beam(spill_root, "floor_spill", Vector3.ZERO, Vector3(0.0, 0.0, -1.0), SPILL_LEN, 0.55, 3.6,
			Body.BEAM_NEAR, Body.BEAM_FAR, 1.7, 1.3)
		Glow.flat_beam(spill, Vector3(1.0, 0.0, 0.0))
		spill.layers = 1 << 19
	print("[getaway] car: hero car built in %d ms (gate G2 at s %.2f); sill y %.3f at z %.2f, flank z %.3f at the seat" % [
		Time.get_ticks_msec() - t0, g2_s, Body.hull_y(Body.DRV_POS.x, Body.WELL_RZ), Body.WELL_RZ, Body.side_z(Body.DRV_POS.x, 0.62)])


func _gate_s(id: String, fallback: float) -> float:
	if d.clock == null or not (d.timeline is Dictionary):
		return fallback
	for e in (d.timeline as Dictionary).get("QTES", []):
		if String(e[0]) == id:
			return float(d.clock.s_of(float(e[3])))
	return fallback


## 1 at the gate (the clock held there), 0 half a second either side
func gate_w(s: float) -> float:
	return smoothstep(g2_s - 0.5, g2_s, s) * (1.0 - smoothstep(g2_s, g2_s + 0.5, s))


func update(c) -> void:
	if body == null or not is_instance_valid(body):
		return
	var city: bool = String(c.set_id) == "city"
	var k: Dictionary = c.car_k if c.car_k is Dictionary else {}
	var st: Dictionary
	if String(c.phase) == "script":
		st = State.from_k(k, c.s, c.q, c.idle, gate_w(c.s), city)
	else:
		st = State.after(k, c.s, c.q, (c.car_v as Vector3).length(), city)
	State.apply(body, st)
	_spill(c, st)


## the beams' spill on the hall floor: a flat fan from under the lamps along the heading, by the
## lamps' strength, fading as the car rises off the floor (pure in c.car and the state)
func _spill(c, st: Dictionary) -> void:
	if spill == null or not is_instance_valid(spill):
		return
	if String(c.set_id) != "hall" or String(c.phase) != "script":
		Glow.set_gain(spill, 0.0)
		return
	var xl: Transform3D = (c.hall_xf as Transform3D).affine_inverse() * (c.car as Transform3D)
	var fwd: Vector3 = -xl.basis.z
	fwd.y = 0.0
	var lamp: float = 0.5 * (minf(float(st.get("lamp_L", 0.0)), 1.0) + minf(float(st.get("lamp_R", 0.0)), 1.0))
	if fwd.length() < 0.2 or lamp <= 0.0:
		Glow.set_gain(spill, 0.0)
		return
	fwd = fwd.normalized()
	var lp: Vector3 = xl * LAMP_PIVOT
	var h := maxf(lp.y, 0.0)
	var o := Vector3(lp.x, 0.004, lp.z) + fwd * 0.5
	spill_root.transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), o)
	Glow.set_gain(spill, SPILL_GAIN * lamp * (1.0 - smoothstep(1.2, 5.5, h)))


func release(_d) -> void:
	Glow.set_gain(spill, 0.0)


func restart(_d) -> void:
	if body != null and is_instance_valid(body):
		State.apply(body, State.display())
	Glow.set_gain(spill, 0.0)


## the warm-up behind the title card: every piece of every state drawn once
func warm(_d) -> void:
	if body != null and is_instance_valid(body):
		State.apply(body, State.preset("warm"))
		Glow.set_gain(spill, 0.05)
		warmed = true
