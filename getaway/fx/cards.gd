extends RefCounted
## THE HOP: CARDS (fx owner, hall effects; getaway/DESIGN.md sections 4, 5, 7;
## notes: getaway/notes/fx_hall.md). v2, after the art director's review.
##
## The car hops the poker table under the chandelier (Path.EVENTS takeoff / apex / landing).
##   T1 hit or pending: as the car's nose passes over them the downwash skids the cards on the
##     felt; once its pivot is past they are drawn up into its wake: ONE diagonal arc from the
##     felt up and forward after the tail, densest low, thinning high (the strongest wash goes
##     highest AND furthest forward). 14 cards (4 large hero cards that come toward the side the
##     cameras stand on, a tail of 10 smaller ones) and 5 chips that hop off the felt.
##   T1 miss: the belly ploughs the near rim: a hard, low burst SIDEWAYS off the rim (little
##     forward), the same cards and chips plus three whisky glasses; when the roof ticks the
##     chandelier's lowest tier a handful of amber slivers falls straight down (gone within 1.4 s).
##   Behind the airborne cards hangs one warm dust veil (#534237, about 0.25 alpha) that follows
##   the swarm's centre and spread, so the cards have a ground to read against.
##
## PURE: every piece moves in closed form from its own birth (story seconds since it was born):
##   skid (on the felt)  p = p0 + vs (1 - e^(-ks u)) / ks
##   rise (from u_a)     h += vh (1 - e^(-kh u')) / kh + a flutter sway,
##                       y = y0 + vt u' + (vy - vt)(1 - e^(-kv u')) / kv,  u' = u - u_a
##   orientation         a card's face normal rocks around a fixed SHOW direction (the side
##                       the hop's cameras stand on) by at most 38 degrees, precessing, and spins
##                       in its own plane: it never goes edge-on to SHOW (no 1 px scratches)
## Births, velocities, rise delays (pushed later until no piece meets the hull) and landing
## times are fixed in setup (seeded). update(c) reads only c.s and c.q["T1"] and rebuilds ONE
## surface mesh and ONE veil mesh. Flat final colours, no engine light.

const Path = preload("res://getaway/path.gd")

# ---- the table (casino/regions/centerpiece.gd, casino/regions/kit.gd) ----
const CD := 48.8
const T_RX := 2.06
const T_RZ := 1.5
const T_TOP := 1.45
const FELT_Y := 1.405
const CHAIR_OFF := 0.30
const RAIL_W := 0.26
const CHAIRS := [27.0, 53.0, 127.0, 153.0, 205.0, 226.0, 244.4, 270.0, 295.6, 324.4]
const HANDS := [0, 3, 5, 7, 8]
const GLASSES := [0, 3, 5, 8]
const PLAYER_CHAIR := 2
const DAIS_R := [5.9, 5.6, 5.3, 5.0]
const DAIS_STEP := 0.15

# ---- the pieces (drawn larger than life: a painting's cards, not a model's) ----
const CARD_TAIL := Vector2(0.055, 0.078)   ## half width, half length of a tail card
const CARD_HERO := Vector2(0.075, 0.106)   ## the four hero cards
const CARD_TH := 0.003                     ## half thickness
const N_CARDS := 14
const N_CHIPS := 5
const HERO_AT := [2, 5, 8, 11]             ## hero slots in birth order (spread along the arc)
const CHIP_R := 0.05
const CHIP_HH := 0.009
const GLASS_R := 0.05
const GLASS_H := 0.11

# ---- the two card colours (review: faces lit / shade / out of the light; ONE back colour) ----
const FACE_LIT := Color("#d9c59a")
const FACE_SHADE := Color("#a8936e")
const FACE_DARK := Color("#6f6250")        ## a face outside the chandelier's light
const BACK := Color("#6b2a26")             ## the felt's oxblood
const BACK_DARK := Color("#4a1f1c")        ## the same back out of the light
const EDGE := Color("#5e5344")
const CHIPS := [
	[Color("#2b2422"), Color("#1d1918")],
	[Color("#8e3a2a"), Color("#6e2a20")],
	[Color("#e2bd84"), Color("#c9a36c")],
	[Color("#cf8a45"), Color("#a8682e")],
]
const DRINK := Color("#c9782f")
const GLASS_TOP := Color("#8a6a52")
const VEIL := Color("#534237")             ## kit HAZE_WARM
const VEIL_A := 0.25

## the side the hop's cameras stand on (S10 low south-east, S11 east in profile, S12 high
## south): card faces rock around this, never more than TILT_MAX away. Retune if the cameras move.
const SHOW := Vector3(0.75, 0.25, 0.6)
const TILT_MAX := 0.66                     ## rad (38 deg)

# ---- light: the chandelier is the only light ----
const LAMP := Vector3(0.0, 6.0, -CD)
const CONE_TOP := 5.0                      ## the lowest tier's underside, about
const SHADE := Color("#10181d")
const LYING := Color("#1e2226")            ## a piece come to rest on the FLOOR, dimmed
const AMBIENT := 0.06
const WRAP := 0.3
const SLIVER_HOT := Color("#f6c27a")
const SLIVER_MID := Color("#d08e4d")
const SLIVER_DIM := Color("#83512f")

# ---- the chandelier's lowest tier (centerpiece TIERS[3]) ----
const PEND_R := 0.194
const PEND_Y0 := 4.92

enum {CARD, CHIP, GLASS, SLIVER}

const SEED_HIT := 7311
const SEED_MISS := 9127
const SETTLE := 0.45                       ## story s a piece landed on the floor takes to dim
const KS := 6.0                            ## skid drag on the felt

var d
var root: Node3D
var mi: MeshInstance3D
var vi: MeshInstance3D
var mesh: ArrayMesh
var vmesh: ArrayMesh
var sets: Dictionary = {}              ## "hit" / "miss" -> {pieces, s0, s1, a0, a1}
var s_end := 23.0
var _no_cull := AABB(Vector3(-40, -5, -120), Vector3(80, 40, 120))
var _e1 := Vector3.ZERO
var _e2 := Vector3.ZERO
var _show := Vector3.ZERO
var _groups: Dictionary = {}           ## "h" / "m" / "hm" -> getaway/hall/table.gd's dressing group node
var _chand: Node3D                      ## getaway/hall/table.gd's chandelier node (sways after the pass)
var _pivot := Vector3.ZERO


func setup(p_d) -> void:
	d = p_d
	if d.stage == null or d.stage.fx_hall == null:
		print("[getaway] cards: no hall set, effect off")
		return
	_frame()
	root = Node3D.new()
	root.name = "fx_cards"
	d.stage.fx_hall.add_child(root)
	mi = MeshInstance3D.new()
	mi.name = "pieces"
	mi.material_override = d.world.mats.get("surface")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = _no_cull
	mesh = ArrayMesh.new()
	mi.mesh = mesh
	root.add_child(mi)
	vi = MeshInstance3D.new()
	vi.name = "veil"
	vi.material_override = d.world.mats.get("overlay")
	vi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vi.custom_aabb = _no_cull
	vmesh = ArrayMesh.new()
	vi.mesh = vmesh
	root.add_child(vi)
	root.visible = false
	s_end = float(Path.EVENTS.get("climb", 23.07))
	sets["hit"] = _make_set(false)
	sets["miss"] = _make_set(true)
	var hr: Node = d.stage.hall_regions
	if hr != null:
		for g in ["h", "m", "hm"]:
			var n := hr.get_node_or_null("gw_table/dress_" + g)
			if n != null:
				_groups[g] = n
		_chand = hr.get_node_or_null("gw_table/chandelier") as Node3D
		if _chand != null:
			_pivot = _chand.get_meta("pivot", Vector3(0.0, 20.0, -CD))
	print("[getaway] cards: table dressing groups %s, chandelier sway %s" % [_groups.keys(), _chand != null])
	print("[getaway] cards: hit %d pieces s %.3f..%.3f, miss %d pieces s %.3f..%.3f" % [
		(sets["hit"]["pieces"] as Array).size(), sets["hit"]["s0"], sets["hit"]["s1"],
		(sets["miss"]["pieces"] as Array).size(), sets["miss"]["s0"], sets["miss"]["s1"]])


func _frame() -> void:
	_show = SHOW.normalized()
	_e1 = Vector3.UP.cross(_show).normalized()
	_e2 = _show.cross(_e1).normalized()


func update(c) -> void:
	if root == null:
		return
	var miss := String((c.q.get("T1", {}) as Dictionary).get("state", "")) == "miss"
	var st: Dictionary = sets["miss" if miss else "hit"]
	var s: float = c.s
	_table_items(miss, s)
	_sway(miss, s)
	if s < float(st["s0"]) or s > float(st["s1"]):
		root.visible = false
		return
	var g := Geo.new()
	for pc in st["pieces"]:
		_draw_piece(g, pc, s)
	mesh.clear_surfaces()
	vmesh.clear_surfaces()
	if g.v.is_empty():
		root.visible = false
		return
	g.commit(mesh)
	_veil(st, s)
	root.visible = true


func restart(_d) -> void:
	pass


func release(_d) -> void:
	if root != null:
		root.visible = false
	for g in _groups:
		if is_instance_valid(_groups[g]):
			(_groups[g] as Node3D).visible = true
	if is_instance_valid(_chand):
		_chand.transform = Transform3D.IDENTITY


## THE ROOM ANSWERS: the chandelier sways in the car's wake after it has passed under it (a damped
## swing about its stem's head, forward along the hall: the way the car went); harder in the miss,
## where the roof ticked its lowest tier. Closed form in the story time since the apex.
const SWAY_A := 0.010                  ## rad (about 15 cm at the lowest tier)
const SWAY_A_MISS := 0.024
const SWAY_W := TAU / 2.4
const SWAY_D := 0.55
const SWAY_RISE := 0.25                ## s: the wake reaches it a moment after the apex

func _sway(miss: bool, s: float) -> void:
	if not is_instance_valid(_chand):
		return
	var u: float = s - float(Path.EVENTS["apex"])
	var ang := 0.0
	if u > 0.0:
		ang = (SWAY_A_MISS if miss else SWAY_A) * exp(-SWAY_D * u) * sin(SWAY_W * u) * smoothstep(0.0, SWAY_RISE, u)
	var bas := Basis(Vector3(1, 0, 0), ang)
	_chand.transform = Transform3D(bas, _pivot - bas * _pivot)


## the casino's own dressing on the felt (getaway/hall/table.gd builds it in four groups: never
## flies, flies in the hit, in the miss, in both): a group whose pieces fly in this case is
## hidden from the case's first birth on (the flying pieces lie in its place until then). A pure
## function of the story time and the T1 result; on restart the next update shows it again.
func _table_items(miss: bool, s: float) -> void:
	if _groups.is_empty():
		return
	var s0: float = float(sets["miss" if miss else "hit"]["s0"])
	var gone: bool = s >= s0
	for g in _groups:
		var n = _groups[g]
		if not is_instance_valid(n):
			continue
		var flies: bool = g == "hm" or (g == "m" and miss) or (g == "h" and not miss)
		(n as Node3D).visible = not (flies and gone)


# =============================================================================================
# the pieces: where they lie, when they are born, how they fly

## a seat's frame as centerpiece.chair_xform: [origin, f toward the table, sd to the seat's right]
static func _seat(i: int) -> Array:
	var a: float = deg_to_rad(float(CHAIRS[i]))
	var rx: float = T_RX + CHAIR_OFF
	var rz: float = T_RZ + CHAIR_OFF
	var o := Vector3(cos(a) * rx, 0.6, -CD + sin(a) * rz)
	var f: Vector3 = -Vector3(cos(a) * rz, 0.0, sin(a) * rx).normalized()
	return [o, f, Vector3(-f.z, 0.0, f.x)]


## [position on the felt, yaw, kind, sub (cards: 1 lies face up; chips: colour), key: the
## casino dressing item it stands for (getaway/hall/table.gd hides that item once it flies; "" none)]
static func _places(rng: RandomNumberGenerator, miss: bool) -> Array:
	var out: Array = []
	var c := Vector3(0.0, FELT_Y, -CD)
	var po: Vector3 = _seat(PLAYER_CHAIR)[0]
	var up := Vector3(c.x - po.x, 0.0, c.z - po.z).normalized()
	var across := Vector3(-up.z, 0.0, up.x)
	var yaw_up := atan2(up.x, up.z)
	for k in 5:
		out.append([c + across * (float(k) - 2.0) * 0.15, yaw_up, CARD, 1, "board%d" % k])
	var dk: Vector3 = c + across * 0.62 + up * 0.10 + Vector3(0, 0.035, 0)
	for k in 6:
		out.append([dk + Vector3(0, 0.002 * k, 0), yaw_up + rng.randf_range(-0.2, 0.2), CARD, 0, "deck"])
	for i in CHAIRS.size():
		var se: Array = _seat(i)
		var f: Vector3 = se[1]
		var sd: Vector3 = se[2]
		var o: Vector3 = se[0]
		var edge: Vector3 = Vector3(o.x, FELT_Y, o.z) + f * (CHAIR_OFF + RAIL_W)
		var fy := atan2(f.x, f.z)
		if i == PLAYER_CHAIR or HANDS.has(i):
			out.append([edge + f * 0.20 - sd * 0.035, fy + 0.25, CARD, 0, "sc%d_0" % i])
			out.append([edge + f * 0.21 + sd * 0.05, fy - 0.2, CARD, 0, "sc%d_1" % i])
		if not HANDS.has(i):
			continue
		var pos: Vector3 = edge + f * 0.44 + sd * -0.04
		out.append([pos + Vector3(0, 0.04, 0), rng.randf() * TAU, CHIP, i % 4, "sx%d" % i])
		if miss and GLASSES.has(i) and i != 8:
			var away: float = -1.0 if (po - o).dot(sd) > 0.0 else 1.0
			out.append([edge + f * 0.17 + sd * 0.34 * away, 0.0, GLASS, 0, "gl%d" % i])
	var pot := [[-0.24, 0.26, 2], [-0.11, 0.31, 1], [0.03, 0.27, 3], [0.15, 0.33, 0], [0.26, 0.26, 2]]
	for mi in pot.size():
		var m: Array = pot[mi]
		out.append([c + across * float(m[0]) - up * float(m[1]) + Vector3(0, 0.013, 0), rng.randf() * TAU, CHIP, int(m[2]), "pot%d" % mi])
	for k in 6:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.3, 0.7)
		out.append([c + Vector3(cos(a) * T_RX * r, 0.002, sin(a) * T_RZ * r), rng.randf() * TAU, CARD, k % 2, ""])
	return out


## the story second at which point p is `reach` metres ahead of the car's pivot along its
## length (reach > 0: under the front; < 0: behind the pivot)
static func _reach_s(p: Vector3, reach: float, q: Dictionary, s_lo: float, s_hi: float) -> float:
	var f := func(s: float) -> float:
		var xf: Transform3D = Path.car(s, q)["xf"]
		return (xf.affine_inverse() * p).z + reach
	if float(f.call(s_lo)) >= 0.0:
		return s_lo
	if float(f.call(s_hi)) < 0.0:
		return s_hi
	var lo := s_lo
	var hi := s_hi
	for _i in 32:
		var m := 0.5 * (lo + hi)
		if float(f.call(m)) < 0.0:
			lo = m
		else:
			hi = m
	return hi


func _make_set(miss: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_MISS if miss else SEED_HIT
	var q := {"T1": "miss" if miss else "hit"}
	var s_take: float = Path.EVENTS["takeoff"]
	var s_land: float = Path.EVENTS["landing"]
	var s_scrape: float = Path.EVENTS["scrape_T1"]
	var places := _places(rng, miss)          # (advances rng exactly as _picked's own run)
	var pk: Array = _picked(miss)
	var pick: Array = pk[1]
	var cards: Array = pk[2]
	# births first (skid start), then the hero slots in birth order
	var born := {}
	for i in pick:
		var p0: Vector3 = places[i][0]
		if miss:
			born[i] = maxf(s_scrape + rng.randf_range(0.0, 0.04), _reach_s(p0, 2.6, q, s_take - 0.3, s_land))
		else:
			born[i] = _reach_s(p0, 3.0, q, s_take - 0.3, s_land)
	var card_order: Array = cards.slice(0, N_CARDS)
	card_order.sort_custom(func(a, b): return float(born[a]) < float(born[b]))
	var hero := {}
	for k in HERO_AT:
		if k < card_order.size():
			hero[card_order[k]] = true
	var pieces: Array = []
	for i in pick:
		var pl: Array = places[i]
		var p0: Vector3 = pl[0]
		var kind: int = pl[2]
		var sb: float = born[i]
		var cr: Dictionary = Path.car(sb, q)
		var xf: Transform3D = cr["xf"]
		var cv: Vector3 = cr["v"]
		var fwd := Vector3(cv.x, 0.0, cv.z).normalized()
		if fwd.length() < 0.5:
			fwd = Vector3(-xf.basis.z.x, 0.0, -xf.basis.z.z).normalized()
		var right := Vector3(-fwd.z, 0.0, fwd.x)
		var l: float = (p0 - xf.origin).dot(right)
		var side: float = signf(l) if absf(l) > 0.04 else (1.0 if rng.randf() < 0.5 else -1.0)
		var is_hero: bool = hero.has(i)
		if is_hero:
			side = 1.0 if right.x > 0.0 else -1.0     # toward +x, the side the cameras stand on
		var pc := {"kind": kind, "sub": pl[3], "p0": p0, "sb": sb, "yaw": float(pl[1]),
			"hero": is_hero, "ua": 0.0, "vs": Vector3.ZERO, "sway": 0.0, "sway_w": 0.0, "sway_ph": 0.0,
			"spin_s": rng.randf_range(-3.0, 3.0)}
		var w := pow(rng.randf(), 1.5)                 # the wash's strength on this piece: mostly low
		if is_hero:
			w = rng.randf_range(0.35, 0.65)
		var vh := Vector3.ZERO
		var vy := 0.0
		if not miss:
			# skid under the nose, then the rise once the pivot is past (pushed later if needed)
			pc["vs"] = right * side * rng.randf_range(0.6, 1.2) + fwd * 0.4
			pc["ua"] = _reach_s(p0, 1.5, q, s_take - 0.3, s_land) - sb + rng.randf_range(0.0, 0.06)
			var lat_v: float = rng.randf_range(2.6, 3.4) if is_hero else rng.randf_range(0.2, 0.9)
			vh = fwd * (1.2 + 7.0 * w) + right * side * lat_v
			vy = 2.6 + 4.4 * w
			if kind == CHIP:
				vh = fwd * rng.randf_range(0.4, 1.2) + right * side * rng.randf_range(0.5, 1.1)
				vy = rng.randf_range(1.0, 1.8)
		else:
			# the plough: hard and low, SIDEWAYS off the near rim, little forward
			var lat_v: float = rng.randf_range(3.0, 4.2) if is_hero else rng.randf_range(2.5, 5.0)
			vh = fwd * rng.randf_range(-1.0, 2.5) + right * side * lat_v
			vy = rng.randf_range(1.3, 3.2)
		match kind:
			CARD:
				pc["kh"] = 1.0 if not miss else 1.3
				pc["kv"] = 1.7
				pc["vt"] = -0.7 if is_hero else -0.9
				pc["sway"] = rng.randf_range(0.05, 0.12)
				pc["sway_w"] = rng.randf_range(3.0, 5.0)
				pc["sway_ph"] = rng.randf() * TAU
				pc["show"] = 1.0 if (is_hero or rng.randf() < 0.7) else -1.0
				pc["tilt0"] = rng.randf_range(0.18, 0.4)
				pc["tilt1"] = rng.randf_range(0.12, TILT_MAX - float(pc["tilt0"]))
				pc["tilt_w"] = rng.randf_range(2.5, 4.5)
				pc["tilt_ph"] = rng.randf() * TAU
				pc["prec0"] = rng.randf() * TAU
				pc["prec_w"] = rng.randf_range(1.5, 3.5) * (1.0 if rng.randf() < 0.5 else -1.0)
				pc["w"] = rng.randf_range(2.0, 5.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				pc["half"] = CARD_HERO if is_hero else CARD_TAIL * rng.randf_range(0.9, 1.05)
			CHIP:
				pc["kh"] = 0.6
				pc["kv"] = 0.35
				pc["vt"] = -9.8 / 0.35
				pc["w"] = rng.randf_range(10.0, 18.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			GLASS:
				vh = fwd * rng.randf_range(0.5, 2.0) + right * side * rng.randf_range(2.0, 3.5)
				vy = rng.randf_range(1.5, 2.4)
				pc["kh"] = 0.3
				pc["kv"] = 0.3
				pc["vt"] = -9.8 / 0.3
				pc["w"] = rng.randf_range(5.0, 9.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		pc["vh"] = vh
		pc["vy"] = vy
		var ax := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.3), rng.randf_range(-1, 1))
		if ax.length() < 0.1:
			ax = Vector3(1, 0, 0)
		pc["axis"] = ax.normalized()
		if not miss:
			_clear_hull(pc, q)
		_solve_landing(pc)
		pieces.append(pc)
	if miss:
		var sp := _pendant_contact(q)
		for k in 7:
			var a := TAU * float(k) / 7.0 + rng.randf_range(-0.3, 0.3)
			var p0 := Vector3(cos(a) * PEND_R, rng.randf_range(PEND_Y0, PEND_Y0 + 0.25), -CD + sin(a) * PEND_R)
			var pc := {"kind": SLIVER, "sub": 0, "p0": p0, "sb": sp + rng.randf_range(0.0, 0.08), "yaw": rng.randf() * TAU,
				"ua": 0.0, "vh": Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.15, 0.6) + Vector3(0, 0, -0.5),
				"vy": rng.randf_range(-0.3, 0.2), "w": rng.randf_range(2.0, 5.0),
				"axis": Vector3(rng.randf_range(-1, 1), 0.2, rng.randf_range(-1, 1)).normalized()}
			_solve_landing(pc)
			pc["land_u"] = minf(float(pc["land_u"]), 1.4)
			pieces.append(pc)
	var s0 := INF
	var s1 := 0.0
	var a0 := INF                          # the veil's span: first rise .. last card down
	var a1 := 0.0
	var on_table := false
	for pc in pieces:
		var sb: float = pc["sb"]
		s0 = minf(s0, sb)
		s1 = maxf(s1, sb + float(pc["land_u"]) + SETTLE)
		if int(pc["kind"]) == CARD:
			a0 = minf(a0, sb + float(pc["ua"]))
			a1 = maxf(a1, sb + float(pc["land_u"]))
		if int(pc["kind"]) != SLIVER and (pc["land_p"] as Vector3).y > 1.0:
			on_table = true
	if on_table:
		s1 = s_end                         # cards lying on the felt stay until the car climbs away
	return {"pieces": pieces, "s0": s0, "s1": minf(s1, s_end), "a0": a0, "a1": a1}


static var _pick_cache: Dictionary = {}


## the pieces that fly (T1 hit: miss false): [places, picked place indices, cards sorted by
## their distance from the track]. Keep the pieces nearest the car's track: 14 cards, 5 chips
## (and the glasses in the miss). Cached: getaway/hall/table.gd asks for the same at hall build.
static func _picked(miss: bool) -> Array:
	if _pick_cache.has(miss):
		return _pick_cache[miss]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_MISS if miss else SEED_HIT
	var q := {"T1": "miss" if miss else "hit"}
	var s_take: float = Path.EVENTS["takeoff"]
	var s_land: float = Path.EVENTS["landing"]
	var places := _places(rng, miss)
	var lat := {}
	for i in places.size():
		var p: Vector3 = places[i][0]
		var xf: Transform3D = Path.car(_reach_s(p, 0.0, q, s_take - 0.3, s_land), q)["xf"]
		lat[i] = absf((xf.affine_inverse() * p).x)
	var cards: Array = []
	var chips: Array = []
	var other: Array = []
	for i in places.size():
		match int(places[i][2]):
			CARD: cards.append(i)
			CHIP: chips.append(i)
			_: other.append(i)
	var by_lat := func(a, b): return float(lat[a]) < float(lat[b])
	cards.sort_custom(by_lat)
	chips.sort_custom(by_lat)
	var pick: Array = cards.slice(0, N_CARDS) + chips.slice(0, N_CHIPS) + other
	var out: Array = [places, pick, cards]
	_pick_cache[miss] = out
	return out


## the casino dressing items (keys as getaway/hall/table.gd builds them) that fly in the hit
## (miss false) or in the miss: key -> true
static func pick_keys(miss: bool) -> Dictionary:
	var pk: Array = _picked(miss)
	var out := {}
	for i in pk[1]:
		var key: String = String((pk[0] as Array)[i][4])
		if key != "":
			out[key] = true
	return out


## push a piece's rise later until it never meets the hull (with a 12 cm margin)
static func _clear_hull(pc: Dictionary, q: Dictionary) -> void:
	for _try in 40:
		var hit := false
		var u: float = pc["ua"]
		while u < float(pc["ua"]) + 1.2:
			var s: float = float(pc["sb"]) + u
			var xf: Transform3D = Path.car(s, q)["xf"]
			var lp: Vector3 = xf.affine_inverse() * _pos(pc, u)
			if absf(lp.x) < Path.HX + 0.12 and absf(lp.z) < Path.HZ + 0.12 and lp.y > Path.HY0 - 0.12 and lp.y < Path.HY1:
				hit = true
				break
			u += 0.015
		if not hit:
			return
		pc["ua"] = float(pc["ua"]) + 0.03


## the s at which the car's roof comes closest to the lowest pendant (the miss tick)
static func _pendant_contact(q: Dictionary) -> float:
	var best := INF
	var best_s: float = Path.EVENTS["apex"]
	var s: float = Path.EVENTS["takeoff"]
	var pend := Vector3(0.0, PEND_Y0, -CD)
	while s < float(Path.EVENTS["landing"]):
		var xf: Transform3D = Path.car(s, q)["xf"]
		var lp: Vector3 = xf.affine_inverse() * pend
		if absf(lp.z) < Path.HZ and absf(lp.x) < Path.HX + PEND_R:
			var m: float = lp.y - Path.HY1
			if m < best:
				best = m
				best_s = s
		s += 0.005
	return best_s


# =============================================================================================
# closed-form motion

static func _ground(x: float, z: float) -> float:
	var dz := z + CD
	var e := (x / T_RX) * (x / T_RX) + (dz / T_RZ) * (dz / T_RZ)
	var ei := (x / (T_RX - RAIL_W)) * (x / (T_RX - RAIL_W)) + (dz / (T_RZ - RAIL_W)) * (dz / (T_RZ - RAIL_W))
	if ei < 1.0:
		return FELT_Y
	if e < 1.0:
		return T_TOP
	var r := sqrt(x * x + dz * dz)
	for i in range(DAIS_R.size() - 1, -1, -1):
		if r < float(DAIS_R[i]):
			return DAIS_STEP * float(i + 1)
	return 0.0


static func _pos(pc: Dictionary, u: float) -> Vector3:
	var p0: Vector3 = pc["p0"]
	var vh: Vector3 = pc["vh"]
	var vy: float = pc["vy"]
	if int(pc["kind"]) == SLIVER:
		return p0 + vh * u + Vector3(0, vy * u - 4.9 * u * u, 0)
	var ua: float = pc["ua"]
	var vs: Vector3 = pc["vs"]
	var h: Vector3 = p0 + vs * ((1.0 - exp(-KS * u)) / KS)
	if u <= ua:
		# skidding on the felt: a little lift, flat
		return h + Vector3(0.0, 0.012 * sin(PI * clampf(u / maxf(ua, 1e-3), 0.0, 1.0)), 0.0)
	var ub := u - ua
	var kh: float = pc["kh"]
	var kv: float = pc["kv"]
	var vt: float = pc["vt"]
	h += vh * ((1.0 - exp(-kh * ub)) / kh)
	var sw: float = pc.get("sway", 0.0)
	if sw > 0.0:
		var sd := Vector3(cos(float(pc["yaw"])), 0.0, sin(float(pc["yaw"])))
		h += sd * (sw * sin(float(pc["sway_w"]) * ub + float(pc["sway_ph"])) * (1.0 - exp(-2.0 * ub)))
	var y: float = vt * ub + (vy - vt) * (1.0 - exp(-kv * ub)) / kv
	return h + Vector3(0.0, y, 0.0)


static func _vy(pc: Dictionary, u: float) -> float:
	if int(pc["kind"]) == SLIVER:
		return float(pc["vy"]) - 9.8 * u
	var ub: float = u - float(pc["ua"])
	if ub <= 0.0:
		return 0.0
	var vt: float = pc["vt"]
	return vt + (float(pc["vy"]) - vt) * exp(-float(pc["kv"]) * ub)


## the first u at which the piece comes down onto the table, the dais or the floor
static func _solve_landing(pc: Dictionary) -> void:
	var u0: float = float(pc["ua"]) + 0.04
	var prev := u0
	var u := u0
	var land := INF
	while u < 8.0:
		var p := _pos(pc, u)
		if _vy(pc, u) < 0.0 and p.y <= _ground(p.x, p.z):
			var lo := prev
			var hi := u
			for _i in 24:
				var m := 0.5 * (lo + hi)
				var pm := _pos(pc, m)
				if _vy(pc, m) < 0.0 and pm.y <= _ground(pm.x, pm.z):
					hi = m
				else:
					lo = m
			land = hi
			break
		prev = u
		u += 0.02
	if land == INF:
		land = 8.0
	pc["land_u"] = land
	var lp := _pos(pc, land)
	lp.y = _ground(lp.x, lp.z)
	pc["land_p"] = lp


## a card's orientation (b.y = its FACE side) at u: flat on the felt while it skids, then its
## face rocks around +-SHOW, then it settles flat again as it lands
func _card_basis(pc: Dictionary, u: float) -> Basis:
	var yaw: float = float(pc["yaw"]) + float(pc["spin_s"]) * (1.0 - exp(-KS * minf(u, float(pc["ua"])))) / KS
	var flat := Basis(Vector3.UP, yaw)
	if int(pc["sub"]) != 1:
		flat = flat * Basis(Vector3(1, 0, 0), PI)          # lies face down
	var ua: float = pc["ua"]
	if u <= ua:
		return flat
	var fly := _fly_basis(pc, u - ua)
	var k := 1.0 - exp(-(u - ua) / 0.09)
	var b := Basis(Quaternion(flat).slerp(Quaternion(fly), k))
	var land: float = pc["land_u"]
	if u > land - 0.15:
		var fl := _fly_basis(pc, land - ua)
		var lb := Basis(Vector3.UP, atan2(fl.x.z, fl.x.x) * -1.0)
		if fl.y.y < 0.0:
			lb = lb * Basis(Vector3(1, 0, 0), PI)
		b = Basis(Quaternion(b).slerp(Quaternion(lb), smoothstep(land - 0.15, land, u)))
	return b


func _fly_basis(pc: Dictionary, ub: float) -> Basis:
	var dsh: Vector3 = _show * float(pc["show"])
	var a := clampf(float(pc["tilt0"]) + float(pc["tilt1"]) * sin(float(pc["tilt_w"]) * ub + float(pc["tilt_ph"])), 0.0, TILT_MAX)
	var ph: float = float(pc["prec0"]) + float(pc["prec_w"]) * ub
	var n: Vector3 = (dsh * cos(a) + (_e1 * cos(ph) + _e2 * sin(ph)) * sin(a)).normalized()
	var x0: Vector3 = (_e1 - n * n.dot(_e1))
	if x0.length() < 0.05:
		x0 = _e2 - n * n.dot(_e2)
	x0 = x0.normalized().rotated(n, float(pc["w"]) * ub)
	return Basis(x0, n, x0.cross(n)).orthonormalized()


# =============================================================================================
# drawing

## the chandelier's cone: 1 inside (a widening cone under the lowest tier), 0 well outside
static func _cone(p: Vector3) -> float:
	var r := Vector2(p.x, p.z + CD).length()
	var rc := 0.9 + 0.5 * maxf(CONE_TOP - p.y, 0.0)
	return 1.0 - smoothstep(0.8 * rc, 1.25 * rc, r)


static func _lam(n: Vector3, p: Vector3) -> float:
	var to := LAMP - p
	return clampf((n.dot(to.normalized()) + WRAP) / (1.0 + WRAP), 0.0, 1.0)


static func _lit(base: Color, n: Vector3, p: Vector3) -> Color:
	var dist := (LAMP - p).length()
	var fall := clampf(1.0 - (dist - 2.5) / 10.0, 0.12, 1.0)
	var k := AMBIENT + (1.0 - AMBIENT) * pow(_lam(n, p), 0.8) * fall * (0.55 + 0.45 * _cone(p))
	return SHADE.lerp(base, k)


func _draw_piece(g: Geo, pc: Dictionary, s: float) -> void:
	var u: float = s - float(pc["sb"])
	var kind: int = pc["kind"]
	if u < 0.0:
		# not born yet: the casino's own item is already hidden (from the set's first birth,
		# getaway/hall/table.gd), so the piece lies where it lay until the wash takes it
		if kind == SLIVER:
			return
		u = 0.0
	var land: float = pc["land_u"]
	if kind == SLIVER:
		if u > land:
			return
		var sp := _pos(pc, u)
		var sbas := Basis(pc["axis"] as Vector3, float(pc["w"]) * u) * Basis(Vector3.UP, float(pc["yaw"]))
		var heat := clampf(u / 1.0, 0.0, 1.0)
		var scol := SLIVER_HOT.lerp(SLIVER_MID, minf(heat * 2.0, 1.0)).lerp(SLIVER_DIM, maxf(heat * 2.0 - 1.0, 0.0))
		var ax := sbas.x * 0.006
		var ay := sbas.y * 0.03
		g.quad2(sp - ax - ay, sp + ax - ay, sp + ax + ay, sp - ax + ay, sbas.z, scol, scol)
		return
	var p: Vector3
	var b: Basis
	var dim := 0.0
	if u >= land:
		p = pc["land_p"]
		if kind == CARD:
			b = _card_basis(pc, land)
		else:
			b = Basis(Vector3.UP, float(pc["yaw"]) + float(pc["w"]) * land * 0.1)
		# on the floor a piece dims to the floor's tone; on the felt it stays a card on the felt
		dim = clampf((u - land) / SETTLE, 0.0, 1.0) * (0.25 if p.y > 1.0 else 1.0)
		p.y += 0.004
	else:
		p = _pos(pc, u)
		if kind == CARD:
			b = _card_basis(pc, u)
		else:
			var ub := maxf(u - float(pc["ua"]), 0.0)
			var ang := float(pc["w"]) * (1.0 - exp(-0.8 * ub)) / 0.8 + 3.0 * ub
			b = Basis(pc["axis"] as Vector3, ang) * Basis(Vector3.UP, float(pc["yaw"]))
	match kind:
		CARD:
			var hf: Vector2 = pc["half"]
			var L := _cone(p)
			var face := FACE_DARK.lerp(FACE_SHADE.lerp(FACE_LIT, _lam(b.y, p)), L)
			var back := BACK_DARK.lerp(BACK, L)
			var edge := EDGE.lerp(FACE_DARK, 1.0 - L)
			_card(g, p, b, hf, face, back, edge, dim)
		CHIP:
			var cc: Array = CHIPS[int(pc["sub"])]
			_disc(g, p, b, CHIP_R, CHIP_HH, cc[0], cc[1], 10, dim)
		GLASS:
			_cup(g, p, b, dim)


## a card: a thin box, the face on +b.y, the back on -b.y, one tone each (flat, no shading)
func _card(g: Geo, c: Vector3, b: Basis, hf: Vector2, face: Color, back: Color, edge: Color, dim: float) -> void:
	var X := b.x * hf.x
	var Y := b.y * CARD_TH
	var Z := b.z * hf.y
	var fc := face.lerp(LYING, dim)
	var bc := back.lerp(LYING, dim)
	var ec := edge.lerp(LYING, dim)
	g.quad(c + Y - X - Z, c + Y + X - Z, c + Y + X + Z, c + Y - X + Z, b.y, fc)
	g.quad(c - Y - X - Z, c - Y - X + Z, c - Y + X + Z, c - Y + X - Z, -b.y, bc)
	g.quad(c + X - Y - Z, c + X - Y + Z, c + X + Y + Z, c + X + Y - Z, b.x, ec)
	g.quad(c - X - Y - Z, c - X + Y - Z, c - X + Y + Z, c - X - Y + Z, -b.x, ec)
	g.quad(c + Z - X - Y, c + Z - X + Y, c + Z + X + Y, c + Z + X - Y, b.z, ec)
	g.quad(c - Z - X - Y, c - Z + X - Y, c - Z + X + Y, c - Z - X + Y, -b.z, ec)


## a chip: an n-gon disc, top and bottom faces and a rim
func _disc(g: Geo, c: Vector3, b: Basis, r: float, hh: float, top: Color, side: Color, n: int, dim: float) -> void:
	var Y := b.y * hh
	var ct := _lit(top, b.y, c).lerp(LYING, dim)
	var cb := _lit(top, -b.y, c).lerp(LYING, dim)
	for k in n:
		var a0 := TAU * float(k) / float(n)
		var a1 := TAU * float(k + 1) / float(n)
		var e0: Vector3 = (b.x * cos(a0) + b.z * sin(a0)) * r
		var e1: Vector3 = (b.x * cos(a1) + b.z * sin(a1)) * r
		g.tri(c + Y, c + Y + e0, c + Y + e1, b.y, ct)
		g.tri(c - Y, c - Y + e1, c - Y + e0, -b.y, cb)
		var nm: Vector3 = (e0 + e1).normalized()
		g.quad(c - Y + e0, c - Y + e1, c + Y + e1, c + Y + e0, nm, _lit(side, nm, c).lerp(LYING, dim))


## a whisky glass: a short eight-sided prism, the drink in its lower half
func _cup(g: Geo, c: Vector3, b: Basis, dim: float) -> void:
	var n := 8
	var y0 := -GLASS_H * 0.5
	var ym := 0.0
	var y1 := GLASS_H * 0.5
	for k in n:
		var a0 := TAU * float(k) / float(n)
		var a1 := TAU * float(k + 1) / float(n)
		var e0: Vector3 = (b.x * cos(a0) + b.z * sin(a0)) * GLASS_R
		var e1: Vector3 = (b.x * cos(a1) + b.z * sin(a1)) * GLASS_R
		var nm: Vector3 = (e0 + e1).normalized()
		g.quad(c + b.y * y0 + e0, c + b.y * y0 + e1, c + b.y * ym + e1, c + b.y * ym + e0, nm, _lit(DRINK, nm, c).lerp(LYING, dim))
		g.quad(c + b.y * ym + e0, c + b.y * ym + e1, c + b.y * y1 + e1, c + b.y * y1 + e0, nm, _lit(GLASS_TOP, nm, c).lerp(LYING, dim))
		g.tri(c + b.y * y0, c + b.y * y0 + e1, c + b.y * y0 + e0, -b.y, _lit(GLASS_TOP, -b.y, c).lerp(LYING, dim))
		g.tri(c + b.y * y1, c + b.y * y1 + e0, c + b.y * y1 + e1, b.y, _lit(DRINK, b.y, c).lerp(LYING, dim))


## the warm dust veil: one soft ellipse (alpha VEIL_A at its centre, 0 at its rim) on the plane
## facing SHOW, a little behind the airborne cards, sized and turned by their weighted spread.
## Each card's weight fades in as it rises and out as it lands, so the veil moves smoothly.
func _veil(st: Dictionary, s: float) -> void:
	var a0: float = st["a0"]
	var a1: float = st["a1"]
	var env := smoothstep(a0, a0 + 0.2, s) * (1.0 - smoothstep(a1 - 0.5, a1, s))
	if env <= 0.002:
		return
	var sw := 0.0
	var m := Vector3.ZERO
	var pts: Array = []
	for pc in st["pieces"]:
		if int(pc["kind"]) != CARD:
			continue
		var u: float = s - float(pc["sb"])
		var ub: float = u - float(pc["ua"])
		var land: float = pc["land_u"]
		if ub <= 0.0 or u >= land:
			continue
		var w := smoothstep(0.0, 0.15, ub) * smoothstep(0.0, 0.25, land - u)
		if w <= 0.0:
			continue
		var p := _pos(pc, u)
		pts.append([p, w])
		sw += w
		m += p * w
	if sw < 0.05:
		return
	m /= sw
	# spread in the plane (e1 = across, e2 = up-ish)
	var c11 := 0.0
	var c22 := 0.0
	var c12 := 0.0
	for pw in pts:
		var dp: Vector3 = (pw[0] as Vector3) - m
		var a := dp.dot(_e1)
		var b := dp.dot(_e2)
		c11 += a * a * float(pw[1])
		c22 += b * b * float(pw[1])
		c12 += a * b * float(pw[1])
	c11 /= sw
	c22 /= sw
	c12 /= sw
	var tr := c11 + c22
	var det := c11 * c22 - c12 * c12
	var disc := sqrt(maxf(tr * tr * 0.25 - det, 0.0))
	var l1 := tr * 0.5 + disc
	var l2 := maxf(tr * 0.5 - disc, 0.0)
	var ang := 0.5 * atan2(2.0 * c12, c11 - c22)
	var r1 := 1.8 * sqrt(l1) + 0.6
	var r2 := 1.8 * sqrt(l2) + 0.6
	var ax1: Vector3 = _e1 * cos(ang) + _e2 * sin(ang)
	var ax2: Vector3 = -_e1 * sin(ang) + _e2 * cos(ang)
	var ctr: Vector3 = m - _show * 0.7
	var alpha := VEIL_A * env * clampf(sw / 3.0, 0.0, 1.0)
	var v := PackedVector3Array()
	var cols := PackedColorArray()
	var n := 20
	for k in n:
		var t0 := TAU * float(k) / float(n)
		var t1 := TAU * float(k + 1) / float(n)
		v.append(ctr)
		cols.append(Color(VEIL, alpha))
		v.append(ctr + ax1 * (r1 * cos(t0)) + ax2 * (r2 * sin(t0)))
		cols.append(Color(VEIL, 0.0))
		v.append(ctr + ax1 * (r1 * cos(t1)) + ax2 * (r2 * sin(t1)))
		cols.append(Color(VEIL, 0.0))
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	nrm.fill(_show)
	var c0 := PackedFloat32Array()
	c0.resize(v.size() * 4)
	c0.fill(0.0)
	for i in v.size():
		c0[i * 4] = 1.0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_CUSTOM0] = c0
	vmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


# =============================================================================================
# one mesh per frame, in the builder's surface format (COLOR.a fog weight 0, UV2.x light 0)

class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()

	func tri(a: Vector3, b: Vector3, c: Vector3, nm: Vector3, cl: Color) -> void:
		# scripts/builder.gd FRONT_CW: the winding the surface shader's cull_back keeps
		if ((b - a).cross(c - a)).dot(nm) > 0.0:
			var t := b
			b = c
			c = t
		var k := Color(cl.r, cl.g, cl.b, 0.0)
		for p in [a, b, c]:
			v.append(p)
			n.append(nm)
			col.append(k)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nm: Vector3, cl: Color) -> void:
		tri(a, b, c, nm, cl)
		tri(a, c, d, nm, cl)

	## both sides, each with its own colour
	func quad2(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nm: Vector3, front: Color, back: Color) -> void:
		quad(a, b, c, d, nm, front)
		quad(a, b, c, d, -nm, back)

	func commit(m: ArrayMesh) -> void:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = col
		var uv2 := PackedVector2Array()
		uv2.resize(v.size())
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
