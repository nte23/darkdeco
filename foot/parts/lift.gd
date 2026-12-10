extends RefCounted
## PART FILE "lift" of the foot kit (foot/foot.gd; the part interface is in its header): ONE working
## lift (openworld/lift/lift.gd) in a housing on a face. The part's numbers become the dictionary the
## lift module expects (Foot.lift_dict; a host gets it with Foot.lift_spec(spec)); the slot is drawn
## with the module's own draw_slot(); the core spawns the lift node itself ("spawn": false: the host
## adds a thin actor instead, as plaza/actors/lift.gd).
## Part numbers (face frame): {"kind": "lift", "t" (slot centre along the face), "back" (the housing's
## back, inside the host), "front" (the housing's front: the slot's mouth), "y0" (the slot's foot),
## "top" (its head), "stops": [y | {"y", "name"}] (any heights), "ledges": [y] (a railed ledge in
## front of the slot at these stops; a stop that is not on the walk needs one), "id", "spawn",
## "slot": Vector2 (width, depth; default Foot.LIFT_SLOT), "stand" (m in front of the mouth, 1.4),
## "ledge_t": [t0, t1] (optional: the ledges' extent along t is clipped to this, e.g. to stay inside a
## host's bay opening; default: the housing's width + 3 m each side),
## "ledge_rects" / "ledge_open" / "ledge_solid": [[x0, x1, d0, d1], ..] host plan rects at the ledge
## level (optional, default none): more floor in the ledge's outline (a gallery to a doorstep),
## openings where a host floor meets it, host mass touching it (no rail; blocked); they and the
## brackets belong to one ledge, "gallery_y" (default the highest ledge),
## "ledge_brackets": [[x0, x1, d0, d1], ..] (optional): stepped brackets hung under the ledge's
## floor at these plan rects (the host's pier lines: a gallery never floats bare),
## "ledge_lamps": [[x, d, y], ..] (optional): a lamp post on a ledge or gallery (host plan point, the
## ledge's y): a small lantern and its light on the floor (a gallery is lit at least every 30 m),
## "frame": {"w" (total width, default the housing + 2 x 3 m), "steps" 2, "y0" (default the walk's
## band foot), "y1" (default the cap)} (optional): the GIANT FORM of a face: a deep stepped reveal
## of mass round the housing from y0 to y1, the slot at its back (KIT_BRIEF rule 2 on a face whose
## one composition is its lift)}. Head-on it reads by value: the housing and the inner steps are the
## dark field of the reveal, the outer step is the light pier stone with a lighter edge.
## At the walk's level the housing is a solid of the outline and a blocker; at every reachable ledge
## the housing is a blocker too (the slot is entered only through the lift module's ride).
## The slot carries no lit lines (a lit line from L1 to L4 read as a lit ribbon): the cab's own light
## and the stops' doors are the light of a lift (foot/lift_actor.gd tones the cab for a walk).

const Light = preload("res://tower/light.gd")

const SLOT_HW := 1.9         ## half the slot's width (Foot.LIFT_SLOT.x / 2)
const LIFT_HW := 5.5         ## the housing's half width
const LEDGE_OUT := 3.8
const LEDGE_SIDE := 3.0
const LAMP_H := 3.4
const EDGE_W := 0.7          ## the frame's outer step: the lighter edge on its inner arris


func _slot(p: Dictionary) -> Vector2:
	return p.get("slot", Vector2(SLOT_HW * 2.0, 2.6))


## The ledge lamps' light (a lantern under a small hood, shining down onto the floor).
func sources(_k, _f: Dictionary, p: Dictionary) -> Array:
	var r: Array = []
	for lp in p.get("ledge_lamps", []):
		var c := Vector3(float(lp[0]), float(lp[2]) + LAMP_H - 0.45, -float(lp[1]))
		r.append(Light.area(c, Vector3.DOWN, Vector3(0.18, 0, 0), Vector3(0, 0, 0.18), 1.0, 1.9, Vector2.ZERO, 0.35))
	return r


func plan(k, f: Dictionary, p: Dictionary) -> void:
	var tc: float = p["t"]
	if float(p["y0"]) <= k.WY and float(p["top"]) >= k.WY:
		k.add_solid(k.plan_rect(f, tc - LIFT_HW, tc + LIFT_HW, float(p["back"]), float(p["front"])))


func build(k, f: Dictionary, p: Dictionary):
	var tc: float = p["t"]
	var ob: float = p["back"]
	var of_: float = p["front"]
	var y0: float = p["y0"]
	var top: float = p["top"]
	var sl := _slot(p)
	var hw := sl.x * 0.5
	var shp: Callable = k.SH_PIER
	var d: Dictionary = k.lift_dict(f, p, String(k.S.get("name", "foot")).to_lower().replace(" ", "_"))
	# the housing either side of the slot (2 cm clear of the slot's cheeks), the filler behind it
	# inside a frame the housing is the dark field of the reveal (only the frame's outer step is light)
	var shh: Callable = k.SH_RECESS if p.has("frame") else shp
	for s: float in [-1.0, 1.0]:
		k.fbox(f, minf(tc + s * (hw + 0.02), tc + s * LIFT_HW), maxf(tc + s * (hw + 0.02), tc + s * LIFT_HW), ob, of_, y0, top, shh)
	k.fbox(f, tc - hw, tc + hw, ob, of_ - sl.y - 0.02, y0, top, k.SH_SLOT)
	k.fbox(f, tc - hw, tc + hw, of_ - sl.y, of_, y0 - 1.0, y0, k.SH_SLOT)
	# the slot: the lift module's own drawing
	k.LiftMod.draw_slot(k.b, d, k.SH_SLOT, k.SLOT_DARK)
	# the cap: two steps over the slot's head
	k.fbox(f, tc - LIFT_HW - 0.8, tc + LIFT_HW + 0.8, ob, of_ + 0.6, top, top + 3.0, shp)
	k.fbox(f, tc - LIFT_HW + 1.0, tc + LIFT_HW - 1.0, ob, of_ - 0.4, top + 3.0, top + 6.0, shp)
	if p.has("frame"):
		_frame(k, f, p)
	# a head over every stop's door
	for st in d["stops"]:
		var ys: float = st["y"]
		k.fbox(f, tc - hw - 0.6, tc + hw + 0.6, of_ - 0.3, of_ + 0.9, ys + 3.6, ys + 4.6, shp)
	# ledges in front of the slot (railed; reachable when a stop is there)
	var stop_ys: Array = d["stops"].map(func(st): return float(st["y"]))
	# the host's gallery pieces (ledge_rects, _open, _solid, _brackets) belong to ONE ledge: "gallery_y"
	# (default: the highest ledge)
	var gal_y := -1e9
	for y in p.get("ledges", []):
		gal_y = maxf(gal_y, float(y))
	gal_y = float(p.get("gallery_y", gal_y))
	for y in p.get("ledges", []):
		var ys := float(y)
		var reach := false
		for sy in stop_ys:
			reach = reach or absf(float(sy) - ys) < 0.05
		var la := tc - LIFT_HW - LEDGE_SIDE
		var lb := tc + LIFT_HW + LEDGE_SIDE
		if p.has("ledge_t"):
			la = maxf(la, float(p["ledge_t"][0]))
			lb = minf(lb, float(p["ledge_t"][1]))
		var rect: Array = k.plan_rect(f, la, lb, of_ - 0.3, of_ + LEDGE_OUT)
		var housing: Array = k.plan_rect(f, tc - LIFT_HW, tc + LIFT_HW, ob, of_ - 0.3)
		# optional host plan rects (default none): more floor joined to the ledge (a gallery to a
		# doorstep), openings where a host floor meets it, host mass touching it (no rail, blocked)
		var gal := absf(ys - gal_y) < 0.05
		var more: Array = p.get("ledge_rects", []) if gal else []
		var hsol: Array = p.get("ledge_solid", []) if gal else []
		var opn: Array = p.get("ledge_open", []) if gal else []
		k.outline(ys, [rect] + more, opn, [], [housing] + hsol, reach, 1.4, [], 1.4)
		if reach:
			for r in hsol:
				k.wall_w(float(r[0]), float(r[1]), float(r[2]), float(r[3]), ys)
			k.wall_w(housing[0], housing[1], housing[2], housing[3], ys, 3.0)
		for r in (p.get("ledge_brackets", []) if gal else []):
			_bracket(k, r, ys)
		for lp in p.get("ledge_lamps", []):
			if absf(float(lp[2]) - ys) < 0.05:
				_lamp(k, Vector3(float(lp[0]), ys, -float(lp[1])))
		k.prism(k.w3(f, tc - 0.8, of_, 0.0), k.n3(f), k.t3(f), k.cove(0.0, ys - 1.4, LEDGE_OUT - 0.3, LEDGE_OUT * 1.3), 0.0, 1.6, shp)
	# the housing blocks the walk where it stands
	if y0 <= k.WY and top >= k.WY:
		k.wall_f(f, tc - LIFT_HW, tc + LIFT_HW, ob, of_, k.WY, 6.0)
	if bool(p.get("spawn", true)):
		k.spawn_lift(d)
	return {"note": "lift %s: %d stops %s" % [d["id"], stop_ys.size(), str(stop_ys)]}


## A stepped bracket under a ledge's floor (plan rect [x0, x1, d0, d1, wall?] at the ledge's level ys;
## the slab is 1.4 m): a full rib under the slab and a deeper step under it, from the wall side ("x0",
## "x1", "d0" or "d1": the rect's edge against the host; default the whole rect) out to 55 % of it.
func _bracket(k, r: Array, ys: float) -> void:
	var x0 := float(r[0])
	var x1 := float(r[1])
	var d0 := float(r[2])
	var d1 := float(r[3])
	var top := ys - 1.4
	k.box(x0, x1, top - 2.0, top, d0, d1, k.SH_PIER, false, true)
	var wall := String(r[4]) if r.size() > 4 else ""
	match wall:
		"x0": x1 = x0 + (x1 - x0) * 0.55
		"x1": x0 = x1 - (x1 - x0) * 0.55
		"d0": d1 = d0 + (d1 - d0) * 0.55
		"d1": d0 = d1 - (d1 - d0) * 0.55
	k.box(x0, x1, top - 4.8, top - 2.0, d0, d1, k.SH_PIER, false, true)


## A lamp post on a ledge: a thin dark post, a short arm, a small lantern under a hood.
func _lamp(k, at: Vector3) -> void:
	var post := Color("#0c1417")
	k.b.beam(at, at + Vector3(0, LAMP_H, 0), 0.12, 0.12, post)
	k.b.beam(at + Vector3(0, LAMP_H, 0), at + Vector3(0, LAMP_H + 0.12, 0), 0.6, 0.6, post)
	k.b.beam(at + Vector3(0, LAMP_H - 0.75, 0), at + Vector3(0, LAMP_H - 0.25, 0), 0.32, 0.32, Color("#f0b46e"))
	k.wall_w(at.x - 0.15, at.x + 0.15, -at.z - 0.15, -at.z + 0.15, at.y, 2.0)


## THE GIANT FORM round a lift (p["frame"]): nested reveals of mass either side of the housing, the
## outer step standing furthest out, each step closed at its head by a lintel under y1 (the L4 ledge
## is the frame's head); the slot sits at the back of the innermost step. Keep-outs clip the steps
## (a host pipe through one side shortens that side; the [foot] line reports it).
func _frame(k, f: Dictionary, p: Dictionary) -> void:
	var fr: Dictionary = p["frame"]
	var tc: float = p["t"]
	var ob: float = p["back"]
	var of_: float = p["front"]
	var steps := clampi(int(fr.get("steps", 2)), 1, 3)
	var w := float(fr.get("w", LIFT_HW * 2.0 + 6.0 * steps))
	var y0 := float(fr.get("y0", k.WY + 6.5))
	var y1 := float(fr.get("y1", float(p["top"])))
	var step_w := (w * 0.5 - LIFT_HW) / float(steps)
	for i in steps:
		var a := LIFT_HW + step_w * i
		var bb := a + step_w
		var oi := of_ + 0.8 + 1.0 * i
		var lint := 2.5 * float(i + 1)
		for s: float in [-1.0, 1.0]:
			var ta := minf(tc + s * a, tc + s * bb)
			var tb := maxf(tc + s * a, tc + s * bb)
			# a keep-out (a host pipe) under part of the step: the step starts above it
			var ys0 := y0
			for r: Rect2 in f.get("keepout", []):
				if r.end.x > ta and r.position.x < tb and r.end.y > ys0 and r.position.y < y1:
					ys0 = r.end.y + 1.0
			if ys0 > y0:
				k.report_clip("lift frame %s t%.0f..%.0f from y%.0f" % [f["name"], ta, tb, ys0])
			if ys0 < y1 - 6.0:
				# head-on the steps read by VALUE (fix round 2: from the square the frame was the
				# face's stone and did not read): the inner steps dark as a reveal, the outer step
				# the pier's lighter stone with a thin lighter edge on its inner arris
				var outer := i == steps - 1
				k.fbox(f, ta, tb, ob, oi, ys0, y1, k.SH_PIER if outer else k.SH_RECESS)
				if outer:
					var te := tc + s * a
					k.fbox(f, minf(te, te + s * EDGE_W), maxf(te, te + s * EDGE_W), oi - 0.05, oi + 0.06, ys0, y1 - lint, k.SH_EDGE)
		k.fbox(f, tc - a, tc + a, of_ - 0.3, oi, y1 - lint, y1, k.SH_PIER if i == steps - 1 else k.SH_RECESS)
