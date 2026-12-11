extends Node
## THE PATH CHECK (owner: path; getaway/DESIGN.md section 10, notes/path.md section 10). A module:
##   python tools/shot.py OUT.png --scene getaway --time 46 --frames 40 \
##     --extra=--gw-mods=res://getaway/path_check.gd --extra=--gw-city=full --extra=--gw-set=city
##     --extra=--gw-cam=style:0,249.2,137,0,0
## (or simply: python getaway/tools/path_check.py)
##
## OUTSIDE (world): the open world's flight colliders (openworld/speeder/collisions.gd, the same
## copies the speeder flies against; refreshed first) are swept with the speeder's hull grown by
## the required margin: a capsule along the nose, segment 6.7 m, radius CYL_R + margin, so "no
## contact" = the flight cylinder (r 1.31, 6.7 long) keeps the margin from everything. The
## clearance of a sample is found by bisection on that radius (2 cm). Swept: the all-hit route
## from the nose on the glass to the hand-over, the 4 s cruise line after it (decision 11), and
## each miss variant (T2, T3, T4) over its own keys. Contacts inside the window's own volume (the
## glass and the door leaves break, the car leaves through them) do not count.
## HALL (hall-local): the hall has no flight colliders; the hull BOX (HX, HY0..HY1, HZ) is checked
## against the obstacle list of notes/path.md section 1 as point sets (signed point-to-box
## distance, exact per point; sets every 0.08..0.25 m), for all-hit and for T1 miss.
##
## PLANNED HIGH LINE (a proposal of the city pass, nothing is built: C:/code/darkdeco/screenshots/
## citypass/_data/rail/PLAN.md v2 and RESERVATIONS.md): the curve east of pier 2 is modelled as
## boxes on their own physics layer (PLANNED_LAYER, created here, never seen by the speeder) and
## swept with the same capsule: the deck and a train on it as one envelope from the deck's
## underside to y 268 (the agreed ceiling), 2 m chords, lateral band from 2.3 m right of the
## plan's line to 4.6 m left of it (both readings of the plan: a deck centred on the line, or
## today's arcade continued with its front face on the line); the one pier the plan places (the
## R 125 arc's first pier east of the opening, front face on the curve, 3.6 m south-east of
## today's pier 3) from the ground to the deck. The first span (over the opening, chainage
## 0..33.9) is today's arcade continued as agreed: band 0..4.6 m left of the line, soffit 259.9.
## Lines "planned high line ..." per segment: 5.0 m required (notes/path.md A.5), 3.2 m in the
## opening itself (that span is today's, kept), 1.0 m for the T4 miss right after its scrape.
##
## Output: lines "[getaway-path] SEGMENT: min clearance X m at (x, y, z) against NAME: PASS|FAIL
## (...)", then "GETAWAY PATH PASS" or "GETAWAY PATH FAIL". Runs once, in the third physics frame
## (the colliders need one physics step to be queryable), synchronously.

const Path = preload("res://getaway/path.gd")
const COLLISIONS := "res://openworld/speeder/collisions.gd"
const FLIGHT_LAYER := 1 << 3
const TAG := "[getaway-path] "
const R_FAR := 12.0      ## clearances beyond this are not resolved (printed as >= 12)
const DS := 0.02         ## sample step, story seconds
const DS_HALL := 0.01

## the window's own volume (world): the glass, the doors, the reveal the car leaves through
const WIN_X := Vector2(-78.6, -71.4)
const WIN_Y := Vector2(479.8, 491.3)
const WIN_Z_MAX := -76.5   ## z <= this: the glass plane (-76.94) and behind it, in the tower

var d
var _svc
var _own_svc := false
var _pf := 0
var _done := false
var _fail := false
var _space: PhysicsDirectSpaceState3D
var _cap := CapsuleShape3D.new()
var _par := PhysicsShapeQueryParameters3D.new()
var _hall: Array = []    ## [{name, group, pts, req, center, radius, scrape}]
var _mask := FLIGHT_LAYER

## the planned high line (PLAN.md v2, section 2, HOCHBAHN; x, d with d = -z)
const PLANNED_LAYER := 1 << 19
const HL_P0 := Vector2(25.3, -8.3)       ## pier 2, arcade s 59.7: the R 125 arc starts here
const HL_C1 := Vector2(94.6, -112.3)     ## R 125 centre (turns right), ends (94.6, 12.7)
const HL_C2 := Vector2(94.6, 67.7)       ## R 55 centre (turns left), ends (149.6, 67.7)
const HL_TOP := 268.0                    ## the agreed ceiling: deck 262.4, a train's roof about 267
const HL_SOFFIT := 259.9                 ## the first span (the opening): soffit not below 259.9
const HL_UNDER := 258.0                  ## elsewhere: the deck's underside (assumed, 4.4 m deep)
const HL_RIGHT := 2.3                    ## band: 2.3 m right of the line ..
const HL_LEFT := 4.6                     ## .. to 4.6 m left of it
const HL_PIER := Vector2(27.1, 33.88)    ## the first pier east of the opening, chainage from pier 2
const HL_REQ := 5.0
var _hl_built := false


func setup(p_d) -> void:
	d = p_d
	if d.stage.citygen == null:
		return
	_build_planned()
	_svc = get_tree().get_first_node_in_group("speeder_world_collision")
	if _svc == null:
		var scr = load(COLLISIONS)
		_svc = scr.new()
		add_child(_svc)
		_svc.setup(d.world, {})
		_own_svc = true


func update(_c) -> void:
	pass


func _physics_process(_dt: float) -> void:
	_pf += 1
	if _pf >= 3 and not _done:
		_done = true
		_run()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print(TAG + "check of getaway/path.gd: hall %s, city %s" % ["in code", "built" if d.stage.citygen != null else "NOT BUILT"])
	_hall_check()
	if d.stage.citygen == null:
		_out("outside", INF, Vector3.ZERO, "the city is not built (--gw-set=city --gw-city=full)", false, "")
	else:
		if d.stage.shown != "city":
			d.stage.show_set("city")
		_svc.refresh()
		_space = get_viewport().world_3d.direct_space_state
		_par.shape = _cap
		_par.collision_mask = FLIGHT_LAYER
		_outside_check()
	print(TAG + "check took %d ms" % (Time.get_ticks_msec() - t0))
	print("GETAWAY PATH FAIL" if _fail else "GETAWAY PATH PASS")


func _out(seg: String, clear: float, at: Vector3, against: String, ok: bool, note: String) -> void:
	if not ok:
		_fail = true
	var cs := ">= %.1f" % R_FAR if clear >= R_FAR else "%.2f" % clear
	print(TAG + "%s: min clearance %s m at (%.1f, %.1f, %.1f) against %s: %s%s" % [
		seg, cs, at.x, at.y, at.z, against, "PASS" if ok else "FAIL", (" (" + note + ")") if note != "" else ""])


# =============================================================================================
# outside

## [label, s0, s1, required margin, required margin to the planned high line (< 0: not swept)]
func _segments() -> Array:
	var e: Dictionary = Path.EVENTS
	return [
		["window (relaxed 1.0)", e["glass"], e["rail"], 1.0, -1.0],
		["terrace, tip-over (relaxed 1.0)", e["rail"], _s_below(468.0), 1.0, -1.0],
		["dive line 1, dodge 1", _s_below(468.0), e["dodge1_done"], Path.PASS, -1.0],
		["dive line 2, dodge 2", e["dodge1_done"], e["dodge2_done"], Path.PASS, -1.0],
		["pull-out", e["dodge2_done"], e["lowest"], Path.PASS, HL_REQ],
		["viaduct opening 2", e["lowest"], e["clear_pier"], Path.PASS, Path.PASS],
		["the pull-up over the planned line, past N2", e["clear_pier"], e["handover"], Path.PASS, HL_REQ],
		["cruise after the hand-over (4 s)", e["handover"], e["cruise_end"], Path.PASS, HL_REQ],
	]


## the first s after the terrace where the pivot is below y
func _s_below(y: float) -> float:
	var s: float = Path.EVENTS["rail"]
	while s < float(Path.EVENTS["dodge1"]):
		if Path.world_xf(s).origin.y < y:
			return s
		s += 0.01
	return s


func _outside_check() -> void:
	var allhit := {"T1": "hit", "T2": "hit", "T3": "hit", "T4": "hit"}
	for sg in _segments():
		var r := _sweep(allhit, float(sg[1]), float(sg[2]), float(sg[3]))
		_out("outside all-hit / " + String(sg[0]) + " s %.2f..%.2f" % [sg[1], sg[2]], r["clear"], r["at"], r["name"],
			r["clear"] >= float(sg[3]), "needs %.1f, at s %.2f" % [sg[3], r["s"]])
		if float(sg[4]) > 0.0:
			_planned("all-hit / " + String(sg[0]), allhit, float(sg[1]), float(sg[2]), float(sg[4]))
	# misses: [id, the scrape's own window, what it is meant to touch]
	var e: Dictionary = Path.EVENTS
	for m in [["T2", "casino", 0.35], ["T3", "casino", 0.35], ["T4", "train_bridge", 0.35]]:
		var id: String = m[0]
		var keys: Array = Path.MISS[id][1]
		var s0 := float(keys[0][0])
		var s1 := float(keys[keys.size() - 1][0])
		var q := allhit.duplicate()
		q[id] = "miss"
		var si: float = e["scrape_" + id]
		var w0 := si - float(m[2])
		var w1 := si + float(m[2])
		# the scrape: contact is meant, but only with that structure and only around its time
		var rs := _sweep(q, w0, w1, -INF)
		var meant: bool = rs["clear"] < 0.0 and String(rs["name"]).contains(String(m[1]))
		_out("outside %s miss / the scrape s %.2f..%.2f" % [id, w0, w1], rs["clear"], rs["at"], rs["name"],
			meant, ("meant: %s, %.2f m deep at s %.2f" % [m[1], -rs["clear"], rs["s"]]) if meant else ("the scrape should touch %s" % m[1]))
		# the rest of the variant keeps 1.0 m (it leaves and rejoins the line close to the wall by design)
		for part in [[s0, w0], [w1, s1]]:
			if float(part[1]) - float(part[0]) < DS:
				continue
			var rr := _sweep(q, float(part[0]), float(part[1]), 1.0)
			_out("outside %s miss / s %.2f..%.2f" % [id, part[0], part[1]], rr["clear"], rr["at"], rr["name"],
				rr["clear"] >= 1.0, "needs 1.0, at s %.2f" % rr["s"])
		if id == "T4":
			# after the scrape: the rest of the opening keeps 1.0 (as every miss), then the climb 5.0
			var cp: float = e["clear_pier"]
			_planned("T4 miss / after the scrape, the opening", q, w1, cp, 1.0)
			_planned("T4 miss / the pull-up to the hand-over", q, cp, float(e["handover"]), HL_REQ)


## one sweep against the planned high line only (its own layer)
func _planned(label: String, q: Dictionary, s0: float, s1: float, req: float) -> void:
	_mask = PLANNED_LAYER
	var r := _sweep(q, s0, s1, req)
	_mask = FLIGHT_LAYER
	_out("planned high line, %s s %.2f..%.2f" % [label, s0, s1], r["clear"], r["at"], r["name"],
		r["clear"] >= req, "needs %.1f, at s %.2f; a proposal, not built" % [req, r["s"]])


## min clearance over s0..s1: {clear, s, at, name}
func _sweep(q: Dictionary, s0: float, s1: float, _req: float) -> Dictionary:
	var best := R_FAR
	var res := {"clear": R_FAR, "s": s0, "at": Vector3.ZERO, "name": "-"}
	var n := int(ceil((s1 - s0) / DS))
	for i in n + 1:
		var s := minf(s0 + float(i) * DS, s1)
		var xf := Path.world_xf(s, q)
		if not _hits(xf, Path.CYL_R + best):
			continue
		var lo := -Path.CYL_R + 0.05
		var hi := best
		if _hits(xf, Path.CYL_R + lo):
			hi = lo
		else:
			while hi - lo > 0.02:
				var mid := 0.5 * (lo + hi)
				if _hits(xf, Path.CYL_R + mid):
					hi = mid
				else:
					lo = mid
		best = hi
		var info := _contact(xf, Path.CYL_R + hi + 0.01)
		res = {"clear": hi, "s": s, "at": info[0], "name": info[1]}
	return res


func _query(xf: Transform3D, r: float) -> void:
	_cap.radius = r
	_cap.height = 2.0 * Path.HZ + 2.0 * r
	_par.collision_mask = _mask
	_par.transform = xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)


# =============================================================================================
# the planned high line (a model; see the header)

## [point (x, d), tangent (x, d)] at chainage c (m from pier 2 along the planned line)
static func _hl_at(c: float) -> Array:
	var a0: float = atan2(HL_P0.y - HL_C1.y, HL_P0.x - HL_C1.x)
	var l1: float = 125.0 * (a0 - PI * 0.5)
	var l2: float = 55.0 * PI * 0.5
	if c <= l1:
		var a: float = a0 - c / 125.0
		return [HL_C1 + 125.0 * Vector2(cos(a), sin(a)), Vector2(sin(a), -cos(a))]
	if c <= l1 + l2:
		var b: float = -PI * 0.5 + (c - l1) / 55.0
		return [HL_C2 + 55.0 * Vector2(cos(b), sin(b)), Vector2(-sin(b), cos(b))]
	return [Vector2(149.6, 67.7 + (c - l1 - l2)), Vector2(0.0, 1.0)]


## one box between chainages c0 and c1: lateral band [-right, +left] (left of travel), y0..y1
func _hl_box(nm: String, c0: float, c1: float, right: float, left: float, y0: float, y1: float) -> void:
	var a: Vector2 = _hl_at(c0)[0]
	var b: Vector2 = _hl_at(c1)[0]
	var t2: Vector2 = (b - a).normalized()
	var n2 := Vector2(-t2.y, t2.x)                       # left of travel (x, d)
	var m: Vector2 = (a + b) * 0.5 + n2 * (0.5 * (left - right))
	var tx := Vector3(t2.x, 0.0, -t2.y)
	var bas := Basis(tx, Vector3.UP, tx.cross(Vector3.UP))
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = PLANNED_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(a.distance_to(b) + 0.1, y1 - y0, left + right)
	cs.shape = bx
	body.add_child(cs)
	add_child(body)
	body.global_transform = Transform3D(bas, Vector3(m.x, 0.5 * (y0 + y1), -m.y))


func _build_planned() -> void:
	if _hl_built:
		return
	_hl_built = true
	var a0: float = atan2(HL_P0.y - HL_C1.y, HL_P0.x - HL_C1.x)
	var c_end: float = 125.0 * (a0 - PI * 0.5) + 55.0 * PI * 0.5 + 60.0
	var c := 0.0
	while c < c_end:
		# the first span (the opening) is today's arcade continued: front face on the line, as agreed
		var first: bool = c < HL_PIER.y
		_hl_box("PlannedHighLine_deck_c%d" % int(c), c, c + 2.0, 0.0 if first else HL_RIGHT, HL_LEFT,
			HL_SOFFIT if first else HL_UNDER, HL_TOP)
		c += 2.0
	# the first pier east of the opening: today's arcade continued (front face on the curve)
	_hl_box("PlannedHighLine_pier_1", HL_PIER.x, HL_PIER.y, 0.0, HL_LEFT, 0.0, HL_SOFFIT)


static func _exempt(p: Vector3) -> bool:
	return p.x > WIN_X.x and p.x < WIN_X.y and p.y > WIN_Y.x and p.y < WIN_Y.y and p.z <= WIN_Z_MAX


## a contact outside the window's own volume?
func _hits(xf: Transform3D, r: float) -> bool:
	_query(xf, r)
	var pts := _space.collide_shape(_par, 64)
	var i := 0
	while i + 1 < pts.size():
		if not (_exempt(pts[i]) or _exempt(pts[i + 1])):
			return true
		i += 2
	return false


## [point, name] of the contact at radius r
func _contact(xf: Transform3D, r: float) -> Array:
	_query(xf, r)
	var at := xf.origin
	var pts := _space.collide_shape(_par, 64)
	var i := 0
	while i + 1 < pts.size():
		if not (_exempt(pts[i]) or _exempt(pts[i + 1])):
			at = pts[i + 1]
			break
		i += 2
	var names: Array = []
	for h in _space.intersect_shape(_par, 16):
		var nm := _body_name(h.get("collider"))
		if not names.has(nm):
			names.append(nm)
	return [at, ", ".join(PackedStringArray(names)) if not names.is_empty() else "?"]


static func _body_name(body) -> String:
	if body == null or not is_instance_valid(body):
		return "?"
	var nm := String(body.name)
	if nm.begins_with("PlannedHighLine_"):
		return "planned high line " + nm.substr(16).replace("_", " ")
	if nm.begins_with("CitySurface_"):
		var src = instance_from_id(int(nm.substr(12)))
		if src != null and src is Node:
			var p := String((src as Node).get_path())
			var k := p.find("handbuilt/")
			if k >= 0:
				p = p.substr(k + 10)
			else:
				var j := p.find("CityGen/")
				p = "generated " + (p.substr(j + 8) if j >= 0 else p)
			return p.replace("/surfaces", "").replace("/content", "")
	return nm


# =============================================================================================
# hall (hall-local; the box hull against point sets)

const HALF := Vector3(Path.HX, 0.5 * (Path.HY1 - Path.HY0), Path.HZ)
const CEN := Vector3(0.0, 0.5 * (Path.HY1 + Path.HY0), 0.0)


func _hall_check() -> void:
	_build_hall_obstacles()
	var s0: float = Path.EVENTS["ignite"]
	var s1: float = Path.EVENTS["glass"]
	for variant in ["all-hit", "T1 miss"]:
		var q := {"T1": "miss" if variant == "T1 miss" else "hit"}
		var best := {}     # group -> [clear, s, at, name]
		var floor_best := [INF, 0.0, Vector3.ZERO]
		var n := int(ceil((s1 - s0) / DS_HALL))
		for i in n:
			var s := s0 + float(i) * DS_HALL
			var c := Path.car(s, q)
			if String(c["space"]) != "hall":
				break
			var xf: Transform3D = c["xf"]
			var inv := xf.affine_inverse()
			var hc: Vector3 = xf * CEN
			# the floor: the lowest hull corner
			for cx in [-1.0, 1.0]:
				for cy in [-1.0, 1.0]:
					for cz in [-1.0, 1.0]:
						var p: Vector3 = xf * (CEN + HALF * Vector3(cx, cy, cz))
						if p.y < floor_best[0]:
							floor_best = [p.y, s, p]
			for ob in _hall:
				var g: String = ob["group"]
				var cur: float = (best[g][0] if best.has(g) else INF)
				var lim := minf(cur, 3.0)
				if hc.distance_to(ob["center"]) - float(ob["radius"]) - 3.7 > lim:
					continue
				var pts: PackedVector3Array = ob["pts"]
				for p in pts:
					var dd := _box_sd(inv * p)
					if dd < cur:
						cur = dd
						best[g] = [dd, s, p, ob["name"]]
		var gl := best.keys()
		gl.sort()
		for g in gl:
			var b: Array = best[g]
			var req := _hall_req(g)
			var ok: bool = float(b[0]) >= req
			var note := "needs %.2f, at s %.2f" % [req, b[1]]
			if variant == "T1 miss" and not ok and (g in ["chairs", "table", "chandelier"] or (g == "dais" and float(b[0]) >= 0.0)):
				ok = true
				note = "meant: the late hop, %.2f m deep at s %.2f" % [-float(b[0]), b[1]] if float(b[0]) < 0.0 else "close, at s %.2f" % b[1]
			_out("hall %s / %s" % [variant, g], b[0], b[2], b[3], ok, note)
		_out("hall %s / floor (lowest hull corner)" % variant, floor_best[0], floor_best[2], "the floor y 0", float(floor_best[0]) >= 0.3,
			"needs 0.30, at s %.2f" % floor_best[1])


func _hall_req(g: String) -> float:
	return 0.3 if g in ["chairs", "table", "chandelier", "dais"] else 1.0


## signed distance from a point in the pivot frame to the hull box
static func _box_sd(p: Vector3) -> float:
	var q := (p - CEN).abs() - HALF
	var outside := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length()
	var inside := minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
	return outside + inside


func _add(nm: String, group: String, pts: PackedVector3Array) -> void:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= maxf(float(pts.size()), 1.0)
	var r := 0.0
	for p in pts:
		r = maxf(r, p.distance_to(c))
	_hall.append({"name": nm, "group": group, "pts": pts, "center": c, "radius": r})


func _build_hall_obstacles() -> void:
	_hall.clear()
	var dz := -48.8   # the dais, table and chandelier centre (hall z)
	# dais: four step tops (annuli) and their top edges
	var steps := [[5.9, 5.6, 0.15], [5.6, 5.3, 0.30], [5.3, 5.0, 0.45], [5.0, 0.0, 0.60]]
	var dp := PackedVector3Array()
	for st in steps:
		var r := float(st[0])
		while r >= float(st[1]) - 1e-6:
			var n := maxi(8, int(TAU * r / 0.2))
			for k in n:
				var a := TAU * float(k) / float(n)
				dp.append(Vector3(cos(a) * r, float(st[2]), dz + sin(a) * r))
			r -= 0.2
	_add("dais", "dais", dp)
	# table: top with dressing at 1.55 (ellipse 2.06 x 1.5), its rim down to the platform
	var tp := PackedVector3Array()
	var f := 1.0
	while f > 0.0:
		var n := maxi(8, int(TAU * 2.06 * f / 0.12))
		for k in n:
			var a := TAU * float(k) / float(n)
			tp.append(Vector3(cos(a) * 2.06 * f, 1.55, dz + sin(a) * 1.5 * f))
		f -= 0.08
	tp.append(Vector3(0.0, 1.55, dz))
	for y in [1.3, 1.0, 0.75]:
		var n := int(TAU * 2.06 / 0.12)
		for k in n:
			var a := TAU * float(k) / float(n)
			tp.append(Vector3(cos(a) * 2.06, y, dz + sin(a) * 1.5))
	_add("the table (with cards and glasses to 1.55)", "table", tp)
	# chairs: casino/regions/centerpiece.gd chair_xform + _chair (a box: along f -0.36..0.24,
	# side +-0.23, 0..1.04 above the platform 0.6)
	var chairs := [27.0, 53.0, 127.0, 153.0, 205.0, 226.0, 244.4, 270.0, 295.6, 324.4]
	for i in chairs.size():
		var a := deg_to_rad(float(chairs[i]))
		var o := Vector3(cos(a) * 2.36, 0.6, dz + sin(a) * 1.8)
		var fw := -Vector3(cos(a) * 1.8, 0.0, sin(a) * 2.36).normalized()
		var sd := Vector3(-fw.z, 0.0, fw.x)
		_add("chair %d" % i, "chairs", _box_pts(o, fw, sd, Vector2(-0.36, 0.24), Vector2(-0.23, 0.23), Vector2(0.0, 1.04), 0.08))
	# chandelier (centerpiece.gd TIERS, bowls included): [r, y0, y1]; the stem from 8.45
	var tiers := [[0.194, 4.92, 5.50, "lowest pendant (tier 3)"], [0.488, 5.483, 6.23, "tier 2"],
		[0.933, 6.216, 6.83, "tier 1"], [1.416, 6.817, 8.487, "tier 0"], [0.78, 8.45, 10.0, "stem"]]
	for tr in tiers:
		_add(String(tr[3]), "chandelier", _cyl_pts(Vector3(0.0, 0.0, dz), float(tr[0]), float(tr[1]), float(tr[2]), 0.08))
	# great arch (casino/regions/arch.gd): plinths below 1.6, jambs above, d 63.5..65.1
	_add("great arch, west plinth", "great arch", _xface_pts(-5.76, 63.5, 65.1, 0.0, 1.6, 0.1))
	_add("great arch, west jamb", "great arch", _xface_pts(-6.06, 63.5, 65.1, 1.6, 9.48, 0.15))
	_add("great arch, east plinth", "great arch", _xface_pts(6.08, 63.5, 65.1, 0.0, 1.6, 0.1))
	_add("great arch, east jamb", "great arch", _xface_pts(6.39, 63.5, 65.1, 1.6, 8.55, 0.15))
	# east piers (casino/regions/right_wall.gd): inner faces x 8.1
	for pr in [[15.31, 19.76], [27.01, 31.46], [38.71, 43.16], [50.63, 58.83]]:
		_add("east pier d %.0f" % pr[0], "east piers", _xface_pts(8.1, float(pr[0]), float(pr[1]), 0.0, 8.0, 0.25))
	# slot machines and the gambler: cylinders r 0.55, 2.0 high
	for sp in [Vector2(7.1, -37.9), Vector2(6.6, -38.6), Vector2(6.0, -39.2)]:
		_add("slot machine / the gambler (%.1f, d %.1f)" % [sp.x, -sp.y], "slots", _cyl_pts(Vector3(sp.x, 0.0, sp.y), 0.55, 0.0, 2.0, 0.15))
	# the recess (arch.gd:457-459): side walls x -6.09 and 7.21, d 143.2..165
	_add("recess, west wall", "recess", _xface_pts(-6.09, 143.2, 165.0, 0.0, 12.0, 0.25))
	_add("recess, east wall", "recess", _xface_pts(7.21, 143.2, 165.0, 0.0, 12.0, 0.25))
	# the window's stone frame at d 165 (window_plan.gd: half width 3.5, springs 7.5, apex 11)
	var wp := PackedVector3Array()
	var y := 0.0
	while y <= 7.5:
		for sx in [-3.5, 3.5]:
			for zz in [-164.6, -165.0]:
				wp.append(Vector3(sx, y, zz))
		y += 0.1
	for k in 41:
		var u := float(k) / 40.0
		for sx in [-1.0, 1.0]:
			for zz in [-164.6, -165.0]:
				wp.append(Vector3(sx * 3.5 * (1.0 - u * u), 7.5 + 3.5 * sin(u * PI * 0.5), zz))
	_add("the window's frame", "window frame", wp)


## points on the surface of a box: origin o, axes fw (a range), sd (b range), up (c range)
static func _box_pts(o: Vector3, fw: Vector3, sd: Vector3, ra: Vector2, rb: Vector2, rc: Vector2, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var na := maxi(1, int(ceil((ra.y - ra.x) / step)))
	var nb := maxi(1, int(ceil((rb.y - rb.x) / step)))
	var nc := maxi(1, int(ceil((rc.y - rc.x) / step)))
	for i in na + 1:
		for j in nb + 1:
			for k in nc + 1:
				if i != 0 and i != na and j != 0 and j != nb and k != 0 and k != nc:
					continue
				var a := lerpf(ra.x, ra.y, float(i) / na)
				var b := lerpf(rb.x, rb.y, float(j) / nb)
				var c := lerpf(rc.x, rc.y, float(k) / nc)
				out.append(o + fw * a + sd * b + Vector3.UP * c)
	return out


## points on a vertical cylinder (side, bottom disc, top rim)
static func _cyl_pts(c: Vector3, r: float, y0: float, y1: float, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := maxi(8, int(TAU * r / step))
	var y := y0
	while y <= y1 + 1e-6:
		for k in n:
			var a := TAU * float(k) / float(n)
			out.append(Vector3(c.x + cos(a) * r, y, c.z + sin(a) * r))
		y += step
	var rr := r - step
	while rr > 0.0:
		var m := maxi(6, int(TAU * rr / step))
		for k in m:
			var a := TAU * float(k) / float(m)
			out.append(Vector3(c.x + cos(a) * rr, y0, c.z + sin(a) * rr))
		rr -= step
	out.append(Vector3(c.x, y0, c.z))
	return out


## a grid on the plane x = const, depth d0..d1 (hall z = -d), height y0..y1
static func _xface_pts(x: float, d0: float, d1: float, y0: float, y1: float, step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var dd := d0
	while dd <= d1 + 1e-6:
		var y := y0
		while y <= y1 + 1e-6:
			out.append(Vector3(x, y, -dd))
			y += step
		dd += step
	return out
