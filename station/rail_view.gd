extends RefCounted
## station/rail_view.gd: STATION WEST'S WINDOW ON THE RAIL TIMETABLE (rail build steps 2 and 3).
## The one place where the station reads openworld/rail/ (plan.gd, clock.gd, timetable.gd). The
## station's actors use it: the two trains (actors/train.gd, train2.gd), the departure board and
## its notice line (actors/board.gd) and the hall clock (actors/clock.gd). Nothing here is stored
## that is not a cache of a pure function of the clock value t (Sim.t): with --time T everything
## shows the state of Sim.t = T.
##
## THE FRAME. The station is built in its own local frame (x along the hall, d north, y up; the
## front on local south). In the open world the building stands turned (openworld/lots/handbuilt.gd:
## lot F4, front NORTH = turned 180 deg about y), so local x is NOT world x. frame(node) gives the
## world-from-local transform of an actor: the node's REAL global transform when it stands at
## STATION WEST's place in the world (within NEAR metres of the station's centre), else (the design
## scene "station": the building unturned at the origin) the VIRTUAL install DESIGN_XF, the same
## place and turn as the open world's. Rail positions (Plan.pos: x, d) go in as world (x, 0, -d).
##
## THE TRAINS. Every leg of the night (Timetable.night_legs) of a U set (ids "U1" .. "U5": the
## regular sets, the HARBOUR workers' trains are regular sets on those legs too) that touches the
## station's stretch is picked once and bucketed per game minute; trains_at(t) gives their state
## at t with Timetable's own functions (prof_at, route_point, Plan.pose: _state() is the part of
## Timetable.leg_state() the station needs), the same as Timetable.trains(t) gives for those sets
## (the MAIL and the PRISON CAR are left out), cached per t so the two adapters share one
## evaluation a frame.
##
## THE BOARD. board_lines(t): the next three entries of Timetable.departures("WEST", t, 3) as 20
## character lines "HH:MM  DEST        P" (the board's existing width). A pass that does not fit
## (departures() words it "MAIL - DOES NOT STOP") shows its words in turn, one part per game minute
## ("MAIL", then "DOES NOT STOP"). The departures are cached until the first of them is due.
##
## THE NOTICE (the board's scrolling bottom line): notice(t) -> [text, t_start]. The text is a pure
## function of t and changes only at the boundaries of segments (a train arrives / leaves STATION
## WEST, a non-stopping train is due within a game minute / has passed); t_start is the start of
## the segment t lies in, so the scroll restarts from the text's first column at each change (a
## clean cut) and is still a pure function of t.
##
## The first call costs the timetable's night (about 0.3 s, once per run, memoised in
## Timetable): it is made on the first frame, never during the building's build.

const Sim = preload("res://scripts/sim.gd")
const Plan = preload("res://openworld/rail/plan.gd")
const Clock = preload("res://openworld/rail/clock.gd")
const TT = preload("res://openworld/rail/timetable.gd")
const S = preload("res://station/plan.gd")

const STATION := "WEST"
const DESIGN_TURN := PI      ## the open world's install: front to the north = turned 180 deg about y
const NEAR := 30.0           ## an actor this close (xz) to the station's centre stands in the world
const SPAN_PAD := 70.0       ## legs whose body comes within this of the stub ends are picked
const NOTE_BACK := "PLEASE STAND BACK FROM THE PLATFORM EDGE"
const SEP := "  *  "
const LINE_CHARS := 20       ## the board's lines: 20 characters (station/plan.gd HALL_LINES)

static var _prepared := false
static var _legs: Array = []          ## legs of U sets that touch the station's stretch (night order)
static var _t_cache := NAN
static var _states: Array = []
static var _dep: Array = []
static var _dep_t := NAN
static var _stands: Array = []        ## [a, d, platform, dest, clock] in real s of the night
static var _passes: Array = []        ## [w0, w1] in real s of the night: a non-stopping train due / passing
static var _bounds: PackedFloat64Array = PackedFloat64Array()
static var _buckets: Array = []       ## per game minute of the night: indices into _legs active in it
static var _lines: Array = []
static var _lines_t := Vector2(INF, -INF)   ## [from, until) the cached board lines hold
static var _note: Array = []
static var _note_t := Vector2(INF, -INF)    ## [from, until) the cached notice holds


## World-from-local transform of the station's frame, for an actor node of the station.
static func frame(node: Node3D) -> Transform3D:
	if node != null and node.is_inside_tree():
		var g := node.global_transform
		var c := _centre()
		if Vector2(g.origin.x - c.x, g.origin.z - c.z).length() < NEAR:
			return g
	return design_xf()


static var _c := Vector3.INF


## The station's centre in world coordinates (x, 0, z = -d).
static func _centre() -> Vector3:
	if _c == Vector3.INF:
		var at: Vector3 = Plan.station(STATION)["at"]
		_c = Vector3(at.x, 0.0, -at.z)
	return _c


## The virtual install for the design scene (no world place): the open world's.
static func design_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, DESIGN_TURN), _centre())


## Is the frame the node's real one (true) or the virtual one?
static func is_real(node: Node3D) -> bool:
	if node == null or not node.is_inside_tree():
		return false
	var at: Vector3 = Plan.station(STATION)["at"]
	var g := node.global_transform
	return Vector2(g.origin.x - at.x, g.origin.z + at.z).length() < NEAR


## The world rail track ("U_N" / "U_S") that the station's local track d_local lies on.
static func world_track(xf: Transform3D, d_local: float) -> String:
	var p := xf * Vector3(0.0, 0.0, -d_local)
	var w := Vector2(p.x, -p.z)
	var best := ""
	var bd := INF
	for tn in ["U_N", "U_S"]:
		var dd: float = Plan.nearest(tn, w)[1]
		if dd < bd:
			bd = dd
			best = tn
	return best


## A rail position (x, d) in the station's local frame.
static func to_local(xf: Transform3D, p: Vector2) -> Vector3:
	return xf.affine_inverse() * Vector3(p.x, 0.0, -p.y)


## The local x direction (+1 / -1) of a world heading (radians of travel: 0 = east, d grows at +90).
static func local_dir(xf: Transform3D, heading: float) -> float:
	var w := Vector3(cos(heading), 0.0, -sin(heading))
	return signf((xf.basis.inverse() * w).x)


# ------------------------------------------------------------------------------------- the night

static func _prepare() -> void:
	if _prepared:
		return
	_prepared = true
	var legs := TT.night_legs()
	var st := Plan.station(STATION)
	var at: Vector3 = st["at"]
	var x_lo: float = at.x - S.STUB_X - SPAN_PAD
	var x_hi: float = at.x + S.STUB_X + SPAN_PAD
	_legs = []
	for i in legs.size():
		var l: Dictionary = legs[i]
		var sid := String(l["set"])
		if String(l["line"]) != "U" or not sid.begins_with("U"):
			continue
		var hit := false
		for e in l["route"]:
			var tn := String(e[0])
			if tn != "U_N" and tn != "U_S":
				continue
			var xa: float = Plan.pos(tn, float(e[1])).x
			var xb: float = Plan.pos(tn, float(e[2])).x
			if maxf(xa, xb) >= x_lo and minf(xa, xb) <= x_hi:
				hit = true
		if hit:
			_legs.append(l)
	# buckets per game minute (a leg may run past the night's end: it counts at m + NIGHT_MIN)
	var nm := int(Clock.NIGHT_MIN)
	_buckets = []
	for k in nm:
		_buckets.append(PackedInt32Array())
	for li in _legs.size():
		var l: Dictionary = _legs[li]
		var m0 := int(floor(float(l["t0"])))
		var m1 := int(ceil(float(l["t1"])))
		for mm in range(m0, m1):
			var bk: PackedInt32Array = _buckets[posmod(mm, nm)]
			if not bk.has(li):
				bk.append(li)
				_buckets[posmod(mm, nm)] = bk
	# the stands at STATION WEST and the passes of the MAIL: the notice line's segments
	var sm := Clock.SEC_PER_MIN
	_stands = []
	for l in legs:
		if String(l["kind"]) == "stand" and String(l["station"]) == STATION and String(l["set"]).begins_with("U"):
			var a := float(l["t0"]) * sm
			var d := float(l["t1"]) * sm
			_stands.append([a, d, String(l["platform"]), _dest_of(legs, l), Clock.hhmm(d)])
	_passes = []
	var mails: Array = []
	for l in legs:
		if String(l["set"]) == "MAIL" and String(l["kind"]) == "run":
			mails.append(l)
	for l in mails:
		if float(l["prof"]["v"][0]) <= 0.0:
			continue
		var rp := TT.route_point(l["route"], float(l["d0"]))
		if absf(Plan.pos(String(rp[0]), float(rp[1])).x - at.x) > 2.0:
			continue
		var tp := float(l["t0"]) * sm
		var w0 := tp - sm
		var w1 := tp
		var tt := tp - 25.0
		while tt < tp + 25.0:
			if _mail_over(mails, tt / sm, x_lo + SPAN_PAD, x_hi - SPAN_PAD):
				w0 = minf(w0, tt)
				w1 = maxf(w1, tt + 0.05)
			tt += 0.05
		_passes.append([w0, w1])
	var bl: Array = []
	for s in _stands:
		bl.append(float(s[0]))
		bl.append(float(s[1]))
	for p in _passes:
		bl.append(float(p[0]))
		bl.append(float(p[1]))
	var night := Clock.night_len()
	var b2: Array = []
	for v in bl:
		b2.append(fposmod(float(v), night))
	b2.sort()
	_bounds = PackedFloat64Array(b2)
	print("[station rail] %d legs of U sets at STATION WEST, %d stands, %d passes, %d notice boundaries" % [
		_legs.size(), _stands.size(), _passes.size(), _bounds.size()])


## The destination a stand's departure is shown with: the next run of the same set from here.
static func _dest_of(legs: Array, stand: Dictionary) -> String:
	for l in legs:
		if String(l["set"]) == String(stand["set"]) and String(l["kind"]) == "run" and absf(float(l["t0"]) - float(stand["t1"])) < 1e-6:
			return String(l["dest"])
	return ""


## Is any part of the MAIL over world x lo .. hi at night minute m?
static func _mail_over(mails: Array, m: float, lo: float, hi: float) -> bool:
	for l in mails:
		var mm := m
		if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
			mm = m + Clock.NIGHT_MIN
			if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
				continue
		var s := TT.leg_state(l, mm)
		for bd in s["body"]:
			var tn := String(bd[0])
			if tn != "U_N" and tn != "U_S":
				continue
			var xa: float = Plan.pos(tn, float(bd[1])).x
			var xb: float = Plan.pos(tn, float(bd[2])).x
			if maxf(xa, xb) >= lo and minf(xa, xb) <= hi:
				return true
	return false


# ------------------------------------------------------------------------------------- queries

## The U sets near STATION WEST at t: Timetable.leg_state() dicts (as Timetable.trains(t) gives).
static func trains_at(t: float) -> Array:
	if t == _t_cache:
		return _states
	_prepare()
	var m := Clock.night_minutes(t)
	var out: Array = []
	var seen := {}
	for li in _buckets[clampi(int(floor(m)), 0, int(Clock.NIGHT_MIN) - 1)]:
		var l: Dictionary = _legs[li]
		var mm := m
		if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
			mm = m + Clock.NIGHT_MIN
			if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
				continue
		var sid := String(l["set"])
		if seen.has(sid):
			continue
		seen[sid] = true
		out.append(_state(l, mm))
	_t_cache = t
	_states = out
	return out


## The part of Timetable.leg_state(l, m) the station needs (the same calls: prof_at, route_point,
## Plan.pose), without the body intervals and loops it does not use: id, line, label, dir, track,
## c, pos, heading, speed, state, station, len, dest, kind. The probe checks it against
## Timetable.trains(t).
static func _state(l: Dictionary, m: float) -> Dictionary:
	var dn: float = l["d1"]
	var v := 0.0
	if l["kind"] == "run":
		var r := TT.prof_at(l["prof"], (m - float(l["t0"])) * Clock.SEC_PER_MIN)
		dn = r[0]
		v = r[1]
	var rp := TT.route_point(l["route"], dn)
	var tr := String(rp[0])
	var c: float = rp[1]
	var p := Plan.pose(tr, c)
	var hd: float = p[1] + (PI if float(rp[2]) < 0.0 else 0.0)
	return {"id": l["set"], "line": l["line"], "label": l["label"], "dir": l["dir"], "track": tr, "c": c, "pos": p[0],
		"heading": hd, "speed": v, "state": l["state"], "station": l["station"], "len": l["len"], "dest": l["dest"], "kind": l["kind"]}


## The next n departures of STATION WEST after t (Timetable.departures), cached until the first is due.
static func departures(t: float, n: int = 3) -> Array:
	if _dep.size() >= n and not is_nan(_dep_t) and t >= _dep_t and t < float(_dep[0]["t"]):
		return _dep.slice(0, n)
	_dep = TT.departures(STATION, t, n)
	_dep_t = t
	return _dep.slice(0, n)


## "WEST_2" -> "2"
static func platform_no(pl: String) -> String:
	var i := pl.rfind("_")
	return pl.substr(i + 1) if i >= 0 else pl


## The board's three lines at t (20 characters each).
static func board_lines(t: float) -> Array:
	if t >= _lines_t.x and t < _lines_t.y:
		return _lines
	var out: Array = []
	var ds := departures(t, 3)
	var until := INF if ds.is_empty() else float(ds[0]["t"])
	for d in ds:
		out.append(board_line(d, t))
		if String(d["kind"]) == "pass":
			until = minf(until, (floor(t / Clock.SEC_PER_MIN) + 1.0) * Clock.SEC_PER_MIN)
	while out.size() < 3:
		out.append("")
	_lines = out
	_lines_t = Vector2(t, until)
	return out


static func board_line(d: Dictionary, t: float) -> String:
	var dest := String(d["dest"])
	var head := String(d["clock"]) + "  "
	var plat := platform_no(String(d["platform"]))
	var room := LINE_CHARS - head.length() - 1
	if dest.length() > room:
		# too long for the line (the pass): its parts in turn, one a game minute
		var parts := dest.split(" - ")
		var k := int(floor(t / Clock.SEC_PER_MIN)) % parts.size()
		var part := String(parts[k]).substr(0, LINE_CHARS - head.length())
		return head + part if plat == "" else head + part.rpad(room) + plat
	return head + dest.rpad(room) + plat


## The notice line: [text, t_start of its segment].
static func notice(t: float) -> Array:
	if t >= _note_t.x and t < _note_t.y:
		return _note
	_prepare()
	var night := Clock.night_len()
	var tn := fposmod(t, night)
	var base := t - tn
	# the segment: from the last boundary at or before t to the next one (across the wrap)
	var t_start := base
	var i := _bounds.bsearch(tn, false) - 1
	if i >= 0:
		t_start = base + _bounds[i]
	elif _bounds.size() > 0:
		t_start = base - night + _bounds[_bounds.size() - 1]
	var t_end := base + night
	if i + 1 < _bounds.size():
		t_end = base + _bounds[i + 1]
	elif _bounds.size() > 0:
		t_end = base + night + _bounds[0]
	_note = _notice_text(t, tn, t_start, night)
	_note_t = Vector2(t, t_end)
	return _note


static func _notice_text(t: float, tn: float, t_start: float, night: float) -> Array:
	for p in _passes:
		if _in_win(tn, float(p[0]), float(p[1]), night):
			return ["STAND BACK: TRAIN NOT STOPPING" + SEP, t_start]
	for s in _stands:
		if _in_win(tn, float(s[0]), float(s[1]), night):
			return ["NOW BOARDING  %s %s  PLATFORM %s%s%s%s" % [s[4], s[3], platform_no(String(s[2])), SEP, NOTE_BACK, SEP], t_start]
	for d in departures(t, 3):
		if String(d["kind"]) == "dep":
			return ["NEXT TRAIN  %s %s  PLATFORM %s%s%s%s" % [d["clock"], d["dest"], platform_no(String(d["platform"])), SEP, NOTE_BACK, SEP], t_start]
	return [NOTE_BACK + SEP, t_start]


static func _in_win(tn: float, a: float, b: float, night: float) -> bool:
	var aa := fposmod(a, night)
	var ln := b - a
	return fposmod(tn - aa, night) < ln


## Hand angles of the hall clock at t (radians clockwise from twelve): [hour, minute]. The hands
## sweep (see actors/clock.gd).
static func clock_angles(t: float) -> Array:
	var m := Clock.game_minutes(t)
	return [fposmod(m / 60.0, 12.0) / 12.0 * TAU, fposmod(m, 60.0) / 60.0 * TAU]


## hh:mm read back from hand angles (hours 1..12 as a clock face shows them, compared mod 12).
static func read_clock(hour_a: float, min_a: float) -> String:
	var mm := int(floor(fposmod(min_a, TAU) / TAU * 60.0 + 1e-4)) % 60
	var hh := int(floor(fposmod(hour_a, TAU) / TAU * 12.0 + 1e-4)) % 12
	return "%02d:%02d" % [12 if hh == 0 else hh, mm]
