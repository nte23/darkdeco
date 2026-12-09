extends RefCounted
## THE COURIER's lower levels from the foot kit (foot/foot.gd; its header is the manual). Only the
## HOST SPEC lives here; the kit builds. Direction B ARCADE STREET, ported to the kit: a covered walk
## at L2 (5 m deep from the hall's pier fronts) on the main-canyon (south) and plaza (west) faces, in
## front of the printing hall's great windows (keep-outs: piers, coves and furniture keep out of the
## window bays); the EARLY EDITION shop, the night-shift stair door, a footbridge stub west toward
## THE PLAZA (E3), a working lift from the walk to a ledge at L4 beside the doorstep, the night door
## at L1 on the north face; below L1 the walk's piers run on to the ground with a tie band and slit
## pairs. The stone is the hall's own (press/regions/hall.gd foot_stone), cut at its knots.

const Foot = preload("res://foot/foot.gd")
const Plan = preload("res://press/plan.gd")
const Hall = preload("res://press/regions/hall.gd")
const Light = preload("res://tower/light.gd")


static func spec() -> Dictionary:
	var l2 := Plan.layer_y(1)
	var l4 := Plan.entry_y()
	var po := Plan.HALF_HALL + Hall.PROUD_P      # the hall's pier fronts: the walk's inner edge
	var wall := Plan.HALF_HALL + Hall.PIER_OUT   # its base band: furniture stands against it
	var win: Array = []       # the great window bays (t), all faces alike
	for tc in Hall.WIN_T:
		win.append(Rect2(float(tc) - Hall.WIN_W * 0.5 - 0.5, -12.0, Hall.WIN_W + 1.0, 112.0))
	var srcs: Array = []      # the great windows light the walk in front of them
	for side in [1, 3]:
		for tc in Hall.WIN_T:
			srcs.append(Light.area(Foot.w3(side, float(tc), Plan.HALF_HALL - Hall.GLASS_IN + 0.1, 54.0), Foot.n3(side),
				Foot.t3(side) * 5.5, Vector3(0, 42.0, 0), 0.75, 6.0))
	var face := {"o": po, "wall": wall, "root": 56.0, "back": 57.0, "t0": -60.5, "t1": 60.5, "keepout": win}
	var trunk := func(piers: Array, slits: Array) -> Array:
		var r: Array = [{"kind": "piers", "t": piers}, {"kind": "coves", "t": piers},
			{"kind": "recess", "piers": piers}, {"kind": "band", "y": -100.0, "piers": piers},
			{"kind": "overhang", "y": 101.0}]
		for s in slits:
			r.append({"kind": "slits", "t": s, "y0": -62.0, "y1": -20.0})
		return r
	var south: Dictionary = face.duplicate()
	south["side"] = "south"
	south["parts"] = trunk.call([-58.0, -39.0, -13.0, 13.0, 39.0], [-26.0, 26.0]) + [
		{"kind": "shop", "t": -13.0},
		{"kind": "stair", "t": 14.5, "dir": -1.0},
		{"kind": "lift", "id": "courier", "t": 39.0, "back": 47.0, "front": po + 2.5, "y0": l2 - 6.0, "top": l4 + 14.0,
			"stops": [l2, l4], "ledges": [l4]},
		{"kind": "sign", "t": -13.0, "o": po + Foot.DEPTH - 2.6 + 0.05, "y": 101.9, "text": "EARLY EDITION", "h": 1.6},
	]
	var west: Dictionary = face.duplicate()
	west["side"] = "west"
	west["parts"] = trunk.call([-39.0, -13.0, 13.0, 39.0, 58.0], [0.0]) + [
		{"kind": "shop", "t": -13.0},
		{"kind": "stair", "t": 36.5, "dir": 1.0},
		{"kind": "stub", "t": 13.0, "len": 9.0},
	]
	var north := {"side": "north", "o": wall, "parts": [
		{"kind": "door", "t": 13.0, "y": Plan.dock_y(), "o": wall, "h": 26.0, "ledge": [6.0, 20.0, 6.0]}]}
	return {
		"name": "THE COURIER",
		"ground": Plan.ground_y(), "l1": Plan.dock_y(), "l2": l2, "l3": Plan.layer_y(2), "l4": l4,
		"stone": func(base: Color, p: Vector3, n: Vector3) -> Color: return Hall.foot_stone(base, p, n),
		"cuts": Hall.stone_cuts(),
		"pal": {"WALL": Plan.WALL, "WALL_X": Plan.WALL_X, "PIER": Plan.PIER, "DEEP": Plan.DEEP,
			"EDGE": Color("#3d535c"), "LIT": Plan.LIT, "LIT_HOT": Plan.LIT_HOT},
		"sources": srcs,
		# THE BRIDGE's opening (openworld/plan.gd TOWER_KEEP_CLEAR, world x 190..260, d -46..46) in
		# this lot's frame (centre x 225, d 105): reported, not enforced
		"calm": [Rect2(-35.0, -151.0, 70.0, 92.0)],
		"faces": [south, west, north],
		"walk": {
			"along": [{"face": "south", "ends": ["gate", "join"]}, {"face": "west", "ends": ["join", "wall"]}],
			"corners": [["south", "west", {"parts": [{"kind": "corner_pier"}]}]],
		},
		"figures": [["south", -10.5, po + 2.1, l2, 95.0], ["south", 14.0, wall + 1.8, l2 + 3.6, 180.0],
			["west", 10.0, po + 3.5, l2, 300.0]],
	}


func build(b) -> void:
	Foot.new().build(b, spec())
