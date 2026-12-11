extends RefCounted
## openworld/rail/timetable.gd: EVERY TRAIN AS A PURE FUNCTION OF THE CLOCK (PLAN.md section 5).
##
## ---------------------------------------------------------------------------------------------
## THE CALL FOR THE CASINO GETAWAY (RESERVATIONS.md condition 3)
##
##   Timetable.nose_windows(track_name, c_from, c_to, t_from, t_to) -> {"east": [[t_in, t_out], ...],
##                                                                       "west": [[t_in, t_out], ...]}
##   The clock values t (real seconds, the same value as Sim.t) at which some train's NOSE is over
##   chainage c_from .. c_to of the track, for each direction ("east" = increasing chainage, from
##   VESPER towards COURIER on the high line), within t_from .. t_to. Exact to the motion profile
##   (1 m steps), never sampled in time; any window, across night wraps, t may be negative.
##
##   Timetable.getaway_span_windows(t_from, t_to)  the same for the span east of pier 2 (arcade
##   s 60 .. 90 as the getaway session named it; Plan.getaway_span_c()).
##
##   Example (the default night, at the default pace):
##     Timetable.getaway_span_windows(0.0, 120.0)
##       -> {"east": [[64.7, 67.1]], "west": [[31.9, 35.4], [113.0, 116.1]]}
##     (high-line chainage 289.68 .. 320.61; the high line runs every 16 game minutes = 80 s, so the
##     pattern repeats with t + 80; a train's nose crosses the span for about 2.5 to 3.5 s)
## ---------------------------------------------------------------------------------------------
##
## Other calls:
##   trains(t, phases, mode) -> Array of dicts, one per train in service at clock value t:
##     id (the set), line ("U" / "H"), label (the service), dir (+1 east = increasing chainage, -1),
##     track and c (where the nose is), pos (Vector2 x, d), heading (radians, of travel), speed
##     (m/s), state ("running", "standing", "turning", "stabled"), station (id or ""), loop ("",
##     "D4", "COURIER"), doors (world side of the open doors, "" while closed), len (m), extra
##     ("PRISON CAR" when coupled), dest (the service's destination), body (the occupied
##     [track, c0, c1] intervals), route (the leg's route: [[track, c_from, c_to], ...], the tail
##     at route distance 0; shared, do not change it) and d (the nose's route distance).
##   departures(station_id, t, n, phases) -> the next n departures (and announced passes) from t:
##     {t (clock value), clock ("HH:MM"), dest, platform, line, label, kind ("dep" / "pass")}.
##   night_legs(phases) -> the canonical night: every run and stand of every set (start times in
##     [0, 480) game minutes; a leg may run past 480 into the next night).
##
## NOTHING INTEGRATES FRAME DELTAS: a train's place comes from t alone (the night repeats every
## Clock.night_len() seconds), so renders are repeatable, the past is exact, t may jump or run
## backwards. The night is built once from constants and memoised (a cache of a pure computation).
##
## The motion: each run is a profile along its route with the line's acceleration and braking, a
## speed cap per line and a lateral limit on curves (v <= sqrt(A_LAT * R)); the cruise speed is
## solved (bisection) so that the run takes exactly its scheduled time. Runs that pass a station
## without stopping (the MAIL) are cut at timing points with a set passing speed.
##
## DYNAMICS (section 5) exist only as the Mode enum and a parameter for now: every call takes a mode;
## only REGULAR (the default night) is built. Other modes print one warning and give REGULAR.

const Plan = preload("res://openworld/rail/plan.gd")
const Clock = preload("res://openworld/rail/clock.gd")

enum Mode { REGULAR, NIGHT_SERVICE, LAST_TRAIN, HELD, PLATFORM_CHANGE, SPECIAL_CARS }
const MODE_DEFAULT := Mode.REGULAR

# ------------------------------------------------------------------ the motion model (PLAN.md section 5)
const ACC := {"U": 1.2, "H": 1.0}           ## m/s^2, acceleration = braking
const V_LINE := {"U": 22.0, "H": 16.0}      ## m/s, the line's cap in the city
const V_YARD := 34.0                        ## m/s on the yard viaduct (x < -585)
const A_LAT := 1.0                          ## m/s^2: v <= sqrt(A_LAT * R) in turnouts, crossovers, sidings (no cant there)
const A_LAT_CURVE := 1.5                    ## m/s^2 on the plain curves of the main tracks (cant ~0.5 + 1.0 uncompensated)
const V_D4_LOOP := 6.0                      ## m/s in the D4 loop's turnouts (they bend to about R 37 on the R 104.6 arc)
const V_PASS := 15.0                        ## m/s: the MAIL through VESPER and STATION WEST

# ------------------------------------------------------------------ the pattern (game minutes after 21:30)
const STEP := 12.0
## UNDERLINE, step k: VESPER dep 10.2 + 12k (east), STATION WEST arr / dep +8.8 / +11.8 (= 22 + 12k
## as in the plan), CENTRAL arr +21.8, dep west +25.6, STATION WEST +35.8 / +38.8, VESPER arr +46.8,
## the next eastbound of the set +48. (The plan: 11, 8, 11, 21, 25, 35, 38, 46; its runs over the
## VESPER and CENTRAL scissors were 3.5 s and 0.8 s too short for the speed model: see STEP1.md.)
const U_E_VESPER := 10.2
const U_RUN_VW_E := 8.8    ## VESPER - STATION WEST eastbound (over VESPER's scissors)
const U_RUN_VW := 8.0      ## STATION WEST - VESPER westbound
const U_DWELL_W := 3.0     ## at STATION WEST
const U_RUN_WC := 10.0     ## STATION WEST - CENTRAL
const U_RUN_CW := 10.2     ## CENTRAL - STATION WEST (over CENTRAL's scissors)
const U_TURN_C := 3.8
const U_TURN_V := 1.2
## HOCHBAHN, step k (H_STEP, not the plan's 12: see STEP1.md "the high line's step"): VESPER high
## dep 8 + 16k (east), COURIER arr + 11.0 into the west road (k even) or the east road (k odd);
## COURIER dep west 8 + 9.75 + 16k from the road the train of step k - 1 stands in, VESPER arr
## + 14.6 (through the D4 loop road). The trains of one step cross in the D4 loop without stopping.
const H_STEP := 16.0
const H_E_VESPER := 8.0
const H_RUN_E := 11.0
const H_W_OFFSET := 9.75
const H_RUN_W := 14.6
## HARBOUR (PLAN.md section 5): the workers' trains leave STATION WEST westbound at these steps k
## (49 + 12k = 21:55, 23:43, 01:31, 03:19) and come back from HARBOUR at these night minutes
## (23:00, 00:36, 02:24, 04:12), taking the eastbound step k_back at VESPER.
const WORKERS_OUT_K := [-2, 7, 16, 25]
const WORKERS_BACK := [82.0, 178.0, 286.0, 394.0]
const WORKERS_BACK_K := [9, 17, 26, 35]
const HARBOUR_RUN := 31.0       ## VESPER -> HARBOUR (the plan: 28; 34 m/s on the viaduct, its curves at the lateral limit)
const HARBOUR_RUN_BACK := 33.0  ## HARBOUR -> VESPER's north road (over the HARBOUR crossover)
const X_HARBOUR_BEHIND := -3465.0   ## the workers' trains stand behind the MAIL + PRISON CAR (x -3542 .. -3473)
const SPARE_RUN := 6.0      ## the spare's move siding -> VESPER north road (the plan: 26.6 s)
const SIDING_RUN := 5.8     ## a relieved set: VESPER south road -> the siding (the plan: 27.7 s)
## THE MAIL: [from, to, timing points [[place, night minute]], consist]
const MAIL_RUNS := [
	{"dep": 96.0, "pass_v": 128.0, "pass_w": 134.0, "arr": 145.0, "dir": 1, "prison": true},     # 23:06 HARBOUR -> 23:55 CENTRAL dock
	{"dep": 151.5, "pass_w": 161.0, "pass_v": 167.0, "arr": 199.0, "dir": -1, "prison": false},  # 00:01 dock -> 00:49 HARBOUR
	{"dep": 300.0, "pass_v": 332.0, "pass_w": 338.0, "arr": 349.0, "dir": 1, "prison": false},   # 02:30 -> 03:19 dock
	{"dep": 391.5, "pass_w": 401.0, "pass_v": 407.0, "arr": 439.0, "dir": -1, "prison": true},   # 04:01 dock -> 04:49 HARBOUR
]
## The regulars turned in VESPER's eastbound (north) road so the MAIL can pass westbound: the
## westbound step k whose train arrives at 57 + 12k (00:15, 04:15).
const OVERRIDE_NORTH_ROAD_K := [9, 29]

static var _legs: Array = []
static var _legs_key := ""
static var _buckets: Array = []
static var _profiles: Dictionary = {}
static var _late: Array = []
static var _early: Array = []
static var _warned := false


# ==================================================================== routes

static func _cn(x: float) -> float:
	return Plan.u_c_at_x("U_N", x)


static func _cs(x: float) -> float:
	return Plan.u_c_at_x("U_S", x)


static func _xr(name: String) -> Vector2:
	return Plan.track(name)["x_range"]


static func _tl(name: String) -> float:
	return float(Plan.track(name)["len"])


## Route length (m) and the point at route distance d: [track, c, sign of travel on that track].
static func route_len(route: Array) -> float:
	var s := 0.0
	for l in route:
		s += absf(float(l[2]) - float(l[1]))
	return s


static func route_point(route: Array, d: float) -> Array:
	var acc := 0.0
	for l in route:
		var L := absf(float(l[2]) - float(l[1]))
		var sg := signf(float(l[2]) - float(l[1]))
		if d <= acc + L + 1e-9:
			return [l[0], float(l[1]) + sg * (d - acc), sg]
		acc += L
	var last: Array = route[route.size() - 1]
	return [last[0], float(last[2]), signf(float(last[2]) - float(last[1]))]


## The occupied [track, c_lo, c_hi] intervals of a body between route distances d_a .. d_b.
static func route_span(route: Array, d_a: float, d_b: float) -> Array:
	var out: Array = []
	var acc := 0.0
	for l in route:
		var L := absf(float(l[2]) - float(l[1]))
		var sg := signf(float(l[2]) - float(l[1]))
		var a := maxf(d_a, acc)
		var b := minf(d_b, acc + L)
		if b > a + 1e-6:
			var ca := float(l[1]) + sg * (a - acc)
			var cb := float(l[1]) + sg * (b - acc)
			out.append([l[0], minf(ca, cb), maxf(ca, cb)])
		acc += L
	return out


## Route distance of the first point of the route on `track` at chainage c (NAN if none).
static func route_d_of(route: Array, track: String, c: float) -> float:
	var acc := 0.0
	for l in route:
		var L := absf(float(l[2]) - float(l[1]))
		if String(l[0]) == track:
			var lo := minf(float(l[1]), float(l[2]))
			var hi := maxf(float(l[1]), float(l[2]))
			if c >= lo - 1e-6 and c <= hi + 1e-6:
				return acc + absf(c - float(l[1]))
		acc += L
	return NAN


# ==================================================================== speed limits and profiles

static func v_limit(line: String, track: String, c: float) -> float:
	var tr: Dictionary = Plan.track(track)
	var v: float = V_LINE[line]
	if tr["derived"]:
		var to := Plan.d4_turnout_len()
		if c <= float(tr["c_min"]) + to or c >= float(tr["c_max"]) - to:
			return minf(v, V_D4_LOOP)
		return v_limit(line, String(tr["base"]), c)
	if line == "U" and Plan.pos(track, c).x < Plan.X_S0:
		v = V_YARD
	var a_lat := A_LAT_CURVE if tr["kind"] == "main" else A_LAT
	var els: Array = tr["els"]
	var c0: PackedFloat64Array = tr["c0"]
	for i in els.size():
		if c <= c0[i] + float(els[i]["len"]) + 1e-9 or i == els.size() - 1:
			var r := Plan.el_radius(els[i])
			if r < INF:
				v = minf(v, sqrt(a_lat * r))
			break
	return v


## A run's profile: nose route distances d0 .. d1, scheduled time T (real s), entry / exit speed.
## Returns {d0, ds, v (PackedFloat64Array), t (cumulative), T, late (s over the schedule)}.
static func profile(line: String, route: Array, d0: float, d1: float, T: float, v0: float = 0.0, v1: float = 0.0, body: float = 0.0) -> Dictionary:
	var key := "%s|%s|%.3f|%.3f|%.3f|%.2f|%.2f|%.1f" % [line, str(route), d0, d1, T, v0, v1, body]
	if _profiles.has(key):
		return _profiles[key]
	var D := d1 - d0
	var n := maxi(8, int(ceil(D / maxf(1.0, D / 1500.0))))
	var ds := D / n
	# the limit holds while any part of the body is on the curve: the minimum over the body behind
	# the nose (the route starts at the tail of the train at rest, so d - body >= 0)
	var back := int(ceil(minf(body, d0) / ds))
	var raw := PackedFloat64Array()
	raw.resize(n + 1 + back)
	for i in n + 1 + back:
		var rp := route_point(route, d0 + ds * (i - back))
		raw[i] = v_limit(line, String(rp[0]), float(rp[1]))
	var lim := PackedFloat64Array()
	lim.resize(n + 1)
	for i in n + 1:
		var m := raw[i + back]
		for j in range(i, i + back):
			m = minf(m, raw[j])
		lim[i] = m
	var a: float = ACC[line]
	var lo := maxf(maxf(v0, v1), 0.3)
	var hi: float = V_YARD if line == "U" else float(V_LINE[line])
	var best := _prof_run(lim, ds, a, hi, v0, v1)
	var late := 0.0
	if float(best["T"]) > T:
		late = float(best["T"]) - T
	else:
		for it in 50:
			var mid := (lo + hi) * 0.5
			var pr := _prof_run(lim, ds, a, mid, v0, v1)
			if float(pr["T"]) > T:
				lo = mid
			else:
				hi = mid
				best = pr
	best["d0"] = d0
	best["ds"] = ds
	best["late"] = late
	best["T_sched"] = T
	_profiles[key] = best
	return best


static func _prof_run(lim: PackedFloat64Array, ds: float, a: float, cap: float, v0: float, v1: float) -> Dictionary:
	var n := lim.size() - 1
	var v := PackedFloat64Array()
	v.resize(n + 1)
	for i in n + 1:
		v[i] = minf(lim[i], cap)
	v[0] = minf(v0, v[0]) if v0 > 0.0 else 0.0
	v[n] = minf(v1, v[n]) if v1 > 0.0 else 0.0
	for i in n:
		v[i + 1] = minf(v[i + 1], sqrt(v[i] * v[i] + 2.0 * a * ds))
	for i in range(n, 0, -1):
		v[i - 1] = minf(v[i - 1], sqrt(v[i] * v[i] + 2.0 * a * ds))
	var t := PackedFloat64Array()
	t.resize(n + 1)
	t[0] = 0.0
	for i in n:
		var vs := v[i] + v[i + 1]
		t[i + 1] = t[i] + (2.0 * ds / vs if vs > 1e-9 else 1e9)
	return {"v": v, "t": t, "T": t[n]}


## [nose route distance, speed] at tau real seconds into the run.
static func prof_at(pr: Dictionary, tau: float) -> Array:
	var t: PackedFloat64Array = pr["t"]
	var v: PackedFloat64Array = pr["v"]
	var ds: float = pr["ds"]
	var n := t.size() - 1
	# a run that cannot keep time is squeezed into its slot (rail_check reports it as late)
	if float(pr["late"]) > 0.0:
		tau *= t[n] / float(pr["T_sched"])
	if tau <= 0.0:
		return [float(pr["d0"]), v[0]]
	if tau >= t[n]:
		return [float(pr["d0"]) + ds * n, v[n]]
	var lo := 0
	var hi := n
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if t[mid] <= tau:
			lo = mid
		else:
			hi = mid
	var dt := t[hi] - t[lo]
	var x := tau - t[lo]
	var acc := (v[hi] - v[lo]) / dt if dt > 1e-9 else 0.0
	var s := v[lo] * x + 0.5 * acc * x * x
	return [float(pr["d0"]) + ds * lo + minf(s, ds), v[lo] + acc * x]


## real seconds into the run at which the nose reaches route distance d (linear inside a step).
static func prof_time_at(pr: Dictionary, d: float) -> float:
	var t: PackedFloat64Array = pr["t"]
	var ds: float = pr["ds"]
	var n := t.size() - 1
	var x := clampf((d - float(pr["d0"])) / ds, 0.0, float(n))
	var i := mini(int(floor(x)), n - 1)
	var tt := t[i] + (t[i + 1] - t[i]) * (x - i)
	if float(pr["late"]) > 0.0:
		tt *= float(pr["T_sched"]) / t[n]
	return tt


# ==================================================================== the night

static func _phases_key(phases: Array) -> String:
	var p := phases.duplicate()
	p.sort()
	return ",".join(p)


## The canonical night (see the header). Each leg: set, line, kind ("run" / "stand"), t0, t1
## (night minutes), route, d0 / d1 (nose route distances; equal for a stand), len, dir (+1 / -1),
## prof (runs), state, station, platform (stands: the platform id; runs: the departure platform),
## label, dest, from, to, extra, doors (the world side of the platform), passenger (bool).
static func night_legs(phases: Array = Plan.SERVICE_PHASES) -> Array:
	var key := _phases_key(phases)
	if key == _legs_key and not _legs.is_empty():
		return _legs
	_late = []
	_early = []
	var legs: Array = []
	if Plan.phase_on("U_CORE", phases):
		_u_night(legs, Plan.phase_on("U_WEST", phases))
	if Plan.phase_on("H_CORE", phases):
		_h_night(legs)
	for l in legs:
		if l["kind"] == "run" and float(l["prof"]["late"]) > 0.0:
			_late.append([l["label"], float(l["prof"]["late"])])
		if l["kind"] == "run" and float(l["prof"]["T"]) < float(l["prof"]["T_sched"]) - 0.5:
			var vv: PackedFloat64Array = l["prof"]["v"]
			_early.append([l["label"], float(l["prof"]["T_sched"]) - float(l["prof"]["T"]), vv[vv.size() - 1]])
	_legs = legs
	_legs_key = key
	# buckets: the legs that touch each game minute of the night (a leg past 480 also in m - 480)
	_buckets = []
	for i in int(Clock.NIGHT_MIN):
		_buckets.append([])
	for li in legs.size():
		var l: Dictionary = legs[li]
		var a := int(floor(float(l["t0"])))
		var b := int(ceil(float(l["t1"])))
		for m in range(a, b):
			_buckets[posmod(m, int(Clock.NIGHT_MIN))].append(li)
	return legs


## Runs that reach their end more than 0.5 s before their scheduled time even at the lowest cruise
## speed the profile allows (they wait there): [[label, seconds early, end speed], ...]. A run that
## ends at a timing point (end speed > 0) must not be early: the train would hang in mid-run.
static func early_runs(phases: Array = Plan.SERVICE_PHASES) -> Array:
	night_legs(phases)
	return _early


## Runs that could not keep their scheduled time: [[label, seconds late], ...].
static func late_runs(phases: Array = Plan.SERVICE_PHASES) -> Array:
	night_legs(phases)
	return _late


static func _run(legs: Array, set_id: String, line: String, route: Array, d0: float, d1: float, t0: float, t1: float,
		length: float, dir: int, label: String, from: String, to: String, dest: String, platform: String,
		passenger: bool, v0: float = 0.0, v1: float = 0.0, extra: String = "") -> void:
	var pr := profile(line, route, d0, d1, (t1 - t0) * Clock.SEC_PER_MIN, v0, v1, length)
	legs.append({"set": set_id, "line": line, "kind": "run", "t0": t0, "t1": t1, "route": route, "d0": d0, "d1": d1,
		"len": length, "dir": dir, "prof": pr, "state": "running", "station": "", "platform": platform, "label": label,
		"dest": dest, "from": from, "to": to, "extra": extra, "doors": "", "passenger": passenger})


static func _stand(legs: Array, set_id: String, line: String, route: Array, t0: float, t1: float, length: float, dir: int,
		state: String, station: String, platform: String, label: String, extra: String = "") -> void:
	var d := route_len(route)
	var doors := ""
	if platform != "":
		for st in Plan.stations():
			for pl in st["platforms"]:
				if pl["id"] == platform:
					doors = String(pl["side"])
	legs.append({"set": set_id, "line": line, "kind": "stand", "t0": t0, "t1": t1, "route": route, "d0": d, "d1": d,
		"len": length, "dir": dir, "prof": {}, "state": state, "station": station, "platform": platform, "label": label,
		"dest": "", "from": station, "to": station, "extra": extra, "doors": doors if state != "stabled" else "", "passenger": state != "stabled"})


## a body standing with its nose at track chainage c_nose, heading dir (+1: nose at the high end)
static func _body(track: String, c_nose: float, length: float, dir: int) -> Array:
	return [[track, c_nose - dir * length, c_nose]]


static func _in_night(t0: float) -> bool:
	return t0 >= 0.0 and t0 < Clock.NIGHT_MIN


# -------------------------------------------------------------------- UNDERLINE

static func _u_night(legs: Array, west: bool) -> void:
	var L := Plan.U_SET_LEN
	var sa := _xr("U_SC_VESPER_A")
	var sb := _xr("U_SC_VESPER_B")
	var sc := _xr("U_SC_CENTRAL_A")
	var xh := _xr("U_XO_HARBOUR")
	var xw := _xr("U_XO_WEST")
	var la := _tl("U_SC_VESPER_A")
	var lb := _tl("U_SC_VESPER_B")
	var lc := _tl("U_SC_CENTRAL_A")
	var sid_nose := 36.4                  # the spare in the siding: east end (nose) 13 m past the fouling point
	var sid_tail := sid_nose + L
	# routes (tail at the start, nose at route distance L)
	var r_e1 := [["U_S", _cs(-258.0), _cs(sa.x)], ["U_SC_VESPER_A", 0.0, la], ["U_N", _cn(sa.y), _cn(258.0)]]
	var r_e1n := [["U_N", _cn(-258.0), _cn(258.0)]]
	var r_e2 := [["U_N", _cn(192.0), _cn(861.0)]]
	var r_w1 := [["U_N", _cn(861.0), _cn(sc.y)], ["U_SC_CENTRAL_A", lc, 0.0], ["U_S", _cs(sc.x), _cs(192.0)]]
	var r_w2 := [["U_S", _cs(258.0), _cs(-258.0)]]
	var r_w2n := [["U_S", _cs(258.0), _cs(sb.y)], ["U_SC_VESPER_B", lb, 0.0], ["U_N", _cn(sb.x), _cn(-258.0)]]
	var r_harb_out := [["U_S", _cs(-192.0), _cs(X_HARBOUR_BEHIND)]]
	var r_harb_back := [["U_S", _cs(X_HARBOUR_BEHIND), _cs(xh.x)], ["U_XO_HARBOUR", 0.0, _tl("U_XO_HARBOUR")], ["U_N", _cn(xh.y), _cn(-192.0)]]
	var r_spare := [["U_SIDING_B4", sid_tail, 0.0], ["U_S", _cs(Plan.SIDING_SW_X), _cs(-330.0)], ["U_XO_WEST", 0.0, _tl("U_XO_WEST")], ["U_N", _cn(xw.y), _cn(-192.0)]]
	var r_siding := [["U_S", _cs(-192.0), _cs(Plan.SIDING_SW_X)], ["U_SIDING_B4", 0.0, sid_tail]]
	# --- the roster: who works each chain (k mod 4) from which eastbound step on
	var owner := {0: "U1", 1: "U2", 2: "U3", 3: "U4"}
	var changes: Array = []          # [k of the eastbound step, chain, new owner]
	var spare := "U5"
	if west:
		var events: Array = []
		for i in WORKERS_OUT_K.size():
			events.append([int(WORKERS_OUT_K[i]) + 4, "out", i])
			events.append([int(WORKERS_BACK_K[i]), "back", i])
		events.sort_custom(func(x, y): return int(x[0]) < int(y[0]))
		var cur := owner.duplicate()
		var away := {}
		for ev in events:
			var k: int = ev[0]
			var ch := posmod(k, 4)
			if ev[1] == "out":
				away[ev[2]] = cur[ch]
				cur[ch] = spare
				changes.append([k, ch, spare])
				spare = ""
			else:
				var back: String = away[ev[2]]
				spare = cur[ch]
				cur[ch] = back
				changes.append([k, ch, back])
	var own := func(k: int) -> String:
		var ch := posmod(k, 4)
		var o: String = owner[ch]
		for c in changes:
			if int(c[1]) == ch and k >= int(c[0]):
				o = c[2]
		return o
	var out_k := {}
	var back_k := {}
	if west:
		for i in WORKERS_OUT_K.size():
			out_k[int(WORKERS_OUT_K[i])] = i
			back_k[int(WORKERS_BACK_K[i])] = i
	var relieved_k := {}      # westbound step k whose set goes to the siding = back k - 4
	for kb in back_k:
		relieved_k[int(kb) - 4] = back_k[kb]
	var spare_k := {}         # eastbound step worked by the spare out of the siding
	for ko in out_k:
		spare_k[int(ko) + 4] = out_k[ko]
	for k in range(-6, 46):
		var te := U_E_VESPER + STEP * k
		var e_set: String = own.call(k)
		var hhmm := Clock.format_minutes(Clock.START_MIN + te)
		var lab_e := "U east %s VESPER - CENTRAL" % hhmm
		# eastbound VESPER -> STATION WEST
		if _in_night(te):
			if spare_k.has(k) or back_k.has(k) or (west and OVERRIDE_NORTH_ROAD_K.has(k - 4)):
				_run(legs, e_set, "U", r_e1n, L, route_len(r_e1n), te, te + U_RUN_VW_E, L, 1, lab_e, "VESPER", "WEST", "CENTRAL", "VESPER_N", true)
			else:
				_run(legs, e_set, "U", r_e1, L, route_len(r_e1), te, te + U_RUN_VW_E, L, 1, lab_e, "VESPER", "WEST", "CENTRAL", "VESPER_S", true)
		var t_aw := te + U_RUN_VW_E
		if _in_night(t_aw):
			_stand(legs, e_set, "U", _body("U_N", _cn(258.0), L, 1), t_aw, t_aw + U_DWELL_W, L, 1, "standing", "WEST", "WEST_2", lab_e)
		var t_dw := t_aw + U_DWELL_W
		if _in_night(t_dw):
			_run(legs, e_set, "U", r_e2, L, route_len(r_e2), t_dw, t_dw + U_RUN_WC, L, 1, lab_e, "WEST", "CENTRAL", "CENTRAL", "WEST_2", true)
		var t_ac := t_dw + U_RUN_WC
		if _in_night(t_ac):
			_stand(legs, e_set, "U", _body("U_N", _cn(861.0), L, 1), t_ac, t_ac + U_TURN_C, L, 1, "turning", "CENTRAL", "CENTRAL_N", lab_e)
		# westbound CENTRAL -> STATION WEST -> VESPER (the same set)
		var tw := t_ac + U_TURN_C
		var hw := Clock.format_minutes(Clock.START_MIN + tw)
		var harbour := out_k.has(k)
		var lab_w := "U west %s CENTRAL - %s" % [hw, "HARBOUR" if harbour else "VESPER"]
		var dest_w := "HARBOUR" if harbour else "VESPER"
		if _in_night(tw):
			_run(legs, e_set, "U", r_w1, L, route_len(r_w1), tw, tw + U_RUN_CW, L, -1, lab_w, "CENTRAL", "WEST", dest_w, "CENTRAL_N", true)
		var t_aw2 := tw + U_RUN_CW
		if _in_night(t_aw2):
			_stand(legs, e_set, "U", _body("U_S", _cs(192.0), L, -1), t_aw2, t_aw2 + U_DWELL_W, L, -1, "standing", "WEST", "WEST_1", lab_w)
		var north := OVERRIDE_NORTH_ROAD_K.has(k) and west
		# the override's run over VESPER's scissors takes 0.8 min longer: it leaves STATION WEST earlier
		var t_dw2 := t_aw2 + U_DWELL_W - (U_RUN_VW_E - U_RUN_VW if north else 0.0)
		if _in_night(t_dw2):
			_run(legs, e_set, "U", r_w2n if north else r_w2, L, route_len(r_w2n if north else r_w2), t_dw2, t_dw2 + (U_RUN_VW_E if north else U_RUN_VW), L, -1, lab_w,
				"WEST", "VESPER", dest_w, "WEST_1", true)
		var t_av := t_dw2 + (U_RUN_VW_E if north else U_RUN_VW)
		if not _in_night(t_av):
			continue
		if harbour:
			# the workers' train: one minute at VESPER, on to HARBOUR, stand, back to VESPER's north road
			var i: int = out_k[k]
			_stand(legs, e_set, "U", _body("U_S", _cs(-258.0), L, -1), t_av, t_av + 1.0, L, -1, "standing", "VESPER", "VESPER_S", lab_w)
			_run(legs, e_set, "U", r_harb_out, L, route_len(r_harb_out), t_av + 1.0, t_av + 1.0 + HARBOUR_RUN, L, -1, lab_w, "VESPER", "HARBOUR", "HARBOUR", "VESPER_S", true)
			var tb: float = WORKERS_BACK[i]
			_stand(legs, e_set, "U", _body("U_S", _cs(X_HARBOUR_BEHIND), L, -1), t_av + 1.0 + HARBOUR_RUN, tb, L, -1, "turning", "HARBOUR", "HARBOUR_S", lab_w)
			var kb: int = WORKERS_BACK_K[i]
			var t_ev := U_E_VESPER + STEP * kb
			var lab_b := "U workers %s HARBOUR - CENTRAL" % Clock.format_minutes(Clock.START_MIN + tb)
			_run(legs, e_set, "U", r_harb_back, L, route_len(r_harb_back), tb, tb + HARBOUR_RUN_BACK, L, 1, lab_b, "HARBOUR", "VESPER", "CENTRAL", "HARBOUR_S", true)
			_stand(legs, e_set, "U", _body("U_N", _cn(-192.0), L, 1), tb + HARBOUR_RUN_BACK, t_ev, L, 1, "standing", "VESPER", "VESPER_N", lab_b)
		elif relieved_k.has(k):
			# relieved by the train back from HARBOUR: into the siding as the new spare
			_stand(legs, e_set, "U", _body("U_S", _cs(-258.0), L, -1), t_av, t_av + 1.0, L, -1, "turning", "VESPER", "VESPER_S", lab_w)
			_run(legs, e_set, "U", r_siding, L, route_len(r_siding), t_av + 1.0, t_av + 1.0 + SIDING_RUN, L, -1, "U empty to the B4 siding", "VESPER", "", "", "", false)
			var nxt := Clock.NIGHT_MIN
			for ko in out_k:
				var t_out := U_E_VESPER + STEP * (int(ko) + 4) - 8.0
				if t_out > t_av + 1.0 + SIDING_RUN and t_out < nxt:
					nxt = t_out
			if nxt == Clock.NIGHT_MIN:
				nxt = Clock.NIGHT_MIN + U_E_VESPER + STEP * (int(WORKERS_OUT_K[0]) + 4) - 8.0
			_stand(legs, e_set, "U", _body("U_SIDING_B4", sid_nose, L, -1), t_av + 1.0 + SIDING_RUN, nxt, L, -1, "stabled", "", "", "spare in the B4 siding")
		elif north:
			_stand(legs, e_set, "U", _body("U_N", _cn(-258.0), L, -1), t_av, t_av + U_TURN_V, L, -1, "turning", "VESPER", "VESPER_N", lab_w)
		else:
			_stand(legs, e_set, "U", _body("U_S", _cs(-258.0), L, -1), t_av, t_av + U_TURN_V, L, -1, "turning", "VESPER", "VESPER_S", lab_w)
	if not west:
		return
	# the spare's moves out of the siding (8 minutes before the eastbound step it works)
	for ko in out_k:
		var ks := int(ko) + 4
		var td := U_E_VESPER + STEP * ks
		var s_set: String = own.call(ks)
		_run(legs, s_set, "U", r_spare, L, route_len(r_spare), td - 8.0, td - 8.0 + SPARE_RUN, L, 1, "U empty from the B4 siding", "", "VESPER", "", "", false)
		_stand(legs, s_set, "U", _body("U_N", _cn(-192.0), L, 1), td - 8.0 + SPARE_RUN, td, L, 1, "standing", "VESPER", "VESPER_N",
			"U east %s VESPER - CENTRAL" % Clock.format_minutes(Clock.START_MIN + td))
	# the spare standing in the siding at the start of the night is the set the night ends with
	# there (the canonical leg from the last relieved set runs past 480 and covers it).
	_mail_night(legs)


# -------------------------------------------------------------------- THE MAIL and the PRISON CAR

static func _mail_night(legs: Array) -> void:
	var xh := _xr("U_XO_HARBOUR")
	var sc := _xr("U_SC_CENTRAL_A")
	var dk := _tl("U_DOCK")
	var nose_dock := float(Plan.stop_c("CENTRAL", "U_DOCK", 1))      # the MAIL alone: x 849.5
	var prison_front := nose_dock + Plan.PRISON_LEN                  # x 866.5
	var in_route := func(length: float, front_c: float) -> Array:
		return [["U_S", _cs(-3542.0), _cs(xh.x)], ["U_XO_HARBOUR", 0.0, _tl("U_XO_HARBOUR")], ["U_N", _cn(xh.y), _cn(740.0)], ["U_DOCK", 0.0, front_c]]
	var out_route := func(length: float, tail_c: float) -> Array:
		return [["U_DOCK", tail_c, 0.0], ["U_N", _cn(740.0), _cn(sc.y)], ["U_SC_CENTRAL_A", _tl("U_SC_CENTRAL_A"), 0.0], ["U_S", _cs(sc.x), _cs(-3542.0)]]
	for i in MAIL_RUNS.size():
		var r: Dictionary = MAIL_RUNS[i]
		var coupled: bool = r["prison"]
		var length := Plan.MAIL_LEN + (Plan.PRISON_LEN if coupled else 0.0)
		var extra := "PRISON CAR" if coupled else ""
		var route: Array
		var lab := "MAIL %s %s" % [Clock.format_minutes(Clock.START_MIN + float(r["dep"])), "HARBOUR - CENTRAL" if int(r["dir"]) > 0 else "CENTRAL - HARBOUR"]
		if int(r["dir"]) > 0:
			route = in_route.call(length, prison_front if coupled else nose_dock)
		else:
			route = out_route.call(length, prison_front if coupled else nose_dock)
		var D := route_len(route)
		# timing points: the nose at x -225 (VESPER) and x 225 (STATION WEST) on the line's track
		var tr_line := "U_N" if int(r["dir"]) > 0 else "U_S"
		var d_v := route_d_of(route, tr_line, _cn(-225.0) if int(r["dir"]) > 0 else _cs(-225.0))
		var d_w := route_d_of(route, tr_line, _cn(225.0) if int(r["dir"]) > 0 else _cs(225.0))
		var pts: Array     # [nose distance, time, speed]
		if int(r["dir"]) > 0:
			pts = [[length, float(r["dep"]), 0.0], [d_v, float(r["pass_v"]), V_PASS], [d_w, float(r["pass_w"]), V_PASS], [D, float(r["arr"]), 0.0]]
		else:
			pts = [[length, float(r["dep"]), 0.0], [d_w, float(r["pass_w"]), V_PASS], [d_v, float(r["pass_v"]), V_PASS], [D, float(r["arr"]), 0.0]]
		for j in pts.size() - 1:
			_run(legs, "MAIL", "U", route, float(pts[j][0]), float(pts[j + 1][0]), float(pts[j][1]), float(pts[j + 1][1]), length,
				int(r["dir"]), lab, "", "", "CENTRAL" if int(r["dir"]) > 0 else "HARBOUR", "", false, float(pts[j][2]), float(pts[j + 1][2]), extra)
		# the stand after the run
		var t_a := float(r["arr"])
		var t_next: float = float(MAIL_RUNS[(i + 1) % MAIL_RUNS.size()]["dep"])
		if t_next <= t_a:
			t_next += Clock.NIGHT_MIN
		if int(r["dir"]) > 0:
			if coupled:
				# the PRISON CAR (leading) is uncoupled at the buffers end and stays until the 04:03 MAIL
				var t_take: float = float(MAIL_RUNS[3]["dep"])
				_stand(legs, "PRISON CAR", "U", _body("U_DOCK", prison_front, Plan.PRISON_LEN, 1), t_a, t_take, Plan.PRISON_LEN, 1, "stabled", "CENTRAL", "", "PRISON CAR in CENTRAL's dock road")
			_stand(legs, "MAIL", "U", _body("U_DOCK", nose_dock, Plan.MAIL_LEN, 1), t_a, t_next, Plan.MAIL_LEN, 1, "stabled", "CENTRAL", "", "MAIL in CENTRAL's dock road")
		else:
			_stand(legs, "MAIL", "U", _body("U_S", _cs(-3542.0), length, -1), t_a, t_next, length, -1, "stabled", "HARBOUR", "", "MAIL at HARBOUR", extra)


# -------------------------------------------------------------------- HOCHBAHN (phase 1)

static func _h_night(legs: Array) -> void:
	var L := Plan.H_SET_LEN
	var hc: Dictionary = Plan.track("H")
	var lp: Dictionary = Plan.track("H_D4_LOOP")
	var c_sw: float = float(hc["c0"][5])
	var c_v := Plan.stop_c("VESPER_HIGH", "H", -1)          # westbound nose at VESPER (x -229)
	var c_cn := Plan.stop_c("COURIER", "H", 1)              # northbound nose at COURIER (d 160), west road
	var c_ce := Plan.stop_c("COURIER", "H_COURIER_E", 1)    # the same in the east road
	var to_d4 := [["H_D4_LOOP", float(lp["c_max"]), float(lp["c_min"])], ["H", float(lp["c_min"]), c_v]]
	# [route east, route west, road, platform] for the west road (0) and the east road (1)
	var roads := [
		[[["H", c_v, c_cn]], [["H", c_cn, float(lp["c_max"])]] + to_d4, "H", "COURIER_W"],
		[[["H", c_v, c_sw], ["H_COURIER_E", 0.0, c_ce]], [["H_COURIER_E", c_ce, 0.0], ["H", c_sw, float(lp["c_max"])]] + to_d4, "H_COURIER_E", "COURIER_E"],
	]
	var n_steps := int(Clock.NIGHT_MIN / H_STEP)
	for k in range(-4, n_steps + 4):
		var te := H_E_VESPER + H_STEP * k
		var sid := "H%d" % (posmod(k, 3) + 1)
		var rd: Array = roads[posmod(k, 2)]
		var r_e: Array = rd[0]
		var r_w: Array = rd[1]
		var lab_e := "H east %s VESPER - COURIER" % Clock.format_minutes(Clock.START_MIN + te)
		if _in_night(te):
			_run(legs, sid, "H", r_e, L, route_len(r_e), te, te + H_RUN_E, L, 1, lab_e, "VESPER_HIGH", "COURIER", "COURIER", "VESPER_HIGH", true)
		var ta := te + H_RUN_E
		var tw := H_E_VESPER + H_W_OFFSET + H_STEP * (k + 1)   # this set leaves COURIER in the next step
		var c_stop: float = c_cn if posmod(k, 2) == 0 else c_ce
		if _in_night(ta):
			_stand(legs, sid, "H", _body(String(rd[2]), c_stop, L, 1), ta, tw, L, 1, "turning", "COURIER", String(rd[3]), lab_e)
		var lab_w := "H west %s COURIER - VESPER" % Clock.format_minutes(Clock.START_MIN + tw)
		if _in_night(tw):
			_run(legs, sid, "H", r_w, L, route_len(r_w), tw, tw + H_RUN_W, L, -1, lab_w, "COURIER", "VESPER_HIGH", "VESPER", String(rd[3]), true)
		var tv := tw + H_RUN_W
		if _in_night(tv):
			_stand(legs, sid, "H", _body("H", c_v, L, -1), tv, te + 3.0 * H_STEP, L, -1, "turning", "VESPER_HIGH", "VESPER_HIGH", lab_w)


# ==================================================================== queries

static func _mode_ok(mode: int) -> void:
	if mode != Mode.REGULAR and not _warned:
		_warned = true
		push_warning("[rail] timetable mode %d is not built yet (step 10): the regular night is given" % mode)


## The state of one leg at night minute m (inside [t0, t1]).
static func leg_state(l: Dictionary, m: float) -> Dictionary:
	var route: Array = l["route"]
	var dn: float = l["d1"]
	var v := 0.0
	if l["kind"] == "run":
		var r := prof_at(l["prof"], (m - float(l["t0"])) * Clock.SEC_PER_MIN)
		dn = r[0]
		v = r[1]
	var rp := route_point(route, dn)
	var tr := String(rp[0])
	var c: float = rp[1]
	var sg: float = rp[2]
	var p := Plan.pose(tr, c)
	var hd: float = p[1] + (PI if sg < 0.0 else 0.0)
	var body := route_span(route, dn - float(l["len"]), dn)
	var loop := ""
	for b in body:
		if String(b[0]) == "H_D4_LOOP":
			loop = "D4"
		elif String(b[0]) == "H_COURIER_E" or (String(b[0]) == "H" and float(b[2]) > Plan.track("H")["c0"][5] and float(b[1]) < Plan.track("H")["c0"][10]):
			loop = "COURIER"
	var doors := ""
	if l["kind"] == "stand" and String(l["doors"]) != "" and m > float(l["t0"]) + 0.1 and m < float(l["t1"]) - 0.2:
		doors = l["doors"]
	return {"id": l["set"], "line": l["line"], "label": l["label"], "dir": l["dir"], "track": tr, "c": c, "pos": p[0],
		"heading": hd, "speed": v, "state": l["state"], "station": l["station"], "loop": loop, "doors": doors,
		"len": l["len"], "extra": l["extra"], "dest": l["dest"], "body": body, "kind": l["kind"],
		# step 4 (the world train): the leg's route (tail at route distance 0) and the nose's route
		# distance, so a set can be laid car by car along the track it really occupies
		"route": route, "d": dn}


## Every train in service at clock value t (see the header).
static func trains(t: float, phases: Array = Plan.SERVICE_PHASES, mode: int = MODE_DEFAULT) -> Array:
	_mode_ok(mode)
	var legs := night_legs(phases)
	var m := Clock.night_minutes(t)
	var out: Array = []
	var seen := {}
	for li in _buckets[clampi(int(floor(m)), 0, int(Clock.NIGHT_MIN) - 1)]:
		var l: Dictionary = legs[li]
		var mm := m
		if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
			mm = m + Clock.NIGHT_MIN
			if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
				continue
		var key := String(l["set"])
		if seen.has(key):
			continue
		seen[key] = true
		out.append(leg_state(l, mm))
	return out


## The next n departures (and announced passes) from a station after clock value t.
static func departures(station_id: String, t: float, n: int = 3, phases: Array = Plan.SERVICE_PHASES, mode: int = MODE_DEFAULT) -> Array:
	_mode_ok(mode)
	var legs := night_legs(phases)
	var evs: Array = []
	for l in legs:
		if l["kind"] != "run":
			continue
		if l["passenger"] and String(l["from"]) == station_id and float(l["d0"]) <= float(l["len"]) + 0.01:
			evs.append([float(l["t0"]), l, "dep"])
		elif String(l["set"]) == "MAIL" and float(l["prof"]["v"][0]) > 0.0:
			# a timing point of the MAIL: announced at the station it passes
			var rp := route_point(l["route"], float(l["d0"]))
			var x := Plan.pos(String(rp[0]), float(rp[1])).x
			var at := "VESPER" if absf(x + 225.0) < 2.0 else ("WEST" if absf(x - 225.0) < 2.0 else "")
			if at == station_id:
				evs.append([float(l["t0"]), l, "pass"])
	var night := Clock.night_index(t)
	var out: Array = []
	for nn in [night, night + 1]:
		var cand: Array = []
		for e in evs:
			var tt := Clock.t_of_night_minutes(float(e[0]), nn)
			if tt > t:
				cand.append([tt, e])
		cand.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
		for c in cand:
			var l: Dictionary = c[1][1]
			var pl := String(l["platform"])
			out.append({"t": c[0], "clock": Clock.hhmm(float(c[0])), "dest": "MAIL - DOES NOT STOP" if c[1][2] == "pass" else String(l["dest"]),
				"platform": pl, "line": l["line"], "label": l["label"], "kind": c[1][2]})
			if out.size() >= n:
				return out
	return out


## See the header: the clock values at which a train's nose is over c_from .. c_to of a track.
static func nose_windows(track_name: String, c_from: float, c_to: float, t_from: float, t_to: float,
		phases: Array = Plan.SERVICE_PHASES, mode: int = MODE_DEFAULT) -> Dictionary:
	_mode_ok(mode)
	var legs := night_legs(phases)
	var lo := minf(c_from, c_to)
	var hi := maxf(c_from, c_to)
	var res := {"east": [], "west": []}
	var n0 := Clock.night_index(t_from) - 1
	var n1 := Clock.night_index(t_to)
	for l in legs:
		var route: Array = l["route"]
		var spans: Array = []         # [nose distance a, b] with the nose on the stretch
		var acc := 0.0
		for rl in route:
			var L := absf(float(rl[2]) - float(rl[1]))
			var tr := String(rl[0])
			var same := tr == track_name or (track_name == "H" and tr == "H_D4_LOOP")
			if same:
				var sg := signf(float(rl[2]) - float(rl[1]))
				# route distance where c enters / leaves [lo, hi]
				var da := acc + clampf((lo - float(rl[1])) * sg, 0.0, L)
				var db := acc + clampf((hi - float(rl[1])) * sg, 0.0, L)
				var a := minf(da, db)
				var b := maxf(da, db)
				if b > a + 1e-6:
					spans.append([a, b])
			acc += L
		for sp in spans:
			var a := maxf(float(sp[0]), float(l["d0"]))
			var b := minf(float(sp[1]), float(l["d1"]))
			if l["kind"] == "stand":
				if float(l["d0"]) < float(sp[0]) - 1e-6 or float(l["d0"]) > float(sp[1]) + 1e-6:
					continue
				a = float(l["t0"])
				b = float(l["t1"])
			else:
				if b <= a + 1e-6:
					continue
				var t0 := float(l["t0"]) + prof_time_at(l["prof"], a) / Clock.SEC_PER_MIN
				var t1 := float(l["t0"]) + prof_time_at(l["prof"], b) / Clock.SEC_PER_MIN
				a = t0
				b = t1
			for nn in range(n0, n1 + 1):
				var ta := Clock.t_of_night_minutes(a, nn)
				var tb := Clock.t_of_night_minutes(b, nn)
				if tb < t_from or ta > t_to:
					continue
				(res["east" if int(l["dir"]) > 0 else "west"] as Array).append([maxf(ta, t_from), minf(tb, t_to)])
	for k in res:
		var arr: Array = res[k]
		arr.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
		var merged: Array = []
		for w in arr:
			if not merged.is_empty() and float(w[0]) <= float(merged[merged.size() - 1][1]) + 1e-6:
				merged[merged.size() - 1][1] = maxf(float(merged[merged.size() - 1][1]), float(w[1]))
			else:
				merged.append([float(w[0]), float(w[1])])
		res[k] = merged
	return res


## The getaway's span (arcade s 60 .. 90, the first span east of pier 2) on the high line.
static func getaway_span_windows(t_from: float, t_to: float) -> Dictionary:
	var c := Plan.getaway_span_c()
	return nose_windows("H", c.x, c.y, t_from, t_to)
