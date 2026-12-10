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
## station's stretch is picked once; trains_at(t) gives their Timetable.leg_state() at t, exactly
## as Timetable.trains(t) would for those sets (the MAIL and the PRISON CAR are left out), cached
## per t so the two adapters share one evaluation a frame.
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


## World-from-local transform of the station's frame, for an actor node of the station.
static func frame(node: Node3D) -> Transform3D:
	var at: Vector3 = Plan.station(STATION)["at"]
	var c := Vector3(at.x, 0.0, -at.z)
	if node != null and node.is_inside_tree():
		var g := node.global_transform
		if Vector2(g.origin.x - c.x, g.origin.z - c.z).length() < NEAR:
			return g
	return design_xf()


## The virtual install for the design scene (no world place): the open world's.
static func design_xf() -> Transform3D:
	var at: Vector3 = Plan.station(STATION)["at"]
	return Transform3D(Basis(Vector3.UP, DESIGN_TURN), Vector3(at.x, 0.0, -at.z))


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
	for l in _legs:
		var mm := m
		if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
			mm = m + Clock.NIGHT_MIN
			if not (float(l["t0"]) <= mm and mm < float(l["t1"])):
				continue
		var sid := String(l["set"])
		if seen.has(sid):
			continue
		seen[sid] = true
		out.append(TT.leg_state(l, mm))
	_t_cache = t
	_states = out
	return out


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
	var out: Array = []
	for d in departures(t, 3):
		out.append(board_line(d, t))
	while out.size() < 3:
		out.append("")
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
	_prepare()
	var night := Clock.night_len()
	var tn := fposmod(t, night)
	var base := t - tn
	# the segment start: the last boundary at or before t (across the wrap)
	var t_start := base
	var i := _bounds.bsearch(tn, false) - 1
	if i >= 0:
		t_start = base + _bounds[i]
	elif _bounds.size() > 0:
		t_start = base - night + _bounds[_bounds.size() - 1]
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
