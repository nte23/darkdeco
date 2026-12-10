extends RefCounted
## The casino tower's lower levels from the foot kit (foot/foot.gd; its header is the manual). Only
## the HOST SPEC lives here; the kit builds. ONE composition per face (KIT_BRIEF section 7):
##   EAST  (the public side, toward THE PLAZA's square across the D|E avenue): the L2 walk, 6 m
##         deep, from the dock bay's jamb (t 18.5) to the SE trunk pipe (t 57.4); a stair door, THE
##         FOOTBRIDGE straight east to the square's west parapet (Plan.FOOT_BRIDGE_T; its opening
##         there is PlazaPlan.WEST_BRIDGE), a gallery canopy, one lamp, a
##         small shop at the walk's south end with two figures, and the WORKING LIFT (L1, L2, L4;
##         actor tower/actors/lift.gd) clear of the service dock and the grand entry. The lift is the
##         face's ONE GIANT FORM: a stepped reveal of mass round its housing from over the canopy to
##         the L4 ledge. At L4 a gallery runs north along the face from the ledge to the grand entry's
##         doorstep stub; TODAY it ends at the stub's south parapet (tower/regions/entry_east.gd draws
##         it, plaza/regions/nav.gd blocks it): the opening there is a request to the tower's owner.
##         The L1 ledge stands in the arcade bay and leads nowhere yet (nothing at L1 is walkable
##         there; tower/tools/ride_check.gd rides all three stops). Its walk
##         piers stand on the arcade's posts; below the arcade, the deep trunk's tiers.
##   SOUTH (the main canyon, the getaway's face): the root arcade's own middle bay lit low and deep
##         (the arch part's host mode, a gantry inside: a nose read as a hooded figure); below the arcade
##         the deep trunk's tiers. NOTHING new at or above y 80 (keep-clear box of the casino getaway).
##   WEST  (service, toward C3): the casino's ventilation as ONE fan drum over the arcade, and the
##         cash dock at L1 in the arcade's middle bay below it.
##   NORTH calm (nothing).
## The stone is the shaft's own (tower/regions/shaft.gd foot_stone: the arcade's colour up to its
## top, the shaft's gradient above), cut at its knots, so the foot meets the arcade without a step.

const Foot = preload("res://foot/foot.gd")
const Plan = preload("res://tower/plan.gd")
const Shaft = preload("res://tower/regions/shaft.gd")
const PlazaPlan = preload("res://plaza/plan.gd")


static func spec(shaft) -> Dictionary:
	var l1 := Plan.layer_y(0)
	var l2 := Plan.dock_y()
	var l4 := Plan.entry_y()
	var o := Plan.HALF_SHAFT_A                 # the shaft's outer face: the walk's inner edge
	var root := Shaft.FOOT[1][0]               # the upper plinth under the arcade (65)
	var dock := Plan.dock_clear()              # (d, y) on the east face; t = -d there
	var bay := Rect2(-Shaft.DOCK_BAY_HW - 0.5, Shaft.ARC_TOP, Shaft.DOCK_BAY_HW * 2.0 + 1.0, Shaft.DOCK_BAY_TOP - Shaft.ARC_TOP)
	var pr := Shaft.PIPE_R + 0.4               # the face pipes pass through the deck
	var po := Plan.HALF_SHAFT_A - Shaft.SLOT * 0.5 + Shaft.PIPE_R + 0.25
	var tier_top := Shaft.ARC_PLINTH - 2.0     # the trunk's tiers start under the arcade's plinth band
	var tiers := {"kind": "trunk/tiers", "root": root, "top": tier_top, "heights": [150.0], "t0": -root, "t1": root}
	var wt: Array = Plan.FOOT_WALK_T
	var lt := Plan.FOOT_LIFT_T

	# ---- SOUTH: the getaway's face. The middle arcade bay (shaft.gd _arcade: inner reveal half width
	# open_w / 2 - ARC_REVEAL, round head springing at ARC_SPRING) lit at its back; tiers below.
	var open_w := (Shaft.ARC_O2 * 2.0 - Shaft.ARC_POST * 4.0) / 3.0
	var ihw := open_w * 0.5 - Shaft.ARC_REVEAL
	var south := {"side": "south", "o": o, "root": root, "parts": [
		{"kind": "arch/host", "rect": [-ihw, ihw, Shaft.ARC_SILL, Shaft.ARC_SPRING + ihw], "front": Shaft.ARC_O1,
			"back": Shaft.ARC_O_BACK, "head": "round", "inside": "gantry"},
		tiers.duplicate(),
	]}

	# ---- EAST: the public walk, the lift, the footbridge to the square
	var east_t := -Shaft.ARC_O0                # east / west arcade frames stop against the corners
	var et := tiers.duplicate()
	et["ext1"] = 6.0 + 9.0 + 2.5               # the SE corner: the east tiers wrap the south ones
	var east := {"side": "east", "o": o, "wall": o, "root": root, "back": 59.5, "depth": Plan.FOOT_WALK_D,
		"keepout": [Rect2(-dock.end.x, dock.position.y, dock.size.x, dock.size.y), bay, Plan.foot_pipe_keepout()], "parts": [
		et,
		{"kind": "piers", "t": [21.5, 55.0], "y0": tier_top, "low_top": Shaft.ARC_TOP, "low_front": 70.4},
		{"kind": "coves", "t": [21.5, 55.0], "r": 9.0},
		{"kind": "stair", "t": 22.0, "dir": 1.0, "figures": 1},
		# the footbridge to THE PLAZA's square: from the walk's edge (x 66, world -9) to the square's
		# west edge (plaza x -HALF, world 17 = local x 92 here; the lots' centres are 150 m apart)
		{"kind": "street/bridge", "t": (float(Plan.FOOT_BRIDGE_T[0]) + float(Plan.FOOT_BRIDGE_T[1])) * 0.5, "w": 3.4,
			"len": (150.0 - PlazaPlan.HALF) - (o + Plan.FOOT_WALK_D), "end": "join"},
		# the shop stands against the lift housing (the walk ends at t 57.4): its light goes out of the
		# pane's front, not sideways onto the housing (ep 2.2)
		{"kind": "shop", "t": 54.45, "w": 3.9, "door": false, "awning": false, "name": "CIGARS", "figures": 2, "ep": 2.2},
		{"kind": "lift", "id": "casino_east", "t": lt, "back": Plan.FOOT_LIFT_BACK, "front": Plan.FOOT_LIFT_FRONT,
			"y0": Plan.foot_lift_y0(), "top": Plan.foot_lift_top(), "slot": Plan.FOOT_LIFT_SLOT,
			"stops": [l1, l2, l4], "ledges": [l1, l4], "ledge_t": Plan.FOOT_LIFT_LEDGE_T, "spawn": false,
			# the east face's ONE GIANT FORM: a stepped reveal of mass round the housing from over the
			# canopy up to the L4 ledge (its head); the face pipe at t 35 shortens its north side
			"frame": {"w": Plan.FOOT_FRAME_W, "steps": 2, "y1": l4 - 1.4},
			# the L4 gallery north along the face to the grand entry's doorstep stub (tower/plan.gd)
			"ledge_rects": Plan.FOOT_GALLERY, "ledge_solid": Plan.FOOT_GALLERY_SOLID,
			"ledge_brackets": Plan.FOOT_GALLERY_BRACKETS, "ledge_lamps": [Plan.FOOT_GALLERY_LAMP + [l4]]},
		{"kind": "street/canopy", "piers": [21.5, 29.5, 37.5, 55.0]},
		{"kind": "street/lamps", "t": [31.0]},
		{"kind": "street/paving"},
	]}
	east["t0"] = east_t
	east["t1"] = -east_t

	# ---- WEST: service. The fan drum over the arcade's middle bay, the cash dock at L1 inside it.
	var west := {"side": "west", "o": o, "root": root, "parts": [
		{"kind": "fan", "t": 0.0, "y": Shaft.ARC_TOP + 25.0, "r": 13.0, "o": o},
		{"kind": "trunk/dock", "t": 0.0, "o": Shaft.ARC_O_BACK, "y": l1, "w": 14.0, "out": 7.0},
	]}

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
			"along": [{"face": "east", "t0": wt[0], "t1": wt[1], "ends": ["wall", "wall"]}],
			"blockers": [[po - pr, po + pr, -35.0 - pr, -35.0 + pr]],
		},
		"figures": [["west", 3.5, Shaft.ARC_O_BACK + 3.0, l1, 120.0]],
	}


func build(b) -> void:
	Foot.new().build(b, spec(Shaft.new()))
