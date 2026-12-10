extends RefCounted
## openworld/rail/plan.gd: THE TRAIN NETWORK AS DATA (build step 1 of the rail plan).
##
## Source: screenshots/citypass/_data/rail/PLAN.md (version 2, repair rounds 1-2) and
## RESERVATIONS.md, including its CORRECTION of 2026-12-10 02:50: on the kept arcade and on the
## R 125 arc the plan's line is the structure's FRONT edge (cornertest/regions/train_bridge.gd:
## w 0 = front face, the deck w 0 .. 4.6 to its left heading east, the track centre at w 2.6 =
## scripts/actors/train.gd W_C); from the COURIER loop on the plan's line is the TRACK CENTRE
## (x 149.6). The joining arcs are recomputed exactly here and in openworld/rail/tools/railgeo.py
## (the same constructions; rail_map.py compares the two).
##
## Nothing in the game loads this file yet. Statics only: no node, no scene access. The derived
## geometry (tracks, stations, structure, zones) is built by static functions from the constants
## below and memoised in static vars (a cache of pure computations, never changed afterwards).
##
## World plan: x east, d north (Godot z = -d), y up. Headings in radians, 0 = east, PI/2 = north.
## Chainage c: metres along a track from its start. Every element is defined on its own (a straight
## by its two ends, an arc by centre / radius / start angle / sweep), never by chaining, so the
## joint test of rail_check.gd means something.
##
## Calls for later steps and other sessions:
##   track(name) / track_names()             the track dictionaries (see _mk_track)
##   pos(name, c) -> Vector2, heading(name, c) -> float, pos3(name, c) -> Vector3 (world, rail top)
##   nearest(name, p: Vector2) -> [c, distance]   the nearest chainage of a track to a world point
##   stations() / station(id) / stop_c(station_id, track, dir)   stations, platforms, stop points
##   h_c_of_s(s)                             high-line chainage of arcade s (the painting's frame)
##   structure(phases) / zones() / keep_outs()   what rail_check.gd tests
##   phase_on(phase, phases)                 the phases of PLAN.md section 10 as data

const OpenPlan = preload("res://openworld/plan.gd")

# ------------------------------------------------------------------ heights and trains
const Y_L2 := 80.0                 ## OpenPlan.layer_y(1) at the default tuning (checked)
const Y_L4 := 244.0                ## OpenPlan.layer_y(3)
const RAIL := 0.25                 ## rail top above the deck (scripts/actors/train.gd RAIL)
const U_DECK_Y := 80.0
const U_RAIL_Y := 80.25
const U_PLATFORM_Y := 81.1         ## station/plan.gd PLAT_H 1.1 above the deck (PLAN.md says 81.35)
const U_TUBE := [78.0, 92.0]       ## the tube's floor and roof (14 x 12 m, two tracks)
const U_HALF := 3.0                ## a U track's share of the tube: centre +- 3 m (d -112 .. -98)
const H_DECK_Y := 262.4            ## L4 + 18.4 (cornertest/regions/train_bridge.gd Y_DECK)
const H_RAIL_Y := 262.65
const H_PLATFORM_Y := 263.5
const H_SOFFIT_SPAN := 259.9       ## the arch soffit over the arcade's openings (getaway condition 1)
const H_SOFFIT := 258.0            ## the deck's underside elsewhere (the getaway model's 258)
const TRAIN_HW := 1.6              ## half width of a train body (scripts/actors/train.gd HW)
const TRAIN_H_TODAY := 5.7         ## today's streamliner: the loco cowl 5.7 m above the rail top
## The world train on the high line may rise at most this far above the rail top: deck 262.4 +
## rail 0.25 + 5.3 = 267.95, under the getaway's ceiling of 268 (conditions 2 and 7). Today's
## loco (5.7) would reach 268.35: a requirement on build step 4 (STEP1.md, open points).
const H_TRAIN_H_MAX := 5.3
const H_CEILING := 268.0
const U_SET_LEN := 66.0            ## power car, 3 coaches, power car
const H_SET_LEN := 52.0            ## power car, 1 coach, power car
const MAIL_LEN := 52.0
const PRISON_LEN := 17.0
const PLAT_GAP := 2.2              ## platform edge from a track centre (station/plan.gd PLAT_GAP)
const PLAT_W := 4.5                ## nominal platform width where the plan gives none

# ------------------------------------------------------------------ the painting's arcade
## s 0, w 0 of the arcade frame (world x, d) and its direction: computed in railgeo.py from
## scripts/builder.gd (CAM y 5.2, F 1000, U0 530, V0 440) and train_bridge.gd EDGE_A / EDGE_B,
## dropped at world (0, L4, d -137) (openworld/lots/handbuilt.gd DROP_D). rail_check.gd compares
## them with train_bridge.gd frame().
const ARC_O := Vector2(-24.391304347826086, -41.34782608695653)
const ARC_DIR := Vector2(0.8322828161218684, 0.5543512550614927)
const W_WALL := 4.6                ## deck / wall thickness: front face w 0, back face w 4.6
const W_C := 2.6                   ## the track centre behind the front face
const LIP := 0.06                  ## the cornice lip proud of both faces
const PIER_S0 := -279.55           ## pier k (0..19; label k - 9) spans PIER_S0 + k * PIER_STEP + [0, PIER_W]
const PIER_STEP := 30.529
const PIER_W := 6.776
const S_WEST := -93.0              ## the kept arcade: cut at pier -3's centre ..
const S_EAST := 59.7               ## .. and at pier 2's centre
const PAINTED := [-1.0, 47.0]      ## the painted stretch (arcade s), untouched
const PAINT_VIEW := [-4.0, 48.0]   ## a train is in the painting while its body overlaps this (scripts/actors/train.gd)

# ------------------------------------------------------------------ high line (H)
const H_BUF := Vector2(-235.0, -113.0)   ## VESPER high buffers; the road on d -113
const H_FACE_X := -168.3           ## the joining arc begins 0.7 m outside the hotel's base block face (x -169)
const H_X := 149.6                 ## the E|F canyon axis = the track centre north of the R 55 arc
const R_FRONT_A2 := 125.0          ## PLAN.md's R 125: the FRONT face's radius
const LOOP_OFF := 4.0              ## COURIER loop: the two roads 4 m either side of the axis ..
const LOOP_R := 60.0               ## .. with reverse curves of R 60
const LOOP_D3 := 196.4             ## the loop's north switch (in the F2|F3 row canyon)
const D4_OFF := 4.5                ## the D4 passing loop: its road 4.5 m to the LEFT (north-west) ..
const D4_TURNOUT_R := 60.0         ## .. with reverse curves of R 60 relative to the main line ..
const D4_LEN := 120.2              ## .. over 120.2 m of main-line chainage, ending at arcade s -10
const D4_S_END := -10.0
## The structure of the single track: today's arcade section everywhere (front face 2.6 m right of
## the track heading east / north, back face 2.0 m left of it).
const STRUCT_RIGHT := 2.6
const STRUCT_LEFT := 2.0
## The high line's north terminus: ONE swappable entry (owner question 1; THE GARDENS session may
## put its own terminus here; RESERVATIONS.md lists their candidate sites A..E).
const NORTH_TERMINI := {
	"NORTH_HILL": {"name": "NORTH HILL", "buffers_d": 458.0, "platform_d": [400.0, 458.0],
		"status": "PLAN.md phase 2: a gate terminus at the canyon's north mouth"},
	"GARDENS_A": {"name": "GARDENS (name open)", "buffers_d": 558.0, "platform_d": [497.0, 557.0],
		"status": "candidate: THE GARDENS site A (150, 795), its foot at about d 495; not agreed, needs a retime"},
}
const NORTH_TERMINUS := "NORTH_HILL"

# ------------------------------------------------------------------ low line (U)
const U_N_D := -101.0              ## the city: north track (eastbound, left-hand running)
const U_S_D := -109.0              ## south track (westbound)
const YARD_N_D := -2.0             ## the yard viaduct's tracks (mailyard/regions/tubes.gd TRACK_N / TRACK_V,
const YARD_S_D := -8.0             ## yard d -112 / -118, world d = yard d + 110: handbuilt.gd YARD_AT)
const HARB_S_D := -26.0            ## the rail head's south track (TRACK_S -136)
const X_HARB0 := -3545.0           ## the rail head's buffers (yard x 125)
const X_THROAT0 := -3240.0         ## the south track swings north between yard x 430 ..
const X_THROAT1 := -3170.0         ## .. and 500 (tubes.gd)
const X_S0 := -585.0               ## the S-curve from the yard viaduct's end ..
const X_S1 := -375.0               ## .. to the city's straight (PLAN.md arcs 1 and 2)
const X_CEN_BUF := 868.0           ## CENTRAL's buffers
const XO_R := 60.0                 ## single crossovers: reverse curves of R 60 (43.1 m for 8 m)
const SC_R := 150.0                ## scissors: R 150 (68.8 m)
const SIDING_SW_X := -335.0        ## the spare's siding in B4 off the south track ..
const SIDING_R := 60.0             ## .. R 60 through 30 deg, then 72 m straight to the buffers
const SIDING_STRAIGHT := 72.0

# ------------------------------------------------------------------ phases (PLAN.md section 10)
## What is built first and what comes later. Later steps switch pieces on by name.
const PHASES := {
	"U_CORE": "low line VESPER - STATION WEST - CENTRAL (build steps 5 and 8, the first service)",
	"H_CORE": "high line VESPER high - COURIER (build step 7)",
	"U_WEST": "low line west of VESPER: the S-curve, the yard viaduct, HARBOUR, the spare's siding (step 8, later)",
	"H_NORTH": "high line north of the COURIER loop: ESTREL and the north terminus (step 9, later)",
	"PLATFORM_CHANGE": "the E4 crossover and the G4 scissors (step 10's platform changes, later)",
	"GARDENS_SPUR": "THE GARDENS south spur from x 615 (optional, later)",
}
const BUILT_FIRST := ["U_CORE", "H_CORE"]
## The phases whose trains run in PLAN.md section 5's default night (the workers' trains and the
## MAIL need U_WEST).
const SERVICE_PHASES := ["U_CORE", "H_CORE", "U_WEST"]


static func phase_on(phase: String, phases: Array) -> bool:
	return phases.has(phase)


# ==================================================================== arcade frame helpers

static func arc_n() -> Vector2:
	return Vector2(-ARC_DIR.y, ARC_DIR.x)


## World (x, d) of arcade (s, w); w > 0 = away from scene 1's camera (north-west).
static func W(s: float, w: float = 0.0) -> Vector2:
	return ARC_O + ARC_DIR * s + arc_n() * w


## (s, w) of a world point in the arcade frame.
static func arc_sw(p: Vector2) -> Vector2:
	var r := p - ARC_O
	return Vector2(r.dot(ARC_DIR), r.dot(arc_n()))


static func theta() -> float:
	return atan2(ARC_DIR.y, ARC_DIR.x)


## Today's pier with label k (-9 .. 10; pier 0 = the plain pier scene 1 shows): [s0, s1].
static func pier_s(label: int) -> Vector2:
	var k := label + 9
	return Vector2(PIER_S0 + k * PIER_STEP, PIER_S0 + k * PIER_STEP + PIER_W)


# ==================================================================== elements

static func _straight(p0: Vector2, p1: Vector2) -> Dictionary:
	return {"k": "S", "p0": p0, "p1": p1, "len": p0.distance_to(p1), "h": atan2(p1.y - p0.y, p1.x - p0.x)}


## centre c, radius r, start angle a0 (from the centre to the start point), sweep (+ = left turn)
static func _arc(c: Vector2, r: float, a0: float, sweep: float) -> Dictionary:
	return {"k": "A", "c": c, "r": r, "a0": a0, "sw": sweep, "len": absf(sweep) * r}


## [position, heading] at s along one element
static func el_at(e: Dictionary, s: float) -> Array:
	if e["k"] == "S":
		var h: float = e["h"]
		return [e["p0"] + Vector2(cos(h), sin(h)) * s, h]
	var sg := 1.0 if float(e["sw"]) > 0.0 else -1.0
	var a: float = float(e["a0"]) + sg * s / float(e["r"])
	return [e["c"] + Vector2(cos(a), sin(a)) * float(e["r"]), a + sg * PI * 0.5]


static func el_radius(e: Dictionary) -> float:
	return INF if e["k"] == "S" else float(e["r"])


## Two arcs of radius r from p0 (heading h0) to the parallel line `off` to the left (< 0: right).
## Returns [arc1, arc2, end point, length along the heading].
static func reverse_curve(p0: Vector2, h0: float, off: float, r: float) -> Array:
	var sg := 1.0 if off > 0.0 else -1.0
	var phi := acos(1.0 - absf(off) / (2.0 * r))
	var nl := Vector2(-sin(h0), cos(h0))
	var c1 := p0 + nl * sg * r
	var a1 := _arc(c1, r, atan2(p0.y - c1.y, p0.x - c1.x), sg * phi)
	var m: Array = el_at(a1, a1["len"])
	var pm: Vector2 = m[0]
	var hm: float = m[1]
	var c2 := pm - Vector2(-sin(hm), cos(hm)) * sg * r
	var a2 := _arc(c2, r, atan2(pm.y - c2.y, pm.x - c2.x), -sg * phi)
	return [a1, a2, el_at(a2, a2["len"])[0], 2.0 * r * sin(phi)]


## The symmetric reverse curve between two points on parallel lines of heading h0: [arc1, arc2, r].
static func reverse_between(p0: Vector2, p1: Vector2, h0: float) -> Array:
	var t := Vector2(cos(h0), sin(h0))
	var nl := Vector2(-t.y, t.x)
	var along := (p1 - p0).dot(t)
	var off := (p1 - p0).dot(nl)
	var r := (pow(along * 0.5, 2.0) + pow(off * 0.5, 2.0)) / absf(off)
	var rc := reverse_curve(p0, h0, off, r)
	return [rc[0], rc[1], r]


# ==================================================================== derived high-line numbers

## The joining arc at VESPER: from (H_FACE_X, -113) heading east onto the arcade's TRACK centre
## line (w 2.6), centre straight north of its start: [radius, centre, tangent s on the arcade].
static func h_join_west() -> Array:
	var n := arc_n()
	var k := (H_FACE_X - ARC_O.x) * n.x + (H_BUF.y - ARC_O.y) * n.y
	var r := (W_C - k) / (n.y - 1.0)
	var c := Vector2(H_FACE_X, H_BUF.y + r)
	return [r, c, (c - ARC_O).dot(ARC_DIR)]


## The R 125 arc (front face) at pier 2 and the track centre on it: [front centre, track radius].
static func h_r125() -> Array:
	var pe := W(S_EAST)
	return [pe - arc_n() * R_FRONT_A2, R_FRONT_A2 + W_C]


## The joining arc onto x 149.6: [radius, centre]; its end is the COURIER loop's south switch.
static func h_join_east() -> Array:
	var a2 := h_r125()
	var c2: Vector2 = a2[0]
	var r3 := H_X - c2.x
	return [r3, Vector2(c2.x, c2.y + float(a2[1]) + r3)]


static func d_switch() -> float:
	return (h_join_east()[1] as Vector2).y


## The first pier east of pier 2: its front face on the R 125 front arc, today's pier width and
## pitch, moved so that its most westerly point is not west of today's pier 3 (condition 1):
## [front-arc length from pier 2 of its west face, of its east face].
static func h_pier3_arc() -> Vector2:
	var a := R_FRONT_A2 * asin((pier_s(3).x - S_EAST) / R_FRONT_A2)
	return Vector2(a, a + PIER_W)


## The getaway's span: arcade s 60 .. 90 (old-line s east of pier 2, RESERVATIONS.md condition 3)
## as high-line chainage on the track centre (the R 125 arc: front-arc length scaled to radius 127.6).
static func getaway_span_c() -> Vector2:
	var c2 := h_c_of_s(S_EAST)
	var k := (R_FRONT_A2 + W_C) / R_FRONT_A2
	var a0 := R_FRONT_A2 * asin((60.0 - S_EAST) / R_FRONT_A2)
	var a1 := R_FRONT_A2 * asin((90.0 - S_EAST) / R_FRONT_A2)
	return Vector2(c2 + a0 * k, c2 + a1 * k)


## Point at front-arc length a from pier 2 on the R 125 arc, w outward (to the left heading east).
static func front_arc_point(a: float, w: float = 0.0) -> Vector2:
	var c2: Vector2 = h_r125()[0]
	var ang := PI * 0.5 + theta() - a / R_FRONT_A2
	return c2 + Vector2(cos(ang), sin(ang)) * (R_FRONT_A2 + w)


# ==================================================================== tracks

static var _tracks: Dictionary = {}


static func _mk_track(name: String, line: String, kind: String, phase: String, els: Array, y: float) -> Dictionary:
	var c0 := PackedFloat64Array()
	var acc := 0.0
	for e in els:
		c0.append(acc)
		acc += float(e["len"])
	return {"name": name, "line": line, "kind": kind, "phase": phase, "els": els, "c0": c0,
		"c_min": 0.0, "c_max": acc, "len": acc, "y": y, "derived": false, "fouls": []}


## Every track by name. Keys of a track: name, line ("H" / "U"), kind (main, loop, crossover,
## scissors, siding, dock, spur), phase (PHASES), els (elements), c0 (chainage of each element's
## start), c_min / c_max (its chainage domain), y (rail top), derived (a lateral offset of a base
## track: base, off_fn), fouls ([[c0, c1 on this track, other track, its c0, c1], ...]: a train on
## the first range also blocks the second; the interlocking of rail_check.gd and timetable.gd).
static func tracks() -> Dictionary:
	if not _tracks.is_empty():
		return _tracks
	var t := {}
	var th := theta()
	# ---- H main: VESPER buffers .. the arcade .. R 125 .. R 55 .. through the COURIER WEST road .. north
	var jw := h_join_west()
	var r125 := h_r125()
	var je := h_join_east()
	var c2: Vector2 = r125[0]
	var c3: Vector2 = je[1]
	var ds: float = c3.y
	var wa := reverse_curve(Vector2(H_X, ds), PI * 0.5, LOOP_OFF, LOOP_R)
	var loop_s: float = wa[3]
	var d1 := ds + loop_s
	var d2 := LOOP_D3 - loop_s
	var wc := reverse_curve(Vector2(H_X - LOOP_OFF, d2), PI * 0.5, -LOOP_OFF, LOOP_R)
	var nt: Dictionary = NORTH_TERMINI[NORTH_TERMINUS]
	var h_els := [
		_straight(H_BUF, Vector2(H_FACE_X, H_BUF.y)),
		_arc(jw[1], jw[0], -PI * 0.5, th),
		_straight(W(jw[2], W_C), W(S_EAST, W_C)),
		_arc(c2, r125[1], PI * 0.5 + th, -th),
		_arc(c3, je[0], -PI * 0.5, PI * 0.5),
		wa[0], wa[1],
		_straight(Vector2(H_X - LOOP_OFF, d1), Vector2(H_X - LOOP_OFF, d2)),
		wc[0], wc[1],
		_straight(Vector2(H_X, LOOP_D3), Vector2(H_X, float(nt["buffers_d"]))),
	]
	var h := _mk_track("H", "H", "main", "H_CORE", h_els, H_RAIL_Y)    # north of c0[10]: H_NORTH (phase_at)
	t["H"] = h
	var c_sw: float = h["c0"][5]
	var c_ln: float = h["c0"][10]
	# ---- H: the COURIER loop's east road
	var ea := reverse_curve(Vector2(H_X, ds), PI * 0.5, -LOOP_OFF, LOOP_R)
	var ec := reverse_curve(Vector2(H_X + LOOP_OFF, d2), PI * 0.5, LOOP_OFF, LOOP_R)
	var e := _mk_track("H_COURIER_E", "H", "loop", "H_CORE", [ea[0], ea[1],
		_straight(Vector2(H_X + LOOP_OFF, d1), Vector2(H_X + LOOP_OFF, d2)), ec[0], ec[1]], H_RAIL_Y)
	var el: float = e["len"]
	var fc := courier_foul_len()
	e["fouls"] = [[0.0, fc, "H", c_sw, c_sw + fc], [el - fc, el, "H", c_ln - fc, c_ln]]
	t["H_COURIER_E"] = e
	# ---- H: the D4 passing loop's road (derived: the main line offset to the left)
	var d4c1 := h_c_of_s_raw(jw, h, D4_S_END)
	var d4c0 := d4c1 - D4_LEN
	var to := d4_turnout_len()
	t["H_D4_LOOP"] = {"name": "H_D4_LOOP", "line": "H", "kind": "loop", "phase": "H_CORE", "els": [], "c0": PackedFloat64Array(),
		"c_min": d4c0, "c_max": d4c1, "len": D4_LEN, "y": H_RAIL_Y, "derived": true, "base": "H",
		"fouls": [[d4c0, d4c0 + d4_foul_len(), "H", d4c0, d4c0 + d4_foul_len()], [d4c1 - d4_foul_len(), d4c1, "H", d4c1 - d4_foul_len(), d4c1]]}
	# ---- U north track: HARBOUR .. yard viaduct .. S-curve .. the city .. CENTRAL's north road
	var rn := reverse_between(Vector2(X_S0, YARD_N_D), Vector2(X_S1, U_N_D), 0.0)
	t["U_N"] = _mk_track("U_N", "U", "main", "U_CORE", [_straight(Vector2(X_HARB0, YARD_N_D), Vector2(X_S0, YARD_N_D)),
		rn[0], rn[1], _straight(Vector2(X_S1, U_N_D), Vector2(X_CEN_BUF, U_N_D))], U_RAIL_Y)
	# ---- U south track: the rail head's south road, the yard's throat, the viaduct, S-curve, city
	var ry := reverse_between(Vector2(X_THROAT0, HARB_S_D), Vector2(X_THROAT1, YARD_S_D), 0.0)
	var rs := reverse_between(Vector2(X_S0, YARD_S_D), Vector2(X_S1, U_S_D), 0.0)
	t["U_S"] = _mk_track("U_S", "U", "main", "U_CORE", [_straight(Vector2(X_HARB0, HARB_S_D), Vector2(X_THROAT0, HARB_S_D)),
		ry[0], ry[1], _straight(Vector2(X_THROAT1, YARD_S_D), Vector2(X_S0, YARD_S_D)), rs[0], rs[1],
		_straight(Vector2(X_S1, U_S_D), Vector2(X_CEN_BUF, U_S_D))], U_RAIL_Y)
	# ---- U crossovers and scissors (each diagonal is its own track, defined west -> east)
	_xo(t, "U_XO_HARBOUR", "crossover", "U_WEST", -3150.0, YARD_S_D, YARD_N_D, XO_R)    # proposed (Mail Yard session)
	_xo(t, "U_XO_WEST", "crossover", "U_WEST", -330.0, U_S_D, U_N_D, XO_R)
	_scissors(t, "U_SC_VESPER", "U_CORE", -95.0)
	_xo(t, "U_XO_E4", "crossover", "PLATFORM_CHANGE", 88.0, U_S_D, U_N_D, XO_R)
	_scissors(t, "U_SC_G4", "PLATFORM_CHANGE", 370.0)
	_scissors(t, "U_SC_CENTRAL", "U_CORE", 695.0)
	# ---- CENTRAL's dock road: off the north track at x 740 (east of the scissors), 11.4 m north
	var dk := reverse_curve(Vector2(740.0, U_N_D), 0.0, 11.4, XO_R)
	var dock := _mk_track("U_DOCK", "U", "dock", "U_CORE", [dk[0], dk[1], _straight(dk[2], Vector2(X_CEN_BUF, (dk[2] as Vector2).y))], U_RAIL_Y)
	dock["fouls"] = [[0.0, dk[3] * 0.6, "U_N", _ux("U_N", t, 740.0), _ux("U_N", t, 740.0 + dk[3] * 0.6)]]
	t["U_DOCK"] = dock
	# ---- the spare's siding in B4: off the south track at x -335 heading WEST, R 60 left through
	# 30 deg (to (-365, -117)), 72 m straight on to the buffers. Chainage from the switch.
	var sc := Vector2(SIDING_SW_X, U_S_D - SIDING_R)
	var sa := _arc(sc, SIDING_R, PI * 0.5, deg_to_rad(30.0))
	var se: Array = el_at(sa, sa["len"])
	var sb: Vector2 = se[0] + Vector2(cos(se[1]), sin(se[1])) * SIDING_STRAIGHT
	var sid := _mk_track("U_SIDING_B4", "U", "siding", "U_WEST", [sa, _straight(se[0], sb)], U_RAIL_Y)
	sid["fouls"] = [[0.0, 23.4, "U_S", _ux("U_S", t, SIDING_SW_X - 23.0), _ux("U_S", t, SIDING_SW_X)]]
	t["U_SIDING_B4"] = sid
	# ---- THE GARDENS south spur (optional): off the south track at x 615, R 135 to heading south
	var gs := _arc(Vector2(615.0, U_S_D - 135.0), 135.0, PI * 0.5, -PI * 0.5)
	t["U_GARDENS_SPUR"] = _mk_track("U_GARDENS_SPUR", "U", "spur", "GARDENS_SPUR", [gs,
		_straight(Vector2(750.0, U_S_D - 135.0), Vector2(750.0, -480.0))], U_RAIL_Y)
	_tracks = t
	return t


static func _ux(name: String, t: Dictionary, x: float) -> float:
	var tr: Dictionary = t[name]
	var last: int = (tr["els"] as Array).size() - 1
	var e: Dictionary = tr["els"][last]
	return float(tr["c0"][last]) + (x - (e["p0"] as Vector2).x)


## One crossover from (x0, d_from) heading east to the parallel track d_to.
static func _xo(t: Dictionary, name: String, kind: String, phase: String, x0: float, d_from: float, d_to: float, r: float) -> void:
	var rc := reverse_curve(Vector2(x0, d_from), 0.0, d_to - d_from, r)
	var tr := _mk_track(name, "U", kind, phase, [rc[0], rc[1]], U_RAIL_Y)
	var x1: float = (rc[2] as Vector2).x
	var a := _track_by_d(d_from)
	var b := _track_by_d(d_to)
	tr["fouls"] = [[0.0, tr["len"], a, _ux_any(t, a, x0), _ux_any(t, a, x1)], [0.0, tr["len"], b, _ux_any(t, b, x0), _ux_any(t, b, x1)]]
	tr["x_range"] = Vector2(x0, x1)
	t[name] = tr


static func _track_by_d(d: float) -> String:
	if d == U_N_D or d == YARD_N_D:
		return "U_N"
	return "U_S"


## chainage of the U track at world x on its straight parts (the yard viaduct or the city)
static func _ux_any(t: Dictionary, name: String, x: float) -> float:
	var tr: Dictionary = t[name]
	var els: Array = tr["els"]
	for i in els.size():
		var e: Dictionary = els[i]
		if e["k"] == "S" and x >= (e["p0"] as Vector2).x - 1e-6 and x <= (e["p1"] as Vector2).x + 1e-6:
			return float(tr["c0"][i]) + (x - (e["p0"] as Vector2).x)
	return NAN


## A scissors centred at xc: diagonal A from the south track (west end) to the north track (east
## end), diagonal B from the north track (west end) to the south track (east end).
static func _scissors(t: Dictionary, name: String, phase: String, xc: float) -> void:
	var phi := acos(1.0 - absf(U_N_D - U_S_D) / (2.0 * SC_R))
	var half := SC_R * sin(phi)
	_xo(t, name + "_A", "scissors", phase, xc - half, U_S_D, U_N_D, SC_R)
	_xo(t, name + "_B", "scissors", phase, xc - half, U_N_D, U_S_D, SC_R)
	# the two diagonals foul each other (they cross in the middle)
	var la: float = t[name + "_A"]["len"]
	(t[name + "_A"]["fouls"] as Array).append([0.0, la, name + "_B", 0.0, la])
	(t[name + "_B"]["fouls"] as Array).append([0.0, la, name + "_A", 0.0, la])


static func track(name: String) -> Dictionary:
	return tracks()[name]


static func track_names() -> Array:
	return tracks().keys()


## The D4 loop: length of one turnout (a reverse curve of R 60 for the 4.5 m offset) = 32.5 m.
static func d4_turnout_len() -> float:
	return 2.0 * sqrt(D4_TURNOUT_R * D4_TURNOUT_R - pow(D4_TURNOUT_R - D4_OFF * 0.5, 2.0))


## Fouling: two trains side by side are clear of each other where their track centres are at least
## FOUL_SEP apart (2 x TRAIN_HW + 0.4 m). A turnout's fouling length is where it is closer than that.
const FOUL_SEP := 2.0 * TRAIN_HW + 0.4


## The D4 loop: from each loop end to its fouling point (the second arc of the R 60 reverse curve
## brings the road from FOUL_SEP to D4_OFF; in main-line chainage like the road itself): 22.22 m of
## its 32.55 m turnouts.
static func d4_foul_len() -> float:
	var r := D4_TURNOUT_R
	return d4_turnout_len() - sqrt(r * r - pow(r - (D4_OFF - FOUL_SEP), 2.0))


## The COURIER loop: from the switch to the fouling point (the first arc of the R LOOP_R S-curve
## reaches FOUL_SEP): 20.89 m.
static func courier_foul_len() -> float:
	return LOOP_R * acos(1.0 - FOUL_SEP / LOOP_R)


## Lateral offset of the D4 loop road from the main line at main-line chainage c.
static func d4_off(c: float) -> float:
	var tr: Dictionary = track("H_D4_LOOP")
	return minf(_rc_off(c - float(tr["c_min"])), _rc_off(float(tr["c_max"]) - c))


## dw/dc of the D4 loop road's offset (analytic)
static func d4_slope(c: float) -> float:
	var tr: Dictionary = track("H_D4_LOOP")
	var xa := c - float(tr["c_min"])
	var xb := float(tr["c_max"]) - c
	if _rc_off(xa) <= _rc_off(xb):
		return _rc_slope(xa)
	return -_rc_slope(xb)


static func _rc_slope(x: float) -> float:
	var to := d4_turnout_len()
	var r := D4_TURNOUT_R
	if x <= 0.0 or x >= to:
		return 0.0
	var u := x if x <= to * 0.5 else to - x
	return u / sqrt(r * r - u * u)


static func _rc_off(x: float) -> float:
	var to := d4_turnout_len()
	var r := D4_TURNOUT_R
	x = clampf(x, 0.0, to)
	if x <= to * 0.5:
		return r - sqrt(r * r - x * x)
	return D4_OFF - (r - sqrt(r * r - (to - x) * (to - x)))


static func h_c_of_s_raw(jw: Array, h: Dictionary, s: float) -> float:
	return float(h["c0"][2]) + (s - float(jw[2]))


## High-line chainage of arcade s (s >= the west tangent point, s <= 59.7: the straight).
static func h_c_of_s(s: float) -> float:
	return h_c_of_s_raw(h_join_west(), track("H"), s)


## [position, heading] of a track at chainage c (clamped to its domain).
static func pose(name: String, c: float) -> Array:
	var tr: Dictionary = track(name)
	c = clampf(c, float(tr["c_min"]), float(tr["c_max"]))
	if tr["derived"]:
		var o := d4_off(c)
		var b := pose(String(tr["base"]), c)
		var h: float = b[1]
		var p: Vector2 = b[0] + Vector2(-sin(h), cos(h)) * o
		# heading of the offset curve: P = B + N w, dP/dc = T (1 - k w) + N w' (k: the base's curvature)
		var k := wrapf(float(pose(String(tr["base"]), c + 0.05)[1]) - float(pose(String(tr["base"]), c - 0.05)[1]), -PI, PI) / 0.1
		return [p, h + atan2(d4_slope(c), 1.0 - k * o)]
	var els: Array = tr["els"]
	var c0: PackedFloat64Array = tr["c0"]
	for i in els.size():
		if c <= c0[i] + float(els[i]["len"]) + 1e-9 or i == els.size() - 1:
			return el_at(els[i], c - c0[i])
	return el_at(els[els.size() - 1], els[els.size() - 1]["len"])


static func pos(name: String, c: float) -> Vector2:
	return pose(name, c)[0]


static func heading(name: String, c: float) -> float:
	return pose(name, c)[1]


## World position (Godot: x, rail top y, z = -d).
static func pos3(name: String, c: float) -> Vector3:
	var p := pos(name, c)
	return Vector3(p.x, float(track(name)["y"]), -p.y)


## The nearest chainage of a track to a world point: [c, distance]. Exact per element (projection
## onto straights, the angle on arcs), sampled for the derived D4 loop road.
static func nearest(name: String, p: Vector2) -> Array:
	var tr: Dictionary = track(name)
	if tr["derived"]:
		var best := [float(tr["c_min"]), INF]
		var n := int((float(tr["c_max"]) - float(tr["c_min"])) / 0.25)
		for i in n + 1:
			var c: float = float(tr["c_min"]) + (float(tr["c_max"]) - float(tr["c_min"])) * i / n
			var dd := pos(name, c).distance_to(p)
			if dd < float(best[1]):
				best = [c, dd]
		return best
	var bc := 0.0
	var bd := INF
	var els: Array = tr["els"]
	for i in els.size():
		var e: Dictionary = els[i]
		var s := 0.0
		if e["k"] == "S":
			var dv: Vector2 = (e["p1"] as Vector2) - (e["p0"] as Vector2)
			s = clampf((p - (e["p0"] as Vector2)).dot(dv.normalized()), 0.0, float(e["len"]))
		else:
			var ang := atan2(p.y - (e["c"] as Vector2).y, p.x - (e["c"] as Vector2).x)
			var sw: float = e["sw"]
			var rel := wrapf((ang - float(e["a0"])) * signf(sw), -PI, PI)
			s = clampf(rel * float(e["r"]), 0.0, float(e["len"]))
			# the far end may be nearer than a clamped start
			for cand in [0.0, float(e["len"])]:
				var q: Vector2 = el_at(e, cand)[0]
				if q.distance_to(p) < (el_at(e, s)[0] as Vector2).distance_to(p):
					s = cand
		var dd := (el_at(e, s)[0] as Vector2).distance_to(p)
		if dd < bd:
			bd = dd
			bc = float(tr["c0"][i]) + s
	return [bc, bd]


## Chainage of a U track at world x (its straight parts only; NAN elsewhere).
static func u_c_at_x(name: String, x: float) -> float:
	return _ux_any(tracks(), name, x)


## The phase a point of a track belongs to.
static func phase_at(name: String, c: float) -> String:
	var tr: Dictionary = track(name)
	if name == "H" and c >= float(tr["c0"][10]):
		return "H_NORTH"
	if name == "U_N" or name == "U_S":
		if pos(name, c).x < -435.0:          # west of lot B4: the S-curve, the viaduct, HARBOUR
			return "U_WEST"
	return String(tr["phase"])


# ==================================================================== stations

static var _stations: Array = []


## Platform: id, station, track (the one its edge serves), x0 / x1 / d0 / d1 (plan rect), y (top),
## side (world side of the track it lies on: "north" / "south" / "east" / "west"), edge (the
## edge's coordinate: a d for east-west tracks, an x for north-south ones), phase.
## Station: id, name, line, at (Vector3 x, y, d), platforms (ids), stops: {"<track>:<dir>": nose
## chainage}, where dir = +1 (increasing chainage) / -1, dwell (game minutes, PLAN.md section 5).
static func stations() -> Array:
	if not _stations.is_empty():
		return _stations
	var cour0 := d_switch() + 30.72 + 1.0     # the platforms start 1 m past the S-curve's end (d 102)
	var out: Array = []
	var plats := {
		"HARBOUR_N": {"track": "U_N", "x0": -3545.0, "x1": -3250.0, "d0": 0.0, "d1": 20.0, "y": 82.0, "side": "north", "edge": 0.0, "phase": "U_WEST", "note": "the Mail Yard's (PLATFORM_H 2.0 above the bed; edge 2.0 m from the track)"},
		"HARBOUR_S": {"track": "U_S", "x0": -3545.0, "x1": -3250.0, "d0": -50.0, "d1": -28.0, "y": 82.0, "side": "south", "edge": -28.0, "phase": "U_WEST", "note": "the Mail Yard's (edge 2.0 m from the track)"},
		"VESPER_N": {"track": "U_N", "x0": -261.0, "x1": -189.0, "d0": -98.8, "d1": -94.3, "y": U_PLATFORM_Y, "side": "north", "edge": -98.8, "phase": "U_CORE"},
		"VESPER_S": {"track": "U_S", "x0": -261.0, "x1": -189.0, "d0": -115.7, "d1": -111.2, "y": U_PLATFORM_Y, "side": "south", "edge": -111.2, "phase": "U_CORE"},
		"WEST_2": {"track": "U_N", "x0": 189.0, "x1": 261.0, "d0": -98.8, "d1": -94.3, "y": U_PLATFORM_Y, "side": "north", "edge": -98.8, "phase": "U_CORE", "note": "platform 2, the colonnade side; the walk-in's edge rail at d -98.65"},
		"WEST_1": {"track": "U_S", "x0": 189.0, "x1": 261.0, "d0": -115.7, "d1": -111.2, "y": U_PLATFORM_Y, "side": "south", "edge": -111.2, "phase": "U_CORE", "note": "platform 1, the glass-wall side"},
		"CENTRAL_N": {"track": "U_N", "x0": 790.0, "x1": 862.0, "d0": -98.8, "d1": -91.8, "y": U_PLATFORM_Y, "side": "north", "edge": -98.8, "phase": "U_CORE", "note": "island between the north road and the dock road"},
		"CENTRAL_DOCK": {"track": "U_DOCK", "x0": 790.0, "x1": 862.0, "d0": -98.8, "d1": -91.8, "y": U_PLATFORM_Y, "side": "south", "edge": -91.8, "phase": "U_CORE", "note": "the same island, its dock face"},
		"CENTRAL_S": {"track": "U_S", "x0": 790.0, "x1": 862.0, "d0": -115.7, "d1": -111.2, "y": U_PLATFORM_Y, "side": "south", "edge": -111.2, "phase": "U_CORE"},
		"VESPER_HIGH": {"track": "H", "x0": -231.0, "x1": -171.0, "d0": -110.8, "d1": -106.0, "y": H_PLATFORM_Y, "side": "north", "edge": -110.8, "phase": "H_CORE"},
		"COURIER_W": {"track": "H", "x0": 139.4, "x1": 143.4, "d0": cour0, "d1": cour0 + 60.0, "y": H_PLATFORM_Y, "side": "west", "edge": 143.4, "phase": "H_CORE", "note": "the stair from THE PLAZA lands on it"},
		"COURIER_E": {"track": "H_COURIER_E", "x0": 155.8, "x1": 159.8, "d0": cour0, "d1": cour0 + 60.0, "y": H_PLATFORM_Y, "side": "east", "edge": 155.8, "phase": "H_CORE"},
		"ESTREL": {"track": "H", "x0": 151.8, "x1": 155.8, "d0": 250.0, "d1": 310.0, "y": H_PLATFORM_Y, "side": "east", "edge": 151.8, "phase": "H_NORTH"},
	}
	var nt: Dictionary = NORTH_TERMINI[NORTH_TERMINUS]
	plats["NORTH_TERMINUS"] = {"track": "H", "x0": 151.8, "x1": 155.8, "d0": float(nt["platform_d"][0]), "d1": float(nt["platform_d"][1]),
		"y": H_PLATFORM_Y, "side": "east", "edge": 151.8, "phase": "H_NORTH", "note": String(nt["name"])}
	for k in plats:
		plats[k]["id"] = k
	var hc_cour_n: float = nearest("H", Vector2(H_X - LOOP_OFF, cour0 + 58.0))[0]
	var hc_cour_s: float = float(hc_cour_n) - H_SET_LEN
	var hc_vw: float = nearest("H", Vector2(-229.0, H_BUF.y))[0]
	var hc_cour_e: float = nearest("H_COURIER_E", Vector2(H_X + LOOP_OFF, cour0 + 58.0))[0]
	out.append({"id": "HARBOUR", "name": "HARBOUR", "line": "U", "at": Vector3(-3397.0, 82.0, -14.0), "platforms": [plats["HARBOUR_S"], plats["HARBOUR_N"]],
		"stops": {"U_S:-1": u_c_at_x("U_S", -3542.0), "U_S:-1:behind": u_c_at_x("U_S", -3465.0), "U_S:1": u_c_at_x("U_S", -3542.0 + MAIL_LEN)},
		"dwell": 0.0, "phase": "U_WEST", "turn": true})
	out.append({"id": "VESPER", "name": "VESPER", "line": "U", "at": Vector3(-225.0, U_PLATFORM_Y, -105.0), "platforms": [plats["VESPER_N"], plats["VESPER_S"]],
		"stops": {"U_S:-1": u_c_at_x("U_S", -258.0), "U_S:1": u_c_at_x("U_S", -192.0), "U_N:1": u_c_at_x("U_N", -192.0), "U_N:-1": u_c_at_x("U_N", -258.0)},
		"dwell": 2.0, "phase": "U_CORE", "turn": true})
	out.append({"id": "WEST", "name": "STATION WEST", "line": "U", "at": Vector3(225.0, U_PLATFORM_Y, -105.0), "platforms": [plats["WEST_2"], plats["WEST_1"]],
		"stops": {"U_N:1": u_c_at_x("U_N", 258.0), "U_S:-1": u_c_at_x("U_S", 192.0), "U_N:-1": u_c_at_x("U_N", 192.0), "U_S:1": u_c_at_x("U_S", 258.0)},
		"dwell": 3.0, "phase": "U_CORE", "turn": false})
	out.append({"id": "CENTRAL", "name": "CENTRAL", "line": "U", "at": Vector3(826.0, U_PLATFORM_Y, -105.0), "platforms": [plats["CENTRAL_N"], plats["CENTRAL_DOCK"], plats["CENTRAL_S"]],
		"stops": {"U_N:1": u_c_at_x("U_N", 861.0), "U_N:-1": u_c_at_x("U_N", 861.0 - U_SET_LEN),
			"U_DOCK:1": float(track("U_DOCK")["len"]) - (868.0 - 849.5), "U_DOCK:prison": float(track("U_DOCK")["len"]) - 1.0},
		"dwell": 4.0, "phase": "U_CORE", "turn": true})
	out.append({"id": "VESPER_HIGH", "name": "VESPER", "line": "H", "at": Vector3(-203.0, H_PLATFORM_Y, -113.0), "platforms": [plats["VESPER_HIGH"]],
		"stops": {"H:-1": hc_vw, "H:1": float(hc_vw) + H_SET_LEN}, "dwell": 7.65, "phase": "H_CORE", "turn": true})
	out.append({"id": "COURIER", "name": "COURIER", "line": "H", "at": Vector3(H_X, H_PLATFORM_Y, cour0 + 30.0), "platforms": [plats["COURIER_W"], plats["COURIER_E"]],
		"stops": {"H:1": hc_cour_n, "H:-1": hc_cour_s, "H_COURIER_E:1": hc_cour_e, "H_COURIER_E:-1": hc_cour_e - H_SET_LEN}, "dwell": 14.75, "phase": "H_CORE", "turn": true})
	out.append({"id": "ESTREL", "name": "ESTREL", "line": "H", "at": Vector3(H_X, H_PLATFORM_Y, 280.0), "platforms": [plats["ESTREL"]],
		"stops": {"H:1": nearest("H", Vector2(H_X, 307.0))[0], "H:-1": float(nearest("H", Vector2(H_X, 307.0))[0]) - H_SET_LEN},
		"dwell": 1.0, "phase": "H_NORTH", "turn": false})
	var nb: float = float(nt["buffers_d"])
	out.append({"id": "NORTH_TERMINUS", "name": String(nt["name"]), "line": "H", "at": Vector3(H_X, H_PLATFORM_Y, nb - 30.0), "platforms": [plats["NORTH_TERMINUS"]],
		"stops": {"H:1": nearest("H", Vector2(H_X, nb - 2.0))[0]}, "dwell": 4.0, "phase": "H_NORTH", "turn": true})
	_stations = out
	return out


static func station(id: String) -> Dictionary:
	for s in stations():
		if s["id"] == id:
			return s
	return {}


## The nose chainage where a train of this track and direction stops at the station (NAN if none).
static func stop_c(station_id: String, track_name: String, dir: int, variant: String = "") -> float:
	var st := station(station_id)
	var key := "%s:%d" % [track_name, dir]
	if variant != "":
		key += ":" + variant
	if st.is_empty() or not (st["stops"] as Dictionary).has(key):
		return NAN
	return float(st["stops"][key])


# ==================================================================== structure (what is tested)

## Plan footprint pieces: {id, line, kind (deck, tube, pier, platform), phase, poly
## (PackedVector2Array, convex), y0, y1, track, c (chainage of its middle)}. The high line's deck
## spans from STRUCT_RIGHT right to STRUCT_LEFT left of its track (wider through the loops), from
## its soffit to the top of a train (H_TRAIN_H_MAX above the rail); a U track is its centre +- U_HALF
## (its share of the 14 m tube), y 78 .. 92. Chords every `step` m.
static func structure(phases: Array, step: float = 2.0) -> Array:
	var out: Array = []
	for nm in tracks():
		var tr: Dictionary = tracks()[nm]
		var c_a: float = tr["c_min"]
		var c_b: float = tr["c_max"]
		var n := maxi(1, int(ceil((c_b - c_a) / step)))
		for i in n:
			var ca: float = c_a + (c_b - c_a) * i / n
			var cb: float = c_a + (c_b - c_a) * (i + 1) / n
			var ph := phase_at(nm, (ca + cb) * 0.5)
			if not phase_on(ph, phases):
				continue
			var right: float
			var left: float
			var y0: float
			var y1: float
			var kind: String
			if tr["line"] == "H":
				right = STRUCT_RIGHT
				left = STRUCT_LEFT
				y0 = H_SOFFIT
				y1 = H_RAIL_Y + H_TRAIN_H_MAX
				kind = "deck"
				# the arcade and its continuation over the R 125 arc keep today's arch soffit
				var cm := (ca + cb) * 0.5
				if nm == "H" and cm >= float(tr["c0"][2]) and cm <= float(tr["c0"][4]):
					y0 = H_SOFFIT_SPAN
			else:
				right = U_HALF
				left = U_HALF
				y0 = U_TUBE[0]
				y1 = U_TUBE[1]
				kind = "tube"
			var pa := pose(nm, ca)
			var pb := pose(nm, cb)
			var na := Vector2(-sin(pa[1]), cos(pa[1]))
			var nb := Vector2(-sin(pb[1]), cos(pb[1]))
			var poly := PackedVector2Array([pa[0] - na * right, pb[0] - nb * right, pb[0] + nb * left, pa[0] + na * left])
			out.append({"id": "%s c%.0f" % [nm, ca], "line": tr["line"], "kind": kind, "phase": ph, "poly": poly,
				"y0": y0, "y1": y1, "track": nm, "c": (ca + cb) * 0.5, "track_kind": tr["kind"]})
	for p in piers():
		if phase_on(String(p["phase"]), phases):
			out.append(p)
	out.append_array(train_envelope(phases, step))
	for st in stations():
		for pl in st["platforms"]:
			if phase_on(String(pl["phase"]), phases):
				out.append({"id": "platform " + String(pl["id"]), "line": st["line"], "kind": "platform", "phase": pl["phase"],
					"poly": PackedVector2Array([Vector2(pl["x0"], pl["d0"]), Vector2(pl["x1"], pl["d0"]), Vector2(pl["x1"], pl["d1"]), Vector2(pl["x0"], pl["d1"])]),
					"y0": float(pl["y"]) - 1.5, "y1": float(pl["y"]) + 3.5, "track": pl["track"], "c": 0.0, "track_kind": "platform"})
	return out


## The space a train's body sweeps (kind "train"): track +- TRAIN_HW, from the rail top to the
## train's top (H_TRAIN_H_MAX on the high line, today's TRAIN_H_TODAY on the low line).
static func train_envelope(phases: Array, step: float = 2.0) -> Array:
	var out: Array = []
	for nm in tracks():
		var tr: Dictionary = tracks()[nm]
		var c_a: float = tr["c_min"]
		var c_b: float = tr["c_max"]
		var n := maxi(1, int(ceil((c_b - c_a) / step)))
		var y: float = tr["y"]
		var hh := H_TRAIN_H_MAX if tr["line"] == "H" else TRAIN_H_TODAY
		for i in n:
			var ca: float = c_a + (c_b - c_a) * i / n
			var cb: float = c_a + (c_b - c_a) * (i + 1) / n
			var ph := phase_at(nm, (ca + cb) * 0.5)
			if not phase_on(ph, phases):
				continue
			var pa := pose(nm, ca)
			var pb := pose(nm, cb)
			var na := Vector2(-sin(pa[1]), cos(pa[1])) * TRAIN_HW
			var nb := Vector2(-sin(pb[1]), cos(pb[1])) * TRAIN_HW
			out.append({"id": "%s train c%.0f" % [nm, ca], "line": tr["line"], "kind": "train", "phase": ph,
				"poly": PackedVector2Array([pa[0] - na, pb[0] - nb, pb[0] + nb, pa[0] + na]),
				"y0": y, "y1": y + hh, "track": nm, "c": (ca + cb) * 0.5, "track_kind": tr["kind"]})
	return out


## old-line s of the first new pier's most westerly point (= today's pier 3 west face)
static func h_pier3_arc_s_west() -> float:
	return arc_sw(front_arc_point(h_pier3_arc().x)).x


## The piers this step places: today's kept piers -3 .. 2 (pier -3 cut at its centre, the D4 loop
## widening piers -3 .. -1 to the loop road's outer edge), the new high line's piers at today's
## pitch along the front face of the R 125 arc (the first one moved per condition 1), along the
## R 55 arc and up the E|F canyon at 30 m spans (none on THE PLAZA, none in WALKWAY_SPOT), and the
## low line's lintel piers in the side canyons (one plain pier each, mid canyon).
static func piers() -> Array:
	var out: Array = []
	var top := H_SOFFIT
	var lo := -356.0
	# kept arcade piers -3 .. 2: footprint s0..s1, w 0..4.6 (wider where the D4 loop road runs)
	for lab in range(-3, 3):
		var s := pier_s(lab)
		var s0: float = s.x          # pier -3 stays whole: the track now meets the arcade at s -101.5
		var w1 := W_WALL
		var cm := h_c_of_s((s0 + s.y) * 0.5)
		if lab <= -1:
			w1 = W_C + d4_off(cm) + STRUCT_LEFT
		out.append(_pier("kept pier %d" % lab, [W(s0, 0.0), W(s.y, 0.0), W(s.y, w1), W(s0, w1)], top, lo, "H_CORE", cm))
	# the R 125 arc: front-arc pitch PIER_STEP from the moved first pier
	var a := h_pier3_arc()
	var k := 0
	var hn := pier_label_names()
	while a.y <= R_FRONT_A2 * theta() + 1e-6:
		var poly := [front_arc_point(a.x), front_arc_point(a.y), front_arc_point(a.y, W_WALL), front_arc_point(a.x, W_WALL)]
		out.append(_pier(String(hn[k]), poly, top, lo, "H_CORE", nearest("H", front_arc_point((a.x + a.y) * 0.5, W_C))[0]))
		a += Vector2(PIER_STEP, PIER_STEP)
		k += 1
	# the R 55 arc and the canyon north: 3 m piers across the structure at listed chainages
	var hc: Dictionary = track("H")
	var c_r55: float = hc["c0"][4]
	var c_sw: float = hc["c0"][5]
	var c_ln: float = hc["c0"][10]
	var cs := [c_r55 + 12.0, c_r55 + 78.0]     # the R 55 arc: before and after WALKWAY_SPOT / the corner
	var c := c_sw + 18.0
	while c < float(hc["c_max"]) - 5.0:
		cs.append(c)
		c += 30.0
	for i in cs.size():
		var cc: float = cs[i]
		var ph := phase_at("H", cc)
		var pp := pose("H", cc)
		var t := Vector2(cos(pp[1]), sin(pp[1]))
		var n := Vector2(-t.y, t.x)
		var right := STRUCT_RIGHT
		var left := STRUCT_LEFT
		var p0: Vector2 = pp[0]
		if cc > c_sw and cc < c_ln:       # the COURIER loop: one pier under both roads
			p0 = Vector2(H_X, (pp[0] as Vector2).y)
			t = Vector2(0, 1)
			n = Vector2(-1, 0)
			right = LOOP_OFF + STRUCT_RIGHT
			left = LOOP_OFF + STRUCT_LEFT
		var poly2 := [p0 - t * 1.5 - n * right, p0 + t * 1.5 - n * right, p0 + t * 1.5 + n * left, p0 - t * 1.5 + n * left]
		out.append(_pier("H pier c%.0f" % cc, poly2, top, lo, ph, cc))
	# the low line's lintel piers: one plain pier mid canyon under each seen lintel (the D|E avenue
	# lintel is 29 m and carries one too)
	for xc in [-300.0, -150.0, 0.0, 150.0, 300.0, 450.0, 600.0, 750.0]:
		var ph2 := "U_CORE"
		out.append(_pier("U lintel pier x%.0f" % xc, [Vector2(xc - 1.5, -112.0), Vector2(xc + 1.5, -112.0), Vector2(xc + 1.5, -98.0), Vector2(xc - 1.5, -98.0)], U_TUBE[0], lo, ph2, 0.0))
	return out


static func pier_label_names() -> Array:
	return ["new pier 3 (R 125)", "new pier 4 (R 125)", "new pier 5 (R 125)"]


static func _pier(id: String, pts: Array, top: float, lo: float, phase: String, c: float) -> Dictionary:
	return {"id": id, "line": "H" if not id.begins_with("U") else "U", "kind": "pier", "phase": phase,
		"poly": PackedVector2Array(pts), "y0": lo, "y1": top, "track": "H" if not id.begins_with("U") else "U_N", "c": c, "track_kind": "pier"}


# ==================================================================== zones (RESERVATIONS.md) and keep-outs

static func _rect(x0: float, d0: float, x1: float, d1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, d0), Vector2(x1, d0), Vector2(x1, d1), Vector2(x0, d1)])


static func _arc_rect(s0: float, s1: float, w0: float, w1: float) -> PackedVector2Array:
	return PackedVector2Array([W(s0, w0), W(s1, w0), W(s1, w1), W(s0, w1)])


## Every reserved zone of RESERVATIONS.md as data. Keys: id, title, source (where it is agreed),
## poly (plan, convex), y (Vector2 y0, y1), test:
##   "keep_out"  our pieces (of `applies`: "all", "piers", "crossovers", "trains") stay outside
##   "contain"   our pieces of `applies` (with `select`: a plan rect of what is meant) lie inside
##   "ceiling"   our pieces inside the footprint stay under y.y
##   "clear"     our pieces of `applies` keep at least `need` m from the polyline `line`
##   "join"      the U tracks meet the Mail Yard's tracks at x -585 (positions, 1 cm)
##   "info"      no geometric test possible yet (the site is open); printed as INFO
## the getaway's conditions are numbered as in RESERVATIONS.md.
static func zones() -> Array:
	var z: Array = []
	var nb := W_WALL + LIP
	# the strip of reading 2: x >= -15, d -45 .. 45, north-west of the kept arcade's back face
	# (its lip). As a convex polygon: x = -15, d = 45 and the line w = nb.
	var p_w := _line_w_at_x(-15.0, nb)
	var p_n := _line_w_at_d(45.0, nb)
	z.append({"id": "G-box", "title": "casino getaway: the box x -135..-15, d 0..45, y 80..480", "source": "RESERVATIONS.md getaway (PLAN.md 2, reading 1)",
		"poly": _rect(-135.0, 0.0, -15.0, 45.0), "y": Vector2(80.0, 480.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "G-strip", "title": "casino getaway: the main canyon from x -15 to the kept arcade's back face (+ lip), d -45..45", "source": "RESERVATIONS.md getaway (reading 2)",
		"poly": PackedVector2Array([p_w, p_n, Vector2(-15.0, 45.0)]), "y": Vector2(80.0, 480.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "G1-span", "title": "condition 1: the span east of pier 2 stays a fly-through opening (old s 63.05..86.80, no pier)",
		"source": "RESERVATIONS.md condition 1", "poly": _arc_rect(pier_s(2).y, pier_s(3).x, -6.0, 10.0), "y": Vector2(-400.0, H_SOFFIT_SPAN), "test": "keep_out", "applies": "piers_and_soffit"})
	var hc: Dictionary = track("H")
	var c_a := h_c_of_s(pier_s(2).x)
	var c_b: float = float(hc["c0"][4]) + 40.0
	z.append({"id": "G2-ceiling", "title": "conditions 2 and 7: nothing above y 268 from pier 2 along the R 125 arc and 40 m of the R 55 arc",
		"source": "RESERVATIONS.md conditions 2, 7", "poly": PackedVector2Array(), "c_range": Vector2(c_a, c_b), "y": Vector2(-400.0, H_CEILING), "test": "ceiling", "applies": "all"})
	z.append({"id": "G7-crossing", "title": "condition 7: the car's crossing over the curve, x 80..125: nothing above y 268",
		"source": "RESERVATIONS.md condition 7", "poly": _rect(80.0, -20.0, 125.0, 60.0), "y": Vector2(-400.0, H_CEILING), "test": "ceiling", "applies": "all"})
	z.append({"id": "G5-casino-high", "title": "condition 5: the casino's south face x -95..-55, d 45..62, y 300..480 free",
		"source": "RESERVATIONS.md condition 5", "poly": _rect(-95.0, 45.0, -55.0, 62.0), "y": Vector2(300.0, 480.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "G5-casino-face", "title": "condition 5: nothing proud of the casino's south face, x -95..-55, y 235..320",
		"source": "RESERVATIONS.md condition 5", "poly": _rect(-95.0, 0.0, -55.0, 45.0), "y": Vector2(235.0, 320.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "G6-corner", "title": "condition 6: no landing or bridge south of d 35 near the casino's south-east corner, y 235..265",
		"source": "RESERVATIONS.md condition 6", "poly": _rect(-45.0, 0.0, 15.0, 35.0), "y": Vector2(235.0, 265.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "G8-pier", "title": "condition 8: the first pier east of pier 2 keeps 3.2 m from the car (+ 1.3 m half hull) in plan",
		"source": "RESERVATIONS.md condition 8", "poly": PackedVector2Array(), "line": PackedVector2Array(getaway_car_line()), "need": 4.5,
		"y": Vector2(-400.0, 480.0), "test": "clear", "applies": "piers"})
	z.append({"id": "PLAZA-square", "title": "THE PLAZA: lot E3 (no rail structure on the square)", "source": "RESERVATIONS.md THE PLAZA",
		"poly": _lot("E3"), "y": Vector2(-400.0, 480.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "PLAZA-walkway", "title": "THE PLAZA: no pier in WALKWAY_SPOT x 110..150, d 38..52", "source": "PLAN.md conflict 7",
		"poly": _rect(110.0, 38.0, 150.0, 52.0), "y": Vector2(-400.0, 480.0), "test": "keep_out", "applies": "piers"})
	z.append({"id": "PLAZA-corner", "title": "THE PLAZA: no mast or pier taller than L4 + 10 within 10 m of x 135, d 45..75", "source": "RESERVATIONS.md THE PLAZA",
		"poly": _rect(125.0, 45.0, 145.0, 75.0), "y": Vector2(Y_L4 + 10.0, 480.0), "test": "keep_out", "applies": "piers"})
	z.append({"id": "COURIER-face", "title": "THE COURIER: the rail keeps west of x 163 for d 60..200, y 250..280", "source": "RESERVATIONS.md THE COURIER",
		"poly": _rect(163.0, 60.0, 175.0, 200.0), "y": Vector2(250.0, 280.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "ESTREL-approach", "title": "ESTREL (phase 2): the car's approach x 161..183, d 165..215 (3 m off the deck's east edge)",
		"source": "RESERVATIONS.md ESTREL way out 1", "poly": _rect(161.0, 165.0, 183.0, 215.0), "y": Vector2(244.0, 290.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "ESTREL-terrace", "title": "ESTREL (phase 2): the L4 terrace x 167..183, d 197..313", "source": "RESERVATIONS.md ESTREL",
		"poly": _rect(167.0, 197.0, 183.0, 313.0), "y": Vector2(244.0, 300.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "VESPER-tube", "title": "HOTEL VESPER 1/5: the tube + portal rings (hotel rail_keep(): x -285..-165, d -115..-95, y 75..95)",
		"source": "RESERVATIONS.md HOTEL VESPER 1, 5; hotel/plan.gd rail_keep() (street worktree)", "poly": _rect(-285.0, -115.0, -165.0, -95.0),
		"y": Vector2(75.0, 95.0), "test": "contain", "applies": "line_U_track", "select": _rect(-283.0, -200.0, -167.0, 0.0)})
	z.append({"id": "VESPER-low-hall", "title": "HOTEL VESPER 2: the low station hall x -261..-189, d -119..-91, y 78..108",
		"source": "RESERVATIONS.md HOTEL VESPER 2", "poly": _rect(-261.0, -119.0, -189.0, -91.0), "y": Vector2(78.0, 108.0), "test": "contain",
		"applies": "platforms_U", "select": _rect(-262.0, -200.0, -188.0, 0.0)})
	z.append({"id": "VESPER-high", "title": "HOTEL VESPER 3: the high terminus hall x -235..-169, d -120..-106, y 262..275",
		"source": "RESERVATIONS.md HOTEL VESPER 3; hotel/plan.gd rail_keep_high()", "poly": _rect(-235.0, -120.0, -169.0, -106.0), "y": Vector2(255.0, 275.0), "test": "contain",
		"applies": "line_H", "select": _rect(-240.0, -200.0, -169.0, 0.0)})
	z.append({"id": "VESPER-portal", "title": "HOTEL VESPER 3: the portal in the face x -169, d -116..-110, y 262..270 (the train's body)",
		"source": "RESERVATIONS.md HOTEL VESPER 3", "poly": _rect(-175.0, -116.0, -163.0, -110.0), "y": Vector2(262.0, 270.0), "test": "contain",
		"applies": "trains_H", "select": _rect(-170.0, -200.0, -168.0, 0.0)})
	z.append({"id": "VESPER-gallery", "title": "HOTEL VESPER 4: the lift's 263.5 landing and gallery outside the face, x -169..-163, d -106..-77",
		"source": "RESERVATIONS.md HOTEL VESPER 4", "poly": _rect(-169.0, -106.0, -163.0, -77.0), "y": Vector2(258.0, 278.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "MERIDIAN-xo", "title": "MERIDIAN: no crossover inside the building (lot F4)", "source": "RESERVATIONS.md MERIDIAN (P6)",
		"poly": _lot("F4"), "y": Vector2(-400.0, 480.0), "test": "keep_out", "applies": "crossovers"})
	z.append({"id": "MERIDIAN-rail", "title": "MERIDIAN: the walk-in's platform edge rail at d -98.65 (x 189..261) clear of the eastbound train's body",
		"source": "RESERVATIONS.md MERIDIAN; station/plan.gd", "poly": _rect(189.0, -98.65, 261.0, -98.5), "y": Vector2(80.0, 90.0), "test": "keep_out", "applies": "trains_U"})
	z.append({"id": "MERIDIAN-keep", "title": "MERIDIAN: TOWER_KEEP_CLEAR widened to x 190..290 (the walk-in's forecourt), d -46..46",
		"source": "RESERVATIONS.md MERIDIAN", "poly": _rect(190.0, -46.0, 290.0, 46.0), "y": Vector2(-400.0, 480.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "CENTRAL-block", "title": "police: col 9 row 4 (x 765..885) rolled but not built, for CENTRAL's block: the rail stays in row 4 (d -165..-45) and ends before x 885 (it enters from col 8)",
		"source": "RESERVATIONS.md police", "poly": _rect(700.0, -165.0, 885.0, -45.0), "y": Vector2(-400.0, 480.0), "test": "contain",
		"applies": "line_U", "select": _rect(766.0, -200.0, 900.0, 0.0)})
	z.append({"id": "COL8-viaduct", "title": "police: col 8 row 4 (x 615..735) rolled but not built, for the open viaduct: the rail stays in row 4 (d -165..-45; the GARDENS spur, a later phase whose site is open, is not tested)",
		"source": "RESERVATIONS.md police", "poly": _rect(550.0, -165.0, 800.0, -45.0), "y": Vector2(-400.0, 480.0), "test": "contain",
		"applies": "line_U_no_spur", "select": _rect(616.0, -200.0, 734.0, 0.0)})
	z.append({"id": "CUSTODY", "title": "police: the custody bridge x 819..831, d -45..45 at L2 and its door at d 45 (future; data only)",
		"source": "RESERVATIONS.md police", "poly": _rect(819.0, -45.0, 831.0, 45.0), "y": Vector2(80.0, 86.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "YARD-join", "title": "Mail Yard: no change in mailyard/: the S-curve starts on the yard viaduct's tracks (d -2 / -8) at x -585",
		"source": "PLAN.md P8; mailyard/regions/tubes.gd", "poly": PackedVector2Array(), "y": Vector2(80.0, 83.0), "test": "join", "applies": "line_U"})
	for lot in [["C3", "THE ORPHEON"], ["G3", "BOURSE"], ["D2", "THE QUORUM"], ["B2", "THE MONTFORT"]]:
		z.append({"id": "lot-" + String(lot[0]), "title": "%s (%s): nothing of the rail in the lot" % [lot[1], lot[0]],
			"source": "RESERVATIONS.md (nothing needed)", "poly": _lot(String(lot[0])), "y": Vector2(-400.0, 480.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "PROMENADE", "title": "THE PROMENADE (L4 footbridge x -232..-218 between C3 and C4)", "source": "RESERVATIONS.md",
		"poly": _rect(-232.0, -45.0, -218.0, 45.0), "y": Vector2(230.0, 262.0), "test": "keep_out", "applies": "all"})
	z.append({"id": "GARDENS", "title": "THE GARDENS: the north terminus site (A..E) is open; NORTH_TERMINUS = " + NORTH_TERMINUS,
		"source": "RESERVATIONS.md THE GARDENS (update 00:45)", "poly": PackedVector2Array(), "y": Vector2.ZERO, "test": "info", "applies": "all"})
	return z


## The getaway car's line through the span east of pier 2 (RESERVATIONS.md: lowest point
## (-25.8, d 23.6), the span (36.7, d 2.1); casino-getaway notes/path.md: (50.6, -2.3) at 34.95 s,
## clear_pier (62.0, -4.0)). Plan points (x, d); final numbers come from that session.
static func getaway_car_line() -> Array:
	return [Vector2(-25.8, 23.6), Vector2(36.7, 2.1), Vector2(50.6, -2.3), Vector2(62.0, -4.0)]


static func _line_w_at_x(x: float, w: float) -> Vector2:
	var p0 := W(0.0, w)
	var s := (x - p0.x) / ARC_DIR.x
	return p0 + ARC_DIR * s


static func _line_w_at_d(d: float, w: float) -> Vector2:
	var p0 := W(0.0, w)
	var s := (d - p0.y) / ARC_DIR.y
	return p0 + ARC_DIR * s


static func _lot(name: String) -> PackedVector2Array:
	var c := OpenPlan.LETTERS.find(name.substr(0, 1))
	var r := int(name.substr(1)) - 1
	var rr := OpenPlan.lot_rect(c, r)
	return _rect(rr.position.x, rr.position.y, rr.end.x, rr.end.y)


## Keep-outs this network asks of the generator (PLAN.md 8 P10, 9.3, 9.6, 9.7): plan rects
## [x0, d0, x1, d1] with a y range and what they forbid. Data for later steps; not applied yet.
static func keep_outs() -> Array:
	return [
		{"id": "S-curve", "rect": [-585.0, -70.0, -470.0, 5.0], "y": [70.0, 100.0], "forbid": "free canyon towers, generated decks and bridges at L2", "phase": "U_WEST"},
		{"id": "L2 band", "rect": [-585.0, -120.0, 885.0, -90.0], "y": [70.0, 100.0], "forbid": "generated decks, bridges, lift doors at L2 (no new random draws)", "phase": "U_CORE"},
		{"id": "D4 shed", "rect": [-135.0, -116.0, -15.0, -94.0], "y": [-356.0, 96.0], "forbid": "the rail shed's footprint", "phase": "U_CORE"},
		{"id": "E4 shed", "rect": [15.0, -116.0, 135.0, -94.0], "y": [-356.0, 96.0], "forbid": "the rail shed's footprint", "phase": "U_CORE"},
		{"id": "H curves", "rect": [17.0, -18.0, 172.0, 76.0], "y": [-400.0, 480.0], "forbid": "free canyon towers (8 m round the high line's curves)", "phase": "H_CORE"},
		{"id": "H canyon", "rect": [135.0, 45.0, 165.0, 465.0], "y": [250.0, 280.0], "forbid": "bridges and decks crossing the E|F canyon at the high line's height", "phase": "H_CORE"},
		{"id": "lintels", "rect": [-315.0, -112.0, 765.0, -98.0], "y": [78.0, 92.0], "forbid": "anything in the seen lintels' band in the side canyons", "phase": "U_CORE"},
	]


## The lots each line may enter (PLAN.md sections 2 and 8): rail_check.gd compares them with the
## lots the structure actually enters (openworld/plan.gd lot_rect, outer columns 8 / 9 included).
const PLAN_LOTS := {
	"U": ["A4", "B4", "C4", "D4", "E4", "F4", "G4", "H4", "col8-row4", "col9-row4"],
	"H": ["C4", "D4"],
}
