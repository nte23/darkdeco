extends RefCounted
## PART FILE "trunk" of the foot kit (foot/foot.gd; the part interface is in its header): below the
## walk down to the ground, direction B ARCADE STREET as built (the trunk's builder replaces the tie
## band's arches and the slit pairs with giant forms: KIT_BRIEF rule 4).
## Types (part dict "kind": the alias or "trunk/<type>"; numbers in the face frame):
##   piers        {t: [..], back?, y1?, low_top?, low_front?}   the walk's piers from under the deck
##                                        to the ground: a stepped foot, lighter edge strips on the front
##                                        corners; below low_top their front stands at low_front (deeper
##                                        than the walk allows above: a stepped buttress)
##   corner_pier  {}                      (a corner's parts) the pier under a corner rect, to the ground
##   recess       {top, piers: [..], root?}  dark recesses between the piers below L1 (the arcade's shadow)
##   band         {y, piers: [..], back?, front?}  the tie band (top y) with round arches between the
##                                        piers; its front at `front` (default the walk's edge - 1.2)
##   slits        {t, y0, y1, root?}     a pair of tall lit slits in a shallow panel
##   door         {t, y, o, h?, ledge: [t0, t1, out]?, reach?}  a lit service door in a giant stepped
##                                        surround; a railed ledge (no floor collider unless reach)

const Light = preload("res://tower/light.gd")

const PIER_W := 5.0
const FOOT_H := 36.0         ## the piers' stepped foot at the ground
const BAND_H := 7.0          ## the tie band
const ARCH_MAX := 13.0       ## arches under the band: radius cap
const DOOR_LIT := Color("#eda44c")


func sources(k, f: Dictionary, p: Dictionary) -> Array:
	var r: Array = []
	match String(p["type"]):
		"slits":
			var ro: float = float(p.get("root", f["root"]))
			for s: float in [-1.0, 1.0]:
				var tc: float = float(p["t"]) + s * 1.05
				var ym := (float(p["y0"]) + float(p["y1"])) * 0.5
				r.append(Light.area(k.w3(f, tc, ro + 1.2, ym), k.n3(f), k.t3(f) * 0.45, Vector3(0, (float(p["y1"]) - float(p["y0"])) * 0.5, 0), 0.8, 3.0, Vector2(0.0, 1.0)))
		"door":
			r.append(Light.area(k.w3(f, float(p["t"]), float(p["o"]) + 0.1, float(p["y"]) + 1.6), k.n3(f), k.t3(f) * 1.2, Vector3(0, 1.6, 0), 1.15, 3.5))
	return r


func build(k, f: Dictionary, p: Dictionary):
	match String(p["type"]):
		"piers":
			for tp in p.get("t", []):
				_pier(k, f, float(tp), float(p.get("back", f["back"])), float(p.get("y1", k.WY)), p)
		"corner_pier":
			_corner_pier(k, f)
		"recess":
			_recess(k, f, p)
		"band":
			_band(k, f, p)
		"slits":
			_slits(k, f, p)
		"door":
			_door(k, f, p)
		_:
			k.note("trunk: unknown type %s" % p["type"])
	return null


func _pier(k, f: Dictionary, tp: float, back: float, ytop: float, p: Dictionary) -> void:
	k.pface = f
	var yb: float = ytop - k.DECK_T
	var gy: float = k.gy
	var o1: float = k.o1(f)
	var lt: float = float(p.get("low_top", gy))
	var lf: float = float(p.get("low_front", o1 - 0.6))
	var shp: Callable = k.SH_PIER
	var hw := PIER_W * 0.5
	var segs: Array = [[gy, yb, o1 - 0.6]]
	if lt > gy + 1.0 and lt < yb - 1.0:
		segs = [[gy, lt, lf], [lt, yb, o1 - 0.6]]
	for sg in segs:
		k.fbox(f, tp - hw, tp + hw, back, sg[2], sg[0], sg[1], shp, sg[1] < yb - 0.1, false)
	var ff: float = float(segs[0][2]) + 0.6
	k.fbox(f, tp - hw - 1.2, tp + hw + 1.2, back, ff + 0.6, gy, gy + FOOT_H, shp, true, false)
	k.fbox(f, tp - hw - 0.6, tp + hw + 0.6, back, ff, gy + FOOT_H, gy + FOOT_H + 14.0, shp, true, false)
	var she: Callable = k.SH_EDGE
	for sg in segs:
		var e0: float = maxf(float(sg[0]), gy + FOOT_H + 14.0)
		if e0 >= float(sg[1]):
			continue
		var fo: float = float(sg[2])
		for s: float in [-1.0, 1.0]:
			var e := tp + s * hw
			k.fbox(f, minf(e, e - s * 0.5), maxf(e, e - s * 0.5), fo - 0.02, fo + 0.05, e0, sg[1], she, false, false)
	k.pface = null


func _corner_pier(k, f: Dictionary) -> void:
	var r: Array = f["rect"]
	var yb: float = k.WY - k.DECK_T
	var shp: Callable = k.SH_PIER
	k.box(r[0], r[1], k.gy, yb, r[2], r[3], shp, false, false)
	k.box(float(r[0]) - 1.2, float(r[1]) + 1.2, k.gy, k.gy + FOOT_H, float(r[2]) - 1.2, float(r[3]) + 1.2, shp, true, false)


func _sorted_piers(p: Dictionary) -> Array:
	var ps: Array = (p.get("piers", []) as Array).duplicate()
	ps.sort()
	return ps


func _recess(k, f: Dictionary, p: Dictionary) -> void:
	var wt: Array = k.walk_t(f)
	var t0: float = float(p.get("t0", wt[0] if not wt.is_empty() else f["t0"]))
	var t1: float = float(p.get("t1", wt[1] if not wt.is_empty() else f["t1"]))
	var rtop: float = float(p.get("top", k.L1 - 8.0))
	var ro: float = float(p.get("root", f["root"]))
	var edges: Array = [t0]
	for tp in _sorted_piers(p):
		edges.append(float(tp) - PIER_W * 0.5)
		edges.append(float(tp) + PIER_W * 0.5)
	edges.append(t1)
	for i in range(0, edges.size() - 1, 2):
		if float(edges[i + 1]) - float(edges[i]) > 1.0:
			k.fbox(f, edges[i], edges[i + 1], ro - 0.5, ro + 0.6, k.gy + FOOT_H, rtop, k.SH_RECESS, false, false)


func _band(k, f: Dictionary, p: Dictionary) -> void:
	var wt: Array = k.walk_t(f)
	var t0: float = float(p.get("t0", wt[0] if not wt.is_empty() else f["t0"]))
	var t1: float = float(p.get("t1", wt[1] if not wt.is_empty() else f["t1"]))
	var yt: float = p["y"]
	var back: float = float(p.get("back", f["back"]))
	var bf: float = float(p.get("front", k.o1(f) - 1.2))
	k.fbox(f, t0, t1, back, bf, yt - BAND_H, yt, k.SH_WALL)
	var ps := _sorted_piers(p)
	for i in ps.size() - 1:
		var a: float = float(ps[i]) + PIER_W * 0.5
		var c: float = float(ps[i + 1]) - PIER_W * 0.5
		var rr := minf((c - a) * 0.5, ARCH_MAX)
		for s: float in [-1.0, 1.0]:
			var e := a if s > 0.0 else c
			k.prism(k.w3(f, e, 0.0, 0.0), k.t3(f) * s, k.n3(f), k.cove(0.0, yt - BAND_H, rr, rr), back, bf - 0.4, k.SH_WALL)


func _slits(k, f: Dictionary, p: Dictionary) -> void:
	var tc: float = p["t"]
	var y0: float = p["y0"]
	var y1: float = p["y1"]
	var ro: float = float(p.get("root", f["root"]))
	if k.in_keepout(f, tc - 3.6, tc + 3.6, y0 - 4.0, y1 + 4.0, "slits"):
		return
	k.fbox(f, tc - 3.6, tc + 3.6, ro - 0.5, ro + 1.2, y0 - 4.0, y1 + 6.0, k.SH_PIER)
	k.fbox(f, tc - 4.2, tc + 4.2, ro - 0.5, ro + 1.8, y1 + 6.0, y1 + 8.0, k.SH_PIER)
	for s: float in [-1.0, 1.0]:
		var a := tc + s * 1.05 - 0.45
		k.pane(f, a, a + 0.9, ro + 1.23, y0, y1, Color(k.pal["LIT"]), 0.85, 1, maxi(1, int((y1 - y0) / 6.0)))
	k.halo(f, tc, ro + 1.26, (y0 + y1) * 0.5, 2.0, (y1 - y0) * 0.5, 3.5, 0.35)


## A lit service door in a giant stepped surround (three nested steps), an optional railed ledge.
func _door(k, f: Dictionary, p: Dictionary) -> void:
	var tc: float = p["t"]
	var y: float = p["y"]
	var o: float = p["o"]
	var hh: float = float(p.get("h", 24.0))
	var shp: Callable = k.SH_PIER
	for j in 3:
		var w := 2.2 + 1.8 * float(j)
		var top := y + hh * (0.45 + 0.27 * float(j))
		var oo := o + 1.2 - 0.4 * float(j)
		for s: float in [-1.0, 1.0]:
			k.fbox(f, minf(tc + s * (w - 1.0), tc + s * w), maxf(tc + s * (w - 1.0), tc + s * w), o - 0.5, oo, y, top, shp)
		k.fbox(f, tc - w, tc + w, o - 0.5, oo, top - 1.4, top, shp)
	k.pane(f, tc - 1.2, tc + 1.2, o + 0.05, y, y + 3.3, DOOR_LIT, 1.0, 2, 1)
	k.pane(f, tc - 1.2, tc + 1.2, o + 0.05, y + 4.0, y + hh * 0.45 - 2.4, Color(k.pal["LIT"]), 0.6, 3, 2)
	k.halo(f, tc, o + 0.1, y + 3.0, 1.4, 3.0, 4.0, 0.4)
	k.bulb(k.w3(f, tc, o + 1.0, y + 4.1), 0.22)
	if p.has("ledge"):
		var lg: Array = p["ledge"]
		var out: float = lg[2]
		# two stepped corbels under it
		for tt in [float(lg[0]) + 1.5, float(lg[1]) - 1.5]:
			k.prism(k.w3(f, tt - 0.8, o, 0.0), k.n3(f), k.t3(f), k.cove(0.0, y - 1.4, out - 0.3, out * 1.2), 0.0, 1.6, shp)
		# the ledge: its own outline (rails on the free edges); nothing leads to it yet: no floor
		var rect: Array = k.plan_rect(f, lg[0], lg[1], o, o + out)
		var host: Array = k.plan_rect(f, float(lg[0]) - 1.0, float(lg[1]) + 1.0, o - 1.5, o)
		k.outline(y, [rect], [], [], [host], bool(p.get("reach", false)), 1.4, [k.plan_rect(f, lg[0], lg[1], o - 0.5, o + out)], 1.4)
