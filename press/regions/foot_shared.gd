extends RefCounted
## THE COURIER's lower levels from the shared foot (foot/foot.gd, direction B: ARCADE STREET).
## Only the HOST SPEC lives here; the module builds. The newspaper's "below stairs": a covered walk
## at L2 on the main-canyon (south) and plaza (west) faces, in front of the printing hall's great
## windows (the deck passes them; piers, coves and furniture keep out of the window bays); the
## EARLY EDITION shop, the night-shift stair door, a footbridge stub west toward THE PLAZA (E3),
## the lift slot from the walk to the L4 lobby beside the doorstep, the night door at L1 on the
## north face; below L1 the walk's piers run on to the ground with an arched tie band and slit
## pairs. The stone is the hall's own ramp (press/regions/hall.gd _ramp), so no seam steps.

const Foot = preload("res://foot/foot.gd")
const Plan = preload("res://press/plan.gd")
const Hall = preload("res://press/regions/hall.gd")
const Light = preload("res://tower/light.gd")

var hall


func build(b) -> void:
	hall = Hall.new()
	hall.gy = Plan.ground_y()
	hall.Y1 = Plan.dock_y()
	hall.Y3 = Plan.body_y0()
	var l2 := Plan.layer_y(1)
	var win: Array = []       # the great window bays (t), all faces alike
	for tc in Hall.WIN_T:
		win.append(Rect2(float(tc) - Hall.WIN_W * 0.5 - 0.5, -12.0, Hall.WIN_W + 1.0, 112.0))
	var srcs: Array = []      # the great windows light the walk in front of them
	for face in [1, 3]:
		for tc in Hall.WIN_T:
			srcs.append(Light.area(Foot.w3(face, float(tc), Plan.HALF_HALL - Hall.GLASS_IN + 0.1, 54.0), Foot.n3(face),
				Foot.t3(face) * 5.5, Vector3(0, 42.0, 0), 0.75, 6.0))
	Foot.new().build(b, {
		"name": "THE COURIER",
		"ground": Plan.ground_y(), "l1": Plan.dock_y(), "l2": l2, "l4": Plan.entry_y(),
		"stone": func(base: Color, p: Vector3, _n: Vector3) -> Color: return hall._ramp(p.y, base.lightened(0.07)),
		"pal": {"WALL": Plan.WALL, "WALL_X": Plan.WALL_X, "PIER": Plan.PIER, "DEEP": Plan.DEEP,
			"EDGE": Color("#3d535c"), "LIT": Plan.LIT, "LIT_HOT": Plan.LIT_HOT},
		"ycuts": [Plan.dock_y() - Hall.COURSE_H, Plan.body_y0()],
		"sources": srcs,
		"walk": {"o0": 60.5, "o1": 68.0},
		"faces": [
			{"face": 1, "t0": -60.5, "t1": 60.5, "ends": ["gate", "join"], "wall": 59.2, "root": 56.0, "back": 57.0,
				"piers": [-58.0, -39.0, -13.0, 13.0, 39.0], "keepout": win, "over": 101.0, "band": -100.0,
				"shop": -13.0, "stair": {"t": 14.5, "dir": -1.0}, "slits": [[-26.0, -62.0, -20.0], [26.0, -62.0, -20.0]]},
			{"face": 3, "t0": -60.5, "t1": 60.5, "ends": ["join", "wall"], "wall": 59.2, "root": 56.0, "back": 57.0,
				"piers": [-39.0, -13.0, 13.0, 39.0, 58.0], "keepout": win, "over": 101.0, "band": -100.0,
				"shop": -13.0, "stair": {"t": 36.5, "dir": 1.0}, "stub": {"t": 13.0, "len": 9.0}, "slits": [[0.0, -62.0, -20.0]]},
		],
		"corners": [[-1.0, -1.0]],
		"doors": [{"face": 0, "t": 13.0, "y": Plan.dock_y(), "o": 59.2, "h": 26.0, "ledge": [6.0, 20.0, 6.0]}],
		"lift": {"face": 1, "t": 39.0, "back": 47.0, "front": 63.5, "y0": l2 - 6.0, "top": Plan.entry_y() + 14.0,
			"stops": [l2, Plan.entry_y()]},
		"signs": [{"face": 1, "t": -13.0, "o": 65.45, "y": 101.9, "text": "EARLY EDITION", "h": 2.4}],
		"figures": [[1, -10.5, 62.6, l2, 95.0], [1, 14.0, 61.0, l2 + 3.6, 180.0], [3, 10.0, 65.5, l2, 300.0]],
	})
