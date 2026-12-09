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
## 109 through viaduct opening 2, left past N2, east along d 16..20 to the hand-over at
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
	"n2": 35.81,            ## closest pass to the canyon tower N2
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
	[35.2268, Vector3(64.0, 258.5, -4.2),      Vector3(40.796, 4.0, -16.483),  68.0, 0.0, -18.0, 1.0, 1.0],
	[36.1568, Vector3(104.0, 264.5, -16.5),    Vector3(41.723, 4.0, -10.403),  76.0, 0.0, 6.0, 1.0, 1.0],
	[38.4568, Vector3(196.0, 276.0, -20.0),    Vector3(40.0, 3.0, 0.0),        90.0, 3.0, 0.0, 1.0, 1.0],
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
