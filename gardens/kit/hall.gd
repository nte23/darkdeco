extends RefCounted
## THE GARDENS' palm house kit: the glass front of a hall and its lit glass (gardens/DESIGN.md
## 4.3; milestone M2 builds the front, M4 the inside). Statics only, pure, safe inside a worker
## step:   const Hall = preload("res://gardens/kit/hall.gd")
##
##   build(b, ctx, h, part)    h: a halls[] item of the data. part:
##     "light"         LIGHT pass: the lit panes of the front above the springing line (the cells
##                     of the sunburst) and of the vault, in the window buffer. Always drawn: this
##                     is what the city sees of the hall from any distance.
##     "front"         FULL pass: everything below, in one call
##     "front_steel"   the steel and stone of the front: the arch rim, the sunburst (a rimmed hub
##                     on the springing line, RAYS rays at equal angles, two ring bars), the
##                     springing transom, the vault ribs, the low mullions in bays of about BAY m,
##                     the 1.5 m stone sill, the doors (jambs, heads, open leaves) and at the axis
##                     door a maroon awning, two lamps and their light on the street
##     "front_paint"   the interior painted on the lit glass above the springing: the data's palms
##                     and galleries as flat dark-green shapes, paler with depth (the shell's warm
##                     front is opaque, so this is the only way the city sees the garden inside)
##     "front_inside"  what the street sees through the clear low bays: the hall palms within SEEN
##                     m of the front (flora palm_tall, dark against the glow), their beds with
##                     banana, fern and shrub clumps, a raised bed behind the sill, uplights, warm
##                     air (additive haze cards), floor pools, blockers and figure spots
##     "inside", "railway"   milestone M4: marked empty branches
##   The three front_* parts exist so the composer can make "front" three steps, each nearer the
##   10 ms step rule than the whole front in one call.
##
## Where everything stands (z grows toward the street; the shell's planes from
## C:/code/darkdeco/screenshots/gardens/_work/game/m1_results/shell_region.md):
##   shell: shoulders' fronts and the hall floor's edge at z_front; warm front glass z_front + 0.03
##   above the springing; springing bar z_front - 0.25 .. z_front + 0.08 (sf - 0.8 .. sf); painted
##   sky z_front - 0.2 (it hides everything here from inside the hall); vault at radius R; fins'
##   fronts z_front + 1.0 (outside the arch, below the springing).
##   this kit: lit panes z_front + PANE_OUT; painted interior z_front + SIL_OUT .. + SIL_OUT +
##   4 SIL_STEP (one plane per depth layer, so no two colours share a plane); steel z_front +
##   STEEL_OUT .. + STEEL_OUT + STEEL_D (in front of everything, clear of the fins' fronts); vault
##   panes at R + VAULT_OUT, vault ribs from R + VAULT_OUT + 0.05 outward.
## Every number of the hall comes from the data (x, y0, z_front, z_vault, gable, doors, palms,
## galleries, massing.hall_front, massing.hall_vault); the constants below are the kit's own
## proportions, named.
## The painted interior is single-sided (it faces the street): from inside the hall the shell's
## painted sky stands in front of it and the springing bar closes it below, so its back is never
## seen (the inside check of the M2 gate shows it). Everything else is closed.

const Plan = preload("res://gardens/plan.gd")
const Prim = preload("res://gardens/kit/prim.gd")
const Light = preload("res://gardens/kit/light.gd")
const Flora = preload("res://gardens/flora.gd")

# ---- planes (m in front of z_front, see the header) ----
const PANE_OUT := 0.08         ## lit panes: 0.05 m in front of the shell's warm front glass
const VAULT_OUT := 0.05        ## lit vault panes this far outside the shell's vault
const SIL_OUT := 0.16          ## the farthest painted layer ...
const SIL_STEP := 0.04         ## ... and each nearer layer this much further out
const STEEL_OUT := 0.4         ## steel from here ...
const STEEL_D := 0.5           ## ... this deep (front at z_front + 0.9, short of the fins' z_front + 1)

# ---- the sunburst (proportions of the kit; the counts and widths come from the data) ----
const RAYS := 9                ## rays when massing.hall_front.rays is missing
const HUB_FRAC := 0.3          ## hub radius / R when massing.hall_front.sunburst_hub gives no number
const CORE_F := 0.18           ## the hub's solid core, a fraction of the hub radius (0.28 read as a
                               ## heavy black dome over the axis door from the street)
const RINGS := [0.56, 0.79]    ## the two ring bars as fractions of R (the hub's rim is the third ring)
const RIM_F := 1.6             ## the arch rim is this many rib widths wide ...
const RIM_OVER := 0.1          ## ... and reaches this far past the arch over the concrete
const RING_W := 0.42           ## a ring bar's face width
const SUB_DEG := 6.0           ## a pane cell spans at most this many degrees (its chord stays within
                               ## 0.07 m of the arc at R 54)
const PANE_LO := Color("#eaa556")   ## the lab's lit glass, low (glasshall.gd)
const PANE_HI := Color("#7a5636")   ## the lab's lit glass, high (glasshall.gd)
const PANE_STEPS := [0.0, 0.14, 0.28]   ## the three close values: PANE_LO this far toward PANE_HI
const VAULT_K := [0.38, 0.62]  ## vault panes: PANE_LO toward PANE_HI from the haunch to the crest

# ---- the low front ----
const BAY := 8.0               ## low bays about this wide
const DOOR_W := 4.0            ## door opening (the data gives the doors' centres only)
const DOOR_H := 4.0            ## door opening height; the door head bar sits on it
const DOOR_SIDE := 1.0         ## glass either side of a door inside its bay
const MULL_W := 0.28           ## a low mullion's face width
const JAMB_W := 0.42           ## a door jamb's face width
const HEAD_H := 0.35           ## the door head bar (and the thin transom across the bays at its height)
const LINE_H := 0.14           ## the thin transom across the low bays
const SILL_H := 1.5            ## the stone sill (the lab's 4.4 m base read "empty and crude")
const SILL_IN := 0.5           ## the sill reaches from z_front - SILL_IN ...
const SILL_FRONT := 0.85       ## ... to z_front + SILL_FRONT, short of the fins' fronts
const SINK := 0.05

# ---- the interior seen through the low bays ----
const SEEN := 25.0             ## the street sees this deep behind the front
const ROW_TOL := 0.6           ## palms within this of one z stand in one row
const BED_GAP := 9.0           ## palms further apart than this in a row get separate beds
const BED_PAD := 3.0           ## a bed reaches this far beyond its outer palms ...
const BED_HALF := 2.6          ## ... and this far either side of the row
const BED_H := 0.45            ## a palm bed's kerb
const FRONT_BED_H := 0.9       ## the raised bed behind the sill (its plants show over the sill)
const FRONT_BED_D := 2.4
const CORRIDOR := 1.5          ## beds keep this far clear of each door's edges
const UPLIT_PALM := 0.34       ## share of palms with an uplight at the foot
const LOW_PALM_STEP := [5.0, 9.0]   ## low palms along the raised bed behind the sill, this far apart
const LOW_PALM_H := [3.6, 5.2]      ## their height (crowns inside the 6 m clear bays)
const HAZE := [[11.0, 0.14], [18.0, 0.2], [24.0, 0.48]]   ## warm air: [m behind the front, strength]
const HAZE_TOP := 3.0          ## the cards reach this far above the springing (hidden by the front)

# ---- colours (sRGB; dark ones toned per job through ctx.c) ----
const STEEL := Color("#141a1d")          ## steel seen from the street, against the glow
const STEEL_SIDE := Color("#1f2528")
const STEEL_IN := Color("#3a3028")       ## the steel's inner face, lamp-washed (seen from inside)
const SIL := [Color("#2b3b33"), Color("#24342c"), Color("#1c2b23"), Color("#16221c"), Color("#101915")]
                                         ## painted interior by layer, far (0) to near (4): dark
                                         ## green, paler and bluer with depth (never olive)
const KERB := Color("#3d3b38")           ## bed kerbs inside, a shade under the stone
const SOIL := Color("#141815")


## The entry point (DESIGN 4.3). h: halls[] item; part: see the header.
static func build(b, ctx, h: Dictionary, part: String) -> void:
	var G := geom(ctx, h)
	if G.is_empty():
		ctx.note("hall %s: no front in the data (x, gable or z_front missing), nothing built" % String(h.get("id", "?")))
		return
	var t0 := Time.get_ticks_usec()
	var n0 := _verts(b, ctx)
	match part:
		"light":
			_fan_panes(b, G)
			_vault_panes(b, G)
		"front":
			var parts := []
			for fn in ["front_steel", "front_paint", "front_inside"]:
				var t1 := Time.get_ticks_usec()
				var n1 := _verts(b, ctx)
				match fn:
					"front_steel":
						front_steel(b, ctx, h, G)
					"front_paint":
						front_paint(b, ctx, h, G)
					_:
						front_inside(b, ctx, h, G)
				parts.append("%s %d verts %.2f ms" % [fn, _verts(b, ctx) - n1, (Time.get_ticks_usec() - t1) / 1000.0])
			ctx.note("hall %s front parts: %s" % [String(h.get("id", "?")), ", ".join(parts)])
		"front_steel":
			front_steel(b, ctx, h, G)
		"front_paint":
			front_paint(b, ctx, h, G)
		"front_inside":
			front_inside(b, ctx, h, G)
		"inside":
			pass   # M4: beds, basin, cafe and kiosk, galleries, the well; the hall's own interior
		"railway":
			pass   # M4: the portal, the halt's galleries seen through the glass
		_:
			ctx.note("hall %s: unknown part %s" % [String(h.get("id", "?")), part])
			return
	ctx.note("hall %s %s: %d verts, %.2f ms (R %.1f, hub %.1f, %d rays, %d doors, %d bays)" % [
		String(h.get("id", "?")), part, _verts(b, ctx) - n0, (Time.get_ticks_usec() - t0) / 1000.0,
		float(G["R"]), float(G["hub_r"]), int(G["rays"]), (G["doors"] as Array).size(), (G["mull"] as Array).size() + 1])


## The hall's front as numbers, from the data alone; {} when the data has no front.
static func geom(ctx, h: Dictionary) -> Dictionary:
	var d: Dictionary = ctx.data
	var xr = h.get("x", null)
	if not (xr is Array) or xr.size() < 2 or h.get("z_front", null) == null:
		return {}
	var gab: Dictionary = h["gable"] if h.get("gable", null) is Dictionary else {}
	var vlt: Dictionary = h["vault"] if h.get("vault", null) is Dictionary else {}
	var sf := _num(gab.get("spring_y", vlt.get("spring_y", null)), NAN)
	if is_nan(sf):
		return {}
	var mas := Plan.table_d(d, "massing")
	var hf: Dictionary = mas["hall_front"] if mas.get("hall_front", null) is Dictionary else {}
	var hv: Dictionary = mas["hall_vault"] if mas.get("hall_vault", null) is Dictionary else {}
	var x0 := float(xr[0])
	var x1 := float(xr[1])
	var R := (x1 - x0) * 0.5
	var rays := int(_num(hf.get("rays", null), RAYS))
	if rays % 2 == 0:
		rays += 1          # an odd count puts one ray on the axis
	var rib_w := 2.0 * _num(hf.get("rib_half_w", null), 0.35)
	var hub_r := R * _lead(hf.get("sunburst_hub", null), HUB_FRAC)
	var zf := float(h["z_front"])
	var doors: Array = []
	for dx in h.get("doors", []):
		var x := float(dx)
		if x - DOOR_W * 0.5 > x0 and x + DOOR_W * 0.5 < x1:
			doors.append(x)
	doors.sort()
	var G := {
		"id": String(h.get("id", "?")), "face": String(ctx.face),
		"x0": x0, "x1": x1, "xc": (x0 + x1) * 0.5, "R": R, "y0": _num(h.get("y0", null), sf - 6.0), "sf": sf,
		"zf": zf, "zv": _num(h.get("z_vault", null), zf), "rays": rays, "nsec": rays + 1,
		"rib_w": rib_w, "tr_w": 2.0 * _num(hf.get("transom_half_w", null), 0.4),
		"hub_r": hub_r, "core_r": hub_r * CORE_F, "hub_seg": maxi(int(_num(hf.get("hub_segments", null), 12)), rays + 1),
		"rim_w": rib_w * RIM_F, "rib_d": _num(hv.get("rib_depth", null), 0.7),
		"arc_n": maxi(int(_num(hv.get("arc_segments", null), 32)), 8), "vseg": maxi(int(_num(hv.get("segments", null), 3)), 1),
		"doors": doors,
	}
	G["rings"] = [R * float(RINGS[0]), R * float(RINGS[1])]
	G["mull"] = _mullions(G)
	return G


# -------------------------------------------------------------------------------------------
# LIGHT: the lit panes

## The sunburst's cells: every sector between two rays, in four bands (hub, hub rim to the first
## ring, between the rings, the last ring to the rim), each split into cells of at most SUB_DEG.
## Sectors alternate between two close values, symmetric about the axis; the outer band is a step
## dimmer; inside a cell the window shader makes the inner edge brighter (the glow of the hub).
static func _fan_panes(b, G: Dictionary) -> void:
	var z: float = G["zf"] + PANE_OUT
	var nsec: int = G["nsec"]
	var rr: Array = G["rings"]
	var bands := [[G["core_r"] * 0.8, G["hub_r"]], [G["hub_r"], rr[0]], [rr[0], rr[1]], [rr[1], G["R"]]]
	var band_lvl := [0, 0, 0, 1]
	var keep: Vector3 = b.view_origin
	b.view_origin = Vector3(G["xc"], G["sf"], z + 1000.0)
	for j in nsec:
		var ta := PI * float(j) / nsec
		var tb := PI * float(j + 1) / nsec
		var sub := maxi(1, ceili(rad_to_deg(tb - ta) / SUB_DEG - 0.01))
		var par := mini(j, nsec - 1 - j) % 2
		for bi in bands.size():
			var r0: float = bands[bi][0]
			var r1: float = bands[bi][1]
			var lvl := mini(int(band_lvl[bi]) + par, PANE_STEPS.size() - 1)
			var col := PANE_LO.lerp(PANE_HI, float(PANE_STEPS[lvl]))
			var st := {"color": col, "cols": 1, "rows": 1, "bar": 0.02, "intensity": 1.0,
				"bottom_boost": 0.16, "top_dim": 0.1, "frame": 0.012, "mullion": 0.42}
			for s in sub:
				var a0 := lerpf(ta, tb, float(s) / sub)
				var a1 := lerpf(ta, tb, float(s + 1) / sub)
				b.window(_fp(G, r0, a1, z), _fp(G, r0, a0, z), _fp(G, r1, a0, z), _fp(G, r1, a1, z), st)
	b.view_origin = keep


## The vault's panes: arc_n facets round the barrel x vseg lengths from z_front back to z_vault,
## VAULT_OUT outside the shell's vault; dimmer toward the crest (a glass roof, never a lit deck).
## The window shader draws one glazing bar across each pane's length.
static func _vault_panes(b, G: Dictionary) -> void:
	var Rv: float = G["R"] + VAULT_OUT
	var zf: float = G["zf"]
	var zv: float = G["zv"]
	if zf - zv < 0.5:
		return
	var n: int = G["arc_n"]
	var vs: int = G["vseg"]
	var keep: Vector3 = b.view_origin
	for i in n:
		var a0 := PI * float(i) / n
		var a1 := PI * float(i + 1) / n
		var am := (a0 + a1) * 0.5
		var nn := Vector3(cos(am), sin(am), 0.0)
		var lo := a0 if sin(a0) < sin(a1) else a1     # the lower edge is the pane's bottom
		var hi := a1 if lo == a0 else a0
		var col := PANE_LO.lerp(PANE_HI, lerpf(float(VAULT_K[0]), float(VAULT_K[1]), sin(am)))
		var st := {"color": col, "cols": 2, "rows": 1, "bar": 0.015, "intensity": 1.0,
			"bottom_boost": 0.1, "top_dim": 0.1, "frame": 0.015, "mullion": 0.45}
		for k in vs:
			var za := lerpf(zf, zv, float(k) / vs)
			var zb := lerpf(zf, zv, float(k + 1) / vs)
			var pa := _vp(G, Rv, lo, za)
			b.view_origin = pa + nn * 1000.0
			b.window(pa, _vp(G, Rv, lo, zb), _vp(G, Rv, hi, zb), _vp(G, Rv, hi, za), st)
	b.view_origin = keep


# -------------------------------------------------------------------------------------------
# FULL: steel and stone

static func front_steel(b, ctx, h: Dictionary, G: Dictionary) -> void:
	var near = ctx.near if ctx.near != null else b
	var st := _steel(ctx)
	var col := Prim.colours(ctx)
	var stone := Prim.stone(col)
	var zf: float = G["zf"]
	var z0 := zf + STEEL_OUT
	var z1 := z0 + STEEL_D
	var xc: float = G["xc"]
	var sf: float = G["sf"]
	var y0: float = G["y0"]
	var R: float = G["R"]
	var rib_w: float = G["rib_w"]
	var nsec: int = G["nsec"]
	# the arch rim: from just above the transom round to the other side
	var rim_in: float = R - G["rim_w"]
	var a_lo := asin(clampf(0.05 / R, 0.0, 1.0))
	var n: int = G["arc_n"]
	for i in n:
		var a0 := lerpf(a_lo, PI - a_lo, float(i) / n)
		var a1 := lerpf(a_lo, PI - a_lo, float(i + 1) / n)
		_arc_seg(b, G, rim_in, R + RIM_OVER, a0, a1, z0, z1, st)
	# the springing transom across the whole front, into the fins at both ends
	var tr_top := sf + 0.1
	var tr_bot: float = sf - G["tr_w"] - 0.05
	Prim.box(b, Vector3(G["x0"] - SINK, tr_bot, z0 - 0.1), Vector3(G["x1"] + SINK, tr_top, z1), st)
	# the hub: a solid core and a rim, on the springing line
	var hub_r: float = G["hub_r"]
	var core_r: float = G["core_r"]
	var hs: int = G["hub_seg"]
	for i in hs:
		var a0 := PI * float(i) / hs
		var a1 := PI * float(i + 1) / hs
		_arc_seg(b, G, 0.0, core_r, a0, a1, z0 + 0.05, z1 + 0.1, st)
		_arc_seg(b, G, core_r - 0.05, core_r + rib_w * 0.5, a0, a1, z0, z1 + 0.15, st)
		_arc_seg(b, G, hub_r - rib_w * 0.6, hub_r + rib_w * 0.6, a0, a1, z0, z1 + 0.05, st)
	# the rays: from the hub's rim into the arch rim, at equal angles; none crosses another
	for k in range(1, nsec):
		var a := PI * float(k) / nsec
		_fbar(b, _p2(G, hub_r, a), _p2(G, rim_in + 0.2, a), rib_w, z0, z1, st)
	# the ring bars, sector by sector (a sector's cells are at most SUB_DEG wide)
	for r in G["rings"]:
		for j in nsec:
			var ta := PI * float(j) / nsec
			var tb := PI * float(j + 1) / nsec
			var sub := maxi(1, ceili(rad_to_deg(tb - ta) / SUB_DEG - 0.01))
			for s in sub:
				_arc_seg(b, G, float(r) - RING_W * 0.5, float(r) + RING_W * 0.5, lerpf(ta, tb, float(s) / sub), lerpf(ta, tb, float(s + 1) / sub), z0 + 0.04, z1 - 0.04, st)
	_vault_ribs(b, G, st)
	_low_front(b, near, ctx, G, st, col, stone)


## The vault's ribs: arches round the barrel at the data's rib places (massing.hall_vault.rib_z:
## just behind the front, and midway back to z_vault), rib_d deep, one rib width long.
static func _vault_ribs(b, G: Dictionary, st: Dictionary) -> void:
	var zf: float = G["zf"]
	var zv: float = G["zv"]
	if zf - zv < 2.0:
		return
	var R: float = G["R"]
	var r0 := R + VAULT_OUT + 0.05
	var r1: float = r0 + G["rib_d"]
	var hw: float = G["rib_w"] * 0.5
	var n: int = G["arc_n"]
	for zc in [zf - 0.5, (zf + zv) * 0.5]:
		for i in n:
			var a0 := PI * float(i) / n
			var a1 := PI * float(i + 1) / n
			Prim.hexa(b, [_vp(G, r0, a0, zc - hw), _vp(G, r0, a1, zc - hw), _vp(G, r1, a1, zc - hw), _vp(G, r1, a0, zc - hw),
				_vp(G, r0, a0, zc + hw), _vp(G, r0, a1, zc + hw), _vp(G, r1, a1, zc + hw), _vp(G, r1, a0, zc + hw)], st)


## Below the springing: the stone sill with its gaps at the doors, the mullions, the thin transom
## at door-head height, the doors and at the axis door the awning and the lamps.
static func _low_front(b, near, ctx, G: Dictionary, st: Dictionary, col: Dictionary, stone: Dictionary) -> void:
	var zf: float = G["zf"]
	var z0 := zf + STEEL_OUT
	var z1 := z0 + STEEL_D
	var y0: float = G["y0"]
	var x0: float = G["x0"]
	var x1: float = G["x1"]
	var top: float = G["sf"] - G["tr_w"] - 0.05 + SINK      # into the transom
	var sill := y0 + SILL_H
	# the sill: one stone course, broken at each door
	var xa := x0 - SINK
	for dx in G["doors"]:
		var xb: float = float(dx) - DOOR_W * 0.5 - JAMB_W
		if xb - xa > 0.2:
			Prim.box(b, Vector3(xa, y0 - SINK, zf - SILL_IN), Vector3(xb, sill, zf + SILL_FRONT), stone, false, Vector3.BACK)
			Prim.planter_lip(b, Vector3(xa, sill, zf + (SILL_FRONT - SILL_IN) * 0.5), Vector3(xb, sill, zf + (SILL_FRONT - SILL_IN) * 0.5), SILL_FRONT + SILL_IN, stone)
		xa = float(dx) + DOOR_W * 0.5 + JAMB_W
	if x1 + SINK - xa > 0.2:
		Prim.box(b, Vector3(xa, y0 - SINK, zf - SILL_IN), Vector3(x1 + SINK, sill, zf + SILL_FRONT), stone, false, Vector3.BACK)
		Prim.planter_lip(b, Vector3(xa, sill, zf + (SILL_FRONT - SILL_IN) * 0.5), Vector3(x1 + SINK, sill, zf + (SILL_FRONT - SILL_IN) * 0.5), SILL_FRONT + SILL_IN, stone)
	# mullions, standing on the sill (or on the floor beside a door)
	for x in G["mull"]:
		var foot := sill - SINK
		for dx in G["doors"]:
			if absf(float(x) - float(dx)) < DOOR_W * 0.5 + JAMB_W + 0.05:
				foot = y0 - SINK
		_fbar(b, Vector2(float(x), foot), Vector2(float(x), top), MULL_W, z0 + 0.05, z1 - 0.05, st)
	# the thin transom across the bays at door-head height
	var ly := y0 + DOOR_H + HEAD_H * 0.5
	_fbar(b, Vector2(x0 - SINK, ly), Vector2(x1 + SINK, ly), LINE_H, z0 + 0.08, z1 - 0.08, st)
	var warm: Color = ctx.palette.get("warm", Plan.WARM)
	var halo_p := PackedVector3Array()
	var halo_f := PackedFloat32Array()
	var axis_door := NAN
	var best := INF
	for dx in G["doors"]:
		if absf(float(dx) - float(G["xc"])) < best:
			best = absf(float(dx) - float(G["xc"]))
			axis_door = float(dx)
	for dx in G["doors"]:
		var x := float(dx)
		var hw := DOOR_W * 0.5
		# jambs and the head bar
		for sx in [-1.0, 1.0]:
			var jx: float = x + sx * (hw + JAMB_W * 0.5)
			_fbar(b, Vector2(jx, y0 - SINK), Vector2(jx, top), JAMB_W, z0, z1 + 0.06, st)
		_fbar(b, Vector2(x - hw - JAMB_W, y0 + DOOR_H + HEAD_H * 0.5), Vector2(x + hw + JAMB_W, y0 + DOOR_H + HEAD_H * 0.5), HEAD_H, z0, z1 + 0.06, st)
		# two glazed leaves standing open inward against the jambs: thin frames, clear glass
		for sx in [-1.0, 1.0]:
			var lx: float = x + sx * (hw - 0.06)
			var za := zf - 0.15
			var zb := zf - 0.15 - hw
			var lt := y0 + DOOR_H - 0.12
			Prim.bar(near, Vector3(lx, y0 + 0.04, za), Vector3(lx, lt, za), 0.07, 0.07, st["front"])
			Prim.bar(near, Vector3(lx, y0 + 0.04, zb), Vector3(lx, lt, zb), 0.07, 0.07, st["front"])
			Prim.bar(near, Vector3(lx, y0 + 0.08, za), Vector3(lx, y0 + 0.08, zb), 0.07, 0.07, st["front"])
			Prim.bar(near, Vector3(lx, lt, za), Vector3(lx, lt, zb), 0.07, 0.07, st["front"])
			Prim.bar(near, Vector3(lx, y0 + 1.0, za), Vector3(lx, y0 + 1.0, zb), 0.05, 0.05, st["front"])
		# the warm interior spilling out of the doorway onto the street
		Light.pool(b, Vector3(x, y0, zf + 2.2), Vector3(DOOR_W * 0.75, 0.0, 0.0), Vector3(0.0, 0.0, 1.4), warm, 0.26)
		if x != axis_door:
			continue
		# the axis door: a maroon awning over it, a lamp on each jamb, their light on the sill and
		# the street
		Prim.awning(near, Vector3(x, y0 + DOOR_H + HEAD_H + 0.6, z1 + 0.06), Vector3.RIGHT, Vector3.BACK, DOOR_W + 2.0 * JAMB_W + 1.2, col)
		for sx in [-1.0, 1.0]:
			var lc := Prim.lantern_wall(near, Vector3(x + sx * (hw + JAMB_W * 0.5), y0 + 2.7, z1 + 0.06), Vector3.BACK, col, 0.4)
			halo_p.append(lc)
			halo_f.append(y0)
			var w0: float = x + sx * (hw + JAMB_W + 0.3)
			var w1: float = x + sx * (hw + JAMB_W + 6.0)
			Light.wash(b, Vector3(w0, y0, zf + SILL_FRONT), Vector3(w1, y0, zf + SILL_FRONT), Vector3.BACK, 1.3, warm, 0.16)
		Light.pool(b, Vector3(x, y0, zf + 3.4), Vector3(5.2, 0.0, 0.0), Vector3(0.0, 0.0, 2.2), warm, 0.36)
	if not halo_p.is_empty():
		Light.halo_rows(ctx, halo_p, 0.55, warm, 0.6, {"floor": halo_f, "range": "mid"})


# -------------------------------------------------------------------------------------------
# FULL: the interior painted on the glass

## The data's palms (floor palms and gallery palms) and galleries as flat dark shapes on the lit
## panes above the springing, each depth band in its own plane (far behind, near in front), paler
## and bluer with depth. Trunks start at the transom: below it the real palms stand behind the clear
## bays (front_inside).
static func front_paint(b, ctx, h: Dictionary, G: Dictionary) -> void:
	var zf: float = G["zf"]
	var cols: Array = []
	for c in SIL:
		cols.append(ctx.c(c))
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.seed_d(ctx.data, "HALL_%s_paint" % String(G["id"]), 1)
	# the galleries, farthest first
	var gals: Array = h.get("galleries", []) if h.get("galleries", null) is Array else []
	for g in gals:
		if not (g is Dictionary):
			continue
		var gy := _num(g.get("y", null), NAN)
		var rects = g.get("rects", [])
		if is_nan(gy) or not (rects is Array) or rects.is_empty():
			continue
		var gx0 := INF
		var gx1 := -INF
		var gz := INF
		for r in rects:
			gx0 = minf(gx0, float(r[0]))
			gx1 = maxf(gx1, float(r[1]))
			gz = minf(gz, float(r[2]))
		var lay := _layer(zf - gz)
		var z := zf + SIL_OUT + SIL_STEP * lay
		var c: Color = cols[lay]
		var ph := _num(g.get("parapet_h", null), 1.1)
		_hband(b, G, gx0, gx1, gy - 0.55, gy + 0.05, z, c)
		_hband(b, G, gx0, gx1, gy + ph - 0.1, gy + ph, z, c)
		var np := maxi(2, roundi((gx1 - gx0) / 4.4))
		for k in np + 1:
			var px := lerpf(gx0 + 0.3, gx1 - 0.3, float(k) / np)
			_vband(b, G, px, 0.12, gy, gy + ph, z, c)
		for p in g.get("palms", []):
			_paint_palm(b, G, p, gy, cols, rng)
	# the floor palms
	for p in h.get("palms", []):
		_paint_palm(b, G, p, float(G["y0"]), cols, rng)


## The depth layer (0 far .. 4 near) of something dz metres behind the front.
static func _layer(dz: float) -> int:
	if dz < 12.0:
		return 4
	if dz < 20.0:
		return 3
	if dz < 30.0:
		return 2
	if dz < 40.0:
		return 1
	return 0


## One palm of the data ({p: [x, z], h, crown_r}) standing on floor fy, painted on the glass.
static func _paint_palm(b, G: Dictionary, p, fy: float, cols: Array, rng: RandomNumberGenerator) -> void:
	if not (p is Dictionary) or not (p.get("p", null) is Array):
		return
	var x := float(p["p"][0])
	var pz := float(p["p"][1])
	var ph := _num(p.get("h", null), 0.0)
	var cr := _num(p.get("crown_r", null), ph * 0.18)
	var base: float = G["sf"] + 0.12
	var cy := fy + ph
	if cy < base + 1.5 or ph <= 0.0:
		return
	var lay := _layer(float(G["zf"]) - pz)
	var z: float = G["zf"] + SIL_OUT + SIL_STEP * lay
	var c: Color = cols[lay]
	var n := Vector3.BACK
	# the trunk: a tapering band, leaning a little
	var lean := rng.randf_range(-0.05, 0.05) * (cy - maxf(fy, base))
	var wb := clampf(cr * 0.13, 0.3, 0.7)
	var y_lo := maxf(fy, base)
	var t_lo := (y_lo - fy) / maxf(ph, 0.1)
	var xl := x + lean * t_lo * t_lo
	var ct := Vector2(x + lean, cy)
	b.quad(_cl(G, Vector2(xl - wb, y_lo), z), _cl(G, Vector2(xl + wb, y_lo), z), _cl(G, ct + Vector2(wb * 0.55, 0.0), z), _cl(G, ct - Vector2(wb * 0.55, 0.0), z), c, n)
	# the crown: narrow fronds, drooping more the more they point sideways
	var nf := 10 + rng.randi() % 4
	var off := rng.randf_range(-0.12, 0.12)
	for k in nf:
		var a := lerpf(-0.5, PI + 0.5, (float(k) + 0.5) / nf) + off + rng.randf_range(-0.07, 0.07)
		var dv := Vector2(cos(a), sin(a) * 0.62)
		var L := cr * rng.randf_range(0.95, 1.3)
		var droop := 0.55 * absf(cos(a)) + 0.12
		var sp := [ct, ct + dv * L * 0.36 + Vector2(0.0, L * 0.13), ct + dv * L * 0.72 - Vector2(0.0, L * droop * 0.28), ct + dv * L - Vector2(0.0, L * droop)]
		var wd := [0.035, 0.085, 0.06, 0.0]
		for j in 3:
			var p0: Vector2 = sp[j]
			var p1: Vector2 = sp[j + 1]
			var t := (p1 - p0).normalized()
			var s := Vector2(-t.y, t.x)
			var w0: float = L * float(wd[j])
			var w1: float = L * float(wd[j + 1])
			b.quad(_cl(G, p0 - s * w0, z), _cl(G, p1 - s * w1, z), _cl(G, p1 + s * w1, z), _cl(G, p0 + s * w0, z), c, n)


## A horizontal painted band x0..x1, ya..yb, clipped to the arch's inside.
static func _hband(b, G: Dictionary, x0: float, x1: float, ya: float, yb: float, z: float, c: Color) -> void:
	var ri: float = G["R"] - G["rim_w"] - 0.1
	var dy := maxf(ya, yb) - float(G["sf"])
	if dy <= 0.12 or dy >= ri:
		return
	var hw := sqrt(ri * ri - dy * dy)
	var xc: float = G["xc"]
	var a := maxf(x0, xc - hw)
	var e := minf(x1, xc + hw)
	if e - a < 0.2:
		return
	b.quad(Vector3(a, ya, z), Vector3(e, ya, z), Vector3(e, yb, z), Vector3(a, yb, z), c, Vector3.BACK)


## A vertical painted band at x, w wide, ya..yb, inside the arch.
static func _vband(b, G: Dictionary, x: float, w: float, ya: float, yb: float, z: float, c: Color) -> void:
	var ri: float = G["R"] - G["rim_w"] - 0.1
	var dx := absf(x - float(G["xc"])) + w
	if dx >= ri:
		return
	yb = minf(yb, float(G["sf"]) + sqrt(ri * ri - dx * dx))
	ya = maxf(ya, float(G["sf"]) + 0.12)
	if yb - ya < 0.1:
		return
	b.quad(Vector3(x - w * 0.5, ya, z), Vector3(x + w * 0.5, ya, z), Vector3(x + w * 0.5, yb, z), Vector3(x - w * 0.5, yb, z), c, Vector3.BACK)


## A painted point kept inside the arch (inside the rim, above the transom).
static func _cl(G: Dictionary, q: Vector2, z: float) -> Vector3:
	var c := Vector2(G["xc"], G["sf"])
	var ri: float = G["R"] - G["rim_w"] - 0.1
	var v := q - c
	if v.length() > ri:
		v = v.normalized() * ri
	return Vector3(c.x + v.x, maxf(c.y + v.y, c.y + 0.12), z)


# -------------------------------------------------------------------------------------------
# FULL: the interior the street sees through the clear low bays

static func front_inside(b, ctx, h: Dictionary, G: Dictionary) -> void:
	var d: Dictionary = ctx.data
	var zf: float = G["zf"]
	var y0: float = G["y0"]
	var hid := String(G["id"])
	var col := Prim.colours(ctx)
	var kerb := {"front": ctx.c(KERB), "side": ctx.c(KERB).darkened(0.1), "top": ctx.c(SOIL), "back": ctx.c(KERB).darkened(0.1), "bottom": ctx.c(KERB)}
	var lip := Prim.stone(col)
	var warm: Color = ctx.palette.get("warm", Plan.WARM)
	var beds := _beds(h, G)
	var halo_p := PackedVector3Array()
	var halo_f := PackedFloat32Array()
	# the palm beds: kerb, coping, low planting by rule (no palms: the data's palms come below)
	for i in beds.size():
		var r: Array = beds[i]
		var top := y0 + float(r[4])
		Prim.box(b, Vector3(float(r[0]), y0 - SINK, float(r[2])), Vector3(float(r[1]), top, float(r[3])), kerb, false)
		_coping(b, r, top, lip)
		var rng := RandomNumberGenerator.new()
		rng.seed = Plan.seed_d(d, "HALL_%s_bed%d" % [hid, i], 1)
		var front_bed := float(r[4]) > BED_H + 0.01
		var mix := {"banana": 3.0, "fern": 3.0, "shrub": 1.5} if front_bed else {"banana": 2.0, "fern": 3.0, "shrub": 2.0, "flowers": 0.5}
		var res := Flora.clump(mix, {"rect": [float(r[0]) + 0.3, float(r[1]) - 0.3, float(r[2]) + 0.3, float(r[3]) - 0.3],
			"y": top, "palms": 0, "far": false, "uplit": 0.45 if front_bed else 0.3}, rng, 1.7 if front_bed else 1.4)
		Flora.merge(ctx.flora, res["rows"])
		if front_bed:
			# low palms whose crowns stand inside the clear bays (the tall palms' crowns are above
			# the springing, behind the warm glass): the street sees fronds, not only trunks
			var lp_pos := PackedVector3Array()
			var lp_h := PackedFloat32Array()
			var x := float(r[0]) + rng.randf_range(1.0, LOW_PALM_STEP[0])
			while x < float(r[1]) - 1.0:
				lp_pos.append(Vector3(x, top, rng.randf_range(float(r[2]) + 0.6, float(r[3]) - 0.6)))
				lp_h.append(rng.randf_range(LOW_PALM_H[0], LOW_PALM_H[1]))
				x += rng.randf_range(LOW_PALM_STEP[0], LOW_PALM_STEP[1])
			if not lp_pos.is_empty():
				Flora.merge(ctx.flora, Flora.rows("palm_low", lp_pos, lp_h, {"seed": rng.randi(), "lit": 0.3, "lit_jitter": 0.15}), "mid")
		for lp in res["lamps"]:
			halo_p.append(lp + Vector3(0.0, 0.25, 0.0))
			halo_f.append(top)
		if String(G["face"]) != "":
			ctx.blockers.append(_blocker(ctx, G, r, y0, top))
	# the data's palms within SEEN of the front, dark against the glow; a share of them uplit
	var prng := RandomNumberGenerator.new()
	prng.seed = Plan.seed_d(d, "HALL_%s_palms" % hid, 1)
	var pos := PackedVector3Array()
	var hs := PackedFloat32Array()
	var ws := PackedFloat32Array()
	var lits := PackedFloat32Array()
	for p in h.get("palms", []):
		if not (p is Dictionary) or not (p.get("p", null) is Array):
			continue
		var px := float(p["p"][0])
		var pz := float(p["p"][1])
		if zf - pz > SEEN or zf - pz < 0.0:
			continue
		var soil := y0 + _bed_top_at(beds, px, pz)
		var ph := _num(p.get("h", null), 20.0)
		pos.append(Vector3(px, soil, pz))
		hs.append(ph)
		ws.append(2.0 * _num(p.get("crown_r", null), ph * 0.2))
		var lit := prng.randf() < UPLIT_PALM
		lits.append(0.72 if lit else 0.03)
		if lit:
			halo_p.append(Vector3(px + 0.9, soil + 0.3, pz + 0.7))
			halo_f.append(soil)
	if not pos.is_empty():
		Flora.merge(ctx.flora, Flora.rows("palm_tall", pos, hs, {"w": ws, "lit": lits, "lit_jitter": 0.04, "seed": Plan.seed_d(d, "HALL_%s_palms" % hid, 2)}), "mid")
	if not halo_p.is_empty():
		Light.halo_rows(ctx, halo_p, 0.45, warm, 0.5, {"floor": halo_f, "range": "mid"})
	# warm air behind the palms, so they stand dark against it
	for hz in HAZE:
		var dz := float(hz[0])
		if dz < SEEN + 1.0:
			_haze(b, G, zf - dz, float(hz[1]), warm)
	# light on the floor inside each door and on the axis path between the beds
	for dx in G["doors"]:
		Light.pool(b, Vector3(float(dx), y0, zf - 4.2), Vector3(0.0, 0.0, -3.6), Vector3(1.6, 0.0, 0.0), warm, 0.3)
	Light.pool(b, Vector3(G["xc"], y0, zf - 12.5), Vector3(0.0, 0.0, -3.0), Vector3(1.4, 0.0, 0.0), warm, 0.24)
	_spots(ctx, G, beds)


## The beds the street sees: a raised bed behind the sill between the door corridors, and a bed
## round each cluster of the data's palms within SEEN of the front, clear of the door corridors.
## Each [x0, x1, z0, z1, height].
static func _beds(h: Dictionary, G: Dictionary) -> Array:
	var zf: float = G["zf"]
	var out: Array = []
	var cuts: Array = []
	for dx in G["doors"]:
		cuts.append([float(dx) - DOOR_W * 0.5 - CORRIDOR, float(dx) + DOOR_W * 0.5 + CORRIDOR])
	for seg in _cut([G["x0"] + 0.6, G["x1"] - 0.6], cuts):
		out.append([seg[0], seg[1], zf - SILL_IN - FRONT_BED_D, zf - SILL_IN + SINK, FRONT_BED_H])
	var rows := {}
	for p in h.get("palms", []):
		if not (p is Dictionary) or not (p.get("p", null) is Array):
			continue
		var pz := float(p["p"][1])
		if zf - pz > SEEN or zf - pz < 0.0:
			continue
		var key := roundi(pz / ROW_TOL)
		if not rows.has(key):
			rows[key] = []
		rows[key].append(Vector2(float(p["p"][0]), pz))
	var front_back := zf - SILL_IN - FRONT_BED_D - 1.8    # an aisle behind the raised bed
	for key in rows:
		var ps: Array = rows[key]
		ps.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x)
		var i := 0
		while i < ps.size():
			var j := i
			while j + 1 < ps.size() and (ps[j + 1] as Vector2).x - (ps[j] as Vector2).x <= BED_GAP:
				j += 1
			var zc: float = (ps[i] as Vector2).y
			var z1 := minf(zc + BED_HALF, front_back)
			var rx := [maxf((ps[i] as Vector2).x - BED_PAD, G["x0"] + 1.5), minf((ps[j] as Vector2).x + BED_PAD, G["x1"] - 1.5)]
			if z1 - (zc - BED_HALF) > 1.5:
				for seg in _cut(rx, cuts):
					out.append([seg[0], seg[1], zc - BED_HALF, z1, BED_H])
			i = j + 1
	return out


## The parts of [a, b] outside every cut [c0, c1], each at least 2 m long.
static func _cut(seg: Array, cuts: Array) -> Array:
	var parts: Array = [[float(seg[0]), float(seg[1])]]
	for c in cuts:
		var nxt: Array = []
		for p in parts:
			if float(c[1]) <= p[0] or float(c[0]) >= p[1]:
				nxt.append(p)
				continue
			if float(c[0]) - p[0] >= 2.0:
				nxt.append([p[0], float(c[0])])
			if p[1] - float(c[1]) >= 2.0:
				nxt.append([float(c[1]), p[1]])
		parts = nxt
	return parts


## The soil height (above the floor) of the bed holding (x, z), else the bed kerb height.
static func _bed_top_at(beds: Array, x: float, z: float) -> float:
	for r in beds:
		if x >= float(r[0]) and x <= float(r[1]) and z >= float(r[2]) and z <= float(r[3]):
			return float(r[4])
	return BED_H


## A coping round a bed's top edge (four lips).
static func _coping(b, r: Array, top: float, pal: Dictionary) -> void:
	var w := 0.22
	var x0 := float(r[0]) + w * 0.5
	var x1 := float(r[1]) - w * 0.5
	var z0 := float(r[2]) + w * 0.5
	var z1 := float(r[3]) - w * 0.5
	Prim.planter_lip(b, Vector3(x0, top, z1), Vector3(x1, top, z1), w, pal, 0.1, 0.04)
	Prim.planter_lip(b, Vector3(x0, top, z0), Vector3(x1, top, z0), w, pal, 0.1, 0.04)
	Prim.planter_lip(b, Vector3(x0, top, z0 + w), Vector3(x0, top, z1 - w), w, pal, 0.1, 0.04)
	Prim.planter_lip(b, Vector3(x1, top, z0 + w), Vector3(x1, top, z1 - w), w, pal, 0.1, 0.04)


## A bed's blocker in the face frame (DESIGN 3.3: {f, a, r, y}).
static func _blocker(ctx, G: Dictionary, r: Array, y0: float, top: float) -> Dictionary:
	var p0: Vector2 = ctx.AR(Vector2(float(r[0]), float(r[2])))
	var p1: Vector2 = ctx.AR(Vector2(float(r[1]), float(r[3])))
	return {"f": String(G["face"]), "a": [minf(p0.x, p1.x), maxf(p0.x, p1.x)], "r": [minf(p0.y, p1.y), maxf(p0.y, p1.y)], "y": [y0, top]}


## A few standing figures just inside the glass: in the aisle behind the raised bed and in the door
## corridors, facing the garden or the glass.
static func _spots(ctx, G: Dictionary, beds: Array) -> void:
	var zf: float = G["zf"]
	var y0: float = G["y0"]
	var rng := RandomNumberGenerator.new()
	rng.seed = Plan.seed_d(ctx.data, "HALL_%s_spots" % String(G["id"]), 1)
	var aisle := zf - SILL_IN - FRONT_BED_D - 0.9
	var doors: Array = G["doors"]
	for dx in doors:
		var x := float(dx) + rng.randf_range(-1.2, 1.2)
		ctx.spots.append({"p": Vector3(x, y0, zf - rng.randf_range(2.0, 4.5)), "yaw": PI + rng.randf_range(-0.6, 0.6), "kind": "stand"})
	var tries := 0
	var n := 0
	while n < 4 and tries < 24:
		tries += 1
		var x := rng.randf_range(float(G["x0"]) + 4.0, float(G["x1"]) - 4.0)
		var z := aisle + rng.randf_range(-0.4, 0.4)
		if _in_bed(beds, x, z):
			continue
		ctx.spots.append({"p": Vector3(x, y0, z), "yaw": (0.0 if rng.randf() < 0.4 else PI) + rng.randf_range(-0.5, 0.5), "kind": "stand"})
		n += 1


static func _in_bed(beds: Array, x: float, z: float) -> bool:
	for r in beds:
		if x >= float(r[0]) - 0.6 and x <= float(r[1]) + 0.6 and z >= float(r[2]) - 0.6 and z <= float(r[3]) + 0.6:
			return true
	return false


## A card of warm air across the hall at z: additive, strongest at the floor, gone above the
## springing, faded toward both side walls (copied from glasshall.gd _haze, one card).
static func _haze(b, G: Dictionary, z: float, k: float, col: Color) -> void:
	var x0: float = G["x0"] + 0.5
	var x1: float = G["x1"] - 0.5
	var y0: float = G["y0"]
	var yt: float = G["sf"] + HAZE_TOP
	var cu0 := Color(1.0, 0.0, 1.0, 0.6)
	var nx := 12
	var nn := Vector3.BACK
	for i in nx:
		var xa := lerpf(x0, x1, float(i) / nx)
		var xb := lerpf(x0, x1, float(i + 1) / nx)
		var ea := 1.0 - pow(absf(xa - float(G["xc"])) / (float(G["R"])), 4.0)
		var eb := 1.0 - pow(absf(xb - float(G["xc"])) / (float(G["R"])), 4.0)
		var pts := [Vector3(xa, y0, z), Vector3(xb, y0, z), Vector3(xb, yt, z), Vector3(xa, yt, z)]
		var al := [k * ea, k * eb, 0.0, 0.0]
		for t in [[0, 1, 2], [0, 2, 3]]:
			for q in t:
				var c := col
				c.a = float(al[q])
				b.glowbuf.add_vertex(pts[q], nn, c, Vector2.ZERO, Vector2.ZERO, cu0)


# -------------------------------------------------------------------------------------------
# shapes and helpers

## The steel palette (toned for this job): dark to the street, lamp-washed bronze inside.
static func _steel(ctx) -> Dictionary:
	var s: Color = ctx.c(STEEL)
	var sd: Color = ctx.c(STEEL_SIDE)
	return {"front": s, "side": sd, "top": sd, "bottom": sd, "back": ctx.c(STEEL_IN)}


## A point of the front at radius r and angle a (0 east .. PI west) about the hub, at z.
static func _fp(G: Dictionary, r: float, a: float, z: float) -> Vector3:
	return Vector3(float(G["xc"]) + cos(a) * r, float(G["sf"]) + sin(a) * r, z)


static func _p2(G: Dictionary, r: float, a: float) -> Vector2:
	return Vector2(float(G["xc"]) + cos(a) * r, float(G["sf"]) + sin(a) * r)


## A point on the vault's barrel of radius r at angle a, at z.
static func _vp(G: Dictionary, r: float, a: float, z: float) -> Vector3:
	return Vector3(float(G["xc"]) + cos(a) * r, float(G["sf"]) + sin(a) * r, z)


## A closed piece of a ring round the hub: radii r0..r1, angles a0..a1, from z0 to z1.
static func _arc_seg(b, G: Dictionary, r0: float, r1: float, a0: float, a1: float, z0: float, z1: float, pal) -> void:
	Prim.hexa(b, [_fp(G, r0, a0, z0), _fp(G, r0, a1, z0), _fp(G, r1, a1, z0), _fp(G, r1, a0, z0),
		_fp(G, r0, a0, z1), _fp(G, r0, a1, z1), _fp(G, r1, a1, z1), _fp(G, r1, a0, z1)], pal, Vector3.BACK)


## A closed bar lying in the front: centre line p -> q (x, y), w wide in the front, z0..z1 deep.
static func _fbar(b, p: Vector2, q: Vector2, w: float, z0: float, z1: float, pal) -> void:
	var dv := q - p
	if dv.length() < 1e-3:
		return
	var s := Vector2(-dv.y, dv.x).normalized() * (w * 0.5)
	var c := [p - s, p + s, q + s, q - s]
	var pts: Array = []
	for zz in [z0, z1]:
		for v in c:
			pts.append(Vector3((v as Vector2).x, (v as Vector2).y, zz))
	Prim.hexa(b, pts, pal, Vector3.BACK)


## The low mullions' x: the edges of each door's bay, and in the free spans between, bays of about
## BAY m (never at the hall's ends: the fins stand there).
static func _mullions(G: Dictionary) -> Array:
	var x0: float = G["x0"]
	var x1: float = G["x1"]
	var out: Array = []
	var free: Array = []
	var cur := x0
	for dx in G["doors"]:
		var a := maxf(x0, float(dx) - DOOR_W * 0.5 - DOOR_SIDE)
		var e := minf(x1, float(dx) + DOOR_W * 0.5 + DOOR_SIDE)
		if a > cur + 0.5:
			free.append([cur, a])
		out.append(a)
		out.append(e)
		cur = e
	if x1 > cur + 0.5:
		free.append([cur, x1])
	for f in free:
		var n := maxi(1, roundi((float(f[1]) - float(f[0])) / BAY))
		for k in range(1, n):
			out.append(lerpf(float(f[0]), float(f[1]), float(k) / n))
	var keep: Array = []
	out.sort()
	for x in out:
		if float(x) - x0 < 0.4 or x1 - float(x) < 0.4:
			continue
		if not keep.is_empty() and float(x) - float(keep[keep.size() - 1]) < 0.4:
			continue
		keep.append(x)
	return keep


static func _verts(b, ctx) -> int:
	var n: int = b.surf.size() + b.win.size() + b.glowbuf.size() + b.over.size()
	if ctx.near != null and ctx.near != b:
		n += ctx.near.surf.size() + ctx.near.win.size() + ctx.near.glowbuf.size() + ctx.near.over.size()
	return n


## A number from the data (a float, an int or a numeric string), else dflt.
static func _num(v, dflt: float) -> float:
	if v is float or v is int:
		return float(v)
	if v is String and (v as String).is_valid_float():
		return (v as String).to_float()
	return dflt


## The leading number of a data text such as "0.3 x radius, on the springing line", else dflt.
static func _lead(v, dflt: float) -> float:
	if v is float or v is int:
		return float(v)
	if v is String:
		var tok := (v as String).strip_edges().split(" ", false)
		if tok.size() > 0 and tok[0].is_valid_float():
			return tok[0].to_float()
	return dflt
