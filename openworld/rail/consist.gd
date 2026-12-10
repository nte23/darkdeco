extends RefCounted
## openworld/rail/consist.gd: THE SETS AND WHERE THEIR CARS STAND (rail build step 4; PLAN.md
## section 4). Pure statics, shared by the world train actor (openworld/actors/world_train.gd) and
## the rail check (openworld/rail/rail_check.gd), so the check tests the very numbers the actor
## uses.
##
## THE SETS (lengths from the game's streamliner, scripts/actors/train.gd: its power car is the
## loco of build_train(), nose tip to the loco | coach gangway; the gaps are its gangways):
##   "U"    power car, 3 coaches, power car   Plan.U_SET_LEN 66 m (it fits the 72 m hall)
##   "MAIL" power car, 3 vans                  Plan.MAIL_LEN 52 m
##   "H"    power car, 1 coach, power car      Plan.H_SET_LEN 52 m (lower cowl: Plan.H_TRAIN_H_MAX)
## The coach and van lengths are solved so each set is exactly its plan length. Every set except
## the MAIL is double-ended: the car order is the same from either end, so the leading car (index
## 0) is always a power car with the painted headlight and the last car carries the dim amber
## marker. The MAIL's power car always leads (it runs round at its termini). Special cars (the
## PRISON CAR, len 69 for the MAIL) are not built yet: the set shows its own 52 m, nothing more.
##
## PLACEMENT: an articulated set (the 1934 streamliners' shared bogies): each car's two bogie
## points are its two ends on the track centre line, at route distances d - off and d - off - L
## behind the timetable's nose (d = the nose's route distance, Timetable leg_state "d" / "route").
## The car body is the chord between them, front end exactly on the front point (so the set's
## nose IS Plan.pos3(track, c)). A car is shown only while both points lie inside one built window
## (openworld/rail/built.gd).

const Plan = preload("res://openworld/rail/plan.gd")
const Timetable = preload("res://openworld/rail/timetable.gd")
const Built = preload("res://openworld/rail/built.gd")
const Train = preload("res://scripts/actors/train.gd")
const Via = preload("res://regions/train_bridge.gd")

const GAP := 0.55            ## gangway between two cars (scripts/actors/train.gd: loco | coach 1)

static var _geo: Dictionary = {}
static var _kinds: Dictionary = {}


## The streamliner's measures, from scripts/actors/train.gd's own construction (its concept frame).
static func geo() -> Dictionary:
	if not _geo.is_empty():
		return _geo
	var fr := Via.frame()
	var s_tip0 := Via.fs_at_u(fr, Train.NOSE_TIP_U, Train.W_C)
	var xu := func(u: float) -> float:
		return s_tip0 - Via.fs_at_u(fr, u, Train.W_C - Train.HW)
	var loco: float = -float(xu.call(Train.GAP1_U))
	var x_c2s: float = xu.call(Train.C2_START_U)
	var g := {
		"loco": loco,
		"x_cab_end": xu.call(486.0),
		"win_off": x_c2s - float(xu.call(Train.WIN2_U[0])),       # coach front -> first window front
		"win_w": float(xu.call(Train.WIN2_U[0])) - float(xu.call(Train.WIN2_U[1])),
		"pitch": float(xu.call(Train.WIN_U[0][0])) - float(xu.call(Train.WIN_U[1][0])),   # > 0
		"orig_coach": (float(xu.call(Train.GAP1_U)) - 0.55) - float(xu.call(Train.C1_END_U)),
		"orig_gap": float(xu.call(Train.C1_END_U)) - x_c2s,
	}
	_geo = g
	return g


## Cars of a kind, from the nose: [{type ("power", "power_rev", "coach", "van"), len, off}], where
## off is the distance from the set's nose to the car's front end; plus the set's length.
static func kind(k: String) -> Dictionary:
	if _kinds.has(k):
		return _kinds[k]
	var lp: float = geo()["loco"]
	var types: Array
	var total: float
	match k:
		"MAIL":
			types = ["power", "van", "van", "van"]
			total = Plan.MAIL_LEN
		"H":
			types = ["power", "coach", "power_rev"]
			total = Plan.H_SET_LEN
		"H2":                    # an alternative for build step 7 (not used): two 15 m coaches, for the R 55 curve
			types = ["power", "coach", "coach", "power_rev"]
			total = Plan.H_SET_LEN
		_:
			types = ["power", "coach", "coach", "coach", "power_rev"]
			total = Plan.U_SET_LEN
	var n_pow := 0
	for t in types:
		if String(t).begins_with("power"):
			n_pow += 1
	var n_mid := types.size() - n_pow
	var lm := (total - n_pow * lp - (types.size() - 1) * GAP) / float(n_mid)
	var cars: Array = []
	var off := 0.0
	for t in types:
		var l := lp if String(t).begins_with("power") else lm
		cars.append({"type": t, "len": l, "off": off})
		off += l + GAP
	var d := {"kind": k, "cars": cars, "len": off - GAP, "mid_len": lm}
	_kinds[k] = d
	return d


## Is this timetable set one the world train builds in this step? U sets (U1..U5, also the workers'
## trains and the spare) and the MAIL; not the H sets (the high line is not built yet: `with_h`
## for the check) and not the special cars ("PRISON CAR", the saloon: a later step).
static func is_set(id: String, line: String, with_h: bool = false) -> bool:
	if line == "H":
		return with_h
	return id == "MAIL" or (id.begins_with("U") and id.substr(1).is_valid_int())


## The kind of a timetable train dictionary.
static func kind_of(tr: Dictionary) -> String:
	if String(tr.get("line", "")) == "H":
		return "H"
	if String(tr.get("id", "")) == "MAIL":
		return "MAIL"
	return "U"


## [track, c] of route distance d (Timetable.route_point without the array of the sign).
static func route_tc(route: Array, d: float) -> Array:
	return Timetable.route_point(route, d)


## World point (rail top) of a track at chainage c.
static func p3(track: String, c: float) -> Vector3:
	var p := Plan.pos(track, c)
	return Vector3(p.x, float(Plan.track(track)["y"]), -p.y)


## Index into Built.windows() of the window that holds (track, c), or -1. `on` (optional) masks
## windows switched off at run time.
static func window_of(track: String, c: float, on: PackedByteArray = PackedByteArray()) -> int:
	var bt := Built.by_track()
	if not bt.has(track):
		return -1
	for w in bt[track]:
		if c >= float(w[0]) - 1e-6 and c <= float(w[1]) + 1e-6:
			var i: int = w[2]
			if on.is_empty() or on[i] != 0:
				return i
	return -1


## Does the train's body touch any built window at all (cheap: its body intervals)?
static func touches_built(tr: Dictionary, on: PackedByteArray = PackedByteArray()) -> bool:
	var bt := Built.by_track()
	for b in tr["body"]:
		var tn := String(b[0])
		if not bt.has(tn):
			continue
		for w in bt[tn]:
			if float(b[2]) >= float(w[0]) and float(b[1]) <= float(w[1]) and (on.is_empty() or on[int(w[2])] != 0):
				return true
	return false


## The placement of every car of a train: fills `out` (one entry per car of its kind, reused
## between calls): {vis (bool), f (Vector3 front point), r (Vector3 rear point), ft / fc, rt / rc
## (track and chainage of the two points), df / dr (their route distances), win (window index or -1)}.
## A car is visible only when both points are inside the SAME built window.
## Each car is RIGID: its rear point is where the track is exactly the car's length (a chord) behind
## its front point; the next car's front point follows one gangway behind. On straight track that is
## the nominal offset (car "off"); in a curve the set reaches a few centimetres further back.
static func place(tr: Dictionary, out: Array, on: PackedByteArray = PackedByteArray(), force_all: bool = false) -> void:
	var kd := kind(kind_of(tr))
	var cars: Array = kd["cars"]
	var route: Array = tr["route"]
	var d: float = tr["d"]
	var touch := force_all or touches_built(tr, on)
	while out.size() < cars.size():
		out.append({"vis": false, "f": Vector3.ZERO, "r": Vector3.ZERO, "ft": "", "fc": 0.0, "rt": "", "rc": 0.0, "df": 0.0, "dr": 0.0, "win": -1})
	if not touch:
		for i in cars.size():
			out[i]["vis"] = false
			out[i]["win"] = -1
		return
	if _place_straight(route, d, cars, out, on, force_all):
		return
	var df := d
	for i in cars.size():
		var o: Dictionary = out[i]
		var L: float = cars[i]["len"]
		var a := Timetable.route_point(route, df)
		var pa := p3(String(a[0]), float(a[1]))
		var dr := df - L
		var b := Timetable.route_point(route, dr)
		var pb := p3(String(b[0]), float(b[1]))
		for it in 6:
			var ch := pa.distance_to(pb)
			if absf(ch - L) < 1e-5:
				break
			dr -= L - ch
			b = Timetable.route_point(route, dr)
			pb = p3(String(b[0]), float(b[1]))
		var wa := window_of(String(a[0]), float(a[1]), on)
		var wb := window_of(String(b[0]), float(b[1]), on)
		o["ft"] = a[0]
		o["fc"] = a[1]
		o["rt"] = b[0]
		o["rc"] = b[1]
		o["df"] = df
		o["dr"] = dr
		o["f"] = pa
		o["r"] = pb
		o["win"] = wa if wa == wb else -1
		o["vis"] = force_all or (wa >= 0 and wa == wb)
		df = dr - GAP


## The fast path of place() (the common case on built track): the whole set on one straight
## element of one route leg. The same points, by plain arithmetic, nothing allocated. Returns false
## when the set is not on one straight (place() then walks the route).
static func _place_straight(route: Array, d: float, cars: Array, out: Array, on: PackedByteArray, force_all: bool) -> bool:
	var last: Dictionary = cars[cars.size() - 1]
	var d_tail: float = d - float(last["off"]) - float(last["len"])
	var acc := 0.0
	for leg in route:
		var c_from: float = leg[1]
		var c_to: float = leg[2]
		var L := absf(c_to - c_from)
		if d <= acc + L + 1e-9:
			if d_tail < acc - 1e-9:
				return false
			var sg := 1.0 if c_to >= c_from else -1.0
			var tn: String = leg[0]
			var c_nose := c_from + sg * (d - acc)
			var c_tail := c_from + sg * (d_tail - acc)
			var tr: Dictionary = Plan.track(tn)
			if tr["derived"]:
				return false
			var els: Array = tr["els"]
			var c0: PackedFloat64Array = tr["c0"]
			var lo := minf(c_nose, c_tail)
			var hi := maxf(c_nose, c_tail)
			for k in els.size():
				var e: Dictionary = els[k]
				if lo >= c0[k] - 1e-9 and hi <= c0[k] + float(e["len"]) + 1e-9:
					if e["k"] != "S":
						return false
					var p0: Vector2 = e["p0"]
					var h: float = e["h"]
					var u := Vector2(cos(h), sin(h))
					var y: float = tr["y"]
					var ce: float = c0[k]
					for i in cars.size():
						var o: Dictionary = out[i]
						var car: Dictionary = cars[i]
						var cf: float = c_nose - sg * float(car["off"])
						var cr: float = cf - sg * float(car["len"])
						var pf := p0 + u * (cf - ce)
						var pr := p0 + u * (cr - ce)
						var wa := window_of(tn, cf, on)
						var wb := window_of(tn, cr, on)
						o["ft"] = tn
						o["fc"] = cf
						o["rt"] = tn
						o["rc"] = cr
						o["df"] = d - float(car["off"])
						o["dr"] = d - float(car["off"]) - float(car["len"])
						o["f"] = Vector3(pf.x, y, -pf.y)
						o["r"] = Vector3(pr.x, y, -pr.y)
						o["win"] = wa if wa == wb else -1
						o["vis"] = force_all or (wa >= 0 and wa == wb)
					return true
			return false
		acc += L
	return false


## The car's transform from its two points: origin on the front point, +X toward the front
## (forward), +Y up, +Z = X x Y (scripts/actors/train.gd's local frame: the nose tip at x 0).
static func car_xf(f: Vector3, r: Vector3) -> Transform3D:
	var fwd := f - r
	fwd.y = 0.0
	fwd = fwd.normalized()
	if fwd == Vector3.ZERO:
		fwd = Vector3.RIGHT
	return Transform3D(Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP)), f)
