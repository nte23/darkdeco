extends SceneTree
## openworld/rail/rail_check.gd: the check tool of rail build step 1 (a SceneTree script: it runs,
## prints and quits with exit code 0 when every test passes, 1 otherwise).
##
## Windows (the owner plays on this machine): ONLY through the hidden desktop, from the worktree:
##   python tools/hidden_run.py --timeout 300 -- "<godot console exe>" --path . -s openworld/rail/rail_check.gd -- --dump=<path.json>
## macOS: <Godot> --headless --path . -s openworld/rail/rail_check.gd -- --dump=/tmp/rail.json
##
## a) every piece of structure (track with its structure width, train envelope, piers, platforms;
##    all phases) against openworld/plan.gd's lots (the lots entered must be Plan.PLAN_LOTS) and
##    EVERY reserved zone (Plan.zones()): PASS / FAIL per zone with the nearest distance, and a
##    MUTATION test per zone (the zone moved onto the structure / the limit tightened past the
##    margin must FAIL; if it does not, the test is worthless and that is a FAIL too);
## b) continuity at every joint and connection (1 cm, 0.01 deg), minimum radii, the 2.2 m platform
##    edges, the clear lengths of loops and roads against the trains;
## c) one night's timetable and the "look" figures of PLAN.md section 5 beside the plan's numbers;
## d) conflicts over one cycle (48 game minutes, 0.1 s) and one whole night (0.5 s): never two
##    trains on one piece of track or one single-track block or one platform edge at once;
##    crossings of the high line only in its loops; the turnbacks as planned; no run late;
## e) a JSON dump (--dump=<path>): geometry, stations, zones, piers, the numbers of STEP1.md and
##    one game hour (22:00 - 23:00) of train positions at 1 s;
## f) (build step 4) the world train's data agrees with the timetable: the sets' lengths and
##    heights (H from its mesh), the built windows, and 200 samples across the night of
##    openworld/rail/consist.gd place() (the actor's own placement) against Timetable.trains(t).

const Plan = preload("res://openworld/rail/plan.gd")
const Clock = preload("res://openworld/rail/clock.gd")
const TT = preload("res://openworld/rail/timetable.gd")
const OpenPlan = preload("res://openworld/plan.gd")
const Via = preload("res://cornertest/regions/train_bridge.gd")
const Tubes = preload("res://mailyard/regions/tubes.gd")
const MailPlan = preload("res://mailyard/plan.gd")
const Station = preload("res://station/plan.gd")
const Train = preload("res://scripts/actors/train.gd")
const Consist = preload("res://openworld/rail/consist.gd")
const Built = preload("res://openworld/rail/built.gd")
const Sets = preload("res://openworld/rail/train_sets.gd")

const ALL_PHASES := ["U_CORE", "H_CORE", "U_WEST", "H_NORTH", "PLATFORM_CHANGE", "GARDENS_SPUR"]

var fails := 0
var warns := 0
var dump := {}


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var dump_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dump="):
			dump_path = a.substr(7)
	print("==== RAIL CHECK, build step 1 (openworld/rail/) ====")
	_check_sources()
	_check_geometry()
	var pieces := Plan.structure(ALL_PHASES)
	print("structure: %d plan pieces (all phases: %s)" % [pieces.size(), ", ".join(ALL_PHASES)])
	_check_lots(pieces)
	_check_zones(pieces)
	_check_timetable()
	_check_world_train()
	if dump_path != "":
		_write_dump(dump_path, pieces)
	print("==== %s: %d FAIL, %d WARN (%.1f s) ====" % ["ALL PASS" if fails == 0 else "FAILED", fails, warns, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0 if fails == 0 else 1)


func _res(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _warn(what: String) -> void:
	warns += 1
	print("WARN  " + what)


func _info(what: String) -> void:
	print("INFO  " + what)


# =========================================================================== sources

func _check_sources() -> void:
	print("\n---- the data against the code it was read from")
	_res(absf(OpenPlan.layer_y(1) - Plan.Y_L2) < 1e-6 and absf(OpenPlan.layer_y(3) - Plan.Y_L4) < 1e-6,
		"L2 / L4 = openworld/plan.gd layer_y(1) / (3): %.2f / %.2f" % [OpenPlan.layer_y(1), OpenPlan.layer_y(3)])
	var fr: Dictionary = Via.frame()
	var o: Vector3 = fr["o"]
	var dv: Vector3 = fr["dir"]
	var ev: Vector3 = fr["e"]
	# scene 1's local (x, z) -> world (x, d): x + DROP_X, d = DROP_D - z (openworld/lots/handbuilt.gd)
	var ow := Vector2(o.x, -137.0 - o.z)
	var dw := Vector2(dv.x, -dv.z)
	var ew := Vector2(ev.x, -ev.z)
	_res(ow.distance_to(Plan.ARC_O) < 0.01 and dw.distance_to(Plan.ARC_DIR) < 1e-5 and ew.distance_to(Plan.arc_n()) < 1e-5,
		"arcade frame = cornertest/regions/train_bridge.gd frame(): s 0 at (%.3f, %.3f), heading %.4f deg, w to the north-west" % [ow.x, ow.y, rad_to_deg(atan2(dw.y, dw.x))])
	_res(Via.Y_DECK + Plan.Y_L4 == Plan.H_DECK_Y and Via.W_WALL == Plan.W_WALL and Train.W_C == Plan.W_C and Train.HW == Plan.TRAIN_HW and Train.RAIL == Plan.RAIL,
		"deck y %.1f, W_WALL %.1f, train W_C %.1f, HW %.1f, RAIL %.2f (train_bridge.gd, scripts/actors/train.gd)" % [Via.Y_DECK + Plan.Y_L4, Via.W_WALL, Train.W_C, Train.HW, Train.RAIL])
	_res(Station.PLAT_GAP == Plan.PLAT_GAP and absf(Station.PLAT_H + Plan.U_DECK_Y - Plan.U_PLATFORM_Y) < 1e-6 and Station.TRACK_DS == [-4.0, 4.0],
		"STATION WEST: PLAT_GAP %.1f, platform top %.2f, tracks at local d %s (station/plan.gd)" % [Station.PLAT_GAP, Station.PLAT_H + Plan.U_DECK_Y, str(Station.TRACK_DS)])
	# the yard: world d = yard d + 110 (handbuilt.gd YARD_AT z -110), x = yard x - 3670
	_res(Tubes.TRACK_N + 110.0 == Plan.YARD_N_D and Tubes.TRACK_V + 110.0 == Plan.YARD_S_D and Tubes.TRACK_S + 110.0 == Plan.HARB_S_D
		and MailPlan.RAIL_HEAD[0] - 3670.0 == Plan.X_HARB0,
		"Mail Yard tracks: viaduct d %.0f / %.0f, rail head south d %.0f, buffers x %.0f (mailyard/regions/tubes.gd, mailyard/plan.gd)" % [Tubes.TRACK_N + 110.0, Tubes.TRACK_V + 110.0, Tubes.TRACK_S + 110.0, MailPlan.RAIL_HEAD[0] - 3670.0])
	var top: float = Plan.H_RAIL_Y + float(Train.LOCO_UPPER[Train.LOCO_UPPER.size() - 1][0])
	if top > Plan.H_CEILING:
		_warn("today's streamliner (scripts/actors/train.gd) is %.2f m high above the rail: on the high line its roof would be at y %.2f, over the getaway's ceiling of %.0f; the world train (step 4) must keep to H_TRAIN_H_MAX %.2f (roof %.2f)"
			% [Train.LOCO_UPPER[Train.LOCO_UPPER.size() - 1][0], top, Plan.H_CEILING, Plan.H_TRAIN_H_MAX, Plan.H_RAIL_Y + Plan.H_TRAIN_H_MAX])


# =========================================================================== geometry

func _check_geometry() -> void:
	print("\n---- b) continuity, radii, platform edges, clear lengths")
	var jw := Plan.h_join_west()
	var r125 := Plan.h_r125()
	var je := Plan.h_join_east()
	var h: Dictionary = Plan.track("H")
	_info("high line, corrected: VESPER arc R %.2f centre (%.2f, %.2f), meets the arcade's track line at s %.2f (%.2f, %.2f), chainage %.2f"
		% [jw[0], (jw[1] as Vector2).x, (jw[1] as Vector2).y, jw[2], Plan.W(jw[2], Plan.W_C).x, Plan.W(jw[2], Plan.W_C).y, h["c0"][2]])
	_info("  R 125 (front face) centre (%.2f, %.2f); the track on it R %.2f from (%.2f, %.2f) to (%.2f, %.2f)" % [(r125[0] as Vector2).x, (r125[0] as Vector2).y, r125[1],
		Plan.pos("H", h["c0"][3]).x, Plan.pos("H", h["c0"][3]).y, Plan.pos("H", h["c0"][4]).x, Plan.pos("H", h["c0"][4]).y])
	_info("  joining arc R %.3f centre (%.2f, %.2f) to the COURIER south switch (%.2f, %.2f), chainage %.2f" % [je[0], (je[1] as Vector2).x, (je[1] as Vector2).y,
		Plan.pos("H", h["c0"][5]).x, Plan.pos("H", h["c0"][5]).y, h["c0"][5]])
	_info("  COURIER loop: roads x %.1f / %.1f between d %.2f and %.2f, north switch d %.1f (chainage %.2f); line to %s buffers %.2f m"
		% [Plan.H_X - 4.0, Plan.H_X + 4.0, Plan.pos("H", h["c0"][7]).y, Plan.pos("H", h["c0"][8]).y, Plan.LOOP_D3, h["c0"][10], Plan.NORTH_TERMINUS, h["len"]])
	# joints inside every track
	for nm in Plan.track_names():
		var tr: Dictionary = Plan.track(nm)
		if tr["derived"]:
			continue
		var worst_p := 0.0
		var worst_h := 0.0
		var els: Array = tr["els"]
		for i in els.size() - 1:
			var a := Plan.el_at(els[i], els[i]["len"])
			var b := Plan.el_at(els[i + 1], 0.0)
			worst_p = maxf(worst_p, (a[0] as Vector2).distance_to(b[0]))
			worst_h = maxf(worst_h, absf(rad_to_deg(wrapf(float(b[1]) - float(a[1]), -PI, PI))))
		_res(worst_p <= 0.01 and worst_h <= 0.01, "joints of %-16s %d elements, %7.1f m: worst %.4f m / %.4f deg" % [nm, els.size(), tr["len"], worst_p, worst_h])
	# connections between tracks (crossovers, turnouts, the loops)
	var con: Array = []
	for nm in Plan.track_names():
		var tr: Dictionary = Plan.track(nm)
		if tr.has("x_range"):
			var xr: Vector2 = tr["x_range"]
			var fa: Array = tr["fouls"][0]
			var fb: Array = tr["fouls"][1]
			con.append([nm, 0.0, String(fa[2]), Plan.u_c_at_x(String(fa[2]), xr.x), false])
			con.append([nm, float(tr["len"]), String(fb[2]), Plan.u_c_at_x(String(fb[2]), xr.y), false])
	con.append(["U_DOCK", 0.0, "U_N", Plan.u_c_at_x("U_N", 740.0), false])
	con.append(["U_SIDING_B4", 0.0, "U_S", Plan.u_c_at_x("U_S", Plan.SIDING_SW_X), true])
	con.append(["U_GARDENS_SPUR", 0.0, "U_S", Plan.u_c_at_x("U_S", 615.0), false])
	con.append(["H_COURIER_E", 0.0, "H", float(h["c0"][5]), false])
	con.append(["H_COURIER_E", float(Plan.track("H_COURIER_E")["len"]), "H", float(h["c0"][10]), false])
	var lp: Dictionary = Plan.track("H_D4_LOOP")
	con.append(["H_D4_LOOP", float(lp["c_min"]), "H", float(lp["c_min"]), false])
	con.append(["H_D4_LOOP", float(lp["c_max"]), "H", float(lp["c_max"]), false])
	for cn in con:
		var a := Plan.pose(String(cn[0]), float(cn[1]))
		var b := Plan.pose(String(cn[2]), float(cn[3]))
		var dh := absf(rad_to_deg(wrapf(float(a[1]) - float(b[1]) + (PI if cn[4] else 0.0), -PI, PI)))
		var dp := (a[0] as Vector2).distance_to(b[0])
		_res(dp <= 0.01 and dh <= 0.01, "connection %s c %.1f -> %s c %.1f: %.4f m / %.4f deg" % [cn[0], cn[1], cn[2], cn[3], dp, dh])
	# minimum radii (per kind)
	var min_r := {"main": 55.0, "loop": 60.0, "crossover": 60.0, "scissors": 150.0, "siding": 60.0, "dock": 60.0, "spur": 135.0}
	for nm in Plan.track_names():
		var tr: Dictionary = Plan.track(nm)
		var r := INF
		if tr["derived"]:
			r = _sampled_min_radius(nm)
			_res(r >= 35.0, "min radius %-16s %.1f m (sampled; a turnout of R 60 relative to the R %.1f arc; limit 35, speed cap %.1f m/s)" % [nm, r, Plan.h_join_west()[0], TT.V_D4_LOOP])
			continue
		for e in tr["els"]:
			r = minf(r, Plan.el_radius(e))
		var lim: float = min_r[tr["kind"]]
		if nm == "U_S":
			lim = 72.0      # the Mail Yard's own throat (yard x 430 .. 500)
		_res(r >= lim - 0.01, "min radius %-16s %.2f m (limit %.0f)" % [nm, r, lim])
	# platform edges: 2.2 m from the track centre along the whole platform
	for st in Plan.stations():
		for pl in st["platforms"]:
			var tr_name := String(pl["track"])
			var lo := INF
			var hi := -INF
			var ns := 24
			for i in ns + 1:
				var p: Vector2
				var e: float = pl["edge"]
				if pl["side"] == "north" or pl["side"] == "south":
					p = Vector2(lerpf(float(pl["x0"]), float(pl["x1"]), float(i) / ns), e)
				else:
					p = Vector2(e, lerpf(float(pl["d0"]), float(pl["d1"]), float(i) / ns))
				var nr := Plan.nearest(tr_name, p)
				lo = minf(lo, float(nr[1]))
				hi = maxf(hi, float(nr[1]))
			var ok := absf(lo - Plan.PLAT_GAP) <= 0.01 and absf(hi - Plan.PLAT_GAP) <= 0.01
			var what := "platform edge %-14s %.3f .. %.3f m from %s (needs %.1f)" % [pl["id"], lo, hi, tr_name, Plan.PLAT_GAP]
			if String(pl["id"]).begins_with("HARBOUR"):
				if not ok:
					_warn(what + ": the Mail Yard's existing platforms (2.0 m, PLATFORM_H 2.0); not this step's to change")
				continue
			_res(ok, what)
	# clear lengths
	var to := Plan.d4_turnout_len()
	_res(Plan.D4_LEN - 2.0 * to >= Plan.H_SET_LEN, "D4 loop: %.1f m between its turnouts (each %.2f m) for a %.0f m set: %.2f m to spare (no holds there); %.1f m between its fouling points (track centres %.1f m apart, %.2f m from each end)"
		% [Plan.D4_LEN - 2.0 * to, to, Plan.H_SET_LEN, Plan.D4_LEN - 2.0 * to - Plan.H_SET_LEN, Plan.D4_LEN - 2.0 * Plan.d4_foul_len(), Plan.FOUL_SEP, Plan.d4_foul_len()])
	var d1 := Plan.pos("H", h["c0"][7]).y
	var d2 := Plan.pos("H", h["c0"][8]).y
	_res(d2 - d1 >= Plan.H_SET_LEN, "COURIER loop: %.1f m of two roads for a %.0f m set (platforms %.1f .. %.1f m long)" % [d2 - d1, Plan.H_SET_LEN, 60.0, 60.0])
	var sid: Dictionary = Plan.track("U_SIDING_B4")
	_res(float(sid["len"]) - 23.4 - 1.0 >= Plan.U_SET_LEN, "B4 siding: %.1f m from its fouling point (23.4) to the buffers for a %.0f m set" % [float(sid["len"]) - 23.4, Plan.U_SET_LEN])
	var dk: Dictionary = Plan.track("U_DOCK")
	var dock_clear := 868.0 - Plan.pos("U_DOCK", float(dk["c0"][2])).x
	_res(dock_clear >= Plan.MAIL_LEN + Plan.PRISON_LEN, "CENTRAL dock road: %.1f m of straight to the buffers for the MAIL + PRISON CAR (%.0f m)" % [dock_clear, Plan.MAIL_LEN + Plan.PRISON_LEN])
	_res(295.0 >= Plan.MAIL_LEN + 10.0 + Plan.U_SET_LEN, "HARBOUR south road: 295 m for the MAIL (52) and a workers' train (66) behind it")
	for nm in ["VESPER", "WEST", "CENTRAL"]:
		_res(72.0 >= Plan.U_SET_LEN, "%s: a %.0f m set in a 72 m platform" % [nm, Plan.U_SET_LEN])


func _sampled_min_radius(nm: String) -> float:
	var tr: Dictionary = Plan.track(nm)
	var best := INF
	var c: float = float(tr["c_min"]) + 0.5
	while c < float(tr["c_max"]) - 0.5:
		var a := Plan.pos(nm, c - 0.5)
		var b := Plan.pos(nm, c)
		var cc := Plan.pos(nm, c + 0.5)
		var area := absf((b - a).cross(cc - a))
		if area > 1e-9:
			best = minf(best, a.distance_to(b) * b.distance_to(cc) * cc.distance_to(a) / (2.0 * area))
		c += 0.25
	return best


# =========================================================================== plan geometry helpers

static func _aabb(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	return r


static func _inside(p: Vector2, poly: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, poly)


## [distance, point on a, point on b]; distance < 0 when the convex polygons overlap (minus the
## smallest SAT penetration).
static func _poly_dist(a: PackedVector2Array, b: PackedVector2Array) -> Array:
	var pen := INF
	var sep := false
	for poly in [a, b]:
		var n: int = (poly as PackedVector2Array).size()
		for i in n:
			var e: Vector2 = poly[(i + 1) % n] - poly[i]
			if e.length_squared() < 1e-12:
				continue
			var ax := Vector2(-e.y, e.x).normalized()
			var amin := INF
			var amax := -INF
			var bmin := INF
			var bmax := -INF
			for p in a:
				amin = minf(amin, ax.dot(p))
				amax = maxf(amax, ax.dot(p))
			for p in b:
				bmin = minf(bmin, ax.dot(p))
				bmax = maxf(bmax, ax.dot(p))
			var o := minf(amax, bmax) - maxf(amin, bmin)
			if o <= 0.0:
				sep = true
				break
			pen = minf(pen, o)
		if sep:
			break
	if not sep:
		return [-pen, _centroid(a), _centroid(b)]
	var best := [INF, Vector2.ZERO, Vector2.ZERO]
	for i in a.size():
		var a0: Vector2 = a[i]
		var a1: Vector2 = a[(i + 1) % a.size()]
		for j in b.size():
			var b0: Vector2 = b[j]
			var b1: Vector2 = b[(j + 1) % b.size()]
			for q in [[a0, b0, b1, false], [a1, b0, b1, false], [b0, a0, a1, true], [b1, a0, a1, true]]:
				var cp := Geometry2D.get_closest_point_to_segment(q[0], q[1], q[2])
				var dd := (q[0] as Vector2).distance_to(cp)
				if dd < float(best[0]):
					best = [dd, cp, q[0]] if q[3] else [dd, q[0], cp]
	return best


static func _centroid(p: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for q in p:
		s += q
	return s / p.size()


static func _poly_line_dist(poly: PackedVector2Array, line: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		for j in line.size() - 1:
			var c: Vector2 = line[j]
			var d: Vector2 = line[j + 1]
			var r := Geometry2D.get_closest_points_between_segments(a, b, c, d)
			best = minf(best, (r[0] as Vector2).distance_to(r[1]))
	return best


# =========================================================================== a) lots

func _lot_name(c: int, r: int) -> String:
	var n := OpenPlan.lot_name(c, r)
	if n != "":
		return n
	return "col%d-row%d" % [c, r + 1]


func _check_lots(pieces: Array) -> void:
	print("\n---- a) the lots the structure enters (openworld/plan.gd lot_rect; grid and %d outer rings)" % OpenPlan.OUTER_RINGS)
	var rings := OpenPlan.OUTER_RINGS
	var entered := {"U": {}, "H": {}}
	for p in pieces:
		var bb := _aabb(p["poly"])
		for c in range(-rings, OpenPlan.COLS + rings):
			for r in range(-rings, OpenPlan.ROWS + rings):
				var lr := OpenPlan.lot_rect(c, r)
				if not lr.grow(0.5).intersects(bb):
					continue
				var lp := PackedVector2Array([lr.position, Vector2(lr.end.x, lr.position.y), lr.end, Vector2(lr.position.x, lr.end.y)])
				var dd := _poly_dist(p["poly"], lp)
				if float(dd[0]) < -0.01:
					var nm := _lot_name(c, r)
					var dct: Dictionary = entered[p["line"]]
					if not dct.has(nm):
						dct[nm] = []
					if (dct[nm] as Array).size() < 3:
						(dct[nm] as Array).append(String(p["id"]))
	for line in ["U", "H"]:
		var got: Array = (entered[line] as Dictionary).keys()
		got.sort()
		var want: Array = (Plan.PLAN_LOTS[line] as Array).duplicate()
		want.sort()
		_res(got == want, "line %s enters lots %s (PLAN.md: %s)" % [line, ", ".join(got), ", ".join(want)])
		if got != want:
			for k in got:
				if not want.has(k):
					print("        unexpected %s: %s" % [k, str(entered[line][k])])


# =========================================================================== a) zones

func _applies(z: Dictionary, p: Dictionary) -> bool:
	var ap := String(z["applies"])
	match ap:
		"all":
			return true
		"piers":
			return p["kind"] == "pier"
		"piers_and_soffit":
			return p["kind"] == "pier" or p["kind"] == "deck"
		"crossovers":
			return p["track_kind"] in ["crossover", "scissors", "siding", "dock"]
		"trains_U":
			return p["kind"] == "train" and p["line"] == "U"
		"trains_H":
			return p["kind"] == "train" and p["line"] == "H"
		"line_U":
			return p["line"] == "U"
		"line_U_track":
			return p["line"] == "U" and p["kind"] != "platform"
		"line_U_no_spur":
			return p["line"] == "U" and p["phase"] != "GARDENS_SPUR"
		"line_H":
			return p["line"] == "H"
		"platforms_U":
			return p["kind"] == "platform" and p["line"] == "U"
	return false


## The test of one zone: {ok, dist (margin; < 0 = violation), note, applicable count, where}.
func _zone_eval(z: Dictionary, pieces: Array, poly: PackedVector2Array, y: Vector2, need: float) -> Dictionary:
	var test := String(z["test"])
	var best := INF
	var where := ""
	var n := 0
	var zb := _aabb(poly) if poly.size() > 0 else Rect2()
	match test:
		"keep_out":
			for p in pieces:
				if not _applies(z, p):
					continue
				var yo := minf(float(p["y1"]), y.y) - maxf(float(p["y0"]), y.x)
				if String(z["applies"]) == "piers_and_soffit" and p["kind"] == "deck":
					# a deck over the opening: only its underside counts (it must not be below the zone's top)
					if not _poly_overlaps(poly, p["poly"]):
						continue
					n += 1
					var mm := float(p["y0"]) - y.y
					if mm < best:
						best = mm
						where = "%s underside y %.2f" % [p["id"], p["y0"]]
					continue
				if yo <= 1e-6:
					continue
				var bb := _aabb(p["poly"])
				var gap := maxf(maxf(zb.position.x - bb.end.x, bb.position.x - zb.end.x), maxf(zb.position.y - bb.end.y, bb.position.y - zb.end.y))
				n += 1
				if gap > best:
					continue
				var dd := _poly_dist(poly, p["poly"])
				if float(dd[0]) < best:
					best = float(dd[0])
					where = String(p["id"])
			return {"ok": best >= -0.001, "dist": best, "where": where, "n": n}
		"contain":
			var sel: PackedVector2Array = z["select"]
			var by_height := false
			for p in pieces:
				if not _applies(z, p):
					continue
				if not _inside(_centroid(p["poly"]), sel):
					continue
				n += 1
				for q in p["poly"]:
					var m := _signed_inside(q, poly)
					if m < best:
						best = m
						where = String(p["id"])
						by_height = false
				var my := minf(float(p["y0"]) - y.x, y.y - float(p["y1"]))
				if my < best:
					best = my
					where = "%s (height %.2f..%.2f)" % [p["id"], p["y0"], p["y1"]]
					by_height = true
			return {"ok": n > 0 and best >= -0.001, "dist": best, "where": where, "n": n, "by_height": by_height}
		"ceiling":
			for p in pieces:
				if not _applies(z, p) or p["line"] != "H":
					continue
				var hit := false
				if z.has("c_range"):
					var cr: Vector2 = z["c_range"]
					hit = String(p["track"]).begins_with("H") and p["kind"] != "platform" and p["kind"] != "pier" and float(p["c"]) >= cr.x and float(p["c"]) <= cr.y
				else:
					hit = _poly_overlaps(poly, p["poly"])
				if not hit:
					continue
				n += 1
				var m := y.y - float(p["y1"])
				if m < best:
					best = m
					where = "%s top y %.2f" % [p["id"], p["y1"]]
			return {"ok": n > 0 and best >= -0.001, "dist": best, "where": where, "n": n}
		"clear":
			var line: PackedVector2Array = z["line"]
			for p in pieces:
				if not _applies(z, p):
					continue
				var bb := _aabb(p["poly"])
				if bb.grow(need + 10.0).intersects(_aabb(line)) == false:
					continue
				n += 1
				var dd := _poly_line_dist(p["poly"], line) - need
				if dd < best:
					best = dd
					where = String(p["id"])
			return {"ok": n > 0 and best >= -0.001, "dist": best, "where": where, "n": n}
		"join":
			var a := Plan.pos("U_N", Plan.u_c_at_x("U_N", Plan.X_S0))
			var b := Plan.pos("U_S", Plan.u_c_at_x("U_S", Plan.X_S0))
			var dn := a.distance_to(Vector2(Plan.X_S0, Tubes.TRACK_N + 110.0 + need))
			var ds := b.distance_to(Vector2(Plan.X_S0, Tubes.TRACK_V + 110.0 + need))
			best = -maxf(dn, ds)
			return {"ok": maxf(dn, ds) <= 0.01, "dist": maxf(dn, ds), "where": "U_N (%.2f, %.2f), U_S (%.2f, %.2f) at x %.0f" % [a.x, a.y, b.x, b.y, Plan.X_S0], "n": 2}
	return {"ok": true, "dist": 0.0, "where": "", "n": 0}


static func _poly_overlaps(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if not _aabb(a).intersects(_aabb(b)):
		return false
	return float(_poly_dist(a, b)[0]) < -0.001


## > 0 inside the convex polygon (distance to its boundary), < 0 outside
static func _signed_inside(p: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best if _inside(p, poly) or best < 1e-6 else -best


func _check_zones(pieces: Array) -> void:
	print("\n---- a) the reserved zones of RESERVATIONS.md (each with a mutation test: moved / tightened past its margin it must FAIL)")
	for z in Plan.zones():
		var test := String(z["test"])
		if test == "info":
			_info("%-16s %s (no geometric test while the site is open)" % [z["id"], z["title"]])
			continue
		var poly: PackedVector2Array = z["poly"]
		var y: Vector2 = z["y"]
		var need: float = z.get("need", 0.0)
		var r := _zone_eval(z, pieces, poly, y, need)
		var dist_s := "%.2f m" % float(r["dist"]) if float(r["dist"]) < 1e8 else "none near"
		_res(bool(r["ok"]), "%-16s %s: %s, nearest %s (%s; %d pieces tested)" % [z["id"], z["title"], test, dist_s, r["where"], r["n"]])
		# the mutation: push the test just past its margin
		var m: Dictionary
		var how := ""
		var dist: float = r["dist"]
		match test:
			"keep_out":
				if String(z["applies"]) == "piers_and_soffit":
					var y2 := Vector2(y.x, y.y + maxf(dist, 0.0) + 0.05)
					m = _zone_eval(z, pieces, poly, y2, need)
					how = "zone top raised to y %.2f" % y2.y
				elif int(r["n"]) == 0 or float(r["dist"]) > 1e8:
					# nothing of ours at the zone's height: bring it down onto the nearest piece in plan
					var tw := _toward(z, pieces, poly, Vector2(-INF, INF))
					var mv0: Vector2 = tw[0]
					var y4 := Vector2(minf(y.x, float(tw[1]) - 0.05), y.y)
					m = _zone_eval(z, pieces, _shift(poly, mv0), y4, need)
					how = "zone moved %.2f m in plan and its floor lowered to y %.2f, onto %s" % [mv0.length(), y4.x, tw[2]]
				else:
					var tw2 := _toward(z, pieces, poly, y)
					var mv: Vector2 = tw2[0]
					m = _zone_eval(z, pieces, _shift(poly, mv), y, need)
					how = "zone moved %.2f m onto %s" % [mv.length(), tw2[2]]
			"contain":
				if bool(r.get("by_height", false)):
					var y5 := Vector2(y.x + maxf(dist, 0.0) + 0.05, y.y)
					if _top_binds(z, pieces, y):
						y5 = Vector2(y.x, y.y - maxf(dist, 0.0) - 0.05)
					m = _zone_eval(z, pieces, poly, y5, need)
					how = "zone's height range tightened to y %.2f..%.2f" % [y5.x, y5.y]
				else:
					var mv2 := _out_of(z, pieces, poly)
					m = _zone_eval(z, pieces, _shift(poly, mv2), y, need)
					how = "zone moved %.2f m" % mv2.length()
			"ceiling":
				var y3 := Vector2(y.x, y.y - maxf(dist, 0.0) - 0.05)
				m = _zone_eval(z, pieces, poly, y3, need)
				how = "ceiling lowered to y %.2f" % y3.y
			"clear":
				m = _zone_eval(z, pieces, poly, y, need + maxf(dist, 0.0) + 0.05)
				how = "required clearance raised by %.2f m" % (maxf(dist, 0.0) + 0.05)
			"join":
				m = _zone_eval(z, pieces, poly, y, 0.05)
				how = "the yard's tracks moved 5 cm"
		_res(not bool(m["ok"]), "%-16s   mutation (%s): %s (%.2f m)" % [z["id"], how, "FAILS as it should" if not bool(m["ok"]) else "STILL PASSES: the test cannot fail", float(m["dist"])])
		z["result"] = r
	# the numbers of point 4 for the getaway session
	var pp := Plan.h_pier3_arc()
	var pier := PackedVector2Array([Plan.front_arc_point(pp.x), Plan.front_arc_point(pp.y), Plan.front_arc_point(pp.y, Plan.W_WALL), Plan.front_arc_point(pp.x, Plan.W_WALL)])
	var car := PackedVector2Array(Plan.getaway_car_line())
	_info("first pier east of pier 2: front-arc %.2f .. %.2f m from pier 2, corners %s; its most westerly point at old s %.2f (today's pier 3: %.2f)"
		% [pp.x, pp.y, str(pier), Plan.h_pier3_arc_s_west(), Plan.pier_s(3).x])
	_info("  plan distance to the car's centre line %.2f m, clearance to a 2.6 m hull %.2f m (needs 3.2; a centred deck's pier: see railgeo.py)" % [_poly_line_dist(pier, car), _poly_line_dist(pier, car) - 1.3])


func _shift(poly: PackedVector2Array, v: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p + v)
	return out


## the move that brings a keep-out zone onto its nearest applicable piece (margin + 0.3 m):
## [move, that piece's y0, its id]
func _toward(z: Dictionary, pieces: Array, poly: PackedVector2Array, y: Vector2) -> Array:
	var best := [INF, Vector2.ZERO, Vector2.ZERO]
	var by0 := 0.0
	var bid := ""
	var bc := Vector2.ZERO
	var zb := _aabb(poly)
	for p in pieces:
		if not _applies(z, p):
			continue
		if minf(float(p["y1"]), y.y) - maxf(float(p["y0"]), y.x) <= 1e-6:
			continue
		var bb := _aabb(p["poly"])
		var gap := maxf(maxf(zb.position.x - bb.end.x, bb.position.x - zb.end.x), maxf(zb.position.y - bb.end.y, bb.position.y - zb.end.y))
		if gap > float(best[0]):
			continue
		var dd := _poly_dist(poly, p["poly"])
		if float(dd[0]) < float(best[0]):
			best = dd
			by0 = float(p["y0"])
			bid = String(p["id"])
			bc = _centroid(p["poly"])
	# the zone's nearest point onto the piece's nearest point, then 0.3 m on toward the piece's
	# middle, so that point lies inside the (convex) piece
	var v: Vector2 = (best[2] as Vector2) - (best[1] as Vector2)
	var into: Vector2 = (bc - (best[2] as Vector2)).normalized() * 0.3
	return [v + into, by0, bid]


## true when a contained piece's top (not its bottom) is the binding height margin
func _top_binds(z: Dictionary, pieces: Array, y: Vector2) -> bool:
	var top := INF
	var bot := INF
	var sel: PackedVector2Array = z["select"]
	for p in pieces:
		if not _applies(z, p) or not _inside(_centroid(p["poly"]), sel):
			continue
		top = minf(top, y.y - float(p["y1"]))
		bot = minf(bot, float(p["y0"]) - y.x)
	return top < bot


## a move of a containing zone that lets one of its pieces stick out (the margin + 0.3 m)
func _out_of(z: Dictionary, pieces: Array, poly: PackedVector2Array) -> Vector2:
	var r := _zone_eval(z, pieces, poly, z["y"], 0.0)
	var c := _centroid(poly)
	var sel: PackedVector2Array = z["select"]
	var far := Vector2.ZERO
	var fd := -INF
	for p in pieces:
		if not _applies(z, p) or not _inside(_centroid(p["poly"]), sel):
			continue
		for q in p["poly"]:
			var m := _signed_inside(q, poly)
			if -m > fd:
				fd = -m
				far = q
	# move the zone's boundary point nearest to that piece point across it, by the margin + 0.3 m
	var q := far
	var qd := INF
	for i in poly.size():
		var cp := Geometry2D.get_closest_point_to_segment(far, poly[i], poly[(i + 1) % poly.size()])
		if far.distance_to(cp) < qd:
			qd = far.distance_to(cp)
			q = cp
	var v := far - q
	if v.length() < 1e-6:
		v = far - c
	return v.normalized() * (maxf(float(r["dist"]), 0.0) + 0.3)


# =========================================================================== c) and d) the timetable

func _check_timetable() -> void:
	print("\n---- c) one night's timetable (the default night, PLAN.md section 5; pace %.0f s per game minute, owner question 2)" % Clock.SEC_PER_MIN)
	var legs := TT.night_legs()
	var runs := 0
	for l in legs:
		if l["kind"] == "run":
			runs += 1
	_info("the night: %d legs (%d runs) for sets %s" % [legs.size(), runs, str(_sets(legs))])
	var deps: Array = []
	for l in legs:
		if l["kind"] == "run" and l["passenger"] and float(l["d0"]) <= float(l["len"]) + 0.01:
			deps.append([float(l["t0"]), "%s  %-8s %-12s -> %-8s (%s, set %s)" % [Clock.format_minutes(Clock.START_MIN + float(l["t0"])), l["line"],
				Plan.station(String(l["from"])).get("name", l["from"]) + ("" if l["line"] == "U" else " high" if l["from"] == "VESPER_HIGH" else ""), l["dest"], l["platform"], l["set"]]])
		elif l["kind"] == "run" and float(l["d0"]) <= float(l["len"]) + 0.01:
			deps.append([float(l["t0"]), "%s  %-8s %s (set %s)" % [Clock.format_minutes(Clock.START_MIN + float(l["t0"])), l["line"], l["label"], l["set"]]])
	deps.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for d in deps:
		print("      " + String(d[1]))
	_info("the board at STATION WEST at 21:30: " + _board("WEST", 0.0))
	_info("the board at STATION WEST at 23:41: " + _board("WEST", Clock.t_of(23, 41)))
	_info("the board at VESPER (high) at 21:30: " + _board("VESPER_HIGH", 0.0))
	var late := TT.late_runs()
	_res(late.is_empty(), "every run keeps its scheduled time with the speed model (%s)" % ("none late" if late.is_empty() else str(late)))
	var hang: Array = []
	var wait: Array = []
	for e in TT.early_runs():
		if float(e[2]) > 0.01:
			hang.append(e)
		else:
			wait.append(e)
	_res(hang.is_empty(), "no run reaches a timing point early (%s)" % ("none" if hang.is_empty() else str(hang)))
	if not wait.is_empty():
		_info("%d runs reach their stop more than 0.5 s early at the lowest cruise speed and stand a little longer: %s" % [wait.size(), str(wait.slice(0, 6))])
	_look()
	_conflicts()
	# the getaway's call, one example
	var sc := Plan.getaway_span_c()
	var w := TT.getaway_span_windows(0.0, 120.0)
	_info("GETAWAY: getaway_span_windows(0, 120) (high-line chainage %.2f .. %.2f = arcade s 60 .. 90): east %s, west %s" % [sc.x, sc.y, _fmt_w(w["east"]), _fmt_w(w["west"])])
	dump["getaway_example"] = {"call": "Timetable.getaway_span_windows(0.0, 120.0)", "c": [sc.x, sc.y], "result": w}
	# consistency of nose_windows with trains(): sample the noses
	var bad := 0
	var tt := 0.0
	while tt < 600.0:
		var inside := {"east": false, "west": false}
		for tr in TT.trains(tt):
			if tr["line"] == "H" and (tr["track"] == "H" or tr["track"] == "H_D4_LOOP") and float(tr["c"]) >= sc.x and float(tr["c"]) <= sc.y:
				inside["east" if int(tr["dir"]) > 0 else "west"] = true
		var ww := TT.getaway_span_windows(tt - 0.001, tt + 0.001)
		for k in ["east", "west"]:
			var hit := false
			for iv in ww[k]:
				if tt >= float(iv[0]) - 0.05 and tt <= float(iv[1]) + 0.05:
					hit = true
			if hit != bool(inside[k]):
				bad += 1
		tt += 0.25
	_res(bad == 0, "nose_windows agrees with trains() at every 0.25 s of 10 real minutes (%d disagreements)" % bad)


func _fmt_w(a: Array) -> String:
	var s: Array = []
	for w in a:
		s.append("%.1f..%.1f" % [w[0], w[1]])
	return "[" + ", ".join(s) + "]"


func _sets(legs: Array) -> Array:
	var s := {}
	for l in legs:
		s[l["set"]] = true
	var k := s.keys()
	k.sort()
	return k


func _board(st: String, t: float) -> String:
	var out: Array = []
	for d in TT.departures(st, t, 4):
		out.append("%s %s %s" % [d["clock"], d["dest"], d["platform"]])
	return " / ".join(out)


func _look() -> void:
	print("\n---- c) the look (PLAN.md section 5), sampled every 0.25 s over the first 12 real minutes")
	var dt := 0.25
	var t := 0.0
	var tend := 720.0
	var n := 0
	var sight := 0
	var stand := 0
	var paint := 0
	var passes := 0
	var was_in := false
	var gap := 0.0
	var max_gap := 0.0
	var cp0 := Plan.h_c_of_s(Plan.PAINT_VIEW[0])
	var cp1 := Plan.h_c_of_s(Plan.PAINT_VIEW[1])
	var cur_gap := 0.0
	var max_sw_gap := 0.0
	while t < tend:
		var any_sw := false
		var st_sw := false
		var in_paint := false
		for tr in TT.trains(t):
			for b in tr["body"]:
				var tn := String(b[0])
				if tr["line"] == "U" and (tn == "U_N" or tn == "U_S"):
					var xa := Plan.pos(tn, float(b[1])).x
					var xb := Plan.pos(tn, float(b[2])).x
					if maxf(xa, xb) > 189.0 and minf(xa, xb) < 261.0:
						any_sw = true
						if tr["kind"] == "stand":
							st_sw = true
				if tr["line"] == "H" and tn == "H" and float(b[2]) > cp0 and float(b[1]) < cp1:
					in_paint = true
		n += 1
		if any_sw:
			sight += 1
			cur_gap = 0.0
		else:
			cur_gap += dt
			max_sw_gap = maxf(max_sw_gap, cur_gap)
		if st_sw:
			stand += 1
		if in_paint:
			paint += 1
			if not was_in:
				passes += 1
			gap = 0.0
		else:
			gap += dt
			max_gap = maxf(max_gap, gap)
		was_in = in_paint
		t += dt
	var mins := tend / 60.0
	_info("STATION WEST: a train in sight behind the colonnade %.1f s of every real minute (%.0f %%), one standing %.0f %%; the colonnade empty %.1f s a minute (longest %.1f s). Plan: 51.4 s (86 %%), 50 %%, 8.6 s; today ~100 %%, 53 %%"
		% [60.0 * sight / n, 100.0 * sight / n, 100.0 * stand / n, 60.0 * (n - sight) / n, max_sw_gap])
	_info("the painted stretch (body over arcade s -4 .. 48): %.2f passes per real minute, %.1f s each, in the painting %.0f %% of the time, longest empty %.1f s. Plan: 2 passes, 8.1 s, 27 %%, 38.5 s; today 1.875, ~9 s, 28 %%, 23 s"
		% [passes / mins, (paint * dt) / maxf(passes, 1), 100.0 * paint / n, max_gap])
	dump["look"] = {"west_in_sight_s_per_min": 60.0 * sight / n, "west_standing_share": float(stand) / n, "west_empty_s_per_min": 60.0 * (n - sight) / n,
		"paint_passes_per_min": passes / mins, "paint_s_per_pass": (paint * dt) / maxf(passes, 1), "paint_share": float(paint) / n, "paint_longest_empty_s": max_gap}
	# headways (departures of each station and direction over the night)
	var heads := {}
	for l in TT.night_legs():
		if l["kind"] == "run" and l["passenger"] and float(l["d0"]) <= float(l["len"]) + 0.01:
			var key := "%s %s %s" % [l["line"], l["from"], "east" if int(l["dir"]) > 0 else "west"]
			if not heads.has(key):
				heads[key] = []
			(heads[key] as Array).append(float(l["t0"]))
	var keys := heads.keys()
	keys.sort()
	for k in keys:
		var a: Array = heads[k]
		a.sort()
		var lo := INF
		var hi := -INF
		for i in a.size() - 1:
			lo = minf(lo, float(a[i + 1]) - float(a[i]))
			hi = maxf(hi, float(a[i + 1]) - float(a[i]))
		_info("headway %-22s %d departures, %.1f .. %.1f game minutes (plan: 12)" % [k, a.size(), lo, hi])
	_info("the high line runs every %.0f game minutes, not the plan's 12: its single track from the D4 loop to COURIER is held %.1f s by each eastbound and %.1f s by each westbound train with this speed model (see STEP1.md)" % [TT.H_STEP, _block_time(1), _block_time(-1)])


## real seconds the block D4 loop east - COURIER south switch is held by one run of direction dir
func _block_time(dir: int) -> float:
	var h: Dictionary = Plan.track("H")
	var lp: Dictionary = Plan.track("H_D4_LOOP")
	var b0: float = float(lp["c_max"]) - Plan.d4_foul_len()
	var b1: float = float(h["c0"][5]) + Plan.courier_foul_len()
	for l in TT.night_legs():
		if l["kind"] != "run" or l["line"] != "H" or int(l["dir"]) != dir:
			continue
		var t_in := INF
		var t_out := -INF
		var tau := float(l["t0"])
		while tau <= float(l["t1"]):
			var st := TT.leg_state(l, tau)
			for iv in _expand(st["body"]):
				if iv[0] == "H" and float(iv[2]) > b0 and float(iv[1]) < b1:
					t_in = minf(t_in, tau)
					t_out = maxf(t_out, tau)
			tau += 0.01
		return (t_out - t_in) * Clock.SEC_PER_MIN
	return 0.0


func _conflicts() -> void:
	print("\n---- d) conflicts: one 48-minute cycle at 0.1 s, then the whole night at 0.5 s")
	var h: Dictionary = Plan.track("H")
	var lp: Dictionary = Plan.track("H_D4_LOOP")
	var fd := Plan.d4_foul_len()
	var c_sw: float = float(h["c0"][5])
	var c_ln: float = float(h["c0"][10])
	var blocks := [["H", 0.0, float(lp["c_min"]) + fd, "VESPER high - D4 loop west"],
		["H", float(lp["c_max"]) - fd, c_sw + Plan.courier_foul_len(), "D4 loop east - COURIER south switch"]]
	var plats: Array = []
	for st in Plan.stations():
		for pl in st["platforms"]:
			var trn := String(pl["track"])
			var ca: float
			var cb: float
			if pl["side"] == "north" or pl["side"] == "south":
				ca = float(Plan.nearest(trn, Vector2(pl["x0"], pl["edge"]))[0])
				cb = float(Plan.nearest(trn, Vector2(pl["x1"], pl["edge"]))[0])
			else:
				ca = float(Plan.nearest(trn, Vector2(pl["edge"], pl["d0"]))[0])
				cb = float(Plan.nearest(trn, Vector2(pl["edge"], pl["d1"]))[0])
			# a platform edge takes one train, a long one (the Mail Yard's 295 m) as many 66 m sets as fit
			plats.append([trn, minf(ca, cb), maxf(ca, cb), pl["id"], maxi(1, int((absf(cb - ca) + 10.0) / (Plan.U_SET_LEN + 10.0)))])
	for pass_i in 2:
		var dt := 0.1 if pass_i == 0 else 0.5
		var tend := 48.0 * Clock.SEC_PER_MIN if pass_i == 0 else Clock.night_len()
		var found := {}
		var crossings: Array = []
		var prev := {}
		var t := 0.0
		var samples := 0
		while t < tend:
			var trs := TT.trains(t)
			samples += 1
			var occ: Array = []
			for tr in trs:
				occ.append(_expand(tr["body"]))
			for i in trs.size():
				for j in range(i + 1, trs.size()):
					var a: Dictionary = trs[i]
					var b: Dictionary = trs[j]
					if (a["id"] == "MAIL" and b["id"] == "PRISON CAR") or (a["id"] == "PRISON CAR" and b["id"] == "MAIL"):
						continue
					var ov := _overlap(occ[i], occ[j])
					if ov != "":
						_note(found, "collision %s / %s on %s" % [a["id"], b["id"], ov], t)
			for bl in blocks:
				var who: Array = []
				for i in trs.size():
					for iv in occ[i]:
						if iv[0] == bl[0] and float(iv[2]) > float(bl[1]) and float(iv[1]) < float(bl[2]):
							who.append(trs[i]["id"])
							break
				if who.size() > 1:
					_note(found, "single-track block %s: %s" % [bl[3], str(who)], t)
			for pl in plats:
				var who2: Array = []
				for i in trs.size():
					for iv in trs[i]["body"]:
						if iv[0] == pl[0] and float(iv[2]) > float(pl[1]) + 0.01 and float(iv[1]) < float(pl[2]) - 0.01:
							if not who2.has(trs[i]["id"]):
								who2.append(trs[i]["id"])
				var real := who2.duplicate()
				real.erase("PRISON CAR")
				if real.size() > int(pl[4]):
					_note(found, "platform edge %s: %s" % [pl[3], str(who2)], t)
			# high-line crossings: where two opposite running trains change order along the chainage
			# (the COURIER east road counted in the main line's chainage, the two run side by side)
			var hs := {}
			for tr in trs:
				if tr["line"] == "H" and tr["state"] == "running":
					hs[tr["id"]] = [float(tr["c"]) + (c_sw if tr["track"] == "H_COURIER_E" else 0.0), int(tr["dir"])]
			for a in hs:
				for b in hs:
					if String(a) >= String(b) or int(hs[a][1]) == int(hs[b][1]):
						continue
					var key := "%s|%s|%d" % [a, b, int(hs[a][1])]
					var sg := signf(float(hs[a][0]) - float(hs[b][0]))
					if prev.has(key) and float(prev[key]) != sg and sg != 0.0:
						crossings.append([t, (float(hs[a][0]) + float(hs[b][0])) * 0.5])
					prev[key] = sg
			t += dt
		var label := "one cycle (48 game min, %.1f s steps, %d samples)" % [dt, samples] if pass_i == 0 else "the whole night (480 game min, %.1f s steps, %d samples)" % [dt, samples]
		_res(found.is_empty(), "no conflict over %s%s" % [label, "" if found.is_empty() else ": " + str(found.keys().slice(0, 8))])
		for k in found.keys().slice(0, 12):
			print("        %s first at t %.1f (%s)" % [k, found[k], Clock.hhmm(float(found[k]))])
		var bad_x := 0
		var lo := INF
		var hi := -INF
		for cx in crossings:
			var c: float = cx[1]
			lo = minf(lo, c)
			hi = maxf(hi, c)
			if not (c >= float(lp["c_min"]) and c <= float(lp["c_max"])) and not (c >= c_sw and c <= c_ln):
				bad_x += 1
		_res(bad_x == 0 and crossings.size() > 0, "high line: %d crossings of running trains, all inside a loop (chainage %.1f .. %.1f; D4 loop %.1f .. %.1f, COURIER loop %.1f .. %.1f)" % [crossings.size(), lo, hi, lp["c_min"], lp["c_max"], c_sw, c_ln])
	_turnbacks()


func _note(found: Dictionary, what: String, t: float) -> void:
	if not found.has(what):
		found[what] = t


## a body's intervals plus everything they foul (Plan track "fouls")
func _expand(body: Array) -> Array:
	var out: Array = body.duplicate()
	for b in body:
		var tr: Dictionary = Plan.track(String(b[0]))
		for f in tr["fouls"]:
			if float(b[2]) > float(f[0]) and float(b[1]) < float(f[1]):
				out.append([f[2], f[3], f[4]])
	return out


func _overlap(a: Array, b: Array) -> String:
	for x in a:
		for y in b:
			if x[0] == y[0] and minf(float(x[2]), float(y[2])) - maxf(float(x[1]), float(y[1])) > 0.01:
				return "%s c %.0f..%.0f" % [x[0], maxf(float(x[1]), float(y[1])), minf(float(x[2]), float(y[2]))]
	return ""


func _turnbacks() -> void:
	var legs := TT.night_legs()
	var n_v := 0
	var ok_v := 0
	var n_c := 0
	var ok_c := 0
	var n_h := 0
	var ok_h := 0
	for i in legs.size():
		var l: Dictionary = legs[i]
		if l["kind"] != "run" or not l["passenger"]:
			continue
		var tracks: Array = []
		for r in l["route"]:
			tracks.append(r[0])
		if l["line"] == "U" and l["from"] == "VESPER" and int(l["dir"]) > 0:
			n_v += 1
			if tracks.has("U_SC_VESPER_A") or String(l["platform"]) == "VESPER_N":
				ok_v += 1
		if l["line"] == "U" and l["from"] == "CENTRAL" and int(l["dir"]) < 0:
			n_c += 1
			if tracks.has("U_SC_CENTRAL_A"):
				ok_c += 1
		if l["line"] == "H":
			n_h += 1
			if (int(l["dir"]) > 0 and l["from"] == "VESPER_HIGH") or (int(l["dir"]) < 0 and l["from"] == "COURIER" and tracks.has("H_D4_LOOP")):
				ok_h += 1
	_res(n_v > 0 and ok_v == n_v, "turnbacks at VESPER: %d of %d eastbound departures leave the south road over VESPER's scissors or start in the north road" % [ok_v, n_v])
	_res(n_c > 0 and ok_c == n_c, "turnbacks at CENTRAL: %d of %d westbound departures leave over CENTRAL's scissors" % [ok_c, n_c])
	_res(n_h > 0 and ok_h == n_h, "high line: %d of %d runs turn at VESPER high / COURIER, westbound through the D4 loop road" % [ok_h, n_h])


# =========================================================================== e) the dump

func _v2(p: Vector2) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001)]


func _write_dump(path: String, pieces: Array) -> void:
	var geo := {}
	for nm in Plan.track_names():
		var tr: Dictionary = Plan.track(nm)
		var pts: Array = []
		var c: float = tr["c_min"]
		var step := 2.0 if tr["line"] == "H" or float(tr["len"]) < 400.0 else 4.0
		var phs: Array = []
		while c < float(tr["c_max"]):
			pts.append(_v2(Plan.pos(nm, c)))
			phs.append(Plan.phase_at(nm, c))
			c += step
		pts.append(_v2(Plan.pos(nm, tr["c_max"])))
		phs.append(Plan.phase_at(nm, tr["c_max"]))
		geo[nm] = {"line": tr["line"], "kind": tr["kind"], "phase": tr["phase"], "len": tr["len"], "c_min": tr["c_min"], "pts": pts, "phases": phs, "step": step}
		if tr["line"] == "H":
			var le: Array = []
			var ri: Array = []
			c = tr["c_min"]
			while c <= float(tr["c_max"]):
				var p := Plan.pose(nm, c)
				var nn := Vector2(-sin(p[1]), cos(p[1]))
				le.append(_v2(p[0] + nn * Plan.STRUCT_LEFT))
				ri.append(_v2(p[0] - nn * Plan.STRUCT_RIGHT))
				c += 1.0
			geo[nm]["left"] = le
			geo[nm]["right"] = ri
	var sts: Array = []
	for st in Plan.stations():
		var pls: Array = []
		for pl in st["platforms"]:
			pls.append({"id": pl["id"], "rect": [pl["x0"], pl["d0"], pl["x1"], pl["d1"]], "phase": pl["phase"], "side": pl["side"]})
		var at: Vector3 = st["at"]
		sts.append({"id": st["id"], "name": st["name"], "line": st["line"], "at": [at.x, at.z, at.y], "platforms": pls, "phase": st["phase"]})
	var zs: Array = []
	for z in Plan.zones():
		var poly: Array = []
		for p in (z["poly"] as PackedVector2Array):
			poly.append(_v2(p))
		zs.append({"id": z["id"], "title": z["title"], "test": z["test"], "poly": poly})
	var prs: Array = []
	for p in pieces:
		if p["kind"] == "pier":
			var poly2: Array = []
			for q in (p["poly"] as PackedVector2Array):
				poly2.append(_v2(q))
			prs.append({"id": p["id"], "poly": poly2, "phase": p["phase"]})
	var jw := Plan.h_join_west()
	var je := Plan.h_join_east()
	var r125 := Plan.h_r125()
	var h: Dictionary = Plan.track("H")
	var pp := Plan.h_pier3_arc()
	var nums := {"R1": jw[0], "C1": _v2(jw[1]), "S_T1": jw[2], "C2": _v2(r125[0]), "R2": r125[1], "R3": je[0], "C3": _v2(je[1]),
		"H_c0": Array(h["c0"]), "H_len": h["len"], "D4": [Plan.track("H_D4_LOOP")["c_min"], Plan.track("H_D4_LOOP")["c_max"]],
		"pier3_arc": [pp.x, pp.y], "pier3_corners": [_v2(Plan.front_arc_point(pp.x)), _v2(Plan.front_arc_point(pp.y)), _v2(Plan.front_arc_point(pp.y, Plan.W_WALL)), _v2(Plan.front_arc_point(pp.x, Plan.W_WALL))],
		"switch": _v2(Plan.pos("H", h["c0"][5])), "span_c": _v2(Plan.getaway_span_c()), "paint_c": [Plan.h_c_of_s(Plan.PAINTED[0]), Plan.h_c_of_s(Plan.PAINTED[1])],
		"U_N_len": Plan.track("U_N")["len"], "U_S_len": Plan.track("U_S")["len"]}
	# one game hour 22:00 - 23:00 at 1 s
	var hour: Array = []
	var t0 := Clock.t_of(22, 0)
	var tt := t0
	while tt <= t0 + 60.0 * Clock.SEC_PER_MIN + 0.001:
		for tr in TT.trains(tt):
			var p2: Vector2 = tr["pos"]
			hour.append([snappedf(tt, 0.01), tr["id"], tr["line"], tr["track"], snappedf(float(tr["c"]), 0.01), snappedf(p2.x, 0.01), snappedf(p2.y, 0.01), int(tr["dir"]), tr["state"], tr["station"]])
		tt += 1.0
	var zres: Array = []
	dump["geometry"] = geo
	dump["stations"] = sts
	dump["zones"] = zs
	dump["piers"] = prs
	dump["numbers"] = nums
	dump["hour"] = {"t0": t0, "rows": hour, "cols": ["t", "set", "line", "track", "c", "x", "d", "dir", "state", "station"]}
	dump["car_line"] = []
	for p in Plan.getaway_car_line():
		dump["car_line"].append(_v2(p))
	dump["phases"] = Plan.PHASES
	dump["built_first"] = Plan.BUILT_FIRST
	dump["keep_outs"] = Plan.keep_outs()
	dump["plan_lots"] = Plan.PLAN_LOTS
	dump["clock"] = {"sec_per_min": Clock.SEC_PER_MIN, "start": Clock.START_MIN, "night": Clock.NIGHT_MIN}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_res(false, "could not write the dump %s" % path)
		return
	f.store_string(JSON.stringify(dump))
	f.close()
	_info("dump written: %s (%d hour rows)" % [path, hour.size()])


# =========================================================================== f) the world train (step 4)

func _check_world_train() -> void:
	print("\n---- f) the world train (build step 4): openworld/rail/consist.gd, built.gd, train_sets.gd against the timetable")
	var g := Consist.geo()
	_info("the streamliner's measures (scripts/actors/train.gd): power car %.3f m, its coach %.3f m, gangway %.3f m; window %.3f m every %.3f m" % [
		g["loco"], g["orig_coach"], g["orig_gap"], g["win_w"], g["pitch"]])
	for k in [["U", Plan.U_SET_LEN], ["MAIL", Plan.MAIL_LEN], ["H", Plan.H_SET_LEN]]:
		var kd := Consist.kind(k[0])
		var parts: Array = []
		for c in kd["cars"]:
			parts.append("%s %.2f" % [c["type"], c["len"]])
		_res(absf(float(kd["len"]) - float(k[1])) < 1e-6 and float(kd["mid_len"]) > 8.0,
			"set %s is %.3f m (plan %.1f): %s, gangways %.2f" % [k[0], kd["len"], k[1], ", ".join(PackedStringArray(parts)), Consist.GAP])
	# the built windows: derived from the lot and station/plan.gd STUB_X, the store in that lot
	var ws := Built.windows()
	var hb = load("res://openworld/lots/handbuilt.gd")
	var store_lot := ""
	for b in hb.BUILDINGS:
		if String(b.get("name", "")) == "store":
			store_lot = String(b.get("lot", ""))
	var xc := Built.lot_centre_x("F4")
	var ok_w := ws.size() == 2 and store_lot == "F4" and absf(xc - float(Plan.station("WEST")["at"].x)) < 1e-6
	for w in ws:
		var a := Consist.p3(String(w["track"]), float(w["c0"]))
		var b := Consist.p3(String(w["track"]), float(w["c1"]))
		ok_w = ok_w and absf(a.x - (xc - Station.STUB_X)) < 1e-6 and absf(b.x - (xc + Station.STUB_X)) < 1e-6
		_info("built window %s %s: c %.3f .. %.3f = world x %.2f .. %.2f, d %.1f (lot F4 centre %.1f +- station STUB_X %.1f)" % [w["id"], w["track"],
			w["c0"], w["c1"], a.x, b.x, -a.z, xc, Station.STUB_X])
	_res(ok_w, "the built windows: STATION WEST on U_N and U_S, from lot %s (handbuilt.gd's store) and STUB_X, = Plan.station(WEST) x %.1f" % [store_lot, xc])
	# the H set's height and the U set's length, from the meshes
	var sets = Sets.new({})
	var h_top := -INF
	var h_glow := -INF
	var hk := Consist.kind("H")
	for i in (hk["cars"] as Array).size():
		var c: Dictionary = hk["cars"][i]
		var car: Node3D = sets.build_car(String(c["type"]), float(c["len"]), "H", i == 0, i == hk["cars"].size() - 1, i == 0)
		var bb := _mesh_top(car, Transform3D.IDENTITY)
		h_top = maxf(h_top, bb[0])
		h_glow = maxf(h_glow, bb[1])
		car.free()
	_res(h_top <= Plan.H_TRAIN_H_MAX + 1e-6, "the H set's mesh is %.3f m above the rail top (limit %.2f; today's loco %.2f); its painted halos reach %.3f (transparent quads, no solid)" % [h_top, Plan.H_TRAIN_H_MAX, Plan.TRAIN_H_TODAY, h_glow])
	var uk := Consist.kind("U")
	var x_hi := -INF
	var x_lo := INF
	for i in (uk["cars"] as Array).size():
		var c: Dictionary = uk["cars"][i]
		var car: Node3D = sets.build_car(String(c["type"]), float(c["len"]), "U", i == 0, i == uk["cars"].size() - 1, i == 0)
		var xf := Transform3D(Basis.IDENTITY, Vector3(-float(c["off"]), 0, 0))
		var ext := _mesh_x(car, xf, i == 0)
		x_hi = maxf(x_hi, ext[1])
		x_lo = minf(x_lo, ext[0])
		car.free()
	sets.free()
	_res(absf((x_hi - x_lo) - Plan.U_SET_LEN) < 0.15, "the U set's mesh is %.3f m long nose to tail (x %.3f .. %.3f; plan %.1f, the lamps not counted)" % [x_hi - x_lo, x_lo, x_hi, Plan.U_SET_LEN])
	# 200 samples across the night: the actor's placement (Consist.place) against trains(t)
	var n_samp := 200
	var night := Clock.night_len()
	var slots: Array = []
	var max_nose := 0.0
	var max_on := 0.0
	var max_gap := 0.0
	var n_trains := 0
	var n_cars := 0
	var bad_vis := 0
	var bad_body := 0
	var stands: Array = []
	for i in n_samp:
		var t := (float(i) + 0.37) * night / float(n_samp)
		for tr in TT.trains(t):
			if not Consist.is_set(String(tr["id"]), String(tr["line"])):
				continue
			Consist.place(tr, slots)
			var kd := Consist.kind(Consist.kind_of(tr))
			var on_built := false
			var prev_r := Vector3.INF
			for ci in (kd["cars"] as Array).size():
				var o: Dictionary = slots[ci]
				# independent visibility: both points (from the body, by world x) inside a window
				var car: Dictionary = kd["cars"][ci]
				var pa := TT.route_point(tr["route"], float(tr["d"]) - float(car["off"]))
				var pb := TT.route_point(tr["route"], float(tr["d"]) - float(car["off"]) - float(car["len"]))
				var fa := Plan.pos3(String(pa[0]), float(pa[1]))
				var ra := Plan.pos3(String(pb[0]), float(pb[1]))
				var want := _in_window_x(String(pa[0]), fa, ws) and _in_window_x(String(pb[0]), ra, ws) and String(pa[0]) == String(pb[0])
				if want != bool(o["vis"]):
					bad_vis += 1
				if not o["vis"]:
					prev_r = Vector3.INF
					continue
				on_built = true
				n_cars += 1
				if ci == 0:
					max_nose = maxf(max_nose, (o["f"] as Vector3).distance_to(Plan.pos3(String(tr["track"]), float(tr["c"]))))
				for pt in [[o["ft"], o["f"]], [o["rt"], o["r"]]]:
					var p: Vector3 = pt[1]
					var nr: Array = Plan.nearest(String(pt[0]), Vector2(p.x, -p.z))
					max_on = maxf(max_on, maxf(float(nr[1]), absf(p.y - float(Plan.track(String(pt[0]))["y"]))))
				# both points inside the timetable's own body intervals
				if not (_in_body(tr["body"], String(o["ft"]), float(o["fc"])) and _in_body(tr["body"], String(o["rt"]), float(o["rc"]))):
					bad_body += 1
				if prev_r != Vector3.INF:
					max_gap = maxf(max_gap, absf(prev_r.distance_to(o["f"]) - Consist.GAP))
				prev_r = o["r"]
			if on_built:
				n_trains += 1
			if String(tr["state"]) == "standing" and String(tr["station"]) == "WEST":
				var cars: Array = kd["cars"]
				var xs := [Plan.pos3(String(tr["track"]), float(tr["c"])).x]
				var tail := Consist.route_tc(tr["route"], float(tr["d"]) - float(kd["len"]))
				xs.append(Plan.pos3(String(tail[0]), float(tail[1])).x)
				stands.append([tr["id"], tr["track"], minf(xs[0], xs[1]), maxf(xs[0], xs[1]), (slots[cars.size() - 1] as Dictionary)["vis"] and (slots[0] as Dictionary)["vis"]])
	_info("samples: %d across the night; %d trains on built track, %d cars shown" % [n_samp, n_trains, n_cars])
	_res(n_trains > 20 and max_nose <= 0.01, "the shown nose is Plan.pos3(track, c) of the timetable (worst %.5f m over %d trains)" % [max_nose, n_trains])
	_res(max_on <= 0.01, "every shown car's two bogie points lie on their track (worst %.5f m, %d cars)" % [max_on, n_cars])
	_res(max_gap <= 0.01, "cars follow at the gangway %.2f m on built track (worst deviation %.5f m)" % [Consist.GAP, max_gap])
	_res(bad_vis == 0, "a car is shown exactly while both its points are inside a built window, by world x (%d disagreements)" % bad_vis)
	_res(bad_body == 0, "nothing is shown outside the timetable's own body of that train (%d cars)" % bad_body)
	var hall_x0 := Built.lot_centre_x("F4") - Station.HALL_HX
	var hall_x1 := Built.lot_centre_x("F4") + Station.HALL_HX
	var min_w := INF
	var min_e := INF
	var all_vis := true
	for s in stands:
		min_w = minf(min_w, float(s[2]) - hall_x0)
		min_e = minf(min_e, hall_x1 - float(s[3]))
		all_vis = all_vis and bool(s[4])
	_res(not stands.is_empty() and min_w >= 0.0 and min_e >= 0.0 and all_vis,
		"a U set standing at STATION WEST lies inside the hall's 72 m platforms (%d stands sampled; clearance west end %.2f m, east end %.2f m; all cars shown: %s)" % [stands.size(), min_w, min_e, str(all_vis)])


func _in_window_x(track: String, p: Vector3, ws: Array) -> bool:
	for w in ws:
		if String(w["track"]) == track and p.x >= float(w["x0"]) - 1e-4 and p.x <= float(w["x1"]) + 1e-4:
			return true
	return false


func _in_body(body: Array, track: String, c: float) -> bool:
	for b in body:
		if String(b[0]) == track and c >= float(b[1]) - 1e-4 and c <= float(b[2]) + 1e-4:
			return true
	return false


## [top of the solid meshes, top of the halos] of a car (metres above the rail top).
func _mesh_top(n: Node, xf: Transform3D) -> Array:
	var top := -INF
	var glow := -INF
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var bb: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
		if String(n.name) == "glows":
			glow = bb.end.y
		else:
			top = bb.end.y
	for c in n.get_children():
		if c is Node3D:
			var r := _mesh_top(c, xf * (c as Node3D).transform)
			top = maxf(top, r[0])
			glow = maxf(glow, r[1])
	return [top, glow]


## [x min, x max] of a car's solid meshes (no lamps), in the set's frame.
func _mesh_x(n: Node, xf: Transform3D, _lead: bool) -> Array:
	var lo := INF
	var hi := -INF
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and String(n.name) == "surfaces" and not String(n.get_parent().name) in ["Headlight", "Marker"]:
		var bb: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
		lo = bb.position.x
		hi = bb.end.x
	for c in n.get_children():
		if c is Node3D:
			var r := _mesh_x(c, xf * (c as Node3D).transform, _lead)
			lo = minf(lo, r[0])
			hi = maxf(hi, r[1])
	return [lo, hi]
