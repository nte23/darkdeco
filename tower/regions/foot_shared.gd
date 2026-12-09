extends RefCounted
## The casino tower's lower levels from the foot kit (foot/foot.gd; its header is the manual). Only
## the HOST SPEC lives here; the kit builds. Direction B ARCADE STREET, ported to the kit: a covered
## walk at L2 on the main-canyon (south) face, 6 m deep (the getaway's limit: KIT_BRIEF section 5),
## and round the SE corner (a larger corner round the trunk pipe there) on the east face toward THE
## PLAZA (E3), its piers on the root arcade's posts running on to the ground; the liquor shop and the
## cash office's stair door on the south walk, the staff shop, a footbridge stub toward the square and
## a working lift (L1, L2, L4) on the east walk (it stops short of the service dock), the cash door at
## L1 in the west arcade's middle bay. The stone is the shaft's own (tower/regions/shaft.gd
## foot_stone: the arcade's colour up to its top, the shaft's gradient above), cut at its knots.

const Foot = preload("res://foot/foot.gd")
const Plan = preload("res://tower/plan.gd")
const Shaft = preload("res://tower/regions/shaft.gd")


static func spec(shaft) -> Dictionary:
	var l1 := Plan.layer_y(0)
	var l2 := Plan.dock_y()
	var l4 := Plan.entry_y()
	var o := Plan.HALF_SHAFT_A                 # the shaft's outer face: the walk's inner edge
	var dock := Plan.dock_clear()              # (d, y) on the east face; t = -d there
	var bay := Rect2(-Shaft.DOCK_BAY_HW - 0.5, Shaft.ARC_TOP, Shaft.DOCK_BAY_HW * 2.0 + 1.0, Shaft.DOCK_BAY_TOP - Shaft.ARC_TOP)
	var pr := Shaft.PIPE_R + 0.4               # the face pipes pass through the deck
	var po := Plan.HALF_SHAFT_A - Shaft.SLOT * 0.5 + Shaft.PIPE_R + 0.25
	var face := {"o": o, "wall": o, "root": 65.0, "back": 59.5, "depth": 6.0}
	var trunk := func(piers: Array, slits: Array) -> Array:
		# below the arcade's top the piers and the tie band keep B's depth (71 m: the getaway's 6 m
		# limit holds only at and above L2), so they stand in front of the recesses as before
		var r: Array = [{"kind": "piers", "t": piers, "low_top": Shaft.ARC_TOP, "low_front": 70.4},
			{"kind": "coves", "t": piers, "r": 11.0},
			{"kind": "recess", "top": Shaft.ARC_PLINTH, "piers": piers},
			{"kind": "band", "y": -150.0, "piers": piers, "front": 69.8},
			{"kind": "overhang", "y": l2 + 12.0}]
		for s in slits:
			r.append({"kind": "slits", "t": s, "y0": -135.0, "y1": -85.0})
		return r
	var south: Dictionary = face.duplicate()
	south["side"] = "south"
	south["t0"] = -60.0
	south["t1"] = 60.0
	south["parts"] = trunk.call([-20.33, 20.33, 57.5], [-40.6, 40.6]) + [
		{"kind": "shop", "t": -38.0},
		{"kind": "stair", "t": 8.0, "dir": 1.0},
		{"kind": "sign", "t": 0.0, "o": o + 6.0 - 2.6 + 0.05, "y": l2 + 12.9, "text": "THE ARCADE", "h": 1.6},
	]
	var east: Dictionary = face.duplicate()
	east["side"] = "east"
	east["t0"] = 14.0
	east["t1"] = 60.0
	east["keepout"] = [Rect2(-dock.end.x, dock.position.y, dock.size.x, dock.size.y), bay]
	east["parts"] = trunk.call([21.5], [40.0]) + [
		{"kind": "shop", "t": 25.0},
		{"kind": "stub", "t": 39.8, "len": 9.0},
		{"kind": "lift", "id": "casino_foot", "t": 48.0, "back": 55.0, "front": o + 2.8, "y0": Shaft.ARC_SILL, "top": l4 + 14.0,
			"stops": [l1, l2, l4], "ledges": [l1, l4]},
	]
	var west := {"side": "west", "o": Shaft.ARC_O_BACK, "parts": [
		{"kind": "door", "t": 0.0, "y": l1, "o": Shaft.ARC_O_BACK, "h": 30.0, "ledge": [-7.0, 7.0, 6.5]}]}
	# the SE corner: the trunk pipe (r 3.6 at x 61.5, d -61.5) stands in it, so the corner reaches
	# out round it (east of x 60, outside the getaway's box) and a bulge on the east walk passes it
	# (the pipe's blocker is 36 thin slices at its own radius: between it and the south rail the passage at
	# x 59.6-60.4 is only about 0.25 m wider than the walker, a squeeze; route foot/routes/casino_south_east.txt walks it)
	var blockers: Array = [[25.0 - pr, 25.0 + pr, -po - pr, -po + pr], [-35.0 - pr, -35.0 + pr, -po - pr, -po + pr],
		[po - pr, po + pr, -35.0 - pr, -35.0 + pr]]
	blockers.append_array(Foot.disc(Shaft.TRUNK_AT, -Shaft.TRUNK_AT, Shaft.TRUNK_R, 36))
	var st = shaft if shaft != null else Shaft.new()
	return {
		"name": "casino",
		"ground": Plan.ground_y(), "l1": l1, "l2": l2, "l3": Plan.layer_y(2), "l4": l4,
		"stone": func(base: Color, p: Vector3, n: Vector3) -> Color: return st.foot_stone(base, p, n),
		"cuts": Shaft.stone_cuts(),
		"pal": {"WALL": Plan.WALL, "WALL_X": Plan.WALL_X, "PIER": Plan.PIER, "DEEP": Plan.DEEP,
			"EDGE": Color("#3d535c"), "LIT": Plan.LIT, "LIT_HOT": Plan.LIT_HOT},
		"faces": [south, east, west],
		"walk": {
			"along": [{"face": "south", "ends": ["join", "gate"]}, {"face": "east", "ends": ["wall", "join"]}],
			"corners": [["south", "east", {"rect": [o, o + 9.0, -o - 9.0, -o], "parts": [{"kind": "corner_pier"}]}]],
			"rects": [[o + 6.0, o + 9.0, -o, -o + 6.0]],
			"blockers": blockers,
		},
		"figures": [["south", -35.0, o + 3.2, l2, 90.0], ["east", 50.0, o + 2.8 + 2.0, l1, 200.0], ["east", 34.0, o + 4.5, l2, 20.0]],
	}


func build(b) -> void:
	Foot.new().build(b, spec(Shaft.new()))
