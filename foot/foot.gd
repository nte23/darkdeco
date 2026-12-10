extends RefCounted
## THE FOOT KIT: the CORE. One reusable module that builds a building's LOWER LEVELS (everything
## from about L3 down to the ground) for ANY host building, from a small host spec:
##     Foot.new().build(b, spec)          (b: the region's Builder)
## The core draws nothing of its own except the WALK OUTLINE (deck slabs, front bands, rails,
## floors and blockers) and the figures. Everything else is a PART, drawn by a part file in
## foot/parts/ that the core loads lazily by the part's kind. The core never reads a host's plan:
## everything it needs is in the spec.
##
## =============================================================================================
## HOW TO ADD A FOOT TO A BUILDING (six steps)
## =============================================================================================
##  1. Add a region file <building>/regions/foot_shared.gd (extends RefCounted, func build(b)) and
##     put "foot_shared" into the scene config's REGIONS (the open world builds it unchanged).
##  2. Give the foot the host's stone: a public Callable(base: Color, p: Vector3, n: Vector3) ->
##     Color from the host's own region file (press/regions/hall.gd foot_stone, tower/regions/
##     shaft.gd foot_stone), and its gradient cuts ("cuts"), so the seams do not step.
##  3. Describe the faces the foot stands on: per face a plan line ("side" for an axis face of a
##     host centred on x 0, d 0, or "seg" for any segment) and "o" = the host's outermost surface
##     at the walk (the walk's inner edge). A face with no parts and no walk stays calm.
##  4. Add the walk (optional): "walk": {"along": [...], "corners": [...]}. Depth 5 m by default
##     (per face "depth"; more than 6 m logs a warning). Rails, front bands, floors and blockers come
##     from the outline in one pass; add "open" where a route joins and "gates" where one will.
##  5. List the parts per face ("parts": [{"kind": ..., numbers in the face frame}]), the keep-outs
##     (what the host already has there), the host's own lit windows as "sources", the figures.
##  6. Check: python <building>/tools/views.py --inside-check (0 magenta, 0 log errors), one
##     open-world render with --verbose (the [foot] line: cost, clips and skips), and a walk_check
##     route over the new walk (foot/routes/). Try parts first on the bench (scene footbench).
## A lift: add a part {"kind": "lift", ...} (below). The core spawns the working lift itself
## (openworld/lift/lift.gd), so the host needs no actor; Foot.lift_spec(spec) gives the same
## dictionary to a host that prefers a thin actor (as plaza/actors/lift.gd) with "spawn": false.
##
## =============================================================================================
## THE SPEC (a Dictionary; every SPEC key is optional; a PART's required keys are listed below)
## =============================================================================================
## Axes: x east, d north (world z = -d), y up, in the HOST'S LOCAL PLAN (the building's node).
## A FACE FRAME: t along the face, o out of the face (outward normal), y = world height.
##   "name"      String       for the log line ("?")
##   "ground", "l1", "l2", "l3", "l4"  float   heights (default OpenPlan: ground_y(), layer_y(0..3))
##   "stone"     Callable(base: Color, p: Vector3, n: Vector3) -> Color   the host's unlit stone
##               (default: a plain height ramp of the palette toward DEEP low down)
##   "cuts"      Array[float]  the stone's gradient knots: long faces are cut there (no stepped seams)
##   "pal"       {"WALL", "WALL_X", "PIER", "DEEP", "EDGE", "LIT", "LIT_HOT"}  (default: shared palette)
##   "cheap"     bool          a generated tower: no light subdivision, flat tones through "stone"
##   "light"     {"max": Color (lit stone never lighter than this luma; default #6f8b93),
##                "halo": float (gain on halos laid on the host's stone; default 0.6),
##                "halo_grow": float (their reach cap, m; default 2.5)}
##   "sources"   Array[Light.area]  host light (host-local) that falls on the foot (its lit windows);
##               a source dict may carry "side" (m): the SIDE CUT, its light dies within that many
##               metres beyond the rect's ends along u (the shop pane uses 1.2: light_k())
##   "calm"      Array[Rect2]  plan rects (x, d) to keep calm: any light source of the foot inside
##               one is REPORTED in the [foot] line (e.g. THE BRIDGE's opening)
##   "faces"     Array of face dicts:
##       "name"    String      the face's name (default: its side, or "face<i>")
##       "side"    "north" | "south" | "east" | "west" (or 0..3): an axis face of a host centred on
##                 x 0, d 0; t runs along the face (north: +x, south: -x, east: -d, west: +d), o is
##                 measured from the host's axis (as tower/regions/shaft.gd and press/regions/hall.gd)
##       "seg"     [Vector2 a, Vector2 b]   instead of "side": any plan segment; t = 0 at a, t = |b-a|
##                 at b, the outward normal is a->b turned 90 deg counter-clockwise (left of a->b),
##                 o = 0 on the segment
##       "t0", "t1"  float     the face's extent along t (default: 0..|b-a| for "seg"; for "side"
##                             -60..60 WHATEVER THE HOST'S SIZE: give t0 / t1 on any host that is not
##                             120 m wide, or a walk runs past the corners into the air)
##       "o"       float       the host's outermost surface at the walk (the walk's inner edge; 0)
##       "wall"    float       the surface behind the walk that furniture is set against (default o)
##       "root"    float       the host's surface below L1 (default wall)
##       "back"    float       where piers start inside the host (default wall - 2)
##       "depth"   float       this face's walk depth (default 5.0; > 6 logs a warning)
##       "keepout" Array[Rect2(t, y, w, h)]  what the host already has on this face (great windows,
##                 a dock bay): parts clip their runs round them or skip; every clip / skip is
##                 reported in the [foot] line. Honoured by arch, fan, louvre, duct_organ, dock, slits,
##                 overhang, coves, canopy, shop (skipped whole) and the lift's frame; NOT yet by
##                 stair, lamps, bridge, the lift itself, piers and tiers (place those clear yourself)
##       "parts"   Array of part dicts: {"kind": String, ...numbers in this face's frame}
##   "walk"      the walk (one level; default y = l2):
##       "y"       float
##       "along"   Array of {"face": name, "t0", "t1" (default the face's), "ends": [lo, hi]}: a
##                 rect from the face's o out to o + depth along t0..t1. ends: "wall" (a rail: the
##                 default), "join" (nothing: a corner rect or another floor meets it), "gate" (a
##                 closed opening, a route will join), "open" (an opening: a route joins now)
##       "corners" Array of [face_a, face_b]: the corner rect where two axis walk faces meet (its x
##                 range from the face facing x, its d range from the face facing d: unequal sides
##                 and depths work); a third item {"parts": [...], "rect": [x0, x1, d0, d1]} gives
##                 parts for the corner and / or a larger corner rect (round a pipe in the corner)
##       "rects"   Array[[x0, x1, d0, d1]]  more floor (bays, bulges round a pipe); rects must not
##                 overlap, they may share edges
##       "open"    Array[[x0, x1, d0, d1]]  where a route joins: no rail, no blocker on edges into it
##       "gates"   Array[[x0, x1, d0, d1]]  where a route will join: a gate (drawn and blocked)
##       "solid"   Array[[x0, x1, d0, d1]]  furniture or host mass touching an edge: no rail there
##       "blockers" Array[[x0, x1, d0, d1]] extra walk blockers (host pipes through the deck;
##                 Foot.disc(x, d, r) gives the slices of a round pipe)
##   "figures"   Array[[face (name or 0..3), t, o, y, yaw_deg]]  the game's own rig, dark, placed last
##
## THE PART KINDS (part dict "kind"): "<family>" or "<family>/<type>" or an alias below; the family
## is the part file foot/parts/<family>.gd. EACH PART FILE'S HEADER IS ITS FULL KEY LIST (read it:
## the list below is the index, with the keys a part cannot do without).
## Aliases (KIND_ALIAS): shop, stair, stub, overhang, coves, sign, lamps, canopy, paving, bridge ->
## street; piers, corner_pier, recess, band, slits, door, tiers, dock -> trunk; great_arch -> arch;
## fan, louvre, duct_organ -> machine.
## REQUIRED keys (a part without them is skipped and named in the [foot] line, "missing"):
##   street  shop {t} | stair {t} | stub {t, len} | overhang {y} | coves {t: [..]} | sign {t} |
##           lamps {} | canopy {} | paving {} | bridge {t}
##   trunk   piers {t: [..]} | corner_pier (corner faces) | recess {piers: [..]} | band {y} |
##           slits {t} | door {t} | tiers {} | dock {t}
##   lift    {t, back, front, y0, top, stops: [y | {y, name}]}  (+ ledges, ledge_t, ledge_rects,
##           ledge_open, ledge_solid, ledge_brackets, ledge_lamps, gallery_y, frame, slot, stand,
##           id, spawn: foot/parts/lift.gd)
##   arch    {} (t, w, h, sill, head, reveals, inside, lip, base, ...; NOT y0 / y1: foot/parts/arch.gd)
##           host mode "arch/host" {rect: [t0, t1, y0, y1]}
##   machine fan {} | louvre {} | duct_organ {}  (t, y, r, o, ...: foot/parts/machine.gd)
## The kinds the kit has today: street (B's arcade street: the walk's furniture, the shop, the stair
## door, lamps and the 30 m rule, the canopy, paving, footbridges), trunk (piers, the deep trunk's
## tiers, slits, the L1 dock), arch (the great arch; host mode lights a host's own opening), machine
## (fan drum, louvre, duct organ), lift (a working lift in a housing, ledges, a gallery, its frame).
## Street.figures_at(face_name, side_idx, f_o, t, y, n, side) -> rows for the spec's "figures".
##
## =============================================================================================
## THE PART INTERFACE (a part file foot/parts/<family>.gd, extends RefCounted)
## =============================================================================================
##   func sources(k, f: Dictionary, p: Dictionary) -> Array      OPTIONAL
##       its light sources (Light.area, host-local), collected from every part BEFORE any geometry,
##       so every surface (of any part) takes the light of every source.
##   func plan(k, f: Dictionary, p: Dictionary) -> void          OPTIONAL
##       registers walk-outline pieces BEFORE the outline is drawn: k.add_floor(rect),
##       k.add_open(rect), k.add_gate(rect), k.add_solid(rect) (plan rects at the walk's level).
##   func build(k, f: Dictionary, p: Dictionary) -> Variant      REQUIRED
##       draws the part and adds its own colliders; may return {"note": String} for the log line.
## What a part gets:
##   p      its own dict; p["type"] is its resolved type ("shop", "piers", ...), p["family"] the file
##   f      the face (normalised: "name", "at", "dir", "n", "t0", "t1", "o", "wall", "root", "back",
##          "depth", "keepout"); a corner part gets a corner face with "rect" [x0, x1, d0, d1]
##   k      the core, with:
##     k.b                       the Builder (scripts/builder.gd): quad, tri, box, beam, window, glow
##     k.gy, k.L1, k.L2, k.L3, k.L4, k.WY (the walk's y)   heights
##     k.pal, k.cheap            the palette dict, the cheap flag
##     frames   k.xd(f, t, o) -> Vector2 plan; k.w3(f, t, o, y) -> Vector3; k.n3(f); k.t3(f)
##              k.o1(f) the walk's outer edge on f; k.walk_t(f) -> [t0, t1] the walk along f (or [])
##     stone    k.stone(base, p, n); shades (Callable(p, n), stone + painted light + the clamp):
##              k.SH_WALL, SH_PIER, SH_RECESS, SH_EDGE, SH_DECK, SH_SLOT, SH_AWNING, SH_UNDER;
##              k.pface = f before walk piers (their front a step lighter), null after
##     solids   k.q(a, b, c, d, sh, n) one subdivided quad; k.box(x0, x1, y0, y1, d0, d1, sh, top, bottom)
##              k.fbox(f, t0, t1, o0, o1, y0, y1, sh, top, bottom); k.prism(org, U, W, pts, w0, w1, sh)
##              Foot.cove(u0, ys, ru, rv, segs) a cove profile for prism()
##     light    k.pane(f, t0, t1, o, y0, y1, col, inten, cols, rows) a lit pane (a few bars);
##              k.halo(f, tc, o, yc, hu, hv, grow, inten) a soft halo on the HOST's stone (capped);
##              k.bulb(p, r) a lamp; k.srcs every source (read only)
##     keep-out k.in_keepout(f, t0, t1, y0, y1, who) -> bool (a hit is reported as a skip);
##              k.runs(f, t0, t1, y0, y1, who) -> [[t0, t1], ...] the free runs (a cut is reported)
##     outline  k.add_floor / add_open / add_gate / add_solid (plan rects, in plan()); k.plan_rect(f,
##              t0, t1, o0, o1) -> [x0, x1, d0, d1]; k.outline(y, rects, opens, gates, solids, reach,
##              slab, draw, band) any other level (a ledge): slabs, bands,
##              rails, and (reach = true) floors and blockers; k.rail(p0, p1, gate, sloped) one rail;
##              colliders k.floor_f(f, t0, t1, o0, o1, y), k.wall_f(f, t0, t1, o0, o1, y, h),
##              k.floor_w(x0, x1, d0, d1, y), k.wall_w(x0, x1, d0, d1, y, h), k.ramp(p0, p1, w, th)
##     report   k.note(text) adds a remark to the [foot] line; k.report_skip(text) / k.report_clip(text)
##              for a keep-out decision a part makes itself
##     lift     k.spawn_lift(d) a working lift from a lift.gd SPEC; Foot.lift_dict(f, p, host)
## Cost: the core times every part (ms per family and type in the [foot] line); keep subdivision to
## q() (it cuts finely only within reach of a source) and halos few.
##
## =============================================================================================
## THE BENCH: scene "footbench" (foot/bench/): three plain hosts at the open world's scale under the
## open world's sky and fog: (a) a square shaft 100 x 100 m, (b) a rectangle 60 x 100 m, (c) a plain
## fogged box in cheap mode (a generated tower). --bench=<recipe> picks foot/bench/recipes/<recipe>.gd
## (default "street"), whose specs(h) returns the three specs. Views: python foot/tools/views.py
## (far, mid, walk, low, trunk, top, side); --inside-check as in every building's views.py.
## =============================================================================================
## LIGHT is painted (tower/light.gd): every source is a rectangle; the foot's stone gets the warm
## falloff in its vertex colours (a face is subdivided only within reach of a source; the rest stays
## one quad per gradient band), clamped so lit stone stays in the palette; the host's stone round a
## source gets only a soft, short additive halo.

const Light = preload("res://tower/light.gd")
const OpenPlan = preload("res://openworld/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Shim = preload("res://foot/shim.gd")
const LiftMod = preload("res://openworld/lift/lift.gd")
const LiftNode = preload("res://foot/lift_actor.gd")   ## the module with the cab light toned for a walk

const PART_DIR := "res://foot/parts/"
const KIND_ALIAS := {
	"shop": "street", "stair": "street", "stub": "street", "overhang": "street", "coves": "street",
	"sign": "street",
	"piers": "trunk", "corner_pier": "trunk", "recess": "trunk", "band": "trunk", "slits": "trunk",
	"door": "trunk",
	"lamps": "street", "canopy": "street", "paving": "street", "bridge": "street",
	"tiers": "trunk", "dock": "trunk",
	"great_arch": "arch",
	"fan": "machine", "louvre": "machine", "duct_organ": "machine",
}
## the keys a part type cannot do without (the [foot] line names a part that lacks one; it is skipped)
const REQUIRED := {
	"shop": ["t"], "stair": ["t"], "stub": ["t", "len"], "overhang": ["y"], "coves": ["t"], "sign": ["t"],
	"bridge": ["t"], "piers": ["t"], "recess": ["piers"], "band": ["y"], "slits": ["t"], "door": ["t"],
	"dock": ["t"], "lift": ["t", "back", "front", "y0", "top", "stops"],
}
const SIDES := {"north": 0, "south": 1, "east": 2, "west": 3}
const SIDE_NAMES := ["north", "south", "east", "west"]
const SIDE_DIR := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]

# ---- form (m) -------------------------------------------------------------------------------
const DEPTH := 5.0           ## default walk depth
const DEPTH_MAX := 6.0       ## more logs a warning
const DECK_T := 1.6          ## the walk's slab
const FASCIA_H := 4.2        ## its front band (down from the walk)
const FASCIA_T := 0.6
const CURB := 0.25           ## the band stands this much above the walk
const INSET := 0.5           ## a face's deck reaches this far into the host (no open seam)
const RAIL_H := 1.1
const RAIL_IN := 0.3         ## the rail stands this far inside the edge
const POST_GAP := 2.4
const BLOCK_T := 0.35        ## rail blockers: this thick, flush with the edge (covers the rail)
const YSTEP := 40.0          ## long faces: a cut every this many metres (the gradient)
const PROBE := 0.3           ## outline: an edge is free if a point this far out is in nothing

# ---- colours (sRGB; light colours only on things that glow) ---------------------------------
const PAL := {"WALL": Color("#1e2c32"), "WALL_X": Color("#223238"), "PIER": Color("#283840"),
	"DEEP": Color("#10181d"), "EDGE": Color("#3d535c"), "LIT": Color("#d08e4d"), "LIT_HOT": Color("#f6c27a")}
const RAIL := Color("#0c1417")
const SLOT_DARK := Color("#070c0f")
const AWNING := Color("#121b1f")
const BULB := Color("#ffd28e")
const GLOW := Color("#f0a050")
const STONE_MAX := Color("#6f8b93")   ## lit stone never lighter than this (luma)
const PIER_LIFT := 0.08      ## walk pier fronts, lighter than the host's pier colour
const RECESS_DARK := 0.32    ## recesses, darker than the wall

# ---- state ----------------------------------------------------------------------------------
var b
var S: Dictionary
var pal: Dictionary
var cheap := false
var stone_fn: Callable
var gy := 0.0
var L1 := 0.0
var L2 := 0.0
var L3 := 0.0
var L4 := 0.0
var WY := 0.0                ## the walk's level (L2 when there is no walk)
var DECK: Color
var UNDER: Color
var srcs: Array = []         ## every light source (host-local): the host's and the parts'
var faces: Array = []        ## normalised faces
var pface = null             ## the face of the walk pier being built (its front is lighter)
var SH_WALL: Callable
var SH_PIER: Callable
var SH_RECESS: Callable
var SH_EDGE: Callable
var SH_DECK: Callable
var SH_SLOT: Callable
var SH_AWNING: Callable
var SH_UNDER: Callable
var _max_luma := 0.0
var _halo_gain := 0.6
var _halo_grow := 2.5
var _near: Array = []
var _ycuts: Array = []
var _memo := {}
var _memo_sh: Callable
var _prof := {}
var _pt := 0
var _parts := {}             ## family -> part instance (null: failed to load)
var _walk := {}              ## the walk level: {"y", "rects", "draw", "open", "gates", "solid", "blockers"}
var _walk_t := {}            ## face name -> [t0, t1] of its walk rect
var _report := {"clip": [], "skip": [], "calm": [], "note": [], "missing": []}
var _nparts := 0


# =============================================================================================
# build
# =============================================================================================

func build(p_b, spec: Dictionary) -> void:
	b = p_b
	S = spec
	b.fog = 1.0
	b.light = 0.0
	var t_all := Time.get_ticks_msec()
	_pt = t_all
	OpenPlan.init_once()
	gy = float(spec.get("ground", OpenPlan.ground_y()))
	L1 = float(spec.get("l1", OpenPlan.layer_y(0)))
	L2 = float(spec.get("l2", OpenPlan.layer_y(1)))
	L3 = float(spec.get("l3", OpenPlan.layer_y(2)))
	L4 = float(spec.get("l4", OpenPlan.layer_y(3)))
	pal = PAL.duplicate()
	for k in spec.get("pal", {}):
		pal[k] = Color(spec["pal"][k])
	cheap = bool(spec.get("cheap", false))
	stone_fn = spec["stone"] if spec.has("stone") else Callable(self, "_default_stone")
	DECK = Color(pal["DEEP"]).lerp(Color(pal["WALL"]), 0.55)
	UNDER = Color(pal["DEEP"]).darkened(0.12)
	var lt: Dictionary = spec.get("light", {})
	_max_luma = _luma(Color(lt.get("max", STONE_MAX)))
	_halo_gain = float(lt.get("halo", 0.6))
	_halo_grow = float(lt.get("halo_grow", 2.5))
	_ycuts = (spec.get("cuts", spec.get("ycuts", [])) as Array).duplicate()
	_ycuts.append_array([L1, L2, L3, L4])
	SH_WALL = Callable(self, "sh_wall")
	SH_PIER = Callable(self, "sh_pier")
	SH_RECESS = Callable(self, "sh_recess")
	SH_EDGE = Callable(self, "sh_edge")
	SH_DECK = Callable(self, "sh_deck")
	SH_SLOT = Callable(self, "sh_slot")
	SH_AWNING = Callable(self, "sh_awning")
	SH_UNDER = Callable(self, "sh_under")
	# faces, the walk's own rects
	var fl: Array = spec.get("faces", [])
	for i in fl.size():
		faces.append(_norm_face(fl[i], i))
	WY = L2
	_walk_setup(spec.get("walk", {}))
	var jobs := _jobs()
	_nparts = jobs.size()
	# 1) every light source first, so every surface below takes all of them
	srcs = (spec.get("sources", []) as Array).duplicate()
	for j in jobs:
		var part = _part(j[2]["family"])
		if part != null and part.has_method("sources"):
			srcs.append_array(part.sources(self, j[1], j[2]))
	_calm_check()
	_mark("sources")
	# 2) the parts' outline pieces, then the walk's outline (slabs, bands, rails, floors, blockers)
	for j in jobs:
		var part = _part(j[2]["family"])
		if part != null and part.has_method("plan"):
			part.plan(self, j[1], j[2])
	if not _walk.is_empty():
		outline(WY, _walk["rects"], _walk["open"], _walk["gates"], _walk["solid"], true, DECK_T, _walk["draw"])
		for bl in _walk["blockers"]:
			wall_w(float(bl[0]), float(bl[1]), float(bl[2]), float(bl[3]), WY, 4.0)
	_mark("walk")
	# 3) the parts
	for j in jobs:
		var p: Dictionary = j[2]
		var part = _part(p["family"])
		if part == null:
			continue
		var r = part.build(self, j[1], p)
		if r is Dictionary and (r as Dictionary).has("note"):
			_report["note"].append(String(r["note"]))
		_mark("%s/%s" % [p["family"], p["type"]])
	# 4) the figures (last)
	_figures()
	_mark("figures")
	print(_log_line(Time.get_ticks_msec() - t_all))


## [face, face dict, part dict] for every part of every face and corner, in spec order.
func _jobs() -> Array:
	var r: Array = []
	for f: Dictionary in faces:
		for p0 in f.get("parts", []):
			var p := _resolve(p0, f)
			if not p.is_empty():
				r.append([f["name"], f, p])
	for c in _walk.get("corner_faces", []):
		for p0 in c.get("parts", []):
			var p := _resolve(p0, c)
			if not p.is_empty():
				r.append([c["name"], c, p])
	return r


func _resolve(p0, f: Dictionary) -> Dictionary:
	if not (p0 is Dictionary) or not (p0 as Dictionary).has("kind"):
		push_error("[foot] %s: a part on face %s has no kind: %s" % [_name(), f["name"], str(p0)])
		return {}
	var p: Dictionary = (p0 as Dictionary).duplicate()
	var kind := String(p["kind"])
	var fam := kind
	var typ := String(p.get("type", kind))
	if kind.contains("/"):
		fam = kind.get_slice("/", 0)
		typ = kind.get_slice("/", 1)
	elif KIND_ALIAS.has(kind):
		fam = KIND_ALIAS[kind]
		typ = kind
	p["family"] = fam
	p["type"] = typ
	var need: Array = REQUIRED.get(typ, [])
	if fam == "arch" and (typ == "host" or String(p.get("mode", "")) == "host"):
		need = ["rect"]
	var miss: Array = need.filter(func(key): return not p.has(key))
	if not miss.is_empty():
		_report["missing"].append("%s %s: no %s" % [kind, f["name"], ", ".join(PackedStringArray(miss.map(func(m): return String(m))))])
		return {}
	return p


## The part file of a family, loaded once, lazily; null (and one error line) if it fails, so a
## broken part file breaks only the parts that use it.
func _part(fam: String):
	if _parts.has(fam):
		return _parts[fam]
	var path := PART_DIR + fam + ".gd"
	var inst = null
	if ResourceLoader.exists(path):
		var scr = load(path)
		if scr is GDScript and (scr as GDScript).can_instantiate():
			inst = scr.new()
			if not inst.has_method("build"):
				push_error("[foot] part file %s has no build(k, f, p): its parts are skipped" % path)
				inst = null
		else:
			push_error("[foot] part file %s failed to load: its parts are skipped" % path)
	else:
		push_error("[foot] no part file %s: its parts are skipped" % path)
	if inst == null:
		_report["missing"].append(fam)
	_parts[fam] = inst
	return inst


func _name() -> String:
	return String(S.get("name", "?"))


func _mark(k: String) -> void:
	var now := Time.get_ticks_msec()
	_prof[k] = int(_prof.get(k, 0)) + now - _pt
	_pt = now


func note(text: String) -> void:
	_report["note"].append(text)


## A keep-out skip / clip a part made on its own (in_keepout and runs report theirs already).
func report_skip(text: String) -> void:
	_report["skip"].append(text)


func report_clip(text: String) -> void:
	_report["clip"].append(text)


func _log_line(ms: int) -> String:
	var fams := {}
	for k in _prof:
		var fam := String(k).get_slice("/", 0)
		fams[fam] = int(fams.get(fam, 0)) + int(_prof[k])
	var s := "[foot] %s: %d faces, %d parts, %d light sources, walk %d rects, cheap %s, all %d ms %s" % [
		_name(), faces.size(), _nparts, srcs.size(), (_walk.get("rects", []) as Array).size(), str(cheap), ms, str(fams)]
	s += "; keep-outs: %d clipped %s, %d skipped %s" % [_report["clip"].size(), str(_report["clip"].slice(0, 8)),
		_report["skip"].size(), str(_report["skip"].slice(0, 8))]
	if not _report["calm"].is_empty():
		s += "; light inside calm rects: %d %s" % [_report["calm"].size(), str(_report["calm"].slice(0, 6))]
	if not _report["missing"].is_empty():
		s += "; parts skipped (part file missing or broken, or a required key missing): %s" % str(_report["missing"])
	if not _report["note"].is_empty():
		s += "; notes: %s" % str(_report["note"])
	s += "; parts %s" % str(_prof)
	return s


# =============================================================================================
# faces and frames
# =============================================================================================

func _norm_face(fd: Dictionary, i: int) -> Dictionary:
	var f := norm_face(fd, i)
	if float(f["depth"]) > DEPTH_MAX + 1e-3:
		push_warning("[foot] %s: face %s walk depth %.1f m is more than %.0f m (KIT_BRIEF rule 1)" % [_name(), f["name"], f["depth"], DEPTH_MAX])
	return f


## A face dict with every key filled in (see the header: "side" or "seg", t0, t1, o, wall, ...).
static func norm_face(fd: Dictionary, i: int) -> Dictionary:
	var f: Dictionary = fd.duplicate()
	if fd.has("seg"):
		var a: Vector2 = fd["seg"][0]
		var c: Vector2 = fd["seg"][1]
		f["at"] = a
		f["dir"] = (c - a).normalized()
		f["t0"] = float(fd.get("t0", 0.0))
		f["t1"] = float(fd.get("t1", a.distance_to(c)))
		f["side"] = -1
		f["name"] = String(fd.get("name", "face%d" % i))
	else:
		var sd = fd.get("side", i)
		var si: int = int(SIDES.get(sd, 0)) if sd is String else int(sd)
		si = clampi(si, 0, 3)
		f["at"] = Vector2.ZERO
		f["dir"] = SIDE_DIR[si]
		f["t0"] = float(fd.get("t0", -60.0))
		f["t1"] = float(fd.get("t1", 60.0))
		f["side"] = si
		f["name"] = String(fd.get("name", SIDE_NAMES[si]))
	var dv: Vector2 = f["dir"]
	f["n"] = Vector2(-dv.y, dv.x)
	f["o"] = float(fd.get("o", 0.0))
	f["wall"] = float(fd.get("wall", f["o"]))
	f["root"] = float(fd.get("root", f["wall"]))
	f["back"] = float(fd.get("back", float(f["wall"]) - 2.0))
	f["depth"] = float(fd.get("depth", DEPTH))
	f["keepout"] = fd.get("keepout", [])
	return f


## A face by name, or by axis index 0..3 (a face of the spec on that side, else the plain axis frame).
func face(name) -> Dictionary:
	for f: Dictionary in faces:
		if name is int:
			if int(f["side"]) == int(name):
				return f
		elif String(f["name"]) == String(name):
			return f
	if name is int:
		return _axis_face(int(name))
	return {}


static func _axis_face(si: int) -> Dictionary:
	var dv: Vector2 = SIDE_DIR[clampi(si, 0, 3)]
	return {"at": Vector2.ZERO, "dir": dv, "n": Vector2(-dv.y, dv.x), "side": si, "name": SIDE_NAMES[clampi(si, 0, 3)]}


## Frames (static, so hosts can use them too): f is a face dict or an axis index 0..3.
static func _fr(f) -> Dictionary:
	return f if f is Dictionary else _axis_face(int(f))


static func xd(f, t: float, o: float) -> Vector2:
	var fr := _fr(f)
	return (fr["at"] as Vector2) + (fr["dir"] as Vector2) * t + (fr["n"] as Vector2) * o


static func w3(f, t: float, o: float, y: float) -> Vector3:
	var p := xd(f, t, o)
	return Vector3(p.x, y, -p.y)


static func n3(f) -> Vector3:
	var n: Vector2 = _fr(f)["n"]
	return Vector3(n.x, 0.0, -n.y)


static func t3(f) -> Vector3:
	var d: Vector2 = _fr(f)["dir"]
	return Vector3(d.x, 0.0, -d.y)


## The walk's outer edge (o) on face f.
func o1(f: Dictionary) -> float:
	return float(f["o"]) + float(f["depth"])


## [t0, t1] of the walk along face f ([] if it has none).
func walk_t(f: Dictionary) -> Array:
	return _walk_t.get(f["name"], [])


static func plan_rect(f, t0: float, t1: float, oa: float, ob: float) -> Array:
	var a := xd(f, t0, oa)
	var c := xd(f, t1, ob)
	return [minf(a.x, c.x), maxf(a.x, c.x), minf(a.y, c.y), maxf(a.y, c.y)]


# =============================================================================================
# keep-outs (clip AND report)
# =============================================================================================

func in_keepout(f: Dictionary, t0: float, t1: float, y0: float, y1: float, who := "") -> bool:
	for r: Rect2 in f.get("keepout", []):
		if t1 > r.position.x and t0 < r.end.x and y1 > r.position.y and y0 < r.end.y:
			if who != "":
				_report["skip"].append("%s %s t%.0f..%.0f" % [who, f["name"], t0, t1])
			return true
	return false


## Runs of [t0, t1] free of the face's keep-outs in the y band; a cut is reported.
func runs(f: Dictionary, t0: float, t1: float, y0: float, y1: float, who := "") -> Array:
	var gaps: Array = []
	for r: Rect2 in f.get("keepout", []):
		if y1 > r.position.y and y0 < r.end.y and r.end.x > t0 and r.position.x < t1:
			gaps.append([r.position.x, r.end.x])
	var out := minus(t0, t1, gaps)
	if not gaps.is_empty() and who != "":
		_report["clip"].append("%s %s: %d runs" % [who, f["name"], out.size()])
	return out


static func minus(t0: float, t1: float, gaps: Array) -> Array:
	var segs: Array = [[t0, t1]]
	for g in gaps:
		var out: Array = []
		for s in segs:
			if float(g[1]) <= float(s[0]) or float(g[0]) >= float(s[1]):
				out.append(s)
				continue
			if float(g[0]) > float(s[0]) + 0.5:
				out.append([s[0], g[0]])
			if float(g[1]) < float(s[1]) - 0.5:
				out.append([g[1], s[1]])
		segs = out
	return segs


func _calm_check() -> void:
	for r: Rect2 in S.get("calm", []):
		for s: Dictionary in srcs:
			var c: Vector3 = s["c"]
			if r.has_point(Vector2(c.x, -c.z)):
				_report["calm"].append("x%.0f d%.0f y%.0f" % [c.x, -c.z, c.y])


# =============================================================================================
# light and shades
# =============================================================================================

static func _luma(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## The base colour plus the painted light of the sources near the quad being drawn, clamped so
## lit stone never gets lighter than the palette's edge colour (it stays warm, it just stops).
func _lit(c: Color, p: Vector3, n: Vector3) -> Color:
	if _near.is_empty() or cheap:
		return c
	var o := Light.add(c, light_k(p, n))
	var lo := _luma(o)
	if lo <= _max_luma:
		return o
	var lc := _luma(c)
	if lc >= _max_luma:
		return c
	var k := (_max_luma - lc) / maxf(lo - lc, 1e-5)
	var a := c.srgb_to_linear()
	var z := o.srgb_to_linear()
	var m := a.lerp(z, k)
	return Color(m.r, m.g, m.b).linear_to_srgb()


## The irradiance of the near sources at (p, n): Light.k_at, plus the kit's SIDE CUT: a source with
## a "side" key (m) lights only the band in front of it along its u axis; beyond the rect's edge its
## light dies over "side" metres (a shop pane or a door beside a housing, a pier or a jamb: the stone
## beside it stays slate, KIT_BRIEF rule 5; fix round 2, the "orange wash").
func light_k(p: Vector3, n: Vector3) -> float:
	var plain: Array = []
	var k := 0.0
	for s: Dictionary in _near:
		if not s.has("side"):
			plain.append(s)
			continue
		var u: Vector3 = s["u"]
		var lu := u.length()
		var lat := 0.0
		if lu > 1e-6:
			lat = absf((p - (s["c"] as Vector3)).dot(u / lu)) - lu
		var f := 1.0 - smoothstep(0.0, maxf(float(s["side"]), 0.05), lat)
		if f > 0.0:
			k += Light.k_at([s], p, n) * f
	if not plain.is_empty():
		k += Light.k_at(plain, p, n)
	return k


func _default_stone(base: Color, p: Vector3, _n: Vector3) -> Color:
	var k := clampf((p.y - gy) / maxf(L4 + 60.0 - gy, 1.0), 0.0, 1.0)
	return base.lerp(Color(pal["DEEP"]), 0.45 * (1.0 - k))


func stone(base: Color, p: Vector3, n: Vector3) -> Color:
	return stone_fn.call(base, p, n)


func base_col(n: Vector3, pier := false) -> Color:
	if pier:
		return Color(pal["PIER"]).lightened(0.05) if absf(n.x) > absf(n.z) else Color(pal["PIER"])
	return Color(pal["WALL_X"]) if absf(n.x) > absf(n.z) else Color(pal["WALL"])


func sh_wall(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _lit(Color(pal["DEEP"]), p, n)
	if n.y < -0.5:
		return _lit(UNDER, p, n)
	return _lit(stone_fn.call(base_col(n), p, n), p, n)


func sh_pier(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _lit(Color(pal["DEEP"]), p, n)
	if n.y < -0.5:
		return _lit(UNDER, p, n)
	if pface != null:
		# a walk pier: the front a step lighter, the sides in shadow (reads as a buttress)
		if n.dot(n3(pface)) > 0.5:
			return _lit(stone_fn.call(base_col(n, true).lightened(PIER_LIFT), p, n), p, n)
		return _lit(stone_fn.call(base_col(n).darkened(0.12), p, n), p, n)
	return _lit(stone_fn.call(base_col(n, true), p, n), p, n)


func sh_recess(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return _lit(UNDER, p, n)
	return _lit(stone_fn.call(base_col(n), p, n).darkened(RECESS_DARK), p, n)


func sh_edge(p: Vector3, n: Vector3) -> Color:
	return _lit(stone_fn.call(Color(pal["PIER"]), p, n).lerp(Color(pal["EDGE"]), 0.35), p, n)


func sh_deck(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _lit(DECK, p, n)
	return sh_wall(p, n)


func sh_slot(p: Vector3, n: Vector3) -> Color:
	return _lit(SLOT_DARK, p, n)


func sh_awning(p: Vector3, n: Vector3) -> Color:
	return _lit(AWNING, p, n)


func sh_under(p: Vector3, n: Vector3) -> Color:
	return _lit(UNDER, p, n)


## The sources within reach of an axis-aligned box.
func _reach(lo: Vector3, hi: Vector3) -> Array:
	var r: Array = []
	if cheap:
		return r
	for s: Dictionary in srcs:
		var c: Vector3 = s["c"]
		var ext: float = (s["u"] as Vector3).length() + (s["v"] as Vector3).length()
		var qq := c.clamp(lo, hi)
		if (qq - c).length() - ext < Light.CUT_B * float(s["r"]):
			r.append(s)
	return r


## Quad a-b-c-d (a parallelogram: a->b is u, a->d is v), outward normal n: cut in y every YSTEP and
## at the stone's knots (the gradient), and finely only where a source reaches.
func q(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, sh: Callable, n: Vector3) -> void:
	var lo := a.min(bb).min(c).min(d)
	var hi := a.max(bb).max(c).max(d)
	var near := _reach(lo, hi)
	var us := _cuts(a, bb - a, near)
	var vs := _cuts(a, d - a, near)
	_near = near
	var u := bb - a
	var v := d - a
	var shc := sh
	if us.size() * vs.size() > 4:
		_memo = {}
		_memo_sh = sh
		shc = Callable(self, "_memo_shade")
	for i in us.size() - 1:
		for j in vs.size() - 1:
			var p00: Vector3 = a + u * float(us[i]) + v * float(vs[j])
			var p10: Vector3 = a + u * float(us[i + 1]) + v * float(vs[j])
			var p11: Vector3 = a + u * float(us[i + 1]) + v * float(vs[j + 1])
			var p01: Vector3 = a + u * float(us[i]) + v * float(vs[j + 1])
			b.quad(p00, p10, p11, p01, shc, n)
	_near = []
	_memo = {}


func _memo_shade(p: Vector3, n: Vector3) -> Color:
	var c = _memo.get(p)
	if c == null:
		c = _memo_sh.call(p, n)
		_memo[p] = c
	return c


func _cuts(a: Vector3, e: Vector3, near: Array) -> Array:
	var r: Array = [[0.0, 0.0], [1.0, 0.0]]     # [param, the finest spacing it needs]
	var le := e.length()
	if le < 1e-4:
		return [0.0, 1.0]
	if absf(e.y) > 1.0:
		var ylo := minf(a.y, a.y + e.y)
		var yhi := maxf(a.y, a.y + e.y)
		var ys: Array = _ycuts.duplicate()
		var k := ceilf(ylo / YSTEP) * YSTEP
		while k < yhi:
			ys.append(k)
			k += YSTEP
		for y in ys:
			if float(y) > ylo + 0.3 and float(y) < yhi - 0.3:
				r.append([(float(y) - a.y) / e.y, 0.3 / le])
	for s: Dictionary in near:
		var c: Vector3 = s["c"]
		var reach: float = float(s["r"])
		var ext: float = (s["u"] as Vector3).length() + (s["v"] as Vector3).length() + Light.CUT_B * reach
		var sc := (c - a).dot(e) / (le * le)
		var w := ext / le
		var ed := e / le
		var su: Vector3 = s["u"]
		var sv: Vector3 = s["v"]
		var along := maxf(absf(ed.dot(su)) * 0.25, absf(ed.dot(sv)) * 0.25)
		var step := maxf(clampf(reach * 0.6, 1.0, 4.0), along) / le
		var x := maxf(0.0, sc - w)
		var x1 := minf(1.0, sc + w)
		while x < x1:
			r.append([x, step * 0.85])
			x += step
	r.sort_custom(func(p0, p1): return float(p0[0]) < float(p1[0]))
	var out: Array = [0.0]
	var last_g := 0.0
	for cc in r:
		var x: float = cc[0]
		var g: float = cc[1]
		if x - float(out[out.size() - 1]) > maxf(minf(g, last_g) if last_g > 0.0 else g, 0.004) and x < 0.996:
			out.append(x)
			last_g = g
	out.append(1.0)
	return out


# =============================================================================================
# solids
# =============================================================================================

## Closed box (x, y, d ranges, host-local plan), every face through q().
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh: Callable, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	q(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3(0, 0, -1))
	q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), sh, Vector3(0, 0, 1))
	q(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), sh, Vector3(1, 0, 0))
	q(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), sh, Vector3(-1, 0, 0))
	if top:
		q(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), sh, Vector3.UP)
	if bottom:
		q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), sh, Vector3.DOWN)


## A box in a face frame (axis faces; on an oblique face the box is turned with the face).
func fbox(f, t0: float, t1: float, o0: float, o1_: float, y0: float, y1: float, sh: Callable, top := true, bottom := true) -> void:
	var fr := _fr(f)
	var dv: Vector2 = fr["dir"]
	if absf(dv.x) > 0.999 or absf(dv.y) > 0.999:
		var r := plan_rect(fr, t0, t1, o0, o1_)
		box(r[0], r[1], y0, y1, r[2], r[3], sh, top, bottom)
		return
	# oblique face: a turned box (8 corners in the face frame)
	var P := func(t: float, o: float, y: float) -> Vector3: return w3(fr, t, o, y)
	var N := n3(fr)
	var T := t3(fr)
	q(P.call(t0, o1_, y0), P.call(t1, o1_, y0), P.call(t1, o1_, y1), P.call(t0, o1_, y1), sh, N)
	q(P.call(t1, o0, y0), P.call(t0, o0, y0), P.call(t0, o0, y1), P.call(t1, o0, y1), sh, -N)
	q(P.call(t1, o1_, y0), P.call(t1, o0, y0), P.call(t1, o0, y1), P.call(t1, o1_, y1), sh, T)
	q(P.call(t0, o0, y0), P.call(t0, o1_, y0), P.call(t0, o1_, y1), P.call(t0, o0, y1), sh, -T)
	if top:
		q(P.call(t0, o0, y1), P.call(t0, o1_, y1), P.call(t1, o1_, y1), P.call(t1, o0, y1), sh, Vector3.UP)
	if bottom:
		q(P.call(t0, o0, y0), P.call(t1, o0, y0), P.call(t1, o1_, y0), P.call(t0, o1_, y0), sh, Vector3.DOWN)


## A prism: the 2D profile pts (u, y) in the vertical plane through `org` spanned by U, extruded
## along W from w0 to w1. The profile must be star-shaped from pts[0] (fan caps).
func prism(org: Vector3, U: Vector3, W: Vector3, pts: Array, w0: float, w1: float, sh: Callable) -> void:
	var area := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		area += p.x * r.y - r.x * p.y
	var ccw := area > 0.0
	var P := func(p: Vector2, w: float) -> Vector3: return org + U * p.x + Vector3(0, p.y, 0) + W * w
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: Vector2 = pts[(i + 1) % pts.size()]
		var e := r - p
		var n2 := Vector2(e.y, -e.x) if ccw else Vector2(-e.y, e.x)
		var n := (U * n2.x + Vector3(0, n2.y, 0)).normalized()
		q(P.call(p, w0), P.call(r, w0), P.call(r, w1), P.call(p, w1), sh, n)
	var nb := -W.normalized() if w1 > w0 else W.normalized()
	for cap in [[w0, nb], [w1, -nb]]:
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for p: Vector2 in pts:
			var wp: Vector3 = P.call(p, cap[0])
			lo = lo.min(wp)
			hi = hi.max(wp)
		_near = _reach(lo, hi)
		for i in range(1, pts.size() - 1):
			b.tri(P.call(pts[0], cap[0]), P.call(pts[i], cap[0]), P.call(pts[i + 1], cap[0]), sh, cap[1])
		_near = []


## A cove (concave quarter arc) under a soffit: corner (u0, ys), radius ru along U, rv down.
static func cove(u0: float, ys: float, ru: float, rv: float, segs := 8) -> Array:
	var pts: Array = [Vector2(u0, ys)]
	for k in segs + 1:
		var a := PI * 0.5 * float(k) / float(segs)
		pts.append(Vector2(u0 + ru - ru * cos(a), ys - rv + rv * sin(a)))
	return pts


# =============================================================================================
# painted light helpers
# =============================================================================================

## A lit pane on a face plane, facing out: a clean glowing pane with a few bars (cols x rows).
func pane(f, t0: float, t1: float, o: float, y0: float, y1: float, col: Color, inten: float, cols := 1, rows := 1) -> void:
	var bl := w3(f, t0, o, y0)
	var br := w3(f, t1, o, y0)
	b.view_origin = bl + n3(f) * 1000.0
	b.window(bl, br, br + Vector3(0, y1 - y0, 0), bl + Vector3(0, y1 - y0, 0), {"color": col, "cols": cols,
		"rows": rows, "bar": 0.05, "intensity": inten, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.15, "fog": 0.0})


## A soft additive halo round a rectangle on a face plane: light falling on the HOST's stone (its
## vertex colours cannot be relit). Short and weak by rule: gain and reach are capped (spec "light").
func halo(f, tc: float, o: float, yc: float, hu: float, hv: float, grow: float, inten: float) -> void:
	grow = minf(grow, _halo_grow)
	inten *= _halo_gain
	if inten <= 0.01:
		return
	var T := t3(f)
	var c := w3(f, tc, o, yc)
	var inner := [c - T * hu - Vector3(0, hv, 0), c + T * hu - Vector3(0, hv, 0), c + T * hu + Vector3(0, hv, 0), c - T * hu + Vector3(0, hv, 0)]
	var outer := [c - T * (hu + grow) - Vector3(0, hv + grow * 0.6, 0), c + T * (hu + grow) - Vector3(0, hv + grow * 0.6, 0),
		c + T * (hu + grow) + Vector3(0, hv + grow, 0), c - T * (hu + grow) + Vector3(0, hv + grow, 0)]
	var hot := Color(GLOW.r, GLOW.g, GLOW.b, 0.55)
	var cold := Color(GLOW.r, GLOW.g, GLOW.b, 0.0)
	b.view_origin = c + n3(f) * 1000.0
	for i in 4:
		var j := (i + 1) % 4
		b.glow_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [hot, hot, cold, cold], inten, 1.0)


func bulb(p: Vector3, r: float) -> void:
	b.box(p - Vector3(r, r * 0.6, r), p + Vector3(r, r * 0.6, r), BULB)
	b.view_origin = p + Vector3(0, 0, 1000)
	b.glow(p, 1.4, GLOW, 0.8, 2.0, 1.0)


## A rail between two points (an axis run): posts, top and mid bar. gate: taller posts and a cross
## bar (a closed opening). sloped: a stair rail (no mid bar).
func rail(p0: Vector3, p1: Vector3, gate := false, sloped := false) -> void:
	var d := p1 - p0
	var lh := Vector2(d.x, d.z).length()
	var n := maxi(1, int(ceilf(lh / POST_GAP)))
	for i in n + 1:
		var p := p0 + d * float(i) / float(n)
		b.box(p - Vector3(0.05, 0.0, 0.05), p + Vector3(0.05, RAIL_H, 0.05), RAIL)
	b.beam(p0 + Vector3(0, RAIL_H, 0), p1 + Vector3(0, RAIL_H, 0), 0.09, 0.09, RAIL)
	if not sloped:
		b.beam(p0 + Vector3(0, RAIL_H * 0.5, 0), p1 + Vector3(0, RAIL_H * 0.5, 0), 0.06, 0.06, RAIL)
	if gate:
		for p: Vector3 in [p0, p1]:
			b.box(p - Vector3(0.12, 0.0, 0.12), p + Vector3(0.12, RAIL_H + 0.5, 0.12), RAIL)
		b.beam(p0 + Vector3(0, RAIL_H * 0.25, 0), p1 + Vector3(0, RAIL_H * 0.25, 0), 0.06, 0.06, RAIL)


# =============================================================================================
# the walk outline (plan rects: floors, rails on every edge not shared, colliders in one pass)
# =============================================================================================

func _walk_setup(w: Dictionary) -> void:
	if w.is_empty():
		return
	WY = float(w.get("y", L2))
	_walk = {"y": WY, "rects": [], "draw": [], "open": [], "gates": [], "solid": [], "blockers": [], "corner_faces": []}
	for a: Dictionary in w.get("along", []):
		var f := face(a["face"])
		if f.is_empty():
			push_error("[foot] %s: walk along an unknown face %s" % [_name(), str(a["face"])])
			continue
		var dv: Vector2 = f["dir"]
		if not (absf(dv.x) > 0.999 or absf(dv.y) > 0.999):
			push_error("[foot] %s: the walk on the oblique face %s is not supported yet (plan rects are axis-aligned)" % [_name(), f["name"]])
			continue
		var t0 := float(a.get("t0", f["t0"]))
		var t1 := float(a.get("t1", f["t1"]))
		var oo: float = f["o"]
		var r := plan_rect(f, t0, t1, oo, o1(f))
		_walk["rects"].append(r)
		_walk["draw"].append(plan_rect(f, t0, t1, oo - INSET, o1(f)))
		_walk_t[f["name"]] = [t0, t1]
		# the host behind the walk: no rail along it, and a blocker (the host has no colliders)
		_walk["solid"].append(plan_rect(f, t0, t1, oo - 1.5, oo))
		_walk["blockers"].append(plan_rect(f, t0, t1, oo - 1.5, oo - 0.5))
		var ends: Array = a.get("ends", ["wall", "wall"])
		for k in 2:
			var kind := String(ends[k])
			var te := t0 if k == 0 else t1
			var s := -1.0 if k == 0 else 1.0
			if kind == "gate":
				_walk["gates"].append(plan_rect(f, minf(te, te + s * 1.0), maxf(te, te + s * 1.0), oo, o1(f)))
			elif kind == "open":
				_walk["open"].append(plan_rect(f, minf(te, te + s * 1.0), maxf(te, te + s * 1.0), oo, o1(f)))
	for c in w.get("corners", []):
		var fa := face(c[0])
		var fb := face(c[1])
		if fa.is_empty() or fb.is_empty():
			push_error("[foot] %s: corner of unknown faces %s" % [_name(), str(c)])
			continue
		var a_is_x := absf((fa["n"] as Vector2).x) > 0.5
		var fx := fa if a_is_x else fb
		var fd := fb if a_is_x else fa
		var rx := plan_rect(fx, 0.0, 0.0, fx["o"], o1(fx))
		var rd := plan_rect(fd, 0.0, 0.0, fd["o"], o1(fd))
		var r := [rx[0], rx[1], rd[2], rd[3]]
		if c.size() > 2 and c[2] is Dictionary and (c[2] as Dictionary).has("rect"):
			r = c[2]["rect"]
		_walk["rects"].append(r)
		_walk["draw"].append(r)
		var cf := {"name": "%s-%s" % [fa["name"], fb["name"]], "rect": r, "corner": true, "at": Vector2.ZERO,
			"dir": Vector2(1, 0), "n": Vector2(0, 1), "side": -1, "o": 0.0, "wall": 0.0, "root": 0.0, "back": 0.0,
			"depth": 0.0, "keepout": [], "t0": 0.0, "t1": 0.0,
			"parts": (c[2] as Dictionary).get("parts", []) if c.size() > 2 and c[2] is Dictionary else []}
		_walk["corner_faces"].append(cf)
	for r in w.get("rects", []):
		_walk["rects"].append(r)
		_walk["draw"].append(r)
	_walk["open"].append_array(w.get("open", []))
	_walk["gates"].append_array(w.get("gates", []))
	_walk["solid"].append_array(w.get("solid", []))
	_walk["blockers"].append_array(w.get("blockers", []))


func add_floor(r: Array) -> void:
	if _walk.is_empty():
		return
	_walk["rects"].append(r)
	_walk["draw"].append(r)


func add_open(r: Array) -> void:
	if not _walk.is_empty():
		_walk["open"].append(r)


func add_gate(r: Array) -> void:
	if not _walk.is_empty():
		_walk["gates"].append(r)


func add_solid(r: Array) -> void:
	if not _walk.is_empty():
		_walk["solid"].append(r)


static func _in_any(qq: Vector2, rects: Array) -> bool:
	for r in rects:
		if qq.x > float(r[0]) and qq.x < float(r[1]) and qq.y > float(r[2]) and qq.y < float(r[3]):
			return true
	return false


## One walkable level from plan rects: slabs (draw rects, default = rects), a front band and a rail
## on every edge not shared with another floor, a solid or an opening (a gate where it runs into a
## gate rect), and with reach = true the floors and the blockers (the same runs). A ledge nothing
## leads to: reach = false (drawn, no floor collider).
func outline(y: float, rects: Array, opens: Array, gates: Array, solids: Array, reach := true, slab := DECK_T, draw: Array = [], band := FASCIA_H) -> void:
	var dr: Array = draw if not draw.is_empty() else rects
	for r in dr:
		box(float(r[0]), float(r[1]), y - slab, y, float(r[2]), float(r[3]), SH_DECK)
	if reach:
		for r in rects:
			floor_w(float(r[0]), float(r[1]), float(r[2]), float(r[3]), y)
	var step := 0.5
	for r in rects:
		var x0: float = r[0]
		var x1: float = r[1]
		var d0: float = r[2]
		var d1: float = r[3]
		var edges := [
			[Vector2(x0, d0), Vector2(x1, d0), Vector2(0, -1)],
			[Vector2(x0, d1), Vector2(x1, d1), Vector2(0, 1)],
			[Vector2(x0, d0), Vector2(x0, d1), Vector2(-1, 0)],
			[Vector2(x1, d0), Vector2(x1, d1), Vector2(1, 0)],
		]
		for e in edges:
			var p0: Vector2 = e[0]
			var p1: Vector2 = e[1]
			var out: Vector2 = e[2]
			var L := p0.distance_to(p1)
			var m := maxi(1, int(round(L / step)))
			var run_s := -1.0
			var run_k := 0
			for i in m + 1:
				var s := L * float(i) / m
				var k := 0             # 0 nothing, 1 rail, 2 gate
				if i < m:
					var c := p0.lerp(p1, (s + L / m * 0.5) / L)
					var qq := c + out * PROBE
					if _in_any(qq, gates):
						k = 2
					elif not (_in_any(qq, rects) or _in_any(qq, solids) or _in_any(qq, opens)):
						k = 1
				if k != run_k:
					if run_k != 0:
						_edge_run(p0.lerp(p1, run_s / L), p0.lerp(p1, s / L), out, y, run_k == 2, reach, band)
					run_s = s
					run_k = k


## One railed run of an outline edge: the front band (flush, under the edge), the rail (RAIL_IN in),
## the blocker (flush, BLOCK_T thick).
func _edge_run(a: Vector2, c: Vector2, out: Vector2, y: float, gate: bool, reach: bool, band := FASCIA_H) -> void:
	var lo := Vector2(minf(a.x, c.x), minf(a.y, c.y))
	var hi := Vector2(maxf(a.x, c.x), maxf(a.y, c.y))
	var band_lo := lo
	var band_hi := hi
	var blk_lo := lo
	var blk_hi := hi
	if out.x != 0.0:
		band_lo.x = minf(a.x, a.x - out.x * FASCIA_T)
		band_hi.x = maxf(a.x, a.x - out.x * FASCIA_T)
		blk_lo.x = minf(a.x, a.x - out.x * BLOCK_T)
		blk_hi.x = maxf(a.x, a.x - out.x * BLOCK_T)
	else:
		band_lo.y = minf(a.y, a.y - out.y * FASCIA_T)
		band_hi.y = maxf(a.y, a.y - out.y * FASCIA_T)
		blk_lo.y = minf(a.y, a.y - out.y * BLOCK_T)
		blk_hi.y = maxf(a.y, a.y - out.y * BLOCK_T)
	box(band_lo.x, band_hi.x, y - band, y + CURB, band_lo.y, band_hi.y, SH_WALL)
	var ra := a - out * RAIL_IN
	var rc := c - out * RAIL_IN
	rail(Vector3(ra.x, y + CURB, -ra.y), Vector3(rc.x, y + CURB, -rc.y), gate)
	if reach:
		wall_w(blk_lo.x, blk_hi.x, blk_lo.y, blk_hi.y, y)


## Blocker slices [x0, x1, d0, d1] covering a round pipe (centre x, d; radius r) through a walk.
static func disc(cx: float, cd: float, r: float, n := 6) -> Array:
	var out: Array = []
	for i in n:
		var a := -r + 2.0 * r * float(i) / float(n)
		var c := -r + 2.0 * r * float(i + 1) / float(n)
		var near := 0.0 if a * c <= 0.0 else minf(absf(a), absf(c))
		var hw := sqrt(maxf(r * r - near * near, 0.0))
		out.append([cx - hw, cx + hw, cd + a, cd + c])
	return out


# ---- colliders (collision layer 1, as plaza/regions/nav.gd) ----------------------------------

func floor_f(f, t0: float, t1: float, oa: float, ob: float, y: float) -> void:
	var r := plan_rect(f, t0, t1, oa, ob)
	floor_w(r[0], r[1], r[2], r[3], y)


func floor_w(x0: float, x1: float, d0: float, d1: float, y: float) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, y - 0.5, -(d0 + d1) * 0.5), Vector3(x1 - x0, 1.0, d1 - d0))


func wall_f(f, t0: float, t1: float, oa: float, ob: float, y: float, hh := RAIL_H + 0.2) -> void:
	var r := plan_rect(f, t0, t1, oa, ob)
	wall_w(r[0], r[1], r[2], r[3], y, hh)


func wall_w(x0: float, x1: float, d0: float, d1: float, y: float, hh := RAIL_H + 0.2) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, y + (hh - 0.1) * 0.5, -(d0 + d1) * 0.5), Vector3(maxf(x1 - x0, 0.2), hh + 0.1, maxf(d1 - d0, 0.2)))


func ramp(p0: Vector3, p1: Vector3, w: float, th := 0.5) -> void:
	b.solid_ramp(p0, p1, w, th)


# =============================================================================================
# the lift dictionary (openworld/lift/lift.gd SPEC) from a lift part
# =============================================================================================

const LIFT_SLOT := Vector2(3.8, 2.6)   ## the slot's width and depth (the cab 2.6 x 3.1 x 2.3 fits)

## The lift.gd SPEC of a lift part p on face f (host-local; a host-side actor or the core uses it).
static func lift_dict(f, p: Dictionary, host := "foot") -> Dictionary:
	var fr := _fr(f)
	var tc: float = p["t"]
	var front: float = p["front"]
	var slot: Vector2 = p.get("slot", LIFT_SLOT)
	var out: float = float(p.get("stand", 1.4))
	var stops: Array = []
	var names := ["L1", "L2", "L3", "L4"]
	for s in p["stops"]:
		var y: float = float(s["y"]) if s is Dictionary else float(s)
		var nm: String = String(s.get("name", "")) if s is Dictionary else ""
		if nm == "":
			nm = names[clampi(OpenPlan.layer_at(y), 0, 3)] if absf(OpenPlan.layer_y(OpenPlan.layer_at(y)) - y) < 1.0 else "%.0f" % y
		stops.append({"y": y, "name": nm, "stand": w3(fr, tc, front + out, y), "look": n3(fr)})
	return {
		"id": String(p.get("id", host + "_lift")),
		"at": w3(fr, tc, front, 0.0),
		"normal": n3(fr),
		"slot": slot,
		"bottom": float(p["y0"]),
		"top": float(p["top"]),
		"face_top": float(p["top"]) + 3.0,
		"cab": p.get("cab", Vector3(2.6, 3.1, 2.3)),
		"speed": float(p.get("speed", 10.0)),
		"ramp": float(p.get("ramp", 6.0)),
		"home": int(p.get("home", 0)),
		"stops": stops,
		"camera": p.get("camera", {"out": 26.0, "side": 9.0, "rise": 0.8, "lag": 0.8}),
	}


## THE ONE CALL for a host: the lift.gd SPEC of the (first, or id) lift part in a host spec.
static func lift_spec(spec: Dictionary, id := "") -> Dictionary:
	var fl: Array = spec.get("faces", [])
	for i in fl.size():
		var fd: Dictionary = fl[i]
		for p in fd.get("parts", []):
			var kind := String(p.get("kind", ""))
			if kind == "lift" or kind.begins_with("lift/"):
				if id == "" or String(p.get("id", "")) == id:
					var f := norm_face(fd, i)
					return lift_dict(f, p, String(spec.get("name", "foot")).to_lower().replace(" ", "_"))
	return {}


## Spawns a working lift (openworld/lift/lift.gd) under the region's root from its SPEC.
func spawn_lift(d: Dictionary) -> void:
	if b.mats.is_empty() or b.root == null:
		return
	var shim = _shim()
	var node := Node3D.new()
	node.set_script(LiftNode)
	node.name = "foot_lift_" + String(d["id"])
	b.root.add_child(node)
	node.setup_lift(shim, _opts(), d)


func _opts() -> Dictionary:
	var o := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return o


var _shim_node = null

func _shim():
	if _shim_node == null:
		_shim_node = Shim.new()
		_shim_node.name = "foot_world"
		_shim_node.mats = b.mats
		b.root.add_child(_shim_node)
	return _shim_node


# =============================================================================================
# figures (the game's own rig; dark coats; placed last)
# =============================================================================================

func _figures() -> void:
	var figs: Array = S.get("figures", [])
	if figs.is_empty() or OS.get_cmdline_user_args().has("--no-figures") or b.mats.is_empty():
		return
	var shim = _shim()
	var i := 0
	for m in figs:
		var f := face(m[0])
		if f.is_empty():
			continue
		var rig = PersonRig.new()
		rig.name = "foot_figure_%d" % i
		# faceless dark silhouettes: the skin as dark as the coat, little rim light on it (the rig's
		# default #4a4038 skin showed as a brown face patch in shop light)
		rig.setup(shim, {"coat": "#15191c", "trousers": "#121518", "shoes": "#0b0a09", "skin": "#141618",
			"rx_skin": 0.15})
		rig.position = w3(f, float(m[1]), float(m[2]), float(m[3]))
		rig.rotation.y = deg_to_rad(float(m[4]))
		b.root.add_child(rig)
		i += 1
