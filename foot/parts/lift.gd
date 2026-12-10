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
## openings where a host floor meets it, host mass touching it (no rail; blocked)}.
## At the walk's level the housing is a solid of the outline and a blocker.

const SLOT_HW := 1.9         ## half the slot's width (Foot.LIFT_SLOT.x / 2)
const LIFT_HW := 5.5         ## the housing's half width
const LEDGE_OUT := 3.8
const LEDGE_SIDE := 3.0
const LINE_WARM := Color("#a8693a")


func _slot(p: Dictionary) -> Vector2:
	return p.get("slot", Vector2(SLOT_HW * 2.0, 2.6))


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
	for s: float in [-1.0, 1.0]:
		k.fbox(f, minf(tc + s * (hw + 0.02), tc + s * LIFT_HW), maxf(tc + s * (hw + 0.02), tc + s * LIFT_HW), ob, of_, y0, top, shp)
	k.fbox(f, tc - hw, tc + hw, ob, of_ - sl.y - 0.02, y0, top, k.SH_SLOT)
	k.fbox(f, tc - hw, tc + hw, of_ - sl.y, of_, y0 - 1.0, y0, k.SH_SLOT)
	# the slot: the lift module's own drawing
	k.LiftMod.draw_slot(k.b, d, k.SH_SLOT, k.SLOT_DARK)
	# the cap: two steps over the slot's head
	k.fbox(f, tc - LIFT_HW - 0.8, tc + LIFT_HW + 0.8, ob, of_ + 0.6, top, top + 3.0, shp)
	k.fbox(f, tc - LIFT_HW + 1.0, tc + LIFT_HW - 1.0, ob, of_ - 0.4, top + 3.0, top + 6.0, shp)
	# the thin warm lines on the slot's edges (painted light of the shaft)
	for s: float in [-1.0, 1.0]:
		var e := tc + s * hw
		var up := Vector3(0, top - y0, 0)
		var f0: Vector3 = k.w3(f, e + s * 0.04, of_ + 0.02, y0)
		var f1: Vector3 = k.w3(f, e + s * 0.2, of_ + 0.02, y0)
		k.b.quad(f0, f1, f1 + up, f0 + up, LINE_WARM, k.n3(f))
	# a head over every stop's door
	for st in d["stops"]:
		var ys: float = st["y"]
		k.fbox(f, tc - hw - 0.6, tc + hw + 0.6, of_ - 0.3, of_ + 0.9, ys + 3.6, ys + 4.6, shp)
	# ledges in front of the slot (railed; reachable when a stop is there)
	var stop_ys: Array = d["stops"].map(func(st): return float(st["y"]))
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
		var more: Array = p.get("ledge_rects", [])
		var hsol: Array = p.get("ledge_solid", [])
		k.outline(ys, [rect] + more, p.get("ledge_open", []), [], [housing] + hsol, reach, 1.4, [], 1.4)
		if reach and not (more.is_empty() and hsol.is_empty()):
			for r in hsol:
				k.wall_w(float(r[0]), float(r[1]), float(r[2]), float(r[3]), ys)
			k.wall_w(housing[0], housing[1], housing[2], housing[3], ys, 3.0)
		k.prism(k.w3(f, tc - 0.8, of_, 0.0), k.n3(f), k.t3(f), k.cove(0.0, ys - 1.4, LEDGE_OUT - 0.3, LEDGE_OUT * 1.3), 0.0, 1.6, shp)
	# the housing blocks the walk where it stands
	if y0 <= k.WY and top >= k.WY:
		k.wall_f(f, tc - LIFT_HW, tc + LIFT_HW, ob, of_, k.WY, 6.0)
	if bool(p.get("spawn", true)):
		k.spawn_lift(d)
	return {"note": "lift %s: %d stops %s" % [d["id"], stop_ys.size(), str(stop_ys)]}
