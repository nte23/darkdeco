extends RefCounted
## One static occupant preview, using the game's detective at his normal scale.
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Seated = preload("res://casino/actors/players.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
const GRIPS := [Vector3(0.98, 1.52, 0.27), Vector3(0.98, 1.52, 0.83)]
# The detective's eye line sits just below his brow/hat brim. This point is
# neck-local, so the existing seated pose determines the view without moving the rig.
const EYE_LOCAL := Vector3(0.0, 0.13, 0.13)
const HEAD_PATH := NodePath("pelvis/torso/neck")


static func eye_position(rig: Node3D) -> Vector3:
	return (rig.get_node(HEAD_PATH) as Node3D).to_global(EYE_LOCAL)


static func build(world, vehicle: Node3D, geometry: Node3D, fog_weight := 0.0) -> Node3D:
	var rig := PersonRig.new()
	rig.name = "Driver"
	vehicle.add_child(rig)
	# A small extra hip setback follows the more reclined back pad.
	rig.position = Vector3(1.09 + Cockpit.SEAT_SHIFT.x * geometry.scale.x,
		Cockpit.FLOOR * geometry.scale.y, 0.55 * geometry.scale.z)
	rig.rotation.y = -PI * 0.5  # rig +Z faces the vehicle's nose (-X)
	var seat_h := (0.50 + Cockpit.SEAT_SHIFT.y) * geometry.scale.y + 0.02
	var hip_y := rig.position.y + seat_h + 0.07
	# Keep flat feet on the heel pads while the hip moves down and back.
	var legs := PersonRig.leg_ik(0.484 * geometry.scale.y + PersonRig.ANKLE_H - hip_y,
		rig.position.x - 0.87 * geometry.scale.x)
	var cfg := PersonRig.detective_look({
		# Hip stays 9 cm above the scaled cushion; limbs retain their real dimensions.
		"seat_h": seat_h, "thigh_fwd": rad_to_deg(legs.x), "knee_flex": rad_to_deg(legs.y),
		"portrait": true, "lean": -18.0, "head_pitch": 8.0, "head_yaw": 0.0,
		"hem_front": 0.40, "hem_back": 0.17, "hem_side": 0.235,
		# The established player palette from scripts/actors/people.gd.
		"coat": "#16191c", "hat": "#18140f", "skin": PersonRig.DETECTIVE_SKIN, "hand": "#4b4140",
		"hair": "#16120e", "sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"trousers": "#1a1512", "shoes": "#120d0a",
		"fog": fog_weight, "rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0,
		"key": Vector3(-0.4, 0.8, 0.4),
	})
	rig.setup(world, cfg)
	# Reuse the seated coat drape and arm reach; the pose stays fixed for inspection.
	Seated.sit(rig, 0.0)
	for hand in 2:
		var target := rig.to_local(geometry.to_global(GRIPS[hand]))
		Seated.reach(rig, hand, target, 20.0)
	return rig
