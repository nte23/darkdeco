extends RefCounted
## THE COURIER's lower levels from the foot kit (foot/foot.gd; its header is the manual). Only the
## HOST SPEC lives here; the kit builds. ONE COMPOSITION PER FACE:
##   SOUTH (main canyon, the public walk): the L2 walk 5 m deep from the hall's pier fronts. The EAST
##         end is the stage seen from STATION WEST's terrace: the EARLY EDITION shop with figures under
##         a gallery canopy, lamps; under it, below L1, the one great arch (a wide flat-headed mouth in
##         a mass standing in front of the root's corner pylon, a gantry inside). The middle (THE BRIDGE's opening, world x 190..260) is dark and
##         plain: the walk passes open in front of the printing hall's great windows, which light it.
##         The WEST end: the working lift from the walk (L2) to a gallery at L4 that joins THE
##         BRIDGE's doorstep (press/regions/front.gd opens the doorstep's west rail for it); stepped
##         brackets under the gallery, one lamp on it. TODAY the station's end stop at THE BRIDGE's
##         north end (station/regions/nav.gd, _wall_box at BRIDGE_END) still blocks walking from the
##         bridge onto the doorstep: a request to the station's owner.
##   WEST  (the E|F canyon toward THE PLAZA's square): the walk continues round the SW corner (the
##         canopy turns it); the face's giant form, a tall flat-headed mouth under the walk at the
##         footbridge's landing; the night-shift stair door; THE FOOTBRIDGE to THE PLAZA's square (street/
##         bridge, 5.5 m north of the SW corner, straight west to the square's east parapet; its
##         opening there is PlazaPlan.EAST_BRIDGE).
##   NORTH (service, the cross street): one machine (the press hall's fan drum) below L1, the night
##         dock at L1.
##   EAST  (toward G3): calm, the deep trunk only (giant arch tiers into the haze).
## The stone is the hall's own (press/regions/hall.gd foot_stone), cut at its knots.

const Foot = preload("res://foot/foot.gd")
const Plan = preload("res://press/plan.gd")
const Hall = preload("res://press/regions/hall.gd")
const Light = preload("res://tower/light.gd")
const PlazaPlan = preload("res://plaza/plan.gd")


static func spec() -> Dictionary:
	var l1 := Plan.dock_y()
	var l2 := Plan.layer_y(1)
	var l4 := Plan.entry_y()
	var po := Plan.HALF_HALL + Hall.PROUD_P      # the hall's pier fronts: the walk's inner edge (60.5)
	var wall := Plan.HALF_HALL + Hall.PIER_OUT   # its base band: furniture stands against it (59.2)
	var root := Plan.HALF_ROOT                   # the root wall below L1
	var win: Array = []       # the great window bays (t), all faces alike
	for tc in Hall.WIN_T:
		win.append(Rect2(float(tc) - Hall.WIN_W * 0.5 - 0.5, -12.0, Hall.WIN_W + 1.0, 112.0))
	var srcs: Array = []      # the great windows light the walk in front of them (south and west)
	for side in [1, 3]:
		for tc in Hall.WIN_T:
			srcs.append(Light.area(Foot.w3(side, float(tc), Plan.HALF_HALL - Hall.GLASS_IN + 0.1, l2 + 10.0), Foot.n3(side),
				Foot.t3(side) * 5.5, Vector3(0, 10.0, 0), Plan.FOOT_WIN_LIGHT, 5.0))
	var face := {"o": po, "wall": wall, "root": root, "back": root + 1.0, "t0": -60.5, "t1": 60.5, "keepout": win}
	var calm: Array = [-Plan.FOOT_CALM_X, Plan.FOOT_CALM_X]   # south face t (= -x) kept dark and plain
	# ---- SOUTH: the walk; the stage at the east end (t < -35), the lift at the west end ----------
	var lt := Plan.FOOT_LIFT_T
	var south: Dictionary = face.duplicate()
	south["side"] = "south"
	south["parts"] = [
		{"kind": "piers", "t": [-13.0, 13.0, 39.0]},
		# the walk's two east piers stand on the arch's head (the arch belongs to the walk above it)
		{"kind": "piers", "t": [-58.0, -39.0], "y0": l1 - 13.0},
		{"kind": "coves", "t": [-58.0, -39.0, -13.0, 13.0, 39.0]},
		{"kind": "band", "y": -100.0, "piers": [-13.0, 13.0, 39.0]},
		# the one great arch (the paper stores) below L1 at the east end: a WIDE flat-headed mouth in a
		# mass that stands in front of the root's corner pylon and buttress (o = the pylon's front), so
		# no host pier crosses its mouth; the mass rises to the string course, where the walk's east
		# piers stand on it; it runs down to the root's lower plinth as one buttress (no niche)
		{"kind": "arch", "t": Plan.FOOT_ARCH_T, "w": Plan.FOOT_ARCH_W, "h": 26.0, "head": "flat",
			"sill": l1 - 45.0, "frame": Plan.FOOT_ARCH_FRAME, "frame_top": 6.0, "inside": "gantry",
			"o": po + 0.1, "proud": 5.0, "reveals": 3, "base": Plan.ground_y() + float(Hall.FOOT[0][1])},
		{"kind": "shop", "t": -44.0, "wall": po, "name": "EARLY EDITION", "name_h": 0.8, "awning": false, "figures": 2},
		{"kind": "lift", "id": "courier", "t": lt, "back": 47.0, "front": po, "y0": l2 - 6.0, "top": l4 + 14.0,
			"stops": [l2, l4], "ledges": [l4], "spawn": false,
			"ledge_rects": Plan.FOOT_GALLERY, "ledge_open": [Plan.FOOT_DOORSTEP_JOIN],
			"ledge_solid": [Plan.FOOT_GALLERY_BACK],
			"ledge_brackets": Plan.FOOT_GALLERY_BRACKETS, "ledge_lamps": [Plan.FOOT_GALLERY_LAMP + [l4]]},
		{"kind": "street/canopy", "piers": [-58.0, -39.0, 39.0, 58.0], "skip": [calm]},
		{"kind": "street/lamps", "avoid": [calm]},
		{"kind": "street/paving"},
	]
	# ---- WEST: the walk toward the square, the stair door, the footbridge to the square -----------
	var west: Dictionary = face.duplicate()
	west["side"] = "west"
	west["parts"] = [
		{"kind": "piers", "t": [-13.0, 13.0, 39.0, 58.0]},
		{"kind": "coves", "t": [-13.0, 13.0, 39.0, 58.0]},
		{"kind": "recess", "piers": [-13.0, 13.0, 39.0, 58.0]},
		{"kind": "band", "y": -100.0, "piers": [-39.0, -13.0, 13.0, 39.0, 58.0]},
		# the face's ONE GIANT FORM toward the square: a tall flat-headed mouth under the walk at the
		# footbridge's landing (the bridge springs from its mass), in front of the SW pylon, between
		# the corner and the first great window; dark, a low glow at its back, no letters
		{"kind": "arch", "t": Plan.FOOT_WEST_ARCH_T, "w": Plan.FOOT_WEST_ARCH_W, "h": l2 - 1.6 - 8.0 - (l1 + 1.0),
			"head": "flat", "sill": l1 + 1.0, "frame": 1.5, "frame_top": 8.0, "inside": "pipes",
			"o": po + 0.1, "proud": 5.0, "reveals": 3, "base": l1 - Hall.COURSE_H, "glow_h": 0.25},
		{"kind": "stair", "t": 36.5, "dir": 1.0, "figures": 1},
		# the footbridge to the square: west face t = local d (= world d - 105, the same frame as THE
		# PLAZA's, both lots centred on d 105); from the walk's edge (x -65.5, world 159.5) to the
		# square's east edge (plaza x HALF, world 133 = local x -92)
		{"kind": "street/bridge", "t": (float(PlazaPlan.EAST_BRIDGE[0]) + float(PlazaPlan.EAST_BRIDGE[1])) * 0.5,
			"w": float(PlazaPlan.EAST_BRIDGE[1]) - float(PlazaPlan.EAST_BRIDGE[0]),
			"len": (225.0 - (75.0 + PlazaPlan.HALF)) - (po + Foot.DEPTH), "end": "join"},
		{"kind": "street/canopy", "piers": [-39.0, -13.0, 13.0, 39.0, 58.0]},
		{"kind": "street/lamps"},
		{"kind": "street/paving"},
	]
	# ---- NORTH: service: the fan drum below L1, the night dock at L1 -----------------------------
	var north := {"side": "north", "o": po, "wall": wall, "root": root, "t0": -60.5, "t1": 60.5, "keepout": win, "parts": [
		{"kind": "fan", "t": 0.0, "y": l1 - 62.0, "o": root},
		{"kind": "trunk/dock", "t": 13.0, "o": po, "y": l1, "surround": 10.0, "bracket": "corbel"},
	]}
	# ---- EAST: calm: the deep trunk only ----------------------------------------------------------
	var east := {"side": "east", "o": po, "wall": wall, "root": root, "t0": -60.5, "t1": 60.5, "parts": [
		{"kind": "trunk/tiers", "piers": Hall.ROOT_T, "root": root},
	]}
	return {
		"name": "THE COURIER",
		"ground": Plan.ground_y(), "l1": l1, "l2": l2, "l3": Plan.layer_y(2), "l4": l4,
		"stone": func(base: Color, p: Vector3, n: Vector3) -> Color: return Hall.foot_stone(base, p, n),
		"cuts": Hall.stone_cuts(),
		"pal": {"WALL": Plan.WALL, "WALL_X": Plan.WALL_X, "PIER": Plan.PIER, "DEEP": Plan.DEEP,
			"EDGE": Color("#3d535c"), "LIT": Plan.LIT, "LIT_HOT": Plan.LIT_HOT},
		"sources": srcs,
		# THE BRIDGE's opening (openworld/plan.gd TOWER_KEEP_CLEAR, world x 190..260, d -46..46) in
		# this lot's frame (centre x 225, d 105): any foot light inside is reported in the [foot] line
		"calm": [Rect2(-35.0, -151.0, 70.0, 92.0)],
		"faces": [south, west, north, east],
		"walk": {
			"along": [{"face": "south", "ends": ["wall", "join"]}, {"face": "west", "ends": ["join", "wall"]}],
			"corners": [["south", "west", {"parts": [{"kind": "corner_pier"}, {"kind": "street/canopy"}]}]],
		},
		"figures": [["south", lt - 7.5, po + 2.6, l2, 120.0], ["west", -8.0, po + 3.2, l2, 200.0]],
	}


func build(b) -> void:
	var k := Foot.new()
	k.build(b, spec())
	_doorstep(k)


## THE BRIDGE's doorstep at L4 (drawn by press/regions/front.gd, which has no colliders): its floor and
## the blockers of what stands on it, so the lift's gallery joins it walkably (the station's nav ends
## the bridge's floor at the doorstep's edge).
func _doorstep(k) -> void:
	var y := Plan.entry_y()
	var h := Plan.HALF_BODY_A
	var hw := Plan.DOORSTEP_W * 0.5
	var out := Plan.DOORSTEP_OUT
	k.floor_w(-hw, hw, -(h + out), -h, y)
	k.wall_w(-hw, hw, -h, -h + 1.0, y, 3.0)                                    # the doors' wall
	k.wall_w(hw - 0.35, hw, -(h + out), -h, y)                                 # east rail
	k.wall_w(-hw, -hw + 0.35, -(h + out), -(h + Plan.FOOT_GALLERY_OUT), y)     # west rail (beyond the gallery)
	for s in [-1.0, 1.0]:
		k.wall_w(minf(s * hw, s * 7.35), maxf(s * hw, s * 7.35), -(h + out), -(h + out) + 0.35, y)   # front rail beside the bridge
		k.wall_w(minf(s * 9.2, s * 12.8), maxf(s * 9.2, s * 12.8), -(h + 2.4), -h, y, 3.0)           # the pylons
	k.wall_w(10.4, 14.0, -(h + 6.2), -(h + 3.0), y, 2.5)                     # the kiosk
	k.wall_w(-2.4, 2.4, -(h + 2.4), -h, y, 3.0)                               # the revolving drum
