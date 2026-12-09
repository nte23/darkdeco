extends RefCounted
## The casino tower's lower levels from the shared foot (foot/foot.gd, direction B: ARCADE STREET).
## Only the HOST SPEC lives here; the module builds. The casino's "below stairs": a covered walk at
## L2 on the main-canyon (south) face and round the corner on the east face toward THE PLAZA (E3),
## its piers standing on the root arcade's posts (the arches stay clear) and running on to the
## ground; the liquor shop and the cash office's stair door on the south walk, the staff shop and a
## footbridge stub toward the square on the east walk (it stops short of the service dock), the
## lift slot on the east face from the L1 staff ledge past the walk to the L4 entry level, the cash
## door at L1 in the west arcade's middle bay. The stone is the shaft's own gradient
## (tower/regions/shaft.gd _amb), so no seam steps.

const Foot = preload("res://foot/foot.gd")
const Plan = preload("res://tower/plan.gd")
const Shaft = preload("res://tower/regions/shaft.gd")

var shaft


func build(b) -> void:
	shaft = Shaft.new()
	var l1 := Plan.layer_y(0)
	var l2 := Plan.dock_y()
	var l4 := Plan.entry_y()
	var dock := Plan.dock_clear()         # (d, y) on the east face; t = -d there
	var bay := Rect2(-Shaft.DOCK_BAY_HW - 0.5, Shaft.ARC_TOP, Shaft.DOCK_BAY_HW * 2.0 + 1.0, Shaft.DOCK_BAY_TOP - Shaft.ARC_TOP)
	var pr := Shaft.PIPE_R + 0.4          # the face pipes and the corner trunk pipe pass through the deck
	var po := Plan.HALF_SHAFT_A - Shaft.SLOT * 0.5 + Shaft.PIPE_R + 0.25
	Foot.new().build(b, {
		"name": "casino",
		"ground": Plan.ground_y(), "l1": l1, "l2": l2, "l4": l4,
		"stone": func(base: Color, p: Vector3, _n: Vector3) -> Color: return Shaft._mul(base, shaft._amb(p.y)),
		"pal": {"WALL": Plan.WALL, "WALL_X": Plan.WALL_X, "PIER": Plan.PIER, "DEEP": Plan.DEEP,
			"EDGE": Color("#3d535c"), "LIT": Plan.LIT, "LIT_HOT": Plan.LIT_HOT},
		"ycuts": [-220.0, -60.0, 60.0, 150.0],
		"walk": {"o0": 60.0, "o1": 71.0},
		"faces": [
			{"face": 1, "t0": -60.0, "t1": 60.0, "ends": ["join", "gate"], "wall": 60.0, "root": 65.0, "back": 59.5,
				"piers": [-20.33, 20.33, 57.5], "haunch": 11.0, "recess_top": Shaft.ARC_PLINTH, "over": l2 + 12.0, "band": -150.0,
				"shop": -38.0, "stair": {"t": 8.0, "dir": 1.0}, "slits": [[-40.6, -135.0, -85.0], [40.6, -135.0, -85.0]]},
			{"face": 2, "t0": 14.0, "t1": 60.0, "ends": ["wall", "join"], "wall": 60.0, "root": 65.0, "back": 59.5,
				"piers": [21.5], "haunch": 11.0, "recess_top": Shaft.ARC_PLINTH, "keepout": [Rect2(-dock.end.x, dock.position.y, dock.size.x, dock.size.y), bay],
				"over": l2 + 12.0, "band": -150.0, "shop": 25.0, "stub": {"t": 39.8, "len": 9.0}, "slits": [[40.0, -135.0, -85.0]]},
		],
		"corners": [[1.0, -1.0]],
		"doors": [{"face": 3, "t": 0.0, "y": l1, "o": Shaft.ARC_O_BACK, "h": 30.0, "ledge": [-7.0, 7.0, 6.5]}],
		"lift": {"face": 2, "t": 48.0, "back": 55.0, "front": 65.5, "y0": Shaft.ARC_SILL, "top": l4 + 14.0,
			"stops": [l1, l2, l4], "ledges": [l1]},
		"signs": [{"face": 1, "t": 0.0, "o": 68.45, "y": l2 + 12.9, "text": "THE ARCADE", "h": 2.4}],
		"blockers": [[25.0 - pr, 25.0 + pr, -po - pr, -po + pr], [-35.0 - pr, -35.0 + pr, -po - pr, -po + pr],
			[po - pr, po + pr, -35.0 - pr, -35.0 + pr],
			[Shaft.TRUNK_AT - 4.3, Shaft.TRUNK_AT + 4.3, -Shaft.TRUNK_AT - 4.3, -Shaft.TRUNK_AT + 4.3]],
		"figures": [[1, -35.0, 63.2, l2, 90.0], [2, 50.0, 68.0, l1, 200.0], [2, 34.0, 67.0, l2, 20.0]],
	})
