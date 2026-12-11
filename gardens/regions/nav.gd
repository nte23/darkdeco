extends RefCounted
## Part "nav" of scene "gardens": the invisible walk colliders of THE GARDENS (gardens/DESIGN.md
## sections 6.1, 7 and the integration round's decisions 3 to 6). It works on both generations of
## the plan data:
##
## OLD DATA (game.walk_floors empty; the M1 stub, unchanged in what it builds): the floors the
##   exported tables give, grouped by the game pieces (Plan.pieces()), plus one closed prism per
##   barrier box of game.barriers, read as ROWS (Plan.rows). All at the start. Details below under
##   "the M1 stub".
##
## NEW DATA (game.walk_floors filled by gardens/tools/plan_game.py): everything comes from the walk
##   lists and the generic piece tables, never from a list of known stairs.
##   - Floors: every game.walk_floors row. A flat row is a face at y (over a slab FLOOR_T deep where
##     the floor lies open to the sky, kinds OPEN_KINDS; the data's slab under court bridges; a plain
##     face in the enclosed stair halls and wells). A ramp row (p0 -> p1, width) is a walk ramp on
##     the stair line moved half a tread down the flight (kit/prim.gd step_walk(), DESIGN 17.1), a
##     flat strip of half a tread at the top, and a closed wedge under the stair line (the data's
##     slab; RAMP_T under corner flights, whose block is solid). The riser count comes from the row
##     the ramp was made from (its id names the table and index, "band_pieces:12", or the corner
##     flight, "CORNER_3#f1"); without one, from the rise and constants.riser_max.
##   - Openings: a start floor of kind "floor" is cut where a palm well's shaft tops out in it
##     (wells[].rect at the well's top y) and where the corner flight's trench lies under the summit
##     (crown.trench.rect at the trench's top); the well's exit landing is laid back at the start.
##   - Blockers: one prism per game.barriers row (sloped with bottom and top; "when" honoured, "until"
##     already resolved by plan_game.py), one wall per game.walk_edges row that has no barrier ("bar"
##     empty: the rock walls of the edge scan) from WALL_SINK under the floor up to its h, one box per
##     band_pieces spine and lintel and per lintels[] row, the gallery columns, and the crown's solids
##     (podium, guild hall, bar, the summit garden's beds, basins and pavilions that stand on the deck).
##   - Crown floors: the guild steps' flights and landing from crown.guild_steps.pieces (solid down to
##     the forecourt), the podium's top as the apron before the door; the well passages and exits.
##   - Ceilings: none. The model asserts at least 3.85 m under every walk structure over a stair walk
##     (validate "stair volumes", smallest 3.85) against the walker's 1.8 m capsule
##     (scripts/actors/player.gd CAPSULE_H), and no wedge reaches lower than the data's slab.
##   WHEN (decision 4): at the start, synchronously, the floors of kinds START_FLOORS (streets, ring,
##   hall floors, galleries, corner flights and landings, bridges, berths, summit), the crown, the
##   well passages and exits, and every barrier of a START_BARRIERS kind or standing on the level of
##   a start floor. Everything else (stair halls, wells, court bridges, public ledges, rock walls,
##   spines, lintels, the other barriers) is built after the start by a node of this region in slices
##   of at most SLICE_MS of main-thread time per frame, piece by piece, the piece nearest to the
##   camera first. One line says when all are in:
##     "[gardens] nav: complete, N bodies, T triangles in M frames"
##   and the next one gives the slice times and the reach margin (how far each piece was from the
##   camera against how far a running walker could have gone in the time it took).
##
## Game args:
##   --gardens-nav=concave|server|both|off   the body form (default concave; server = bodies made on
##       PhysicsServer3D without nodes; both = both at once, for measuring only)
##   --gardens-nav-debug=1   draws the colliders as they are made: floors green, ramps yellow,
##       blockers red (an unshaded see-through mesh "navdebug_*", 0.04 m above the faces). New data.
##   --nav-show   old data: the M1 overlay (floors magenta, barriers cyan); new data: as -debug=1.
##   --gardens-nav-script=PATH   testing only: build with the script at PATH instead (a candidate
##       of this file outside the project, so a broken draft never reaches other renders).
##   --gardens-nav-check=1   a self-test once everything is in (new data): for every walk floor
##       (5 points on a flat, 3 along a ramp) and every walk edge (3 points, CHECK_IN in from the edge)
##       a ray down in the physics space must meet a floor within CHECK_TOL of the data's height.
##       Prints a summary and the failing ids.
## Log lines: "[gardens] nav data: ..." and "[gardens] nav FORM: B bodies, S shapes, T triangles,
## N ms" for the start (as in M1), then the "complete" line, then the check lines.
## Collision layer 1, mask 0, like every nav (openworld/speeder/collisions.gd skips this region).
## Axes: the model's (x east, z SOUTH, y height, origin at the plinth centre); a plan rect is
## [x0, x1, z0, z1]. The region's root stands at Plan.site_offset() (DESIGN.md rule 0).
##
## The M1 stub (old data):
## FLOORS (each a top face at the drawn height over a closed slab FLOOR_T deep whose top is SLAB_GAP
## lower, all in the piece's one shape): floors[] rects (the RING, the streets' level parts, the
## halls, the summit, tower galleries, lookout, jetties; HALT only with Plan.railway()), bridges[]
## rects at their y, the public ledges (ledges[] not in Plan.private_ledges()) minus their planter
## strip, every corner flight as a ramp over stair_r with a closed wedge RAMP_T deep under it, and
## every landing. Items owned by several pieces (the street and RING floors, the ledges) are clipped
## to each piece's a_clip on its face. A rect of such a floor goes to the owners on the face its
## centre looks out of; when no owner has that face, every owner clips it in its own frame.
## BARRIERS: one prism per game.barriers row, as wide as its w, sloped boxes with their bottom and
## top at both ends, "when" honoured. Slabs, wedges and prisms have no bottom face (DESIGN 15.3).
## Anything not owned by a piece goes into one extra group, REST; a piece marked railway is skipped
## without Plan.railway().

const Plan = preload("res://gardens/plan.gd")

const FLOOR_T := 1.0           ## slab under every open flat floor (against tunnelling)
const RAMP_T := 3.0            ## wedge under every corner flight ramp, so nobody walks under a flight
const SLAB_GAP := 0.02         ## slab tops sit this far under the walk face (no proud box edge)
const RAMP_GAP := 0.03         ## the same under ramps
const SLIVER := 0.05           ## rect parts thinner than this are dropped
const LAYER := 1               ## the walk layer (collisions.gd WALK_LAYER)
const SHOW_LIFT := 0.06        ## --nav-show floor tops float this far above the floor
const SHOW_FLOOR := Color(1.0, 0.0, 1.0, 0.38)
const SHOW_WALL := Color(0.0, 1.0, 1.0, 0.3)
const LINEAR := ["floors", "ledges"]   ## tables whose items several pieces share (clipped)
const BARRIER_W_FALLBACK := 0.3        ## a barrier box without "w" (the parapet's thickness)

## --- the walk lists (new data) ---
const REST := "REST"                   ## the group of everything no known piece owns
const START_FLOORS := ["floor", "gallery", "corner", "bridge", "berth"]
const START_BARRIERS := ["street_planter", "parapet", "flight_wall", "trench_parapet"]
const LEVEL_KINDS := ["floor", "gallery", "bridge", "berth"]   ## start flats whose y is a start level
const OPEN_KINDS := ["floor", "gallery", "bridge", "berth", "ledge", "corner"]   ## flats with a FLOOR_T slab
const SLAB_KINDS := ["court"]          ## flats with the data's slab under them (open court bridges)
const CORNER_KIND := "corner"          ## ramps with the RAMP_T wedge
const LEVEL_BELOW := 0.05      ## a barrier stands on a start level y when y0 - this <= y ...
const LEVEL_ABOVE := 0.6       ## ... <= y0 + this (rails are sunk 0.5 m, plan_game.py OVERLAP)
const WALL_SINK := 0.3         ## rock walls reach this far under their floor
const OPEN_TOL := 0.05         ## a floor is cut by an opening whose top lies this close to its y
const STAND_TOL := 0.5         ## a summit garden piece stands on the deck when its foot is this close
const SLICE_MS := 4.0          ## main-thread time per frame for the late colliders (decision 4)
const SLICE_AIM := 0.7         ## stop making triangles at this share of SLICE_MS (the body comes after)
const FLUSH_US0 := 0.6         ## first guess of a body's cost per triangle (µs); measured from then on
const PREP_ROWS := 256         ## rows between two clock reads while the late lists are sorted
const CHECK_UP := 1.0          ## the self-test's ray starts this far above the data's height ...
const CHECK_DOWN := 1.0        ## ... and ends this far below it
const CHECK_TOL := 0.3         ## a hit within this of the data's height passes
const CHECK_IN := 0.3          ## edge samples lie this far in from the edge (along -n)
const CHECK_MS := 8.0          ## self-test time per physics frame
const CHECK_WAIT := 3          ## physics frames between the last body and the self-test
const CHECK_PRINT := 60        ## failing ids printed at most
const DEBUG_LIFT := 0.04
const COL_FLOOR := Color(0.1, 1.0, 0.2, 0.45)
const COL_RAMP := Color(1.0, 0.85, 0.05, 0.6)
const COL_BLOCK := Color(1.0, 0.1, 0.1, 0.45)
const PLAYER := "res://scripts/actors/player.gd"   ## RUN_SPEED: the walker's top speed (reach margin)

var b
var _show := false
var _tab := {}                 ## table name -> its item list, read once per build
var _n := {"floors": 0, "ramps": 0, "landings": 0, "ledges": 0, "bridges": 0, "barriers": 0}

## the walk lists
var _root: Node3D
var _form := "concave"
var _debug := false
var _check := false
var _rail := false
var _slab := FLOOR_T           ## constants.slab of the data (stair slabs), else FLOOR_T
var _riser_max := 0.0          ## constants.riser_max (0: unknown)
var _skip := {}                ## railway pieces left out (id -> true)
var _aabb := {}                ## piece id -> AABB (local)
var _summit := REST            ## the piece that owns the crown
var _owner := {}               ## small table key -> {index: piece id}
var _corner := {}              ## corner_flights k -> record
var _openings: Array = []      ## [[rect, y_top]]: shafts and trenches cut out of start floors
var _levels := PackedFloat32Array()   ## sorted y of the start level floors
var _wf := {}                  ## rows game.walk_floors
var _bt := {}                  ## rows game.barriers
var _we := {}                  ## rows game.walk_edges
var _btc := PackedInt32Array() ## columns of _bt that _prism_row reads
var _wfc := {}                 ## column of each walk floor field
var _wf_kinds := PackedStringArray()   ## walk floor kind codes -> text
var _src := {}                 ## table -> rows or items, for the ramps' riser counts
var _late := {}                ## piece id -> {floors, bars, edges, boxes: Array}
var _cnt := {}                 ## counts for the log
var _bodies := 0
var _tris := 0
var _mat: StandardMaterial3D
## the slicer's state
var _phase := 0                ## 0 sort the late lists, 1 build, 2 complete
var _prep := 0                 ## step of the sort
var _cur := 0                  ## row cursor of the sort
var _order: Array = []         ## piece ids, nearest first
var _dist := {}                ## piece id -> distance from the camera (m)
var _pk := 0                   ## the piece being built
var _ps := 0                   ## its list (0 floors, 1 bars, 2 edges, 3 boxes)
var _pj := 0                   ## its item
var _pbody := 0                ## bodies made for that piece
var _buf = null                ## the buffer being filled
var _flush_us := FLUSH_US0
var _frames := 0
var _slice_max := 0.0
var _slice_sum := 0.0
var _t_start := 0              ## usec: the end of the start build
var _ref := Vector3.ZERO
var _done_at := {}             ## piece id -> seconds after the start build
var _late_tris := 0
var _late_bodies := 0
var _check_wait := 0
var _ck := {}                  ## the self-test's state


## One triangle list (and one colour per triangle with the debug draw).
class Buf:
	var t := PackedVector3Array()
	var c := PackedColorArray()


## Parse the plan when the region is made, outside the region's clock (see regions/shell.gd _init),
## and fetch the row tables nav reads: on a plan without a pack plan.gd converts them here, once.
func _init() -> void:
	if Plan.ok():
		Plan.rows("game.barriers")
		var wf := Plan.rows("game.walk_floors")
		if int(wf.get("n", 0)) > 0:
			Plan.rows("game.walk_edges")


## The derived tables count only when plan_game.py wrote them for this very export (the shell's
## rule): a stale game table would put blockers where the shell draws no barrier.
static func _game_fresh() -> bool:
	var g := Plan.table("game")
	var ab = g.get("about", {})
	return ab is Dictionary and str(ab.get("format", "")) in ["1", "1.0"] \
		and String(ab.get("for_export", "")) == String(Plan.table("about").get("export_time", "?"))


func build(p_b) -> void:
	# --gardens-nav-script=PATH (testing only): build with that script instead of this one, once
	var alt := _arg("--gardens-nav-script=", "")
	if alt != "" and not Engine.has_meta("gardens_nav_alt"):
		var scr = load(alt)
		if scr is GDScript and scr.can_instantiate():
			Engine.set_meta("gardens_nav_alt", true)
			scr.new().build(p_b)
			Engine.remove_meta("gardens_nav_alt")
			return
		print("[gardens] nav: --gardens-nav-script %s did not load, building with regions/nav.gd" % alt)
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	var form := _arg("--gardens-nav=", "concave")
	if form == "off":
		print("[gardens] nav off")
		return
	if not ["concave", "server", "both"].has(form):
		print("[gardens] nav: unknown form '%s', using concave" % form)
		form = "concave"
	if not Plan.ok():
		return
	b.root.position = Plan.site_offset()
	_root = b.root
	_form = form
	_show = OS.get_cmdline_user_args().has("--nav-show")
	_check = _arg("--gardens-nav-check=", "0") == "1"
	var wf := Plan.rows("game.walk_floors")
	if _game_fresh() and int(wf.get("n", 0)) > 0:
		_debug = _show or _arg("--gardens-nav-debug=", "0") == "1"
		_show = false
		_build_walk(wf)
		b = null
		return
	var t0 := Time.get_ticks_usec()
	var groups := _groups()
	var tg := float(Time.get_ticks_usec() - t0) / 1000.0
	var n_tris := 0
	for g in groups:
		n_tris += floori((g["tris"] as PackedVector3Array).size() / 3.0)
	print("[gardens] nav data: %d groups, %d floors, %d ledge parts, %d bridges, %d ramps, %d landings, %d barrier prisms, %d triangles in %.1f ms; railway %s" % [
		groups.size(), _n["floors"], _n["ledges"], _n["bridges"], _n["ramps"], _n["landings"], _n["barriers"], n_tris, tg,
		"on" if Plan.railway() else "off"])
	var nb := 0
	if form == "concave" or form == "both":
		var t1 := Time.get_ticks_usec()
		nb = _make_concave(groups)
		print("[gardens] nav concave: %d bodies, %d shapes, %d triangles, %.1f ms" % [nb, nb, n_tris, tg + float(Time.get_ticks_usec() - t1) / 1000.0])
	if form == "server" or form == "both":
		var t2 := Time.get_ticks_usec()
		var ns := _make_server(groups)
		nb += ns
		print("[gardens] nav server: %d bodies, %d shapes, %d triangles, %.1f ms" % [ns, ns, n_tris, tg + float(Time.get_ticks_usec() - t2) / 1000.0])
	print("[gardens] nav: complete, %d bodies, %d triangles in 0 frames (old data: no walk lists, everything at the start)" % [nb, n_tris])
	if _check:
		print("[gardens] nav check: this data has no walk lists (game.walk_floors is empty): nothing to check")


static func _arg(prefix: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return def

# -------------------------------------------------------------------------------------------
# groups: one triangle list per piece (old data)

## [{id, tris}] for every piece that is built, plus REST for what no piece owns.
func _groups() -> Array:
	var rail := Plan.railway()
	var fresh := _game_fresh()      # else everything goes to REST and no barrier is built
	var pieces := Plan.pieces() if fresh else []
	var bt := Plan.rows("game.barriers") if fresh else {}
	for key in ["floors", "bridges", "ledges", "corner_flights"]:
		_tab[key] = Plan.items(key)
	# how many pieces own each item of the linear tables (more than one: clip it)
	var shared := {}
	var faces_of := {}    # "floors:index" -> {face: true} of the pieces that own that floor
	var owned := {}       # "table:index" -> true for every item a piece owns (built or skipped)
	for pc in pieces:
		if not (pc is Dictionary):
			continue
		var ow = pc.get("owns", {})
		if not (ow is Dictionary):
			continue
		for key in ow:
			if not (ow[key] is Array):
				continue
			for i in ow[key]:
				var k := "%s:%d" % [key, int(i)]
				owned[k] = true
				if LINEAR.has(key):
					shared[k] = int(shared.get(k, 0)) + 1
				if key == "floors" and pc.get("face", null) != null:
					if not faces_of.has(k):
						faces_of[k] = {}
					faces_of[k][Plan.face_key(pc["face"])] = true
	# barrier rows by piece
	var by_piece := {}
	var nb := int(bt.get("n", 0))
	if nb > 0:
		var bf: PackedFloat32Array = bt["f"]
		var bw := int(bt["w"])
		var cpc := Plan.col(bt, "piece")
		var cwh := Plan.col(bt, "when")
		var pleg := _pid_codes(bt)
		var c_rail := Plan.code(bt, "when", "railway")
		var c_norail := Plan.code(bt, "when", "no_railway")
		for i in nb:
			if cwh >= 0:
				var wc := int(bf[i * bw + cwh])
				if (c_rail >= 0 and wc == c_rail and not rail) or (c_norail >= 0 and wc == c_norail and rail):
					continue
			var code := int(bf[i * bw + cpc]) if cpc >= 0 else -1
			var pid := pleg[code] if code >= 0 and code < pleg.size() else ""
			if not by_piece.has(pid):
				by_piece[pid] = []
			by_piece[pid].append(i)
	var priv := {}
	for i in (Plan.private_ledges() if fresh else []):
		priv[int(i)] = true

	var out: Array = []
	var built_ids := {}
	for pc in pieces:
		if not (pc is Dictionary):
			continue
		var id := String(pc.get("id", "?"))
		built_ids[id] = true
		if bool(pc.get("railway", false)) and not rail:
			continue
		var t := PackedVector3Array()
		var f = pc.get("face", null)
		var clip := _clip_of(pc)
		var ow: Dictionary = pc.get("owns", {}) if pc.get("owns", {}) is Dictionary else {}
		for i in _ix(ow, "floors"):
			var multi := int(shared.get("floors:%d" % i, 0)) > 1
			_floor_item(t, _at("floors", i), f if multi else null, clip if multi else [], rail, faces_of.get("floors:%d" % i, {}))
		for i in _ix(ow, "bridges"):
			_bridge_item(t, _at("bridges", i))
		for i in _ix(ow, "ledges"):
			if priv.has(i):
				continue
			var multi := int(shared.get("ledges:%d" % i, 0)) > 1
			_ledge_item(t, _at("ledges", i), clip if multi else [])
		for i in _ix(ow, "corner_flights"):
			_flight_item(t, _at("corner_flights", i))
		for bi in by_piece.get(id, []):
			_barrier_item(t, bt, int(bi))
		if t.size() > 0:
			out.append({"id": id, "tris": t})

	# REST: items no piece owns, and barriers of no known piece (whole, unclipped)
	var rest := PackedVector3Array()
	for i in (_tab["floors"] as Array).size():
		if not owned.has("floors:%d" % i):
			_floor_item(rest, _at("floors", i), null, [], rail, {})
	for i in (_tab["bridges"] as Array).size():
		if not owned.has("bridges:%d" % i):
			_bridge_item(rest, _at("bridges", i))
	for i in (_tab["ledges"] as Array).size():
		if not owned.has("ledges:%d" % i) and not priv.has(i):
			_ledge_item(rest, _at("ledges", i), [])
	for i in (_tab["corner_flights"] as Array).size():
		if not owned.has("corner_flights:%d" % i):
			_flight_item(rest, _at("corner_flights", i))
	for pid in by_piece:
		if not built_ids.has(pid):
			for bi in by_piece[pid]:
				_barrier_item(rest, bt, int(bi))
	if rest.size() > 0:
		out.append({"id": REST, "tris": rest})
	return out


static func _ix(ow: Dictionary, key: String) -> Array:
	var out: Array = []
	var v = ow.get(key, [])
	if v is Array:
		for i in v:
			out.append(int(i))
	return out


func _at(key: String, i: int) -> Dictionary:
	var src: Array = _tab.get(key, [])
	if i < 0 or i >= src.size() or not (src[i] is Dictionary):
		return {}
	return src[i]


## The piece's a range to clip shared items to: [face, lo, hi, ax, az] (open ends as +-INF), or [] for
## a piece without a face.
static func _clip_of(pc: Dictionary) -> Array:
	var f = pc.get("face", null)
	if f == null:
		return []
	var ac = pc.get("a_clip", null)
	var lo := -INF
	var hi := INF
	if ac is Array and ac.size() == 2:
		if ac[0] != null:
			lo = float(ac[0])
		if ac[1] != null:
			hi = float(ac[1])
	# a = ax * x + az * z: one of them 0, the other +-1
	return [f, lo, hi, Plan.AR(f, Vector2(1, 0)).x, Plan.AR(f, Vector2(0, 1)).x]

# -------------------------------------------------------------------------------------------
# items (old data)

## A floors[] entry: every rect at its y. With a face (a floor several pieces own): a rect whose
## centre looks out of another owner's face is that owner's; the rest (this face, or a face no
## owner has) is clipped to this piece's a range in its own frame. owner_faces: {face: true} of
## all the floor's owners.
func _floor_item(t: PackedVector3Array, fl: Dictionary, face, clip: Array, rail: bool, owner_faces: Dictionary) -> void:
	if fl.is_empty() or not fl.has("y"):
		return
	if String(fl.get("id", "")) == "HALT" and not rail:
		return
	var y := float(fl["y"])
	var fk := Plan.face_key(face) if face != null else ""
	for r in fl.get("rects", []):
		if not (r is Array) or r.size() != 4:
			continue
		if face != null:
			var rf := _face_of(r)
			if rf != fk and owner_faces.has(rf):
				continue
		var rr := _clipped(r, clip)
		if not rr.is_empty():
			_flat(t, rr, y)
			_n["floors"] += 1


func _bridge_item(t: PackedVector3Array, br: Dictionary) -> void:
	var r = br.get("rect", null)
	if br.has("y") and r is Array and r.size() == 4:
		_flat(t, r, float(br["y"]))
		_n["bridges"] += 1


## A public ledge: its rect minus its planter strip (the planter is a barrier box), clipped.
func _ledge_item(t: PackedVector3Array, le: Dictionary, clip: Array) -> void:
	var r = le.get("rect", null)
	if not le.has("y") or not (r is Array) or r.size() != 4:
		return
	var y := float(le["y"])
	var parts: Array = [r]
	var pr = le.get("planter_rect", null)
	if pr is Array and pr.size() == 4:
		parts = _minus(r, pr)
	for p in parts:
		var rr := _clipped(p, clip)
		if not rr.is_empty():
			_flat(t, rr, y)
			_n["ledges"] += 1


## A corner block: each flight a ramp over the stair's r range, each landing a flat rect.
func _flight_item(t: PackedVector3Array, cf: Dictionary) -> void:
	var f = cf.get("face", null)
	var sr = cf.get("stair_r", null)
	if f == null or not (sr is Array) or sr.size() != 2:
		return
	var r0 := float(sr[0])
	var r1 := float(sr[1])
	for fl in cf.get("flights", []):
		if not (fl is Dictionary):
			continue
		var a = fl.get("a", null)
		var yy = fl.get("y", null)
		if not (a is Array and yy is Array and a.size() == 2 and yy.size() == 2):
			continue
		var a0 := float(a[0])
		var a1 := float(a[1])
		var y0 := float(yy[0])
		var y1 := float(yy[1])
		_ramp(t, Plan.P(f, a0, r0, y0), Plan.P(f, a1, r0, y1), Plan.P(f, a1, r1, y1), Plan.P(f, a0, r1, y0))
		_n["ramps"] += 1
	for ld in cf.get("landings", []):
		if not (ld is Dictionary):
			continue
		var r = ld.get("rect", null)
		if ld.has("y") and r is Array and r.size() == 4:
			_flat(t, r, float(ld["y"]))
			_n["landings"] += 1


## Barrier row i of the row table bt as a closed prism (old data's groups).
func _barrier_item(t: PackedVector3Array, bt: Dictionary, i: int) -> void:
	if _btc.is_empty():
		_btc = _bar_cols(bt)
	var c := _prism_row(t, bt, i, _btc)
	if c.is_empty():
		return
	_n["barriers"] += 1
	if _show:
		var bot := [c[0], c[1], c[2], c[3]]
		var top := [c[4], c[5], c[6], c[7]]
		var cen := Vector3.ZERO
		for p in c:
			cen += p
		cen /= 8.0
		_show_poly(top, cen, SHOW_WALL)
		for k in 4:
			var j := (k + 1) % 4
			_show_poly([bot[k], bot[j], top[j], top[k]], cen, SHOW_WALL)


## Barrier row i of bt: plan centre line p0 -> p1, thickness w, from y0 to y1 (or, sloped, bottom and
## top at each end), appended as a closed prism of 8 corners (top and sides). Returns the corners
## [b0, b1, b2, b3, t0, t1, t2, t3], or [] when the row has no line.
static func _prism_row(t: PackedVector3Array, bt: Dictionary, i: int, cols: PackedInt32Array) -> Array:
	var f: PackedFloat32Array = bt["f"]
	var base := i * int(bt["w"])
	var cp0 := cols[0]
	var cp1 := cols[1]
	if cp0 < 0 or cp1 < 0:
		return []
	var a := Vector2(f[base + cp0], f[base + cp0 + 1])
	var c := Vector2(f[base + cp1], f[base + cp1 + 1])
	if is_nan(a.x) or is_nan(c.x):
		return []
	var v := c - a
	if v.length() < 1e-4:
		return []
	var cw := cols[2]
	var w := f[base + cw] if cw >= 0 else NAN
	if is_nan(w):
		w = BARRIER_W_FALLBACK
	var s := Vector2(-v.y, v.x).normalized() * (w * 0.5)
	var cy0 := cols[3]
	var cy1 := cols[4]
	var y0 := f[base + cy0] if cy0 >= 0 else NAN
	var y1 := f[base + cy1] if cy1 >= 0 else NAN
	if is_nan(y0):
		y0 = 0.0
	if is_nan(y1):
		y1 = 0.0
	var l0 := y0
	var l1 := y0
	var h0 := y1
	var h1 := y1
	var cb := cols[5]
	var ct := cols[6]
	if cb >= 0 and ct >= 0 and not is_nan(f[base + cb]) and not is_nan(f[base + cb + 1]) \
			and not is_nan(f[base + ct]) and not is_nan(f[base + ct + 1]):
		l0 = f[base + cb]
		l1 = f[base + cb + 1]
		h0 = f[base + ct]
		h1 = f[base + ct + 1]
	# corners round the box: a - s, c - s, c + s, a + s (ends a, c, c, a)
	var b0 := Vector3(a.x - s.x, l0, a.y - s.y)
	var b1 := Vector3(c.x - s.x, l1, c.y - s.y)
	var b2 := Vector3(c.x + s.x, l1, c.y + s.y)
	var b3 := Vector3(a.x + s.x, l0, a.y + s.y)
	var t0 := Vector3(b0.x, h0, b0.z)
	var t1 := Vector3(b1.x, h1, b1.z)
	var t2 := Vector3(b2.x, h1, b2.z)
	var t3 := Vector3(b3.x, h0, b3.z)
	_box8(t, b0, b1, b2, b3, t0, t1, t2, t3)
	return [b0, b1, b2, b3, t0, t1, t2, t3]


## The columns _prism_row reads, once per table.
static func _bar_cols(bt: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in ["p0", "p1", "w", "y0", "y1", "bottom", "top"]:
		out.append(Plan.col(bt, k))
	return out


# -------------------------------------------------------------------------------------------
# triangles (built with few calls: making them is most of this region's time)

## A flat floor: the walk face at y (normal up) and a closed slab under it.
func _flat(t: PackedVector3Array, r: Array, y: float) -> void:
	var x0 := float(r[0])
	var x1 := float(r[1])
	var z0 := float(r[2])
	var z1 := float(r[3])
	var ys := y - SLAB_GAP
	var yb := y - FLOOR_T
	_face4(t, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1))
	_box8(t, Vector3(x0, yb, z0), Vector3(x1, yb, z0), Vector3(x1, yb, z1), Vector3(x0, yb, z1),
		Vector3(x0, ys, z0), Vector3(x1, ys, z0), Vector3(x1, ys, z1), Vector3(x0, ys, z1))
	if _show:
		var yy := y + SHOW_LIFT
		_show_poly([Vector3(x0, yy, z0), Vector3(x1, yy, z0), Vector3(x1, yy, z1), Vector3(x0, yy, z1)], Vector3(x0, y - 1.0, z0), SHOW_FLOOR)


## A ramp: the walk face through four corners (normal up) and a closed wedge under it.
func _ramp(t: PackedVector3Array, c0: Vector3, c1: Vector3, c2: Vector3, c3: Vector3) -> void:
	_face4(t, c0, c1, c2, c3)
	var g := Vector3.DOWN * RAMP_GAP
	var d := Vector3.DOWN * RAMP_T
	_box8(t, c0 + d, c1 + d, c2 + d, c3 + d, c0 + g, c1 + g, c2 + g, c3 + g)
	if _show:
		var u := Vector3.UP * SHOW_LIFT
		_show_poly([c0 + u, c1 + u, c2 + u, c3 + u], c0 + Vector3.DOWN, SHOW_FLOOR)


## One face through four corners, two triangles wound to face up. Godot's face normal of the
## triangle (p0, p1, p2) is (p0 - p2) x (p0 - p1).
static func _face4(t: PackedVector3Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	if (p0 - p2).cross(p0 - p1).y >= 0.0:
		t.append_array(PackedVector3Array([p0, p1, p2, p0, p2, p3]))
	else:
		t.append_array(PackedVector3Array([p0, p2, p1, p0, p3, p2]))


## A solid from 4 bottom and 4 top corners in the same order round: its top and four sides, 10
## triangles facing out, no bottom (every bottom here lies inside the mass or under a floor). The
## top ring's own turn decides the winding of all of them.
static func _box8(t: PackedVector3Array, b0: Vector3, b1: Vector3, b2: Vector3, b3: Vector3,
		t0: Vector3, t1: Vector3, t2: Vector3, t3: Vector3) -> void:
	if (t0 - t2).cross(t0 - t1).y >= 0.0:
		t.append_array(PackedVector3Array([t0, t1, t2, t0, t2, t3,
			b0, b1, t1, b0, t1, t0, b1, b2, t2, b1, t2, t1, b2, b3, t3, b2, t3, t2, b3, b0, t0, b3, t0, t3]))
	else:
		t.append_array(PackedVector3Array([t0, t2, t1, t0, t3, t2,
			b0, t1, b1, b0, t0, t1, b1, t2, b2, b1, t1, t2, b2, t3, b3, b2, t2, t3, b3, t0, b0, b3, t3, t0]))

# -------------------------------------------------------------------------------------------
# plan rect helpers

## The face whose r is largest at the rect's centre.
static func _face_of(r: Array) -> String:
	var p := Vector2((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5)
	var best := ""
	var br := -INF
	for f in Plan.FACES:
		var rr := Plan.AR(f, p).y
		if rr > br:
			br = rr
			best = f
	return best


## Rect r cut to the a range of clip (see _clip_of); [] when nothing is left. No clip: r.
static func _clipped(r: Array, clip: Array) -> Array:
	var x0 := float(r[0])
	var x1 := float(r[1])
	var z0 := float(r[2])
	var z1 := float(r[3])
	if clip.size() == 5:
		var ax: float = clip[3]
		var az: float = clip[4]
		var lo: float = clip[1]
		var hi: float = clip[2]
		if absf(ax) > 0.5:
			var u0 := minf(lo / ax, hi / ax)
			var u1 := maxf(lo / ax, hi / ax)
			x0 = maxf(x0, u0)
			x1 = minf(x1, u1)
		elif absf(az) > 0.5:
			var w0 := minf(lo / az, hi / az)
			var w1 := maxf(lo / az, hi / az)
			z0 = maxf(z0, w0)
			z1 = minf(z1, w1)
	if x1 - x0 < SLIVER or z1 - z0 < SLIVER:
		return []
	return [x0, x1, z0, z1]


## Rect r minus rect c: up to four rects (west and east full height, then south and north of c).
static func _minus(r: Array, c: Array) -> Array:
	var x0 := float(r[0])
	var x1 := float(r[1])
	var z0 := float(r[2])
	var z1 := float(r[3])
	var cx0 := maxf(x0, float(c[0]))
	var cx1 := minf(x1, float(c[1]))
	var cz0 := maxf(z0, float(c[2]))
	var cz1 := minf(z1, float(c[3]))
	if cx1 - cx0 <= 0.0 or cz1 - cz0 <= 0.0:
		return [r]
	var out: Array = []
	for p in [[x0, cx0, z0, z1], [cx1, x1, z0, z1], [cx0, cx1, z0, cz0], [cx0, cx1, cz1, z1]]:
		if p[1] - p[0] >= SLIVER and p[3] - p[2] >= SLIVER:
			out.append(p)
	return out

# -------------------------------------------------------------------------------------------
# the two forms

## One StaticBody3D per group, one ConcavePolygonShape3D each. Returns the body count.
func _make_concave(groups: Array) -> int:
	var n := 0
	for g in groups:
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(g["tris"])
		var cs := CollisionShape3D.new()
		cs.shape = sh
		var body := StaticBody3D.new()
		body.name = "nav_" + String(g["id"])
		body.collision_layer = LAYER
		body.collision_mask = 0
		body.add_child(cs)
		_root.add_child(body)
		n += 1
	return n


## One server body per group, no nodes; a keeper node under the root puts them in its world,
## follows its transform and frees them with it. Returns the body count.
func _make_server(groups: Array) -> int:
	var keeper := Keeper.new()
	keeper.name = "nav_server"
	for g in groups:
		var sh := PhysicsServer3D.concave_polygon_shape_create()
		PhysicsServer3D.shape_set_data(sh, {"faces": g["tris"], "backface_collision": true})
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(body, sh)
		PhysicsServer3D.body_set_collision_layer(body, LAYER)
		PhysicsServer3D.body_set_collision_mask(body, 0)
		keeper.bodies.append(body)
		keeper.shapes.append(sh)
	_root.add_child(keeper, true)   # stand-alone the root is in the tree: the bodies join the world now
	return keeper.bodies.size()


## Holds the server bodies of the "server" form: in its world while in the tree, at its global
## transform, freed when it is.
class Keeper extends Node3D:
	var bodies: Array[RID] = []
	var shapes: Array[RID] = []

	func _notification(what: int) -> void:
		if what == NOTIFICATION_ENTER_TREE:
			set_notify_transform(true)
			_place(get_world_3d().space)
		elif what == NOTIFICATION_TRANSFORM_CHANGED:
			_place(get_world_3d().space)
		elif what == NOTIFICATION_EXIT_TREE:
			for body in bodies:
				PhysicsServer3D.body_set_space(body, RID())
		elif what == NOTIFICATION_PREDELETE:
			for body in bodies:
				PhysicsServer3D.free_rid(body)
			for sh in shapes:
				PhysicsServer3D.free_rid(sh)
			bodies.clear()
			shapes.clear()

	func _place(space: RID) -> void:
		var xf := global_transform
		for body in bodies:
			PhysicsServer3D.body_set_space(body, space)
			PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)

# -------------------------------------------------------------------------------------------
# --nav-show (old data)

## A translucent debug face (alpha overlay, no fog), turned away from `inside`.
func _show_poly(pts: Array, inside: Vector3, col: Color) -> void:
	var cen := Vector3.ZERO
	for p in pts:
		cen += p
	cen /= float(pts.size())
	b.view_origin = cen + (cen - inside).normalized() * 1000.0
	b.overlay_poly(PackedVector3Array(pts), [col, col, col, col], 1.0, 0.0)


# ===========================================================================================
# THE WALK LISTS (new data)

## The start build: the walk floors a walker at any entrance stands on, their barriers, the crown,
## the well passages; then the slicer node that builds the rest.
func _build_walk(wf: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	_rail = Plan.railway()
	_wf = wf
	_bt = Plan.rows("game.barriers")
	_we = Plan.rows("game.walk_edges")
	_btc = _bar_cols(_bt)
	for k in ["kind", "rect", "y", "p0", "p1", "width", "piece", "id"]:
		_wfc[k] = Plan.col(_wf, k)
	_wf_kinds = (_wf.get("legend", {}) as Dictionary).get("kind", PackedStringArray())
	var cs := Plan.table("constants")
	_slab = float(cs.get("slab", FLOOR_T)) if cs.get("slab", null) != null else FLOOR_T
	_riser_max = float(cs.get("riser_max", 0.0)) if cs.get("riser_max", null) != null else 0.0
	for k in ["floors", "ramps", "bars", "walls", "boxes", "crown", "cut", "late_floors", "late_ramps",
			"late_bars", "late_walls", "late_boxes", "no_risers"]:
		_cnt[k] = 0
	_index_pieces()
	for cf in Plan.items("corner_flights"):
		if cf is Dictionary and cf.get("k", null) != null:
			_corner[int(cf["k"])] = cf
	_find_openings()
	var start := {}
	_start_floors(start)
	_start_barriers(start)
	_start_extras(start)
	var tg := float(Time.get_ticks_usec() - t0) / 1000.0
	var n_tris := 0
	for id in start:
		n_tris += floori((start[id] as Buf).t.size() / 3.0)
	print("[gardens] nav data: walk lists; start: %d groups, %d floors, %d ramps, %d barrier prisms, %d crown and column solids, %d floor parts cut by openings, %d triangles in %.1f ms; late: %d floors, %d barriers queued in %d pieces; railway %s" % [
		start.size(), _cnt["floors"], _cnt["ramps"], _cnt["bars"], _cnt["crown"], _cnt["cut"], n_tris, tg,
		_cnt["late_floors"], _cnt["late_bars"], _late.size(), "on" if _rail else "off"])
	var t1 := Time.get_ticks_usec()
	var nb := 0
	for id in start:
		nb += _emit(String(id), start[id])
	var tb := float(Time.get_ticks_usec() - t1) / 1000.0
	if _form == "both":
		print("[gardens] nav both: %d bodies, %d shapes, %d triangles, %.1f ms (start)" % [nb, nb, n_tris, tg + tb])
	else:
		print("[gardens] nav %s: %d bodies, %d shapes, %d triangles, %.1f ms (start)" % [_form, nb, nb, n_tris, tg + tb])
	_t_start = Time.get_ticks_usec()
	var sl := Slicer.new()
	sl.name = "nav_slicer"
	sl.nav = self
	_root.add_child(sl)


## Pieces: the railway ones to skip, each one's box, the crown's owner, and the owners of the small
## tables nav reads item by item (wells, gallery_columns, lintels).
func _index_pieces() -> void:
	for pc in Plan.pieces():
		if not (pc is Dictionary):
			continue
		var id := String(pc.get("id", REST))
		if bool(pc.get("railway", false)) and not _rail:
			_skip[id] = true
		var bx = pc.get("aabb", null)
		if bx is Array and bx.size() == 6:
			var lo := Vector3(float(bx[0]), float(bx[1]), float(bx[2]))
			var hi := Vector3(float(bx[3]), float(bx[4]), float(bx[5]))
			_aabb[id] = AABB(lo, hi - lo).abs()
		if String(pc.get("kind", "")) == "summit":
			_summit = id
		var ow = pc.get("owns", null)
		if not (ow is Dictionary):
			continue
		for key in ["wells", "gallery_columns", "lintels", "band_pieces"]:
			if ow.get(key, null) is Array:
				if not _owner.has(key):
					_owner[key] = {}
				for i in ow[key]:
					_owner[key][int(i)] = id


## Openings cut out of the start floors of kind "floor": each palm well's shaft at its top (the hall
## floor above it), and the corner flight's trench at its top (the summit deck over it).
func _find_openings() -> void:
	for w in Plan.items("wells"):
		if not (w is Dictionary):
			continue
		var r = w.get("rect", null)
		var y = w.get("y", null)
		if r is Array and r.size() == 4 and y is Array and y.size() == 2:
			_openings.append([r, float(y[1])])
	var tr = Plan.crown().get("trench", null)
	if tr is Dictionary:
		var r = tr.get("rect", null)
		var sc = tr.get("screen", {})
		var y = sc.get("y", null) if sc is Dictionary else null
		if r is Array and r.size() == 4 and y is Array and y.size() == 2:
			_openings.append([r, float(y[1])])


## The buffer of piece id in a group dictionary.
static func _buf_of(groups: Dictionary, id: String) -> Buf:
	if not groups.has(id):
		groups[id] = Buf.new()
	return groups[id]


## The late lists of piece id.
func _late_of(id: String) -> Dictionary:
	if not _late.has(id):
		_late[id] = {"floors": [], "bars": [], "edges": [], "boxes": []}
	return _late[id]


## Per text code of `field` in row table t: the piece id (REST for an unknown or empty one).
static func _pid_codes(t: Dictionary) -> PackedStringArray:
	var lg: Dictionary = t.get("legend", {})
	var out := PackedStringArray()
	if lg.get("piece", null) is PackedStringArray:
		out = lg["piece"]
	return out


## Walk floors: the start kinds now, the rest into the late lists of their piece.
func _start_floors(start: Dictionary) -> void:
	var t := _wf
	var f: PackedFloat32Array = t["f"]
	var w := int(t["w"])
	var n := int(t["n"])
	var ck := Plan.col(t, "kind")
	var cp := Plan.col(t, "piece")
	var cy := Plan.col(t, "y")
	var cr := Plan.col(t, "rect")
	if ck < 0:
		return
	var kinds: PackedStringArray = (t["legend"] as Dictionary).get("kind", PackedStringArray())
	var is_start := PackedByteArray()
	is_start.resize(kinds.size())
	var is_level := PackedByteArray()
	is_level.resize(kinds.size())
	for k in kinds.size():
		is_start[k] = 1 if START_FLOORS.has(kinds[k]) else 0
		is_level[k] = 1 if LEVEL_KINDS.has(kinds[k]) else 0
	var pids := _pid_codes(t)
	var lists: Array = []     # piece code -> that piece's late floor list (an Array, shared)
	var skip := PackedByteArray()
	skip.resize(pids.size() + 1)
	for k in pids.size() + 1:
		var id := pids[k] if k < pids.size() and pids[k] != "" else REST
		skip[k] = 1 if _skip.has(id) else 0
		lists.append(_late_of(id)["floors"] if skip[k] == 0 else [])
	var levels: Array = []
	for i in n:
		var base := i * w
		var pc := int(f[base + cp]) if cp >= 0 else -1
		if pc < 0 or pc >= pids.size():
			pc = pids.size()
		if skip[pc] == 1:
			continue
		var kc := int(f[base + ck])
		if kc >= 0 and kc < kinds.size() and is_start[kc] == 1:
			var id := pids[pc] if pc < pids.size() and pids[pc] != "" else REST
			_floor_row(_buf_of(start, id), i, true)
			if is_level[kc] == 1 and cr >= 0 and cy >= 0 and not is_nan(f[base + cr]):
				levels.append(f[base + cy])
		else:
			(lists[pc] as Array).append(i)
			_cnt["late_floors"] += 1
	levels.sort()
	for y in levels:
		if _levels.is_empty() or absf(_levels[_levels.size() - 1] - float(y)) > 0.005:
			_levels.append(float(y))


## Walk floor row i into buf: a flat face (cut by the openings when it is a start floor of kind
## "floor") or a ramp on the walk line.
func _floor_row(buf: Buf, i: int, at_start: bool) -> void:
	var t := _wf
	var f: PackedFloat32Array = t["f"]
	var base := i * int(t["w"])
	var ck: int = _wfc["kind"]
	var kc := int(f[base + ck]) if ck >= 0 else -1
	var kind := _wf_kinds[kc] if kc >= 0 and kc < _wf_kinds.size() else ""
	var cr: int = _wfc["rect"]
	if cr >= 0 and not is_nan(f[base + cr]):
		var cy: int = _wfc["y"]
		var y := f[base + cy]
		var r := [f[base + cr], f[base + cr + 1], f[base + cr + 2], f[base + cr + 3]]
		var depth := 0.0
		if OPEN_KINDS.has(kind):
			depth = FLOOR_T
		elif SLAB_KINDS.has(kind):
			depth = _slab
		var parts: Array = [r]
		if at_start and kind == "floor":
			for op in _openings:
				if absf(float(op[1]) - y) > OPEN_TOL:
					continue
				var nxt: Array = []
				for p in parts:
					var m := _minus(p, op[0])
					if m.size() != 1 or m[0] != p:
						_cnt["cut"] += 1
					nxt.append_array(m)
				parts = nxt
		for p in parts:
			_n_flat(buf, p, y, depth)
		if at_start:
			_cnt["floors"] += 1
		else:
			_cnt["late_floors_built"] = int(_cnt.get("late_floors_built", 0)) + 1
		return
	var c0: int = _wfc["p0"]
	var c1: int = _wfc["p1"]
	var cw: int = _wfc["width"]
	if c0 < 0 or c1 < 0 or cw < 0 or is_nan(f[base + c0]):
		return
	var p0 := Vector3(f[base + c0], f[base + c0 + 1], f[base + c0 + 2])
	var p1 := Vector3(f[base + c1], f[base + c1 + 1], f[base + c1 + 2])
	var src := _ramp_source(Plan.row_text(t, i, "id"))
	var risers: int = src[0]
	if risers <= 0:
		risers = _risers_from_rise(absf(p1.y - p0.y))
	var depth := RAMP_T if kind == CORNER_KIND else (float(src[1]) if not is_nan(src[1]) else _slab)
	_n_ramp(buf, p0, p1, f[base + cw], risers, depth, NAN)
	if at_start:
		_cnt["ramps"] += 1
	else:
		_cnt["late_ramps"] += 1


## [risers, slab] of the piece a ramp was made from, by its id: "TABLE:INDEX" (a generic piece table
## with a "risers" field) or "CORNER_K#fJ" (flight J of corner flight K). [0, NaN] when unknown.
func _ramp_source(id: String) -> Array:
	var c := id.find(":")
	if c > 0:
		var key := id.substr(0, c)
		var idx := id.substr(c + 1)
		if not idx.is_valid_int():
			return [0, NAN]
		var i := int(idx)
		if not _src.has(key):
			# the pack's rows when the plan has that table packed, else the JSON's own list
			if Plan.packed_keys().has(key):
				_src[key] = Plan.rows(key)
			else:
				_src[key] = Plan.items(key)
		var s = _src[key]
		if s is Dictionary:
			var r := Plan.row_f(s, i, "risers")
			var sl := Plan.row_f(s, i, "slab")
			return [0 if is_nan(r) else int(r), sl]
		if s is Array and i >= 0 and i < (s as Array).size() and s[i] is Dictionary:
			var d: Dictionary = s[i]
			return [int(d.get("risers", 0)) if d.get("risers", null) != null else 0,
				float(d["slab"]) if d.get("slab", null) != null else NAN]
		return [0, NAN]
	var h := id.find("#f")
	if id.begins_with("CORNER_") and h > 0:
		var ks := id.substr(7, h - 7)
		var js := id.substr(h + 2)
		if ks.is_valid_int() and js.is_valid_int() and _corner.has(int(ks)):
			var fl = _corner[int(ks)].get("flights", [])
			var j := int(js)
			if fl is Array and j >= 0 and j < fl.size() and fl[j] is Dictionary and fl[j].get("risers", null) != null:
				return [int(fl[j]["risers"]), NAN]
	return [0, NAN]


## The riser count of a flight of this rise from constants.riser_max; 0 (no shift) without it.
func _risers_from_rise(rise: float) -> int:
	_cnt["no_risers"] += 1
	if _riser_max <= 0.0:
		return 0
	return maxi(1, ceili(rise / _riser_max - 0.001))


## Barriers: those of a start kind or standing on a start level now, the rest into the late lists.
func _start_barriers(start: Dictionary) -> void:
	var t := _bt
	var n := int(t.get("n", 0))
	if n == 0:
		return
	var f: PackedFloat32Array = t["f"]
	var w := int(t["w"])
	var ck := Plan.col(t, "kind")
	var cp := Plan.col(t, "piece")
	var cy0 := Plan.col(t, "y0")
	var cwh := Plan.col(t, "when")
	var kinds: PackedStringArray = (t["legend"] as Dictionary).get("kind", PackedStringArray())
	var is_start := PackedByteArray()
	is_start.resize(kinds.size())
	for k in kinds.size():
		is_start[k] = 1 if START_BARRIERS.has(kinds[k]) else 0
	var c_rail := Plan.code(t, "when", "railway")
	var c_norail := Plan.code(t, "when", "no_railway")
	var pids := _pid_codes(t)
	var lists: Array = []
	var skip := PackedByteArray()
	skip.resize(pids.size() + 1)
	for k in pids.size() + 1:
		var id := pids[k] if k < pids.size() and pids[k] != "" else REST
		skip[k] = 1 if _skip.has(id) else 0
		lists.append(_late_of(id)["bars"] if skip[k] == 0 else [])
	var nl := _levels.size()
	for i in n:
		var base := i * w
		if cwh >= 0:
			var wc := int(f[base + cwh])
			if (wc == c_rail and c_rail >= 0 and not _rail) or (wc == c_norail and c_norail >= 0 and _rail):
				continue
		var pc := int(f[base + cp]) if cp >= 0 else -1
		if pc < 0 or pc >= pids.size():
			pc = pids.size()
		if skip[pc] == 1:
			continue
		var kc := int(f[base + ck]) if ck >= 0 else -1
		var now := kc >= 0 and kc < kinds.size() and is_start[kc] == 1
		if not now and cy0 >= 0 and nl > 0:
			var y0 := f[base + cy0]
			var j := _levels.bsearch(y0 - LEVEL_BELOW)
			now = j < nl and _levels[j] <= y0 + LEVEL_ABOVE
		if now:
			var id := pids[pc] if pc < pids.size() and pids[pc] != "" else REST
			_bar_row(_buf_of(start, id), i)
			_cnt["bars"] += 1
		else:
			(lists[pc] as Array).append(i)
			_cnt["late_bars"] += 1


func _bar_row(buf: Buf, i: int) -> void:
	if not _prism_row(buf.t, _bt, i, _btc).is_empty():
		_paint(buf, COL_BLOCK)


## The crown (guild steps, podium with the apron, guild hall, bar, summit garden pieces on the deck),
## the gallery columns, the well passages and exits.
func _start_extras(start: Dictionary) -> void:
	var cr := Plan.crown()
	var sb := _buf_of(start, _summit)
	var gs = cr.get("guild_steps", null)
	var deck := NAN
	var top := NAN
	if gs is Dictionary and gs.get("y", null) is Array and (gs["y"] as Array).size() == 2:
		deck = float(gs["y"][0])
		top = float(gs["y"][1])
		for p in gs.get("pieces", []):
			if not (p is Dictionary):
				continue
			var k := String(p.get("kind", ""))
			if k == "flight":
				if _dict_flight(sb, p, deck):
					_cnt["crown"] += 1
			elif k == "landing":
				var r = p.get("rect", null)
				if r is Array and r.size() == 4 and p.get("y1", null) != null:
					_n_box(sb, r, deck - SLAB_GAP, float(p["y1"]), COL_FLOOR)
					_cnt["crown"] += 1
	var tm = cr.get("temple", null)
	if tm is Dictionary:
		var pod = tm.get("podium", null)
		if pod is Array and pod.size() == 4 and not is_nan(deck):
			_n_box(sb, pod, deck - SLAB_GAP, top, COL_FLOOR)      # its top is the apron before the door
			_cnt["crown"] += 1
		var r = tm.get("rect", null)
		if r is Array and r.size() == 4 and tm.get("y0", null) != null and tm.get("y1", null) != null:
			_n_box(sb, r, float(tm["y0"]), float(tm["y1"]), COL_BLOCK)
			_cnt["crown"] += 1
	var bar = cr.get("bar", null)
	if bar is Dictionary and bar.get("rect", null) is Array and bar.get("y0", null) != null and bar.get("y1", null) != null:
		_n_box(sb, bar["rect"], float(bar["y0"]), float(bar["y1"]), COL_BLOCK)
		_cnt["crown"] += 1
	var garden = cr.get("summit_garden", [])
	if garden is Array:
		var foot := deck
		if is_nan(foot):
			for p in garden:
				if p is Dictionary and p.get("y0", null) != null:
					foot = minf(foot, float(p["y0"])) if not is_nan(foot) else float(p["y0"])
		for p in garden:
			if not (p is Dictionary) or not (p.get("rect", null) is Array) or p.get("y0", null) == null or p.get("y1", null) == null:
				continue
			if absf(float(p["y0"]) - foot) <= STAND_TOL:
				_n_box(sb, p["rect"], float(p["y0"]) - SLAB_GAP, float(p["y1"]), COL_BLOCK)
				_cnt["crown"] += 1
	# gallery columns: solids standing on the palm galleries
	var gc := Plan.items("gallery_columns")
	for i in gc.size():
		var p = gc[i]
		if p is Dictionary and p.get("rect", null) is Array and p.get("y0", null) != null and p.get("y1", null) != null:
			var id := String(_owner.get("gallery_columns", {}).get(i, REST))
			if _skip.has(id):
				continue
			_n_box(_buf_of(start, id), p["rect"], float(p["y0"]), float(p["y1"]), COL_BLOCK)
			_cnt["crown"] += 1
	# the wells' passages from the hall floors and galleries, the exits at the top
	var wl := Plan.items("wells")
	for i in wl.size():
		var wv = wl[i]
		if not (wv is Dictionary):
			continue
		var id := String(_owner.get("wells", {}).get(i, REST))
		if _skip.has(id):
			continue
		var buf := _buf_of(start, id)
		for ps in wv.get("passages", []):
			if ps is Dictionary and ps.get("rect", null) is Array and ps.get("y", null) != null:
				_n_flat(buf, ps["rect"], float(ps["y"]), FLOOR_T)
				_cnt["floors"] += 1
		var ex = wv.get("exit", null)
		if ex is Dictionary and ex.get("y", null) != null:
			for key in ["landing", "passage"]:
				var r = ex.get(key, null)
				if r is Array and r.size() == 4:
					_n_flat(buf, r, float(ex["y"]), FLOOR_T)
					_cnt["floors"] += 1


## A flight given as a piece record (rect, axis, y_at_lo, y_at_hi, risers): the walk ramp and a
## solid under the stair line down to y_base.
func _dict_flight(buf: Buf, p: Dictionary, y_base: float) -> bool:
	var r = p.get("rect", null)
	if not (r is Array and r.size() == 4) or p.get("y_at_lo", null) == null or p.get("y_at_hi", null) == null:
		return false
	var x0 := float(r[0])
	var x1 := float(r[1])
	var z0 := float(r[2])
	var z1 := float(r[3])
	var ylo := float(p["y_at_lo"])
	var yhi := float(p["y_at_hi"])
	var p0: Vector3
	var p1: Vector3
	var width: float
	if String(p.get("axis", "z")) == "x":
		p0 = Vector3(x0, ylo, (z0 + z1) * 0.5)
		p1 = Vector3(x1, yhi, (z0 + z1) * 0.5)
		width = z1 - z0
	else:
		p0 = Vector3((x0 + x1) * 0.5, ylo, z0)
		p1 = Vector3((x0 + x1) * 0.5, yhi, z1)
		width = x1 - x0
	var n := int(p["risers"]) if p.get("risers", null) != null else _risers_from_rise(absf(yhi - ylo))
	_n_ramp(buf, p0, p1, width, n, 0.0, y_base)
	return true


# -------------------------------------------------------------------------------------------
# the walk lists' triangles (each appends to buf.t and, with the debug draw, its colours)

## Colour every triangle buf.t gained since the last call (debug draw only).
func _paint(buf: Buf, col: Color) -> void:
	if not _debug:
		return
	var nt := floori(buf.t.size() / 3.0)
	while buf.c.size() < nt:
		buf.c.append(col)


## A flat floor rect r at y: the face, and a slab `depth` deep under it when depth > 0.
func _n_flat(buf: Buf, r: Array, y: float, depth: float) -> void:
	var x0 := float(r[0])
	var x1 := float(r[1])
	var z0 := float(r[2])
	var z1 := float(r[3])
	if x1 - x0 < SLIVER or z1 - z0 < SLIVER:
		return
	_face4(buf.t, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1))
	if depth > 0.0:
		var ys := y - SLAB_GAP
		var yb := y - depth
		_box8(buf.t, Vector3(x0, yb, z0), Vector3(x1, yb, z0), Vector3(x1, yb, z1), Vector3(x0, yb, z1),
			Vector3(x0, ys, z0), Vector3(x1, ys, z0), Vector3(x1, ys, z1), Vector3(x0, ys, z1))
	_paint(buf, COL_FLOOR)


## A closed box over plan rect r from y0 to y1 (top and sides; the top is walkable where reachable).
func _n_box(buf: Buf, r: Array, y0: float, y1: float, col: Color) -> void:
	if not (r is Array) or r.size() != 4 or y1 - y0 < 0.01:
		return
	var x0 := float(r[0])
	var x1 := float(r[1])
	var z0 := float(r[2])
	var z1 := float(r[3])
	_box8(buf.t, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1),
		Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1))
	_paint(buf, col)


## A flight from p0 to p1 (the stair line's ends at the middle of the flight, any order), width
## wide, n risers. The walk ramp is the line moved half a tread down the flight (prim.step_walk:
## the treads' noses stand half a rise over the walker's feet); a flat strip of half a tread at the
## top meets the upper floor; under the line a closed wedge `depth` deep, or a solid down to y_base.
func _n_ramp(buf: Buf, p0: Vector3, p1: Vector3, width: float, n: int, depth: float, y_base: float) -> void:
	var lo := p0 if p0.y <= p1.y else p1
	var hi := p1 if p0.y <= p1.y else p0
	var d := Vector2(hi.x - lo.x, hi.z - lo.z)
	var l := d.length()
	if l < 1e-3 or width < SLIVER:
		return
	var u := d / l
	var s := Vector3(-u.y, 0.0, u.x) * (width * 0.5)
	var back := Vector3(u.x, 0.0, u.y) * (l / float(n) * 0.5 if n > 0 else 0.0)   # half a tread
	var a := lo - back
	var c := hi - back
	_face4(buf.t, a - s, c - s, c + s, a + s)
	_paint(buf, COL_RAMP)
	if n > 0:
		_face4(buf.t, c - s, hi - s, hi + s, c + s)
	# the solid under the stair line itself
	var g := Vector3.DOWN * RAMP_GAP
	var t0 := lo - s + g
	var t1 := hi - s + g
	var t2 := hi + s + g
	var t3 := lo + s + g
	if not is_nan(y_base):
		_box8(buf.t, Vector3(t0.x, y_base, t0.z), Vector3(t1.x, y_base, t1.z), Vector3(t2.x, y_base, t2.z),
			Vector3(t3.x, y_base, t3.z), t0, t1, t2, t3)
	elif depth > 0.0:
		var dn := Vector3.DOWN * depth
		_box8(buf.t, lo - s + dn, hi - s + dn, hi + s + dn, lo + s + dn, t0, t1, t2, t3)
	_paint(buf, COL_RAMP if n > 0 else COL_FLOOR)


## A wall along a walk edge a -> b (points on the floor): one upright face (collided from both
## sides) from WALL_SINK under the floor to h over it.
func _n_wall(buf: Buf, a: Vector3, c: Vector3, h: float) -> void:
	if a.distance_to(c) < SLIVER or h <= 0.0:
		return
	var dn := Vector3.DOWN * WALL_SINK
	var up := Vector3.UP * h
	buf.t.append_array(PackedVector3Array([a + dn, c + dn, c + up, a + dn, c + up, a + up]))
	_paint(buf, COL_BLOCK)


## Make the bodies of one group in the chosen form (and its debug mesh). Returns the body count.
func _emit(id: String, buf: Buf) -> int:
	if buf.t.is_empty():
		return 0
	var nb := 0
	var g := [{"id": id, "tris": buf.t}]
	if _form == "concave" or _form == "both":
		nb += _make_concave(g)
	if _form == "server" or _form == "both":
		nb += _make_server(g)
	if _debug:
		_debug_mesh(id, buf)
	_bodies += nb
	_tris += floori(buf.t.size() / 3.0)
	return nb


## The debug draw of one group: its own triangles, lifted DEBUG_LIFT, unshaded and see-through.
func _debug_mesh(id: String, buf: Buf) -> void:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.disable_fog = true
	var v := PackedVector3Array()
	v.resize(buf.t.size())
	var cols := PackedColorArray()
	cols.resize(buf.t.size())
	var lift := Vector3.UP * DEBUG_LIFT
	for i in buf.t.size():
		v[i] = buf.t[i] + lift
		var k := floori(i / 3.0)
		cols[i] = buf.c[k] if k < buf.c.size() else COL_BLOCK
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "navdebug_" + id
	mi.mesh = m
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi, true)


# -------------------------------------------------------------------------------------------
# the slicer: the late colliders, piece by piece, nearest first, SLICE_MS per frame

## Runs one frame's slice (Slicer._process).
func _slice() -> void:
	if _phase >= 2:
		return
	var t0 := Time.get_ticks_usec()
	var end := t0 + int(SLICE_MS * SLICE_AIM * 1000.0)
	if _phase == 0:
		if _prep_step(end):
			_phase = 1
			_start_order()
	if _phase == 1 and Time.get_ticks_usec() < end:
		if _build_step(t0, end):
			_phase = 2
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_frames += 1
	_slice_max = maxf(_slice_max, ms)
	_slice_sum += ms
	if _phase == 2:
		_report()


## Sorts the rows the start left (walls, spines, lintels) into the late lists of their piece.
## True when done.
func _prep_step(end: int) -> bool:
	while true:
		if _prep == 0:
			# walk edges without a barrier: the rock walls of the edge scan
			var t := _we
			var n := int(t.get("n", 0))
			if n == 0 or Plan.col(t, "a") < 0:
				_prep = 1
				_cur = 0
				continue
			var f: PackedFloat32Array = t["f"]
			var w := int(t["w"])
			var cb := Plan.col(t, "bar")
			var cp := Plan.col(t, "piece")
			var pids := _pid_codes(t)
			var stop := mini(n, _cur + PREP_ROWS)
			for i in range(_cur, stop):
				var base := i * w
				if cb >= 0 and not is_nan(f[base + cb]):
					continue
				var pc := int(f[base + cp]) if cp >= 0 else -1
				var id := pids[pc] if pc >= 0 and pc < pids.size() and pids[pc] != "" else REST
				if _skip.has(id):
					continue
				_late_of(id)["edges"].append(i)
				_cnt["late_walls"] += 1
			_cur = stop
			if _cur >= n:
				_prep = 1
				_cur = 0
		elif _prep == 1:
			# band pieces: spines and lintels are blockers
			var t: Dictionary = Plan.rows("band_pieces") if Plan.packed_keys().has("band_pieces") else {}
			if t.is_empty():
				_prep_items_band()
				_prep = 2
				continue
			var n := int(t.get("n", 0))
			var f: PackedFloat32Array = t["f"]
			var w := int(t["w"])
			var ck := Plan.col(t, "kind")
			var c_sp := Plan.code(t, "kind", "spine")
			var c_li := Plan.code(t, "kind", "lintel")
			var own: Dictionary = _owner.get("band_pieces", {})
			var stop := mini(n, _cur + PREP_ROWS)
			if ck >= 0:
				for i in range(_cur, stop):
					var kc := int(f[i * w + ck])
					if (kc == c_sp and c_sp >= 0) or (kc == c_li and c_li >= 0):
						var id := String(own.get(i, REST))
						if not _skip.has(id):
							_late_of(id)["boxes"].append(Vector2i(0, i))
							_cnt["late_boxes"] += 1
			_cur = stop
			if _cur >= n or ck < 0:
				_prep = 2
				_cur = 0
		elif _prep == 2:
			# the lintels table (small, JSON)
			var li := Plan.items("lintels")
			var own: Dictionary = _owner.get("lintels", {})
			for i in li.size():
				var id := String(own.get(i, REST))
				if not _skip.has(id):
					_late_of(id)["boxes"].append(Vector2i(1, i))
					_cnt["late_boxes"] += 1
			_prep = 3
			return true
		if Time.get_ticks_usec() >= end:
			return false
	return true


## The band pieces' spines and lintels when the plan holds that table as JSON (no pack).
func _prep_items_band() -> void:
	var bp := Plan.items("band_pieces")
	var own: Dictionary = _owner.get("band_pieces", {})
	for i in bp.size():
		var p = bp[i]
		if p is Dictionary and String(p.get("kind", "")) in ["spine", "lintel"]:
			var id := String(own.get(i, REST))
			if not _skip.has(id):
				_late_of(id)["boxes"].append(Vector2i(2, i))
				_cnt["late_boxes"] += 1


## The order of the late pieces: nearest to the camera first (local frame; REST and pieces without
## a box first).
func _start_order() -> void:
	_ref = Vector3.ZERO
	var cam: Camera3D = _root.get_viewport().get_camera_3d() if _root.is_inside_tree() else null
	if cam != null:
		_ref = _root.global_transform.affine_inverse() * cam.global_position
	var arr: Array = []
	for id in _late:
		var d := 0.0
		if _aabb.has(id):
			var bx: AABB = _aabb[id]
			var q := _ref.clamp(bx.position, bx.end)
			d = q.distance_to(_ref)
		_dist[id] = d
		arr.append([d, String(id)])
	arr.sort_custom(func(x, y): return x[0] < y[0])
	for e in arr:
		_order.append(e[1])


## Builds late items from the cursor on until the clock says stop; a body per piece part. True when
## every piece is in.
func _build_step(t0: int, end: int) -> bool:
	var lists := ["floors", "bars", "edges", "boxes"]
	while _pk < _order.size():
		var id: String = _order[_pk]
		var lw: Dictionary = _late[id]
		if _buf == null:
			_buf = Buf.new()
		while _ps < lists.size():
			var items: Array = lw[lists[_ps]]
			while _pj < items.size():
				var est := t0 + int(float(_buf.t.size()) / 3.0 * _flush_us)
				if Time.get_ticks_usec() + (est - t0) >= end and not _buf.t.is_empty():
					_flush(id)
					return false
				_late_item(_ps, items[_pj])
				_pj += 1
			_ps += 1
			_pj = 0
		_flush(id)
		_done_at[id] = float(Time.get_ticks_usec() - _t_start) / 1e6
		_pk += 1
		_ps = 0
		_pj = 0
		_pbody = 0
		if Time.get_ticks_usec() >= end:
			return _pk >= _order.size()
	return true


## One late item into the current buffer.
func _late_item(list: int, item) -> void:
	if list == 0:
		_floor_row(_buf, int(item), false)
	elif list == 1:
		_bar_row(_buf, int(item))
	elif list == 2:
		_edge_row(_buf, int(item))
	else:
		_box_item(_buf, item as Vector2i)


## Walk edge row i as a wall.
func _edge_row(buf: Buf, i: int) -> void:
	var t := _we
	var f: PackedFloat32Array = t["f"]
	var base := i * int(t["w"])
	var ca := Plan.col(t, "a")
	var cb := Plan.col(t, "b")
	var ch := Plan.col(t, "h")
	if ca < 0 or cb < 0:
		return
	var a := Vector3(f[base + ca], f[base + ca + 1], f[base + ca + 2])
	var c := Vector3(f[base + cb], f[base + cb + 1], f[base + cb + 2])
	var h := f[base + ch] if ch >= 0 else NAN
	if is_nan(h) or is_nan(a.x) or is_nan(c.x):
		return
	_n_wall(buf, a, c, h)


## A blocker box: Vector2i(table, index), table 0 band_pieces rows, 1 lintels[], 2 band_pieces items.
func _box_item(buf: Buf, it: Vector2i) -> void:
	if it.x == 0:
		var t: Dictionary = Plan.rows("band_pieces")
		var cr := Plan.col(t, "rect")
		var y0 := Plan.row_f(t, it.y, "y0")
		var y1 := Plan.row_f(t, it.y, "y1")
		if cr < 0 or is_nan(y0) or is_nan(y1):
			return
		var f: PackedFloat32Array = t["f"]
		var base := it.y * int(t["w"]) + cr
		_n_box(buf, [f[base], f[base + 1], f[base + 2], f[base + 3]], y0, y1, COL_BLOCK)
		return
	var src := Plan.items("lintels") if it.x == 1 else Plan.items("band_pieces")
	if it.y < 0 or it.y >= src.size() or not (src[it.y] is Dictionary):
		return
	var p: Dictionary = src[it.y]
	if p.get("rect", null) is Array and p.get("y0", null) != null and p.get("y1", null) != null:
		_n_box(buf, p["rect"], float(p["y0"]), float(p["y1"]), COL_BLOCK)


## Makes the body of the current buffer (piece id, part k) and measures its cost per triangle.
func _flush(id: String) -> void:
	if _buf == null or _buf.t.is_empty():
		return
	var nt := floori(_buf.t.size() / 3.0)
	var t0 := Time.get_ticks_usec()
	_late_bodies += _emit("%s_%d" % [id, _pbody], _buf)
	var us := float(Time.get_ticks_usec() - t0)
	_flush_us = maxf(_flush_us, us / float(maxi(nt, 1)))   # the dearest body so far (never under the guess)
	_late_tris += nt
	_pbody += 1
	_buf = Buf.new()


## The "complete" line, the slice times and the reach margin.
func _report() -> void:
	var run := 0.0
	var ps = load(PLAYER)
	if ps is Script:
		run = float((ps as Script).get_script_constant_map().get("RUN_SPEED", 0.0))
	print("[gardens] nav: complete, %d bodies, %d triangles in %d frames" % [_bodies, _tris, _frames])
	var worst := INF
	var worst_id := ""
	var near_t := 0.0
	var near_ids: Array = []
	for id in _done_at:
		var d: float = _dist.get(id, 0.0)
		var ts: float = _done_at[id]
		if d <= 0.0:
			near_t = maxf(near_t, ts)
			near_ids.append(id)
			continue
		var m := d - run * ts
		if m < worst:
			worst = m
			worst_id = id
	print("[gardens] nav late: %d bodies, %d triangles (%d floors, %d ramps, %d barriers, %d walls, %d spine and lintel boxes); slices max %.2f ms, sum %.1f ms; %d ramps without a riser count" % [
		_late_bodies, _late_tris, int(_cnt.get("late_floors_built", 0)), _cnt["late_ramps"], _cnt["late_bars"],
		_cnt["late_walls"], _cnt["late_boxes"], _slice_max, _slice_sum, _cnt["no_risers"]])
	print("[gardens] nav order: from the camera at local (%.0f, %.0f, %.0f); pieces around it (%s) in by %.3f s; smallest reach margin %.1f m (%s at %.1f m, in by %.3f s; walker run speed %.1f m/s)" % [
		_ref.x, _ref.y, _ref.z, ", ".join(PackedStringArray(near_ids)) if not near_ids.is_empty() else "none", near_t,
		worst if worst < INF else 0.0, worst_id, float(_dist.get(worst_id, 0.0)), float(_done_at.get(worst_id, 0.0)), run])


# -------------------------------------------------------------------------------------------
# --gardens-nav-check=1: every walk floor and walk edge has a floor under it in the physics space

## Runs one physics frame's part of the self-test (Slicer._physics_process).
func _check_step(node: Node3D) -> void:
	if not _check or _phase < 2 or _ck.get("done", false):
		return
	if _check_wait < CHECK_WAIT:
		_check_wait += 1
		return
	if _ck.is_empty():
		_ck = {"stage": 0, "i": 0, "rays": [0, 0], "pass": [0, 0], "fail": [0, 0], "items": [0, 0],
			"bad": [], "by_kind": {}, "by_piece": {}, "worst": 0.0, "ms": 0.0, "frames": 0,
			"q": PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, LAYER)}
	var t0 := Time.get_ticks_usec()
	var end := t0 + int(CHECK_MS * 1000.0)
	var space := node.get_world_3d().direct_space_state
	var xf := _root.global_transform
	var inv := xf.affine_inverse()
	var q: PhysicsRayQueryParameters3D = _ck["q"]
	var st: int = _ck["stage"]
	while st < 2 and Time.get_ticks_usec() < end:
		var t := _wf if st == 0 else _we
		var n := int(t.get("n", 0))
		var i: int = _ck["i"]
		if i >= n:
			st += 1
			_ck["stage"] = st
			_ck["i"] = 0
			continue
		var samples := _floor_samples(i) if st == 0 else _edge_samples(i)
		_ck["i"] = i + 1
		if samples.is_empty():
			continue
		_ck["items"][st] += 1
		var ok := true
		var miss := ""
		for s in samples:
			var p: Vector3 = s
			q.from = xf * (p + Vector3.UP * CHECK_UP)
			q.to = xf * (p + Vector3.DOWN * CHECK_DOWN)
			var hit := space.intersect_ray(q)
			_ck["rays"][st] += 1
			if hit.is_empty():
				ok = false
				miss = "no floor at (%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]
				break
			var hy: float = (inv * (hit["position"] as Vector3)).y
			if absf(hy - p.y) > CHECK_TOL:
				ok = false
				miss = "hit at y %.2f, data %.2f, at (%.2f, %.2f)" % [hy, p.y, p.x, p.z]
				_ck["worst"] = maxf(_ck["worst"], absf(hy - p.y))
				break
		if ok:
			_ck["pass"][st] += 1
		else:
			_ck["fail"][st] += 1
			var kind := Plan.row_text(t, i, "kind")
			var piece := Plan.row_text(t, i, "piece")
			var id := Plan.row_text(_wf, i, "id") if st == 0 else "walk_edges:%d" % i
			var bk: Dictionary = _ck["by_kind"]
			var kk := ("floor " if st == 0 else "edge ") + kind
			bk[kk] = int(bk.get(kk, 0)) + 1
			var bp: Dictionary = _ck["by_piece"]
			bp[piece] = int(bp.get(piece, 0)) + 1
			if (_ck["bad"] as Array).size() < CHECK_PRINT:
				(_ck["bad"] as Array).append("%s (%s, piece %s): %s" % [id, kind, piece, miss])
	_ck["ms"] += float(Time.get_ticks_usec() - t0) / 1000.0
	_ck["frames"] += 1
	if st >= 2:
		_ck["done"] = true
		print("[gardens] nav check: walk floors %d (%d rays): %d pass, %d fail; walk edges %d (%d rays): %d pass, %d fail; tolerance %.2f m; %d samples skipped in the openings nav cuts; %.0f ms over %d physics frames" % [
			_ck["items"][0], _ck["rays"][0], _ck["pass"][0], _ck["fail"][0],
			_ck["items"][1], _ck["rays"][1], _ck["pass"][1], _ck["fail"][1], CHECK_TOL,
			int(_ck.get("in_openings", 0)), _ck["ms"], _ck["frames"]])
		if _ck["fail"][0] + _ck["fail"][1] > 0:
			print("[gardens] nav check fails by kind: %s" % str(_ck["by_kind"]))
			print("[gardens] nav check fails by piece: %s" % str(_ck["by_piece"]))
			for line in _ck["bad"]:
				print("[gardens] nav check FAIL %s" % line)


## Sample points (local, at the data's height) of walk floor row i: 5 on a flat rect (centre and
## the four quarter points), 3 along a ramp's middle line. [] for a floor of a skipped piece.
func _floor_samples(i: int) -> Array:
	var t := _wf
	if _skip.has(Plan.row_text(t, i, "piece")):
		return []
	var f: PackedFloat32Array = t["f"]
	var base := i * int(t["w"])
	var cr := Plan.col(t, "rect")
	var out: Array = []
	if cr >= 0 and not is_nan(f[base + cr]):
		var y := f[base + Plan.col(t, "y")]
		var x0 := f[base + cr]
		var x1 := f[base + cr + 1]
		var z0 := f[base + cr + 2]
		var z1 := f[base + cr + 3]
		for uv in [Vector2(0.5, 0.5), Vector2(0.25, 0.25), Vector2(0.75, 0.25), Vector2(0.25, 0.75), Vector2(0.75, 0.75)]:
			var p := Vector3(lerpf(x0, x1, uv.x), y, lerpf(z0, z1, uv.y))
			if _in_opening(p):
				_ck["in_openings"] = int(_ck.get("in_openings", 0)) + 1
				continue
			out.append(p)
		return out
	var c0 := Plan.col(t, "p0")
	var c1 := Plan.col(t, "p1")
	if c0 < 0 or c1 < 0 or is_nan(f[base + c0]):
		return out
	var p0 := Vector3(f[base + c0], f[base + c0 + 1], f[base + c0 + 2])
	var p1 := Vector3(f[base + c1], f[base + c1 + 1], f[base + c1 + 2])
	for k in [0.25, 0.5, 0.75]:
		out.append(p0.lerp(p1, k))
	return out


## True when p lies in one of the openings cut out of the start floors at its height (the data's
## floor rect covers it, nav leaves it open on purpose).
func _in_opening(p: Vector3) -> bool:
	for op in _openings:
		var r: Array = op[0]
		if absf(float(op[1]) - p.y) <= OPEN_TOL and p.x > float(r[0]) and p.x < float(r[1]) \
				and p.z > float(r[2]) and p.z < float(r[3]):
			return true
	return false


## Sample points of walk edge row i: 3 along it, CHECK_IN in from the edge (against n), at the
## edge's height there.
func _edge_samples(i: int) -> Array:
	var t := _we
	if _skip.has(Plan.row_text(t, i, "piece")):
		return []
	var f: PackedFloat32Array = t["f"]
	var base := i * int(t["w"])
	var ca := Plan.col(t, "a")
	var cb := Plan.col(t, "b")
	var cn := Plan.col(t, "n")
	if ca < 0 or cb < 0 or is_nan(f[base + ca]):
		return []
	var a := Vector3(f[base + ca], f[base + ca + 1], f[base + ca + 2])
	var c := Vector3(f[base + cb], f[base + cb + 1], f[base + cb + 2])
	var inn := Vector3.ZERO
	if cn >= 0 and not is_nan(f[base + cn]):
		inn = -Vector3(f[base + cn], 0.0, f[base + cn + 1]) * CHECK_IN
	var out: Array = []
	for k in [0.25, 0.5, 0.75]:
		var p := a.lerp(c, k) + inn
		if _in_opening(p):
			_ck["in_openings"] = int(_ck.get("in_openings", 0)) + 1
			continue
		out.append(p)
	return out


## The node that runs the late slices (each frame) and the self-test (each physics frame). It keeps
## this region alive while it is in the tree; freed with the region's root.
class Slicer extends Node3D:
	var nav = null

	func _process(_dt: float) -> void:
		if nav != null:
			nav._slice()

	func _physics_process(_dt: float) -> void:
		if nav != null:
			nav._check_step(self)
