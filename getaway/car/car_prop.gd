extends RefCounted
## HERO CAR as a --gw-prop for the car owner's sheets (studio, hall, city): the body of
## car_body.gd in a fixed state, with the game's seated detective (speeder/driver.gd's seat and
## pose) in the getaway's dark faceless look, unless the look ends in "-nodriver".
## look: "<set>[-<state>][-nodriver]", e.g. "studio-drive", "hall-display", "city-damaged";
## states: car_state.gd preset() (display, ignite, idle, drive, boost, damaged, warm).
const Body = preload("res://getaway/car/car_body.gd")
const State = preload("res://getaway/car/car_state.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Seated = preload("res://casino/actors/players.gd")
const Cockpit = preload("res://speeder/cockpit.gd")


static func build(world, parent: Node3D, look: String = "studio") -> Node3D:
	var parts := look.split("-")
	var set_name := String(parts[0])
	var state := String(parts[1]) if parts.size() > 1 else "drive"
	var city := set_name == "city"
	var root := Body.build(world, parent, 1.0)
	State.apply(root, State.preset(state, city))
	if not look.ends_with("-nodriver"):
		driver(world, root, 1.0 if city else 0.0)
	return root


## the speeder's seated detective (speeder/driver.gd: the same seat, pose and grips at the
## speeder's 0.8), in the getaway's dark faceless look (no pale face)
static func driver(world, root: Node3D, fogw: float) -> Node3D:
	var sc := 0.8
	var rig := PersonRig.new()
	rig.name = "PropDriver"
	root.add_child(rig)
	rig.position = Vector3(1.09 + Cockpit.SEAT_SHIFT.x * sc, Cockpit.FLOOR * sc, 0.55 * sc)
	rig.rotation.y = -PI * 0.5
	var seat_h := (0.50 + Cockpit.SEAT_SHIFT.y) * sc + 0.02
	var hip_y := rig.position.y + seat_h + 0.07
	var legs := PersonRig.leg_ik(0.484 * sc + PersonRig.ANKLE_H - hip_y, rig.position.x - 0.87 * sc)
	var cfg := PersonRig.detective_look({
		"seat_h": seat_h, "thigh_fwd": rad_to_deg(legs.x), "knee_flex": rad_to_deg(legs.y),
		"lean": -18.0, "head_pitch": 8.0, "head_yaw": 0.0,
		"hem_front": 0.40, "hem_back": 0.17, "hem_side": 0.235,
		"coat": "#141a1e", "hat": "#11161a", "skin": "#1a1f22", "hand": "#1c2226",
		"hair": "#101519", "sweater": "#171d21", "shirt": "#22292d", "tie": "#161b1f",
		"trousers": "#12171a", "shoes": "#0d1114",
		"fog": fogw, "rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0,
		"key": Vector3(-0.4, 0.8, 0.4),
	})
	rig.setup(world, cfg)
	Seated.sit(rig, 0.0)
	var grips := [Vector3(0.98, 1.52, 0.27), Vector3(0.98, 1.52, 0.83)]
	for hand in 2:
		Seated.reach(rig, hand, rig.to_local(root.to_global(grips[hand] * sc)), 20.0)
	return rig
