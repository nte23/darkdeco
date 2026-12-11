extends "res://openworld/lift/lift.gd"
## THE FOOT KIT'S LIFT NODE: the shared lift module (openworld/lift/lift.gd) with the cab's light
## toned for a lift that stands ON A WALK, at eye height (fix round 1, the "orange wash"). Every foot
## lift uses it: the core's spawn_lift() and the hosts' thin actors (press/actors/lift.gd,
## tower/actors/lift.gd) extend this file instead of the module.
## Why: the module paints the cab's light onto the face 7.5 m either side of the slot (a 7 m point
## source) and adds a large crossed halo; on a foot the cab waits at the walk, the housing is only
## 11 m wide, so the whole housing, the shop beside it and the floor turned one flat orange edge to
## edge (judges' frames cas_walk_s / casino_liftdoor; with the cab parked away the walk was slate).
## What changes here (everything else, the ride, gates and safety, is the module's):
##   - the face spill: 2.2 m either side of the slot (was 7.5), a 2.4 m source (was 7), weaker;
##     the cheeks' spill weaker; the light reaches 2 m below and 4 m above the cab only
##   - the cab's back wall: LIT at its foot grading to near dark at its head (was LIT_HOT, a flat
##     over-exposed pane; at eye height beside the door it filled a quarter of the frame);
##     the ceiling strip dimmed (seen from below it read as a hot top face)
##   - the halo: small, one plane; the second plane (seen from the walk it stood in front of the door
##     as a light shaft) is dropped
##   - the doorway's floor spill: a 3 m source over 3.5 m (was 6.5 m over 5.5 m)
## (A request to the module's owner: take these numbers as an option of the module itself.)

const SPILL_SIDE := 2.2
const SPILL_R := 2.4
const SPILL_S := 0.7
const DOOR_R := 3.0
const DOOR_D := 3.5


func _build_carriage(world) -> void:
	carriage = Node3D.new()
	carriage.name = "cab"
	add_child(carriage)
	carriage.basis = _frame()
	var b = _builder(world, carriage, "cab")
	var hw := cab.x * 0.5
	var h := cab.y
	var z0 := -RECESS
	var z1 := -RECESS - cab.z
	var ft := FRAME_T
	var lo := LIT.darkened(0.12)
	var hi := LIT.darkened(0.78)     # fix round 2: the cab's back reads as a glow at its foot, dark above
	var back := func(p: Vector3, _n: Vector3) -> Color:
		return lo.lerp(hi, clampf(p.y / h, 0.0, 1.0))
	var side := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.z - z1) / (z0 - z1), 0.0, 1.0)
		# fix round 2: the side walls darker and darker upward (seen beside the door they filled the frame)
		return CAB_SIDE.darkened(0.35).lerp(CAB_SIDE.darkened(0.72), maxf(t, clampf(p.y / h, 0.0, 1.0)))
	_grid(b, Vector3(-hw + ft, 0, z1), Vector3(2.0 * (hw - ft), 0, 0), Vector3(0, h, 0), 1, 4, back, Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:
		_grid(b, Vector3(s * (hw - ft), 0, z1), Vector3(0, 0, cab.z), Vector3(0, h, 0), 3, 4, side, Vector3(-s, 0, 0))
	b.quad(Vector3(-hw + ft, 0.01, z1), Vector3(hw - ft, 0.01, z1), Vector3(hw - ft, 0.01, z0), Vector3(-hw + ft, 0.01, z0), CAB_FLOOR, Vector3.UP)
	b.quad(Vector3(-hw + ft, h, z1), Vector3(hw - ft, h, z1), Vector3(hw - ft, h, z0), Vector3(-hw + ft, h, z0), CAB_SIDE.darkened(0.6), Vector3.DOWN)
	b.quad(Vector3(-hw * 0.5, h - 0.01, z1 + 0.4), Vector3(hw * 0.5, h - 0.01, z1 + 0.4), Vector3(hw * 0.5, h - 0.01, z1 + 1.0),
		Vector3(-hw * 0.5, h - 0.01, z1 + 1.0), LIT.darkened(0.3), Vector3.DOWN)
	b.fog = 1.0
	var e := 0.02
	for s in [-1.0, 1.0]:
		_box(b, minf(s * hw, s * (hw - ft + e)), maxf(s * hw, s * (hw - ft + e)), -SILL, h + HEADER, z1 - 0.12, z0, FRAME)
	_box(b, -hw + ft - e, hw - ft + e, h + e, h + HEADER, z1 - 0.12, z0, FRAME)
	_box(b, -hw + ft - e, hw - ft + e, -SILL, -e, z1 - 0.12, z0, FRAME)
	_box(b, -hw + ft - e, hw - ft + e, -e, h + e, z1 - 0.12, z1 - e, FRAME)
	_box(b, -hw + ft, hw - ft, 1.04, 1.1, z0 - 0.09, z0 - 0.03, FRAME)
	b.fog = LIGHT_FOG
	# the light it throws: the slot's cheeks and a short reach onto the face either side
	var srcs := [Paint.point(Vector3(0, h * 0.4, z0 + 0.3), SPILL_R, SPILL_S, Light.WARM, 0.5)]
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var sd: float = (spec["slot"] as Vector2).y
	var below := 2.0
	var above := 4.0
	for s in [-1.0, 1.0]:
		Paint.spill(b, Vector3(s * sw, -below, -sd), Vector3(0, 0, sd), Vector3(0, below + above, 0), 4, 10,
			Vector3(-s, 0, 0), srcs, 0.04, LIGHT_FOG, 0.3)
		Paint.spill(b, Vector3(s * sw, -below, 0.0), Vector3(s * SPILL_SIDE, 0, 0), Vector3(0, below + above, 0), 6, 10,
			Vector3(0, 0, 1), srcs, 0.06, LIGHT_FOG, 0.45)
	b.glow(Vector3(0, h * 0.5, z0 + 0.4), 1.6, LIT, 0.22, 2.0, LIGHT_FOG, 0.8, 1.2)
	b.commit()


func _build_gate(world, i: int) -> Dictionary:
	var g: Dictionary = super._build_gate(world, i)
	var old: Node3D = g["spill"]
	var root: Node3D = old.get_parent()
	root.remove_child(old)
	old.free()
	var sw: float = (spec["slot"] as Vector2).x * 0.5
	var sp := Node3D.new()
	root.add_child(sp)
	var bf = _builder(world, sp, "door")
	Paint.spill(bf, Vector3(-sw - 1.2, 0.03, 0.0), Vector3(2.0 * sw + 2.4, 0, 0), Vector3(0, 0, DOOR_D), 10, 8, Vector3.UP,
		[Paint.point(Vector3(0, 1.7, -0.9), DOOR_R, 0.4, Light.WARM, 0.5)], 0.0, LIGHT_FOG)
	bf.commit()
	g["spill"] = sp
	return g
