extends RefCounted
## THE HERO CAR'S PATH (owner: path; getaway/DESIGN.md sections 4, 5, 12; numbers and their
## sources: getaway/notes/path.md). A pure function of story time s and the quick-time results q:
##
##   Path.car(s, q) -> {space, xf, v, k}
##     space  "hall" (xf, v in hall-local coordinates) before the nose touches the glass
##            (EVENTS.glass), "world" from then on. From EVENTS.glass to EVENTS.pivot_glass the hall
##            keys are still evaluated and carried through the window (hall-local -> world, the
##            fixed map of DESIGN.md section 4), so the car is in the city the moment the picture
##            cuts outside.
##     xf     the car's pivot frame: -Z nose, +Y roof, +X right; the pivot is the speeder's
##            BODY_PIVOT, 0.93 m above the car's floor line
##     v      velocity, m per STORY second, same space
##     k      {engine, lamps, hover, boost, damage} 0..1, plus lamp_l, lamp_r (each lamp: the
##            T2 miss kills the left one), scrape (1 at a miss's contact, falling to 0 in 0.4 s)
##   q: id -> {state: "pending"|"hit"|"miss", ...} (ctx.q) or id -> "hit"|"miss". Only "miss"
##   changes the route; a gate (G1, G2) never does: the clock stands while it waits.
##
##   Path.EVENTS         story seconds of every event (the timeline places cuts and prompts on them)
##   Path.RATE_PROPOSAL  [t, rate] keys proposed for getaway/timeline.gd (the shots owner's call)
##   Path.samples(q, s0, s1, ds)   [{s, space, xf, v}] for checks
##   Path.world_xf(s, q) / Path.world_v(s, q)   the pose in WORLD space (hall poses through the window)
##
## Route (decisions 1, 4, 8, 11 of DESIGN.md section 12): resting on the display spot (4.0, 0,
## -26.5) with the nose on the apex point (heading 350.2: one straight line from the plinth over
## the poker table, so the launch is a straight charge and the beams look up the hall), a hop over
## the table under the chandelier, through the great arch, back onto the axis in the far zone,
## a climb into the recess and through the glass ABOVE the doors (hull at window y 4.3..5.9), over
## the terrace, a tip-over to the nose-down dive with the roof to the EAST (the wall on the car's
## left), two dodges away from the wall (south: the car's right, key D), the pull-out on bearing
## 109 through viaduct opening 2, then a hard climbing left turn (6 g, nose up 35, bank left)
## from y 251 to 276 over the planned high line (DESIGN.md section 12 item 12), rolling out to the
## right over N2's north-west corner, east along d 17..20 at y 274..276 to the hand-over at
## (196, 276, d 20), 40 m/s, then straight on (the director's cruise).
##
## Interpolation: position cubic Hermite between keys with explicit velocities (C1; reproduces
## constant velocity and constant acceleration exactly); heading / pitch trim / roll Hermite with
## Catmull-Rom slopes; w_hd and g_pitch smoothstep. Attitude: heading = lerp(keyed, heading of v,
## w_hd) when the horizontal speed is over 1 m/s; pitch = trim + g_pitch * atan2(vy, the speed
## ALONG the heading) (a sideways dodge does not tip the nose). Misses add Hermite offset keys to
## position and velocity (zero outside their keys). Before the first key the car holds; after the
## last key it flies on at constant velocity (the hand-over cruise).

## hull (pivot frame): half width, underside, roof, half length; the speeder's flight cylinder
const HX := 1.30
const HY0 := -0.93
const HY1 := 0.67
const HZ := 3.35
const CYL_R := 1.31
const PASS := 3.2

## the display spot (decision 4) and the rest pose: plinth top 0.30 (the hall set's; move REST_Y
## with it), skids 0.12 -> underside 0.42, pivot 0.93 above that
const SPOT := Vector3(4.0, 0.0, -26.5)
const REST_Y := 1.35
const HOVER_Y := 1.83          ## underside 0.90 once the turbines carry it
const REST_HEADING := 350.22   ## the nose on the apex point (0, d 49.7): atan2(-4, 23.2)

## hall-local -> world through the window (DESIGN.md section 4): (-75 - x, 480 + y, -241.94 - z)
const WIN_MAP := Transform3D(Basis(Vector3.UP, PI), Vector3(-75.0, 480.0, -241.94))

## story seconds of the events (notes/path.md section 8 has the table with places)
const EVENTS := {
	"ignite": 13.0,         ## F pressed (G1 sits at or before this): turbines spin up
	"lamps": 13.4,          ## lamps flare (k.lamps reaches 1 at 13.9)
	"lift": 14.0,           ## the car rises off the plinth (hover from 14.0 to 15.0)
	"hover": 15.0,          ## hovering at 1.83, idling
	"launch": 17.0,         ## W pressed (G2 sits at or before this): the charge starts, 9.8 m/s2
	"takeoff": 18.56,       ## d 38.2, 15 m/s along the axis: the hop starts (T1 resolved before)
	"scrape_T1": 18.92,     ## T1 miss: the belly ploughs the near chairs and the table rim
	"apex": 19.3267,        ## over the table, under the chandelier: (0, 3.81, d 49.7)
	"landing": 20.1933,     ## back at cruise height, d 62.7
	"arch": 20.2467,        ## the pivot passes the great arch (d 63.5)
	"climb": 23.0733,       ## d 120: back on the axis, the climb to the window starts
	"glass": 24.5954,       ## THE NOSE ON THE GLASS (T_GLASS): window (0, 5.22, 0), 30.3 m/s
	"pivot_glass": 24.7057, ## the pivot on the glass plane (world keys start)
	"rail": 25.4959,        ## the pivot over the balustrade (d 61), braked to 10 m/s
	"tip": 25.9159,         ## tipping over: nose 60 degrees down, yawing left
	"dive": 26.2959,        ## nose down (-82), roof east, on dive line 1 (d 57)
	"dodge1": 27.9804,      ## dodge 1 starts (T2 resolved before): 6.5 m south
	"dodge1_done": 28.9197, ## on dive line 2 (d 50.5)
	"head400": 29.0112,     ## the nose passes the ring-1 pier head (y 400); T2 miss scrapes here
	"scrape_T2": 29.0112,
	"cap": 29.5579,         ## 46 m/s reached
	"dodge2": 29.9849,      ## dodge 2 starts (T3 resolved before): 10 m south, a 19-degree twist
	"dodge2_done": 31.0501, ## on dive line 3 (d 40.5)
	"head304": 31.13,       ## the nose passes the ring-2 pier head (y 304); T3 miss scrapes here
	"scrape_T3": 31.13,
	"pullout": 31.2892,     ## the pull-out starts (T4 resolved before): y 300
	"lowest": 33.1044,      ## lowest point (-25.8, 247, d 23.6), level, 44 m/s on bearing 109
	"scrape_T4": 34.5768,   ## T4 miss: the roof scrapes the soffit of opening 2
	"viaduct": 34.6068,     ## the pivot in the middle of opening 2 (36.7, 251, d 2.1)
	"clear_pier": 35.2579,  ## the pivot at x 62: past the planned line's first pier, climbing at 30 deg
	"n2": 36.1028,          ## closest pass to the canyon tower N2 (its north-west corner), y 275
	"over_line": 36.2813,   ## over the planned line's centre (x 98.5, y 275.9, d 12.8), rolling out right
	"off_line": 36.6248,    ## back across its centre (x 114.8, y 275.7, d 16.6), heading east
	"handover": 38.4568,    ## T_HANDOVER: (196, 276, d 20), (40, 3, 0) m/s, heading 90
	"cruise_end": 42.4568,  ## the end of the 4 s cruise line the check covers
}

## proposed rate keys for getaway/timeline.gd [t, rate] (the shots owner decides): rate 1 until
## the charge, a slow hop, slowing onto the glass (the nose on the glass at t 26.5), the glass
## crawl, the dive with a dip before each dodge, rate 1 from the pull-out on (the speeder flies in
## real seconds: the hand-over must be at rate 1). Screen times of every event:
## python getaway/tools/path_times.py
const RATE_PROPOSAL := [
	[0.0, 1.0],
	[18.4, 1.0], [18.7, 0.3], [20.4285, 0.3], [20.8285, 1.0],  # HALL: the hop, slow from take-off to the apex
	[25.5, 1.0], [26.5, 0.1],                                 # VESTIBULE: slowing onto the glass
	[30.0, 0.08], [32.0, 0.3], [33.2, 0.7],                   # GLASS: the burst, the terrace, the tip-over
	[35.4, 0.7], [35.8, 0.35], [37.4, 0.35], [37.8, 0.7],     # DIVE: dip before dodge 1 (T2)
	[39.0, 0.7], [39.4, 0.35], [40.9, 0.35], [41.3, 0.8],     # DIVE: dip before dodge 2 (T3)
	[42.4, 0.8], [42.8, 0.657], [48.0, 0.657],                # PULL-OUT, viaduct, N2 a little slow
	[50.0, 1.0],                                              # real time from t 50: the hand-over at 52.0
]

## [s, pivot, v, heading, pitch trim, roll, w_hd, g_pitch] (hall-local)
const HALL := [
	[0.0,     Vector3(4.0, 1.35, -26.5),      Vector3.ZERO,                   350.22, 0.0, 0.0, 0.0, 0.0],
	[14.0,    Vector3(4.0, 1.35, -26.5),      Vector3.ZERO,                   350.22, 0.0, 0.0, 0.0, 0.0],
	[15.0,    Vector3(4.0, 1.83, -26.5),      Vector3.ZERO,                   350.22, 1.0, 0.0, 0.0, 0.0],
	[17.0,    Vector3(4.0, 1.83, -26.5),      Vector3.ZERO,                   350.22, 1.0, 0.0, 1.0, 0.0],
	[18.56,   Vector3(1.98276, 1.83, -38.2),  Vector3(-2.58621, 0.0, -15.0),  350.22, 0.0, 0.0, 1.0, 0.5],
	[19.3267, Vector3(0.0, 3.81, -49.7),      Vector3(-2.58621, 0.0, -15.0),  350.22, 0.0, 0.0, 1.0, 0.5],
	[20.1933, Vector3(-2.24138, 1.83, -62.7), Vector3(-2.58621, 0.0, -15.0),  350.22, 0.0, 0.0, 1.0, 0.5],
	[23.0733, Vector3(0.0, 1.83, -120.0),     Vector3(0.0, 0.0, -24.792),       0.0, 0.0, 0.0, 1.0, 1.0],
	[24.4719, Vector3(0.0, 5.18, -158.0),     Vector3(0.0, 0.35, -29.547),      0.0, 0.0, 0.0, 1.0, 1.0],
	[24.7057, Vector3(0.0, 5.23, -165.0),     Vector3(0.0, 0.0, -30.342),       0.0, 0.0, 0.0, 1.0, 1.0],
]

## (world)
const WORLD := [
	[24.7057, Vector3(-75.0, 485.23, -76.94),  Vector3(0.0, 0.0, 30.342),     180.0, 0.0, 0.0, 0.0, 1.0],
	[25.4959, Vector3(-75.0, 485.38, -61.0),   Vector3(0.0, -1.0, 10.0),      180.0, 0.0, 0.0, 0.0, 1.0],
	[25.9159, Vector3(-75.0, 482.9, -58.3),    Vector3(0.0, -8.5, 3.6),       135.0, 0.0, 0.0, 0.0, 0.85],
	[26.2959, Vector3(-75.0, 477.5, -57.0),    Vector3(0.0, -14.0, 0.0),       90.0, 8.0, 0.0, 0.0, 1.0],
	[27.9804, Vector3(-75.0, 440.0, -57.0),    Vector3(0.0, -30.525, 0.0),     90.0, 8.0, 0.0, 0.0, 1.0],
	[28.9197, Vector3(-75.0, 407.0, -50.5),    Vector3(0.0, -39.739, 0.0),     90.0, 8.0, 0.0, 0.0, 1.0],
	[29.5579, Vector3(-75.0, 379.641, -50.5),  Vector3(0.0, -46.0, 0.0),       90.0, 8.0, 0.0, 0.0, 1.0],
	[29.9849, Vector3(-75.0, 360.0, -50.5),    Vector3(0.0, -46.0, 0.0),       90.0, 8.0, 0.0, 0.0, 1.0],
	[31.0501, Vector3(-75.0, 311.0, -40.5),    Vector3(0.0, -46.0, 0.0),      109.0, 8.0, 0.0, 0.0, 1.0],
	[31.2892, Vector3(-75.0, 300.0, -40.5),    Vector3(0.0, -46.0, 0.0),      109.0, 8.0, 0.0, 0.0, 1.0],
	[33.1044, Vector3(-25.833, 247.0, -23.57), Vector3(41.603, 0.0, 14.325),  109.0, 0.0, 0.0, 1.0, 1.0],
	[34.6068, Vector3(36.69, 251.0, -2.099),   Vector3(41.603, 2.0, 14.325),  109.0, 0.0, 0.0, 1.0, 1.0],
	## THE TAIL (path2, 2026-12-10): over the planned high line; a C2 cubic spline (curvature
	## continuous, also into the viaduct key and into the cruise), keyed densely so that the roll
	## follows the turns; numbers and reasons: notes/path.md A.8
	[34.7, Vector3(40.5597, 251.1909, -0.7741), Vector3(41.3574, 2.3931, 13.9898), 108.7, 0.0, -12.4, 1.0, 1.0],
	[34.8, Vector3(44.6601, 251.533, 0.5749), Vector3(40.5581, 4.7896, 12.8564), 107.6, 0.0, -13.8, 1.0, 1.0],
	[34.85, Vector3(46.6734, 251.8195, 1.1968), Vector3(39.9504, 6.7544, 11.9894), 106.7, 0.0, -15.5, 1.0, 1.0],
	[34.9, Vector3(48.6543, 252.2125, 1.7714), Vector3(39.29, 8.9586, 10.978), 105.6, 0.0, -18.3, 1.0, 1.0],
	[35.0, Vector3(52.5211, 253.325, 2.7577), Vector3(38.069, 13.2702, 8.6896), 102.9, 0.0, -23.4, 1.0, 1.0],
	[35.1, Vector3(56.2725, 254.8622, 3.4975), Vector3(36.9811, 17.4526, 6.0471), 99.3, 0.0, -32.1, 1.0, 1.0],
	[35.2, Vector3(59.9243, 256.7952, 3.9452), Vector3(36.1034, 21.0258, 2.7464), 94.4, 0.0, -44.0, 1.0, 1.0],
	[35.3, Vector3(63.5028, 259.031, 4.0147), Vector3(35.513, 23.5096, -1.5166), 87.6, 0.0, -56.2, 1.0, 1.0],
	[35.4, Vector3(67.0365, 261.4608, 3.6098), Vector3(35.2098, 24.904, -6.7419), 79.2, 0.0, -64.8, 1.0, 1.0],
	[35.5, Vector3(70.5467, 263.9734, 2.6658), Vector3(34.9666, 25.146, -11.9827), 71.1, 0.0, -68.8, 1.0, 1.0],
	[35.6, Vector3(74.0242, 266.4495, 1.2443), Vector3(34.5559, 24.1722, -16.2923), 64.8, 0.0, -69.5, 1.0, 1.0],
	[35.7, Vector3(77.4523, 268.7674, -0.5616), Vector3(33.978, 21.9828, -19.6706), 59.9, 0.0, -61.8, 1.0, 1.0],
	[35.75, Vector3(79.1426, 269.829, -1.5796), Vector3(33.6262, 20.4322, -21.0105), 58.0, 0.0, -53.1, 1.0, 1.0],
	[35.8, Vector3(80.8167, 270.8081, -2.6579), Vector3(33.3807, 18.7326, -22.0652), 56.5, 0.0, -41.9, 1.0, 1.0],
	[35.9, Vector3(84.1599, 272.5121, -4.9305), Vector3(33.653, 15.3506, -23.1623), 55.5, 0.0, -14.7, 1.0, 1.0],
	[36.0, Vector3(87.5812, 273.879, -7.2454), Vector3(34.943, 11.9918, -22.9095), 56.8, 0.0, 14.9, 1.0, 1.0],
	[36.1, Vector3(91.1824, 274.9112, -9.4674), Vector3(37.2507, 8.6562, -21.3067), 60.2, 0.0, 42.1, 1.0, 1.0],
	[36.2, Vector3(95.0653, 275.611, -11.4617), Vector3(40.576, 5.3436, -18.354), 65.7, 0.0, 62.0, 1.0, 1.0],
	[36.3, Vector3(99.3025, 275.9901, -13.1232), Vector3(44.0476, 2.3367, -14.9496), 71.3, 0.0, 69.7, 1.0, 1.0],
	[36.4, Vector3(103.8507, 276.0979, -14.4665), Vector3(46.7944, -0.082, -11.9919), 75.6, 0.0, 68.9, 1.0, 1.0],
	[36.5, Vector3(108.6372, 275.9933, -15.5364), Vector3(48.8162, -1.9126, -9.4808), 79.0, 0.0, 66.3, 1.0, 1.0],
	[36.6, Vector3(113.5898, 275.735, -16.3776), Vector3(50.1132, -3.155, -7.4163), 81.6, 0.0, 60.3, 1.0, 1.0],
	[36.7, Vector3(118.6357, 275.3819, -17.0346), Vector3(50.6852, -3.8092, -5.7984), 83.5, 0.0, 49.9, 1.0, 1.0],
	[36.8, Vector3(123.7026, 274.9928, -17.5521), Vector3(50.5323, -3.8753, -4.6271), 84.8, 0.0, 36.2, 1.0, 1.0],
	[36.9, Vector3(128.718, 274.6265, -17.9749), Vector3(49.6544, -3.3532, -3.9025), 85.5, 0.0, 23.4, 1.0, 1.0],
	[37.0, Vector3(133.6228, 274.3311, -18.3406), Vector3(48.454, -2.5632, -3.4172), 86.0, 0.0, 15.4, 1.0, 1.0],
	[37.3, Vector3(147.6725, 273.8822, -19.1691), Vector3(45.3306, -0.5079, -2.1547), 87.3, 0.62, 11.7, 1.0, 1.0],
	[37.6, Vector3(160.8928, 273.9792, -19.6624), Vector3(42.9243, 1.0756, -1.182), 88.4, 1.24, 9.5, 1.0, 1.0],
	[37.9, Vector3(173.4988, 274.4804, -19.9073), Vector3(41.235, 2.1873, -0.4992), 89.3, 1.85, 7.0, 1.0, 1.0],
	[38.2, Vector3(185.7055, 275.2444, -19.9909), Vector3(40.2627, 2.8271, -0.1062), 89.8, 2.47, 3.7, 1.0, 1.0],
	[38.4568, Vector3(196.0, 276.0, -20.0), Vector3(40.0, 3.0, 0.0), 90.0, 3.0, 0.0, 1.0, 1.0],
]

## the rougher line of a missed tap: id -> [space, [[s, dp, dv], ...]] (zero outside the keys)
const MISS := {
	"T1": ["hall", [   # a late, low hop: chairs and table rim, then over-corrects into the lowest pendant
		[18.61, Vector3.ZERO, Vector3.ZERO],
		[18.96, Vector3(0.0, -1.05, 0.0), Vector3.ZERO],
		[19.15, Vector3(0.0, -0.62, 0.0), Vector3(0.0, 4.0, 0.0)],
		[19.41, Vector3(0.0, 0.35, 0.0), Vector3(0.0, 5.5, 0.0)],
		[19.56, Vector3(0.0, 0.62, 0.0), Vector3.ZERO],
		[19.86, Vector3(0.0, 0.25, 0.0), Vector3(0.0, -2.0, 0.0)],
		[20.16, Vector3.ZERO, Vector3.ZERO]]],
	"T2": ["world", [  # dodge 1 late by 0.64 s: the left flank scrapes the y-400 pier head
		[27.9804, Vector3.ZERO, Vector3.ZERO],
		[28.6204, Vector3(0.0, 0.0, -6.2), Vector3(0.0, 0.0, -11.31)],
		[28.9197, Vector3(0.0, 0.0, -6.2), Vector3(0.0, 0.0, 11.31)],
		[29.5597, Vector3.ZERO, Vector3.ZERO]]],
	"T3": ["world", [  # dodge 2 late by 0.58 s: scrapes the y-304 pier head
		[29.9849, Vector3.ZERO, Vector3.ZERO],
		[30.5649, Vector3(0.0, 0.0, -6.85), Vector3(0.0, 0.0, -16.9)],
		[31.0501, Vector3(0.0, 0.0, -6.85), Vector3(0.0, 0.0, 16.9)],
		[31.6301, Vector3.ZERO, Vector3.ZERO]]],
	"T4": ["world", [  # a late, low pull-out: climbs steeply into opening 2, the roof takes the soffit
		[31.2892, Vector3.ZERO, Vector3.ZERO],
		[33.1044, Vector3(0.0, -5.0, 0.0), Vector3.ZERO],
		[34.6068, Vector3(0.0, 8.6, 0.0), Vector3(0.0, 5.0, 0.0)],
		[35.5068, Vector3.ZERO, Vector3.ZERO]]],
}
## damage each miss adds at its contact (k.damage rises over 0.15 s from EVENTS["scrape_" + id])
const DAMAGE := {"T1": 0.25, "T2": 0.15, "T3": 0.15, "T4": 0.2}


static func car(s: float, q: Dictionary = {}) -> Dictionary:
	var nose: float = EVENTS["glass"]
	var p0: float = EVENTS["pivot_glass"]
	var k := _k(s, q)
	if s < p0:
		var hp := _eval(HALL, "hall", s, q)
		if s < nose:
			return {"space": "hall", "xf": hp[0], "v": hp[1], "k": k}
		return {"space": "world", "xf": WIN_MAP * (hp[0] as Transform3D), "v": WIN_MAP.basis * (hp[1] as Vector3), "k": k}
	var wp := _eval(WORLD, "world", s, q)
	return {"space": "world", "xf": wp[0], "v": wp[1], "k": k}


## the pose in WORLD space at any s (hall poses carried through the window)
static func world_xf(s: float, q: Dictionary = {}) -> Transform3D:
	var c := car(s, q)
	return c["xf"] if String(c["space"]) == "world" else WIN_MAP * (c["xf"] as Transform3D)


static func world_v(s: float, q: Dictionary = {}) -> Vector3:
	var c := car(s, q)
	return c["v"] if String(c["space"]) == "world" else WIN_MAP.basis * (c["v"] as Vector3)


## "pending" | "hit" | "miss" of a quick-time id in q (ctx form or plain strings)
static func state(q: Dictionary, id: String) -> String:
	var e = q.get(id, null)
	if e == null:
		return "pending"
	if e is Dictionary:
		return String((e as Dictionary).get("state", "pending"))
	return String(e)


## sample frames for checks: [{s, space, xf, v}] every ds story seconds from s0 to s1
static func samples(q: Dictionary = {}, s0: float = 0.0, s1: float = -1.0, ds: float = 0.02) -> Array:
	if s1 < s0:
		s1 = float(EVENTS["cruise_end"])
	var out := []
	var n := int(ceil((s1 - s0) / ds - 1e-6))
	for i in n + 1:
		var s := minf(s0 + float(i) * ds, s1)
		var c := car(s, q)
		out.append({"s": s, "space": c["space"], "xf": c["xf"], "v": c["v"]})
	return out


# ---------------------------------------------------------------------------------------------

## [Transform3D, velocity] from a key list plus the misses keyed in the same space
static func _eval(keys: Array, space: String, s: float, q: Dictionary) -> Array:
	var pv := _hermite(keys, s, true)
	var p: Vector3 = pv[0]
	var v: Vector3 = pv[1]
	for id in MISS:
		var m: Array = MISS[id]
		if String(m[0]) != space or state(q, String(id)) != "miss":
			continue
		var o := _hermite(m[1], s, false)
		p += o[0]
		v += o[1]
	return [Transform3D(_basis(keys, s, v), p), v]


## Hermite with explicit velocities. Before the first key: hold. After the last: constant
## velocity (extend) or zero (offset keys).
static func _hermite(keys: Array, s: float, extend: bool) -> Array:
	var n := keys.size()
	if s <= float(keys[0][0]):
		return [keys[0][1] if extend else Vector3.ZERO, Vector3.ZERO]
	if s >= float(keys[n - 1][0]):
		if not extend:
			return [Vector3.ZERO, Vector3.ZERO]
		return [keys[n - 1][1] + keys[n - 1][2] * (s - float(keys[n - 1][0])), keys[n - 1][2]]
	var i := _seg(keys, s)
	var a: Array = keys[i]
	var c: Array = keys[i + 1]
	var h := float(c[0]) - float(a[0])
	var t := (s - float(a[0])) / h
	var t2 := t * t
	var t3 := t2 * t
	var pa: Vector3 = a[1]
	var va: Vector3 = a[2]
	var pc: Vector3 = c[1]
	var vc: Vector3 = c[2]
	var p: Vector3 = pa * (2.0 * t3 - 3.0 * t2 + 1.0) + va * ((t3 - 2.0 * t2 + t) * h) + pc * (-2.0 * t3 + 3.0 * t2) + vc * ((t3 - t2) * h)
	var v: Vector3 = pa * ((6.0 * t2 - 6.0 * t) / h) + va * (3.0 * t2 - 4.0 * t + 1.0) + pc * ((-6.0 * t2 + 6.0 * t) / h) + vc * (3.0 * t2 - 2.0 * t)
	return [p, v]


## index i with keys[i][0] <= s < keys[i + 1][0] (keys[0][0] < s < keys[n-1][0])
static func _seg(keys: Array, s: float) -> int:
	var i := 0
	while i < keys.size() - 2 and float(keys[i + 1][0]) <= s:
		i += 1
	return i


## keyed channel (3 heading, 4 pitch trim, 5 roll): Hermite with Catmull-Rom slopes; headings
## unwrapped along the keys; a segment with equal ends stays flat
static func _chan(keys: Array, s: float, col: int) -> float:
	var n := keys.size()
	var vals := PackedFloat64Array()
	vals.resize(n)
	vals[0] = float(keys[0][col])
	for j in range(1, n):
		var dv := float(keys[j][col]) - vals[j - 1]
		if col == 3:
			dv = wrapf(dv, -180.0, 180.0)
		vals[j] = vals[j - 1] + dv
	if s <= float(keys[0][0]):
		return vals[0]
	if s >= float(keys[n - 1][0]):
		return vals[n - 1]
	var i := _seg(keys, s)
	var s0 := float(keys[i][0])
	var s1 := float(keys[i + 1][0])
	var h := s1 - s0
	var t := (s - s0) / h
	var flat := absf(vals[i + 1] - vals[i]) < 1e-6
	var m0 := 0.0
	var m1 := 0.0
	if not flat and i > 0 and absf(vals[i] - vals[i - 1]) > 1e-6:
		m0 = (vals[i + 1] - vals[i - 1]) / (s1 - float(keys[i - 1][0]))
	if not flat and i + 2 < n and absf(vals[i + 2] - vals[i + 1]) > 1e-6:
		m1 = (vals[i + 2] - vals[i]) / (float(keys[i + 2][0]) - s0)
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * vals[i] + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * vals[i + 1] + (t3 - t2) * h * m1


## w_hd (6), g_pitch (7): smoothstep between keys
static func _lin(keys: Array, s: float, col: int) -> float:
	var n := keys.size()
	if s <= float(keys[0][0]):
		return float(keys[0][col])
	if s >= float(keys[n - 1][0]):
		return float(keys[n - 1][col])
	var i := _seg(keys, s)
	var u := smoothstep(float(keys[i][0]), float(keys[i + 1][0]), s)
	return lerpf(float(keys[i][col]), float(keys[i + 1][col]), u)


static func _basis(keys: Array, s: float, v: Vector3) -> Basis:
	var hd := _chan(keys, s, 3)
	var vh := Vector2(v.x, v.z).length()
	if vh > 1.0:
		var hd_v := rad_to_deg(atan2(v.x, -v.z))
		hd += wrapf(hd_v - hd, -180.0, 180.0) * _lin(keys, s, 6)
	var hr := deg_to_rad(hd)
	var along := v.x * sin(hr) - v.z * cos(hr)   # speed along the heading
	var pitch_v := 0.0
	if absf(along) > 0.3 or absf(v.y) > 0.3:
		pitch_v = rad_to_deg(atan2(v.y, along))
	var pt := _chan(keys, s, 4) + _lin(keys, s, 7) * pitch_v
	var rl := _chan(keys, s, 5)
	return Basis.from_euler(Vector3(deg_to_rad(pt), -hr, deg_to_rad(-rl)))   # YXZ: heading, pitch, roll


static func _ramp(s: float, s0: float, w: float) -> float:
	return clampf((s - s0) / w, 0.0, 1.0)


## the car's channels: plain functions of s and q
static func _k(s: float, q: Dictionary) -> Dictionary:
	var ign: float = EVENTS["ignite"]
	var lamps := _ramp(s, EVENTS["lamps"], 0.5)
	var damage := 0.0
	var scrape := 0.0
	for id in DAMAGE:
		if state(q, String(id)) != "miss":
			continue
		var si: float = EVENTS["scrape_" + String(id)]
		damage += float(DAMAGE[id]) * _ramp(s, si, 0.15)
		if s >= si - 0.05:
			scrape = maxf(scrape, 1.0 - _ramp(s, si, 0.4))
	var lamp_l := lamps
	if state(q, "T2") == "miss":
		lamp_l *= 1.0 - _ramp(s, EVENTS["scrape_T2"], 0.08)
	return {
		"engine": _ramp(s, ign, 1.2),
		"lamps": lamps,
		"lamp_l": lamp_l,
		"lamp_r": lamps,
		"hover": smoothstep(float(EVENTS["lift"]), float(EVENTS["hover"]), s),
		"boost": _ramp(s, EVENTS["launch"], 0.4) * (1.0 - _ramp(s, EVENTS["pivot_glass"], 0.5)) + _ramp(s, EVENTS["pullout"], 1.0),
		"damage": minf(damage, 1.0),
		"scrape": scrape,
	}
