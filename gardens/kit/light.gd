extends RefCounted
## THE GARDENS' painted light (gardens/DESIGN.md 4.4, decision 4). Statics only, pure, safe inside
## a worker step:   const Light = preload("res://gardens/kit/light.gd")
##
## Every light is additive paint, never an engine light and never b.glow() (it faces +z only).
## MILESTONE 2 FIX (the reviews: "orange smears, long gradient streaks that read as rendering
## faults"; the manager's note 16): light reads as coming from a source, and it is SHORT.
## - pool: a lamp's halo on a floor or a soffit: at most 3.8 m (floor) / 2.6 m (soffit) across,
##   never longer than twice its width, two flat tones with a clear step ("step", the default) or one
##   soft falloff ("soft"). A legacy call that asks for a band along a whole front becomes a spill
##   field on a floor and nothing on a soffit.
## - lamp_light: everything one lamp throws, centred on the lamp: the floor halo under it, the
##   soffit halo over it, a small glow on the wall behind it.
## - spill_field: a shop cluster's spill on the paving: a flat warm field in front of the lit
##   windows, 6-8 m out, in two flat tones, strongest at the front.
## - wash: a low glow on a wall under a source, full at its foot, fading softly up and at the ends.
## - uplight / uplight_span: lit planting: a lit planter lip (a warm cream strip under the coping
##   and a glow under it) and a wash on the riser behind the plants, 2-3 m up. The span form is the
##   one for a plant group (6-15 m): the dark plants stand against a warm patch.
## - lip_strip: the lit lip alone, on any planter face (a free planter, a bed, a stair cheek).
## - lit_window / slot_light: lit panes (b.win); slot_light lights a window_group's tall slots with
##   one reveal glow, a glow down to the lip under the sill, a halo on the floor and a porch lamp.
## - spill: the soft glow a lit window throws on its reveal and the wall round it.
## - halo_rows: small camera-facing halos by the hundred (one MultiMesh, flora_halo.gdshader).
## Glows are radial quads in the glow buffer (deco_glow: shape = (1 - r) ^ falloff): a falloff of
## about 0.2 gives a flat shape with a clear edge, 1.3-1.6 a soft one.
##
## Colours: one warm family, the style skill's measured lamp values as the plan holds them
## (gardens/plan.gd WARM #e59949 the place's lamp amber, HOT, HOT_CORE, SHOP #dd873f; here LIT
## #d08e4d the tall slot glass, LIP_LIT #c58557 the lit planter lip). Warm colours pass the open
## world's tone unchanged, so they need no toning.
##
## Placement rules the kits keep (the style skill and the check reports): light only where a
## source is (a lamp, a lit window, a shop, an uplit planter); lamps and halos never in even rows
## (vary the spacing, leave dark gaps); never a lit ribbon along a whole ledge (short spans only).
##
## Signatures:
##   pool(b, c, ax, ay, col, k := 0.4, n := Vector3.UP, style := "") -> int      a short halo
##   lamp_light(b, ctx, lamp, floor_y, col := WARM, opts := {}) -> int          one lamp's light
##   spill_field(b, p0, p1, out, reach := 7.0, col := SHOP, k := 0.3) -> int  a shop's floor spill
##   wash(b, p0, p1, n, h, col, k := 0.2) -> int            p0, p1 the foot line ON the wall
##   halo_rows(ctx, pos, r, col, k, opts := {}) -> Dictionary     appends [range, rows] to ctx.halos
##   lit_window(b, quad, n, style := "flat") -> bool         quad [bl, br, tr, tl], n its outward normal
##   slot_light(b, ctx, quads, n, opts := {}) -> int         a window group's tall lit slots
##   spill(b, quad, n, k := 0.16, opts := {}) -> int         the glow round a lit window
##   uplight(b, ctx, p, col := WARM, opts := {}) -> Dictionary   one lamp at a planter's soil top
##   uplight_span(b, ctx, p0, p1, col := WARM, opts := {}) -> Dictionary   a lit plant group
##   lip_strip(b, q0, q1, n_out, col := WARM, k := 0.24, opts := {}) -> int    a lit planter lip
##   debug_marks(b, ctx)                                     the whole vocabulary on one street
## Each returns the glow vertices it wrote (or what it did), so a caller can count.

const Plan = preload("res://gardens/plan.gd")
const Prim = preload("res://gardens/kit/prim.gd")
const Builder = preload("res://scripts/builder.gd")

const LIT := Color("#d08e4d")    ## the tall slot's glass (the style skill's LIT; the hall glass family)
const LIP_LIT := Color("#c58557")  ## the lit planter lip (from the painting's light family)

const OUT := 0.06            ## painted light lies this far out from the surface it lights
const WASH_K := 0.2          ## a wash's strength
const WASH_FALL := 1.3       ## radial falloff exponent of a wash
const POOL_K := 0.4
const POOL_LIFT := 0.03      ## a pool this far over its floor (under its soffit)
const POOL_HALF_FLOOR := 1.9     ## a floor halo is at most 3.8 m across
const POOL_HALF_SOFFIT := 1.3    ## a soffit halo at most 2.6 m
const POOL_RATIO := 2.0      ## a halo is never longer than twice its width
const POOL_EDGE := 0.2       ## "step": the core tone nearly flat with a clear edge
const POOL_EDGE_OUT := 0.35  ## "step": the outer tone a little softer at its rim (still a clear step)
const POOL_CORE := 0.55      ## "step": the core tone's size against the halo's
const POOL_SOFT_FALL := 1.5  ## "soft": one falloff from the middle
const POOL_LONG := 3.0       ## a pool call longer than this many halo lengths is a band (old use)
const LEGACY_HALF := 4.0    ## an old long floor pool keeps only its middle 8 m as one shop field
const LEGACY_REACH := 6.0   ## ... reaching at most 6 m out
const POOL_STYLE := "step"   ## the default halo style (chosen beside scene 1 and the reference)
const LAMP_K := 0.42         ## lamp_light's strength
const FIELD_K := 0.3         ## spill_field's strength at the front
const FIELD_REACH := 7.0     ## how far a shop's spill reaches out (6-8 m)
const FIELD_SPLIT := 0.45    ## the bright front tone covers this share of the reach
const FIELD_FAR := 0.45      ## the far tone's strength against the front's
const FIELD_EDGE := 0.2      ## each tone nearly flat, a clear edge
const FIELD_END := 1.0       ## soft ends of a field along the front
const FOG_ATT := 0.8         ## how much the haze eats a wash or a pool (the lab's pool value)
const HALO_R_MIN := 0.2      ## halos stay small (flora.gd halo_rows: about 0.6-1.6 m)
const HALO_R_MAX := 1.6
const HALO_KIND := 8         ## gardens/flora.gd's kind index HALO (its enum); flora.nodes() takes
                             ## the kind by name, rows carry the index for flora.merge()
const UP_WASH_H := 1.6       ## a point uplight's wash height
const UP_WASH_L := 5.0       ## and length (at least three times the height)
const UP_REACH := 4.0        ## a point uplight lights a wall or a lip at most this far from it
const UP_LIP_H := 0.7        ## a point uplight's lit band under a planter's top edge
const UP_LIP_L := 3.2
const UP_LIP_K := 2.4        ## the lip glows this many times a wash (the reference's bright planter lips)
const UP_SPAN_K := 0.24      ## uplight_span's wash strength
const UP_SPAN_MAX := 15.0    ## a lit plant group is at most this long (never a ribbon)
const UP_SPAN_WASH_H := 2.6  ## its wash on the riser behind reaches this high
const UP_SPAN_REACH := 14.0  ## the riser behind may stand this far behind the plants (a ledge's depth)
const STRIP_H := 0.3         ## the lit lip strip's height
const STRIP_OUT := 0.035     ## and how far it stands proud of the planter face
const STRIP_GLOW := 0.9      ## the glow under the strip reaches this far down the face
const SLOT_SPILL_K := 0.15   ## a window group's reveal glow
const SLOT_BELOW := 2.4      ## its glow down the wall under the sill (reach 2-3 m)

## lit_window styles (scripts/builder.gd window(): colour, cols, rows, bar, intensity,
## bottom_boost, top_dim, mullion). "wide" allows a quad wider than tall.
const STYLES := {
	"flat": {"cols": 1, "rows": 3, "bar": 0.03, "intensity": 0.85, "bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.1},
	"dim": {"cols": 1, "rows": 3, "bar": 0.03, "intensity": 0.55, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.1},
	"pair": {"cols": 2, "rows": 3, "bar": 0.03, "intensity": 0.85, "bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.1},
	"shop": {"cols": 4, "rows": 2, "bar": 0.025, "intensity": 0.8, "bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.1, "wide": true},
	"transom": {"cols": 3, "rows": 1, "bar": 0.04, "intensity": 0.7, "wide": true},
	"slot": {"cols": 1, "rows": 2, "bar": 0.025, "intensity": 0.95, "bottom_boost": 0.45, "top_dim": 0.25, "mullion": 0.08, "color": LIT},
	"slot2": {"cols": 2, "rows": 2, "bar": 0.025, "intensity": 0.95, "bottom_boost": 0.45, "top_dim": 0.25, "mullion": 0.08, "color": LIT},
}


# -------------------------------------------------------------------------------------------
# the plateau strip: three quads in radial mode

## Quads from the line q0..q1 (the full-strength edge) over the side vector s: UV v runs 0.5 at
## the line to 1 at q + s (both = false: one side only) or 0 at q - s to 1 at q + s (both = true:
## the line is the middle). Ends: e metres of falloff at each end (UV u 0 -> 0.5), flat between.
static func _strip(b, q0: Vector3, q1: Vector3, s: Vector3, e: float, col: Color, k: float, falloff: float, both: bool) -> int:
	var l := q0.distance_to(q1)
	if l < 0.05:
		return 0
	var dv := (q1 - q0) / l
	e = clampf(e, 0.01, l * 0.5)
	var xs := [0.0, e, l - e, l]
	var us := [0.0, 0.5, 0.5, 1.0]
	var cc := col
	cc.a = 1.0
	var cu0 := Color(k, 1.0, falloff, FOG_ATT)
	var nn := dv.cross(s).normalized()
	var lo := -s if both else Vector3.ZERO
	var v_lo := 0.0 if both else 0.5
	for i in 3:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 1e-4:
			continue
		var a0 := q0 + dv * x0
		var a1 := q0 + dv * x1
		var p0 := a0 + lo
		var p1 := a1 + lo
		var p2 := a1 + s
		var p3 := a0 + s
		var u0: float = us[i]
		var u1: float = us[i + 1]
		var t0 := Vector2(u0, v_lo)
		var t1 := Vector2(u1, v_lo)
		var t2 := Vector2(u1, 1.0)
		var t3 := Vector2(u0, 1.0)
		for tri in [[p0, p1, p2, t0, t1, t2], [p0, p2, p3, t0, t2, t3]]:
			b.glowbuf.add_vertex(tri[0], nn, cc, tri[3], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(tri[1], nn, cc, tri[4], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(tri[2], nn, cc, tri[5], Vector2.ZERO, cu0)
	return 18


## The direction up a wall with outward normal n (in the wall's plane).
static func _up_on(n: Vector3) -> Vector3:
	var nn := n.normalized()
	var u := Vector3.UP - nn * nn.dot(Vector3.UP)
	if u.length() < 1e-3:
		return Vector3.BACK
	return u.normalized()


static func _hz(v: Vector3) -> Vector3:
	var h := Vector3(v.x, 0.0, v.z)
	return h.normalized() if h.length() > 1e-4 else Vector3.ZERO


# -------------------------------------------------------------------------------------------
# washes, halos on floors and soffits, fields

## A long low wash on a wall: p0, p1 its foot line ON the wall face (model points), n the wall's
## outward normal (a battered riser's leans up), h how high it reaches. Full strength k along the
## foot, falling softly to nothing at the top and over the ends. The length is at least three
## times the height (a short wash gets a lower h). Drawn OUT in front of the face. Returns the
## vertices written (18). Only under a source: a planter's lamps, a shop's glass, a niche's foot.
static func wash(b, p0: Vector3, p1: Vector3, n: Vector3, h: float, col: Color, k := WASH_K) -> int:
	var l := p0.distance_to(p1)
	if l < 0.3 or h <= 0.0:
		return 0
	h = minf(h, l / 3.0)
	var nn := n.normalized()
	var off := nn * OUT
	return _strip(b, p0 + off, p1 + off, _up_on(nn) * h, minf(h * 1.5, l * 0.3), col, k, WASH_FALL, false)


## A lamp's HALO on a floor (n UP) or a soffit (n DOWN): c its centre (on the floor, under the
## lamp), ax and ay its half axes in that plane. It is SHORT: the longer half axis is cut to 1.9 m
## on a floor and 1.3 m on a soffit (the shape keeps its proportions), and it is never longer than
## twice its width. style "step" (POOL_STYLE, the default): two nearly flat tones, a core of 0.55
## the size on top of the whole, each with a clear edge; "soft": one soft falloff from the middle.
## k is the strength in the middle. Returns the glow vertices (12 or 6).
## OLD USE: a call whose half axis is longer than 3 halo lengths (a pool stretched along a whole shop
## front or arcade) is a band, never a halo: on a floor it becomes spill_field() from its near long
## edge outward over its middle 8 m only (reach twice the short half axis, 3-6 m); on a soffit or a wall it draws nothing
## (a soffit is lit only by the halo over a lamp: lamp_light(..., {"soffit_y": ...})).
## Never lay halos in an even row: one per source, spacing varied, dark gaps between.
static func pool(b, c: Vector3, ax: Vector3, ay: Vector3, col: Color, k := POOL_K, n := Vector3.UP, style := "") -> int:
	var la := ax.length()
	var lw := ay.length()
	if la < 0.1 or lw < 0.05:
		return 0
	var nn := n.normalized()
	var cap := POOL_HALF_SOFFIT if nn.y < -0.5 else POOL_HALF_FLOOR
	if maxf(la, lw) > cap * POOL_LONG:
		if nn.y <= 0.5:
			return 0
		var al := ax if la >= lw else ay
		var ac := ay if la >= lw else ax
		var hc := ac.length()
		var dc := ac / hc
		var front := c - dc * hc
		al = al.normalized() * minf(al.length(), LEGACY_HALF)
		return spill_field(b, front - al, front + al, dc, clampf(hc * 2.0, 3.0, LEGACY_REACH), col, minf(k, FIELD_K))
	var s := minf(1.0, cap / maxf(la, lw))
	la *= s
	lw *= s
	if la > lw * POOL_RATIO:
		lw = la / POOL_RATIO
	elif lw > la * POOL_RATIO:
		la = lw / POOL_RATIO
	var dv := ax.normalized() * la
	var dw := ay.normalized() * lw
	var cc := c + nn * POOL_LIFT
	var st := style if style != "" else POOL_STYLE
	if st == "soft":
		Prim.pool(b, cc, dv, dw, col, k, POOL_SOFT_FALL, FOG_ATT)
		return 6
	Prim.pool(b, cc, dv, dw, col, k * 0.5, POOL_EDGE_OUT, FOG_ATT)
	Prim.pool(b, cc + nn * 0.005, dv * POOL_CORE, dw * POOL_CORE, col, k * 0.5, POOL_EDGE, FOG_ATT)
	return 12


## Everything ONE lamp throws, centred on it, so its light reads as coming from it: lamp the lamp's
## centre (Prim.lantern() / lantern_wall() return it), floor_y the floor under it.
## - a halo on the floor under the lamp: radius half the lamp's height (1.2-1.9 m), a little longer
##   along the walk; a wall lamp's halo is moved out by opts.out (the horizontal direction from the
##   wall to the walk) so it does not run into the wall;
## - opts.soffit_y: a halo on the soffit over the lamp (1-1.3 m radius, 0.8 the strength);
## - opts.wall_p (+ opts.wall_n): a small round glow on the wall behind a wall lamp (0.9 m);
## - opts.halo (true, needs ctx): the camera-facing halo at the lamp (halo_rows, range opts.range).
## Other opts: along (the walk's direction; default across opts.out, else x), k (LAMP_K), style
## ("step" / "soft"). col defaults to the plan's WARM. Returns the glow vertices.
static func lamp_light(b, ctx, lamp: Vector3, floor_y: float, col := Color(0, 0, 0, 0), opts: Dictionary = {}) -> int:
	if col.a <= 0.0:
		col = Plan.WARM
	var k := float(opts.get("k", LAMP_K))
	var st := String(opts.get("style", ""))
	var out := _hz(opts.get("out", Vector3.ZERO))
	var along := _hz(opts.get("along", Vector3.ZERO))
	if along == Vector3.ZERO:
		along = Vector3.UP.cross(out).normalized() if out != Vector3.ZERO else Vector3.RIGHT
	var across := Vector3.UP.cross(along).normalized()
	var hgt := maxf(lamp.y - floor_y, 0.5)
	var r := clampf(hgt * 0.5, 1.2, POOL_HALF_FLOOR)
	var fc := Vector3(lamp.x, floor_y, lamp.z) + out * (r * 0.55)
	var nv := pool(b, fc, along * r, across * (r * 0.8), col, k, Vector3.UP, st)
	if opts.has("soffit_y"):
		var sy := float(opts["soffit_y"])
		var rs := clampf((sy - lamp.y) * 1.6 + 0.6, 1.0, POOL_HALF_SOFFIT)
		nv += pool(b, Vector3(lamp.x, sy, lamp.z) + out * (rs * 0.25), along * rs, across * (rs * 0.8), col, k * 0.8, Vector3.DOWN, st)
	if opts.has("wall_p"):
		var wp: Vector3 = opts["wall_p"]
		var wn: Vector3 = opts.get("wall_n", out)
		wn = wn.normalized() if wn.length() > 1e-4 else Vector3.BACK
		var wu := _up_on(wn)
		var wa := wu.cross(wn).normalized()
		Prim.pool(b, wp + wn * OUT, wa * 0.9, wu * 0.9, col, k * 0.6, 1.4, FOG_ATT)
		nv += 6
	if bool(opts.get("halo", false)) and ctx != null:
		halo_rows(ctx, PackedVector3Array([lamp]), 0.5, col, 0.55, {"floor": floor_y, "range": String(opts.get("range", "mid"))})
	return nv


## A shop cluster's SPILL on the paving: a flat warm field in front of its lit windows. p0, p1 the
## front edge ON the floor at the windows (model points), out the horizontal direction away from
## the windows, reach how far it goes (clamped 2-8 m; 6-8 m for a shop run). Two flat tones with a
## clear step: the front FIELD_SPLIT of the reach at k, the rest at k x FIELD_FAR; soft over 1 m at
## both ends. One per shop cluster, never along a whole street. col defaults to the plan's SHOP.
## Returns the glow vertices (36).
static func spill_field(b, p0: Vector3, p1: Vector3, out: Vector3, reach := FIELD_REACH, col := Color(0, 0, 0, 0), k := FIELD_K) -> int:
	if col.a <= 0.0:
		col = Plan.SHOP
	var hz := _hz(out)
	var l := p0.distance_to(p1)
	if hz == Vector3.ZERO or l < 0.5:
		return 0
	reach = clampf(reach, 2.0, 8.0)
	var lift := Vector3(0.0, POOL_LIFT, 0.0)
	var e := minf(FIELD_END, l * 0.25)
	var nv := _strip(b, p0 + lift, p1 + lift, hz * reach, e, col, k * FIELD_FAR, FIELD_EDGE, false)
	nv += _strip(b, p0 + lift * 1.2, p1 + lift * 1.2, hz * (reach * FIELD_SPLIT), e, col, k * (1.0 - FIELD_FAR), FIELD_EDGE, false)
	return nv


# -------------------------------------------------------------------------------------------
# halos

## Small camera-facing halos at pos (model coordinates; the light's centre), radius r (a float
## or an array, clamped to HALO_R_MIN..HALO_R_MAX), sRGB colour col, intensity k (about 0.4-0.7).
## Rows in gardens/flora.gd's format, drawn by flora.nodes(parent, "halo", rows) with
## flora_halo.gdshader (it also fades a halo softly where it meets a wall). The centre is kept at
## least one radius above opts.floor (a float or an array: the floor under each light), so the
## ground never cuts a halo; without opts.floor the centres stay where they are. The rows are
## APPENDED to ctx.halos as [opts.range or "mid", rows] and returned (do not append them again).
## Radius and strength jitter a little from ctx.rng. Never in even rows.
static func halo_rows(ctx, pos: PackedVector3Array, r, col: Color, k: float, opts: Dictionary = {}) -> Dictionary:
	var n := pos.size()
	var out := {"kind": HALO_KIND, "n": 0, "x": PackedFloat32Array(), "v": PackedByteArray()}
	if n == 0:
		return out
	var rng: RandomNumberGenerator = ctx.rng
	var fl = opts.get("floor", null)
	var x := PackedFloat32Array()
	x.resize(n * 16)
	x.fill(0.0)
	var vv := PackedByteArray()
	vv.resize(n)
	vv.fill(0)
	for i in n:
		var ri := float(r[mini(i, r.size() - 1)]) if (r is Array or r is PackedFloat32Array) else float(r)
		ri = clampf(ri, HALO_R_MIN, HALO_R_MAX) * (1.0 + (rng.randf_range(-0.1, 0.1) if rng != null else 0.0))
		var p := pos[i]
		if fl != null:
			var fy := float(fl[mini(i, fl.size() - 1)]) if (fl is Array or fl is PackedFloat32Array) else float(fl)
			p.y = maxf(p.y, fy + ri)
		var s := i * 16
		x[s] = ri
		x[s + 3] = p.x
		x[s + 5] = ri
		x[s + 7] = p.y
		x[s + 10] = ri
		x[s + 11] = p.z
		x[s + 12] = col.r
		x[s + 13] = col.g
		x[s + 14] = col.b
		x[s + 15] = k * (1.0 + (rng.randf_range(-0.2, 0.2) if rng != null else 0.0))
	out["n"] = n
	out["x"] = x
	out["v"] = vv
	ctx.halos.append([String(opts.get("range", "mid")), out])
	return out


# -------------------------------------------------------------------------------------------
# windows

## A lit pane into b.win: quad [bl, br, tr, tl] as seen from outside, n its outward normal.
## b.window() turns its normal toward b.view_origin, so the origin is set far out along n for the
## call and restored after (DESIGN rule 0). style: a name in STYLES or a Dictionary over "flat";
## its colour defaults to the plan's WARM (SHOP for "shop", LIT for "slot" and "slot2"). TALL
## STRIPS ONLY: a quad wider than 0.8 x its height is refused (returns false) unless the style is
## "wide" (shop, transom).
static func lit_window(b, quad: Array, n: Vector3, style = "flat") -> bool:
	if quad.size() < 4:
		return false
	var bl: Vector3 = quad[0]
	var br: Vector3 = quad[1]
	var tr: Vector3 = quad[2]
	var tl: Vector3 = quad[3]
	var st: Dictionary
	if style is Dictionary:
		st = (STYLES["flat"] as Dictionary).duplicate()
		st.merge(style, true)
	else:
		st = (STYLES.get(String(style), STYLES["flat"]) as Dictionary).duplicate()
		if not st.has("color"):
			st["color"] = Plan.SHOP if String(style) == "shop" else Plan.WARM
	if not st.has("color"):
		st["color"] = Plan.WARM
	if not bool(st.get("wide", false)) and bl.distance_to(br) > 0.8 * bl.distance_to(tl):
		return false
	var keep: Vector3 = b.view_origin
	b.view_origin = (bl + br + tr + tl) * 0.25 + n.normalized() * 1000.0
	b.window(bl, br, tr, tl, st)
	b.view_origin = keep
	return true


## The TALL LIT SLOTS of a window group (Prim.window_group()'s "panes" and "lit"): quads the panes
## [bl, br, tr, tl], n the wall's outward normal. Draws
## - each lit pane in style "slot" (LIT #d08e4d, brighter at the bottom, one dark transom; "slot2"
##   with a mullion as well, chosen for panes 1.6 m wide or more),
## - ONE soft glow on the reveal round the whole group (behind the panes),
## - ONE glow down the wall under the sill, SLOT_BELOW m (to the planter lip under the group),
## - opts.lip [q0, q1] (+ opts.lip_n): a glow on that planter lip's face (a lit lip under the group),
## - opts.floor_y: a short halo on the floor in front of the group,
## - opts.porch (a lamp centre, from Prim.lantern_wall()): its camera-facing halo (needs ctx) and a
##   small glow on the wall round it.
## Other opts: lit (an Array of bools, one per pane; default all lit), style, col (the glow colour,
## default WARM), k (SLOT_SPILL_K). Nothing but the panes when no pane is lit. Returns glow vertices.
static func slot_light(b, ctx, quads: Array, n: Vector3, opts: Dictionary = {}) -> int:
	if quads.is_empty():
		return 0
	var lit = opts.get("lit", null)
	var col: Color = opts.get("col", Plan.WARM)
	var k := float(opts.get("k", SLOT_SPILL_K))
	var nn := n.normalized()
	var any := false
	for i in quads.size():
		if lit is Array and i < lit.size() and not bool(lit[i]):
			continue
		var q: Array = quads[i]
		var wide := (q[0] as Vector3).distance_to(q[1]) >= 1.6
		var st = opts.get("style", "slot2" if wide else "slot")
		if lit_window(b, q, nn, st):
			any = true
	if not any:
		return 0
	var bl: Vector3 = quads[0][0]
	var br: Vector3 = quads[quads.size() - 1][1]
	var tl: Vector3 = quads[0][3]
	var hu := (br - bl) * 0.5
	var hv := (tl - bl) * 0.5
	var du := hu.normalized()
	var dvv := hv.normalized()
	var nv := 6
	Prim.pool(b, bl + hu + hv - nn * 0.04, du * (hu.length() * 1.2 + 0.6), dvv * (hv.length() * 1.12 + 0.5), col, k, 1.6, FOG_ATT)
	var below := float(opts.get("below", SLOT_BELOW))
	nv += _strip(b, bl - dvv * 0.35 + nn * OUT, br - dvv * 0.35 + nn * OUT, -_up_on(nn) * below, minf(1.0, hu.length() * 0.5), col, k * 0.9, WASH_FALL, false)
	var hz := _hz(nn)
	if opts.has("lip"):
		var lp: Array = opts["lip"]
		var ln := _hz(opts.get("lip_n", nn))
		nv += _strip(b, (lp[0] as Vector3) + ln * OUT, (lp[1] as Vector3) + ln * OUT, Vector3(0.0, -0.8, 0.0), 0.6, col, k * 1.6, WASH_FALL, false)
	if opts.has("floor_y"):
		var fy := float(opts["floor_y"])
		var mid := bl + hu
		nv += pool(b, Vector3(mid.x, fy, mid.z) + hz * 1.6, _hz(hu) * minf(hu.length() + 0.4, POOL_HALF_FLOOR), hz * 1.2, col, k * 2.2)
	if opts.has("porch"):
		var pc: Vector3 = opts["porch"]
		var wa := _up_on(nn).cross(nn).normalized()
		Prim.pool(b, pc - hz * 0.4 + nn * OUT, wa * 0.8, _up_on(nn) * 0.8, col, 0.35, 1.4, FOG_ATT)
		nv += 6
		if ctx != null:
			halo_rows(ctx, PackedVector3Array([pc]), 0.45, col, 0.6, {"floor": float(opts.get("floor_y", pc.y - 2.5)), "range": "mid"})
	return nv


## The glow a lit window throws on the wall and the reveal round it: one radial quad a little
## behind the pane (it shows round the frame), wider than the window, plus a short halo on the floor
## in front when opts.floor_y is given (the floor height under the window). Returns the vertices.
static func spill(b, quad: Array, n: Vector3, k := 0.16, opts: Dictionary = {}) -> int:
	if quad.size() < 4:
		return 0
	var bl: Vector3 = quad[0]
	var br: Vector3 = quad[1]
	var tr: Vector3 = quad[2]
	var tl: Vector3 = quad[3]
	var nn := n.normalized()
	var c := (bl + tr) * 0.5 - nn * 0.04
	var hu := (br - bl) * 0.5
	var hv := (tl - bl) * 0.5
	var su := hu.normalized() * (hu.length() * 1.9 + 0.5)
	var sv := hv.normalized() * (hv.length() * 1.35 + 0.4)
	var col: Color = opts.get("col", Plan.WARM)
	Prim.pool(b, c, su, sv, col, k, 1.6, FOG_ATT)
	var nv := 6
	if opts.has("floor_y"):
		var fy := float(opts["floor_y"])
		var hz := Vector3(nn.x, 0.0, nn.z).normalized()
		var foot := (bl + br) * 0.5
		var fc := Vector3(foot.x, fy, foot.z) + hz * 1.1
		var along := Vector3(hu.x, 0.0, hu.z).normalized() * maxf(hu.length() * 2.4, 1.8)
		nv += pool(b, fc, along, hz * 0.9, col, k * 1.6)
	return nv


# -------------------------------------------------------------------------------------------
# uplights

## Where a planter stands on ctx's face, for a soil-top height y at distance pr: the tread m it
## stands on (the highest level at or below y - 0.1), the riser behind it (wall_r at its foot,
## lean, y_foot = the tread's level) and the planter's outer face (lip_r, default the tread's outer
## edge). opts wall_r / lip_r override them.
static func _planter_geo(ctx, y: float, opts: Dictionary) -> Dictionary:
	var d: Dictionary = ctx.data
	var f := String(ctx.face)
	var m := -1
	for i in 64:
		var ly := Plan.lv_d(d, i)
		if i > 0 and ly <= Plan.lv_d(d, i - 1):
			break
		if ly <= y - 0.1:
			m = i
	var wall_r := float(opts.get("wall_r", NAN))
	var lean := 0.0
	var y_foot := y
	if m >= 0:
		var rs := Prim.riser(ctx, m)
		if not rs.is_empty():
			y_foot = float(rs["y0"])
			lean = float(rs["lean"])
			if is_nan(wall_r):
				wall_r = float(rs["r0"])
	var lip_r := float(opts.get("lip_r", NAN))
	if is_nan(lip_r) and m >= 0:
		lip_r = Plan.edge_d(d, f, m)
	return {"m": m, "wall_r": wall_r, "lean": lean, "y_foot": y_foot, "lip_r": lip_r}


## A lamp in a planter at p (model point at the soil top, among the plants). It finds, on ctx's
## face, the tread the planter stands on and draws
## - a short wash (UP_WASH_L x UP_WASH_H) on the riser BEHIND it, when that riser is within
##   UP_REACH of p (a ledge planter: yes; a street edge planter: the shop wall is too far);
## - a lit lip: a band UP_LIP_H tall under the planter's top edge on its OUTER face (the face the
##   city sees), full at the edge and fading down, when that face is within UP_REACH in front.
## opts (all optional): wall_r / lip_r (override the r of the wall behind / of the planter's outer
## face), lip_y (the planter top; default p.y), k (strength, default WASH_K), along (half length
## scale 1.0). col defaults to the plan's WARM. Returns {"wash": bool, "lip": bool, "lit": the
## lamp amount 0..1 for the plants' rows (flora.rows opts.lit), "verts": int}.
## For a plant GROUP use uplight_span(): one lit lip strip and one wash for the whole group.
static func uplight(b, ctx, p: Vector3, col := Color(0, 0, 0, 0), opts: Dictionary = {}) -> Dictionary:
	var out := {"wash": false, "lip": false, "lit": 0.85, "verts": 0}
	if col.a <= 0.0:
		col = Plan.WARM
	var k := float(opts.get("k", WASH_K))
	var sc := float(opts.get("along", 1.0))
	if String(ctx.face) == "":
		return out
	var fr := Prim.frame(ctx)
	var ar: Vector2 = ctx.AR(Vector2(p.x, p.z))
	var a := ar.x
	var pr := ar.y
	var g := _planter_geo(ctx, p.y, opts)
	var wall_r := float(g["wall_r"])
	var lean := float(g["lean"])
	# the wash on the wall behind (smaller r), from the soil top up
	if not is_nan(wall_r) and pr - wall_r >= 0.0 and pr - wall_r <= UP_REACH:
		var dy := p.y - float(g["y_foot"])
		var wr := wall_r - lean * maxf(dy, 0.0)
		var nw := (fr.n + Vector3(0.0, lean, 0.0)).normalized()
		var hl := UP_WASH_L * 0.5 * sc
		out["verts"] = int(out["verts"]) + wash(b, fr.p(a - hl, wr, p.y), fr.p(a + hl, wr, p.y), nw, UP_WASH_H, col, k)
		out["wash"] = true
	# the lit lip on the planter's outer face (larger r)
	var lip_r := float(g["lip_r"])
	if not is_nan(lip_r) and lip_r - pr >= 0.0 and lip_r - pr <= UP_REACH:
		var ly := float(opts.get("lip_y", p.y))
		var hl2 := UP_LIP_L * 0.5 * sc
		var q0 := fr.p(a - hl2, lip_r + OUT, ly)
		var q1 := fr.p(a + hl2, lip_r + OUT, ly)
		out["verts"] = int(out["verts"]) + _strip(b, q0, q1, Vector3(0.0, -UP_LIP_H, 0.0), UP_LIP_H * 1.4, col, k * UP_LIP_K, WASH_FALL, false)
		out["lip"] = true
	return out


## LIT PLANTING for a plant GROUP on a ledge or a street planter (the owner's reference: dark
## plants against a warm patch over a lit planter lip). p0, p1: the group's two ends at the soil
## top (model points; 6-15 m apart; a longer span is cut to UP_SPAN_MAX about its middle, a span
## under 1 m draws nothing). It finds the tread, the riser behind and the planter's outer face as
## uplight() does, and draws
## - a WASH on the riser behind the plants, 0.8 m past both ends, UP_SPAN_WASH_H (2.6 m) up,
##   falling off softly; from the soil top when the riser is close (under 1.5 m), else from the
##   tread's floor at the riser's foot; only when the riser is at most opts.reach (14 m) behind;
## - a LIT LIP on the planter's outer face for the group's length: lip_strip() (a warm cream strip
##   0.3 m tall under the coping, closed, and a glow falling 0.9 m down the face under it).
## opts: wall_r, lip_r, lip_y (the planter's top; default the higher soil point), lip_n (the lip
## face's outward normal; default the face's), k (UP_SPAN_K), wash_h, reach, lip_col (LIP_LIT).
## A handful of quads: 18 glow vertices for the wash, one closed box and 18 for the lip. Give it
## short spans with dark gaps between: it never forms a ribbon. Returns {"wash": bool, "lip": bool,
## "lit": 0.85 (for flora.rows opts.lit), "verts": int, "a": Vector2(a0, a1) the span used}.
static func uplight_span(b, ctx, p0: Vector3, p1: Vector3, col := Color(0, 0, 0, 0), opts: Dictionary = {}) -> Dictionary:
	var out := {"wash": false, "lip": false, "lit": 0.85, "verts": 0, "a": Vector2.ZERO}
	if col.a <= 0.0:
		col = Plan.WARM
	if String(ctx.face) == "":
		return out
	var fr := Prim.frame(ctx)
	var ar0: Vector2 = ctx.AR(Vector2(p0.x, p0.z))
	var ar1: Vector2 = ctx.AR(Vector2(p1.x, p1.z))
	var a0 := minf(ar0.x, ar1.x)
	var a1 := maxf(ar0.x, ar1.x)
	if a1 - a0 > UP_SPAN_MAX:
		var am := (a0 + a1) * 0.5
		a0 = am - UP_SPAN_MAX * 0.5
		a1 = am + UP_SPAN_MAX * 0.5
	if a1 - a0 < 1.0:
		return out
	out["a"] = Vector2(a0, a1)
	var pr := (ar0.y + ar1.y) * 0.5
	var y := maxf(p0.y, p1.y)
	var k := float(opts.get("k", UP_SPAN_K))
	var g := _planter_geo(ctx, y, opts)
	var wall_r := float(g["wall_r"])
	var lean := float(g["lean"])
	var nv := 0
	var dist := pr - wall_r
	if not is_nan(wall_r) and dist >= -0.2 and dist <= float(opts.get("reach", UP_SPAN_REACH)):
		var y0 := y if dist < 1.5 else float(g["y_foot"])
		var wr := wall_r - lean * maxf(y0 - float(g["y_foot"]), 0.0)
		var nw := (fr.n + Vector3(0.0, lean, 0.0)).normalized()
		var hh := float(opts.get("wash_h", UP_SPAN_WASH_H))
		nv += _strip(b, fr.p(a0 - 0.8, wr, y0) + nw * OUT, fr.p(a1 + 0.8, wr, y0) + nw * OUT, _up_on(nw) * hh,
			minf(2.0, (a1 - a0) * 0.3), col, k, WASH_FALL, false)
		out["wash"] = true
	var lip_r := float(g["lip_r"])
	if not is_nan(lip_r) and lip_r - pr >= -0.5 and lip_r - pr <= UP_REACH:
		var ly := float(opts.get("lip_y", y))
		var ln: Vector3 = opts.get("lip_n", fr.n)
		nv += lip_strip(b, fr.p(a0, lip_r, ly), fr.p(a1, lip_r, ly), ln, col, k, opts)
		out["lip"] = true
	out["verts"] = nv
	return out


## A LIT PLANTER LIP on a vertical planter face: q0, q1 the face's top edge (model points: on the
## face, at the wall top under the coping), n_out the face's outward normal (horizontal part used).
## A warm cream strip (opts.lip_col, LIP_LIT #c58557) STRIP_H (0.3 m) tall whose top stands
## opts.drop (0.02 m) under the edge, standing STRIP_OUT proud of the face with its back sunk
## 0.02 m into it (one closed box, under a coping's overhang), and a glow falling STRIP_GLOW (0.9 m)
## down the face under it (k x 1.6, soft ends). Use short lengths (one plant group). Returns glow
## vertices (18).
static func lip_strip(b, q0: Vector3, q1: Vector3, n_out: Vector3, col := Color(0, 0, 0, 0), k := UP_SPAN_K, opts: Dictionary = {}) -> int:
	if col.a <= 0.0:
		col = Plan.WARM
	var hz := _hz(n_out)
	var l := q0.distance_to(q1)
	if hz == Vector3.ZERO or l < 0.3:
		return 0
	var lc: Color = opts.get("lip_col", LIP_LIT)
	var hh := float(opts.get("h", STRIP_H))
	var top := Vector3(0.0, -float(opts.get("drop", 0.02)), 0.0)
	var bot := top - Vector3(0.0, hh, 0.0)
	var zi := -hz * 0.02
	var zo := hz * STRIP_OUT
	Prim.hexa(b, [q0 + bot + zi, q1 + bot + zi, q1 + bot + zo, q0 + bot + zo, q0 + top + zi, q1 + top + zi, q1 + top + zo, q0 + top + zo],
		{"front": lc, "side": lc.darkened(0.1), "top": lc, "bottom": lc.darkened(0.3), "back": lc}, hz, true)
	return _strip(b, q0 + bot + hz * (STRIP_OUT + 0.02), q1 + bot + hz * (STRIP_OUT + 0.02), Vector3(0.0, -float(opts.get("glow", STRIP_GLOW)), 0.0),
		minf(0.6, l * 0.2), col, k * 1.6, WASH_FALL, false)


# -------------------------------------------------------------------------------------------
# the debug row (--gardens-detail-debug=1)

## On the street of ctx.piece (its strip's level part, clipped to the piece; it needs 125 m): one
## sample of every light form and every kit/prim.gd shape, at a walker's distance.
## - THE WALL ROW, on a sample wall (8 m tall, 100 m long, battered like the riser, standing in
##   front of the shop line, because the composer's debug marks cover the riser), from 21 m in from
##   the piece's high-a end toward lower a: an arcade bay (roof slab, wall lantern; floor, soffit and
##   wall halos), a lit shop window under an awning with its spill field, a window group (3 slots,
##   2 lit, 1 slate) with slot_light and a porch lamp, a wide loggia (12 m, one pier, a low wash), a
##   niche with an urn and a niche with a fountain (a low wash each), a 9 m planter against the wall
##   with uplight_span, a plumb pilaster on the batter, and the older door, lit tall window and loggia.
## - THE FLOOR ROW, 9 m out on the walk, from 19 m in toward lower a: two post lanterns with their
##   halos (left "step", right "soft"), a palm planter with a lit lip on its street face, a bench, a
##   cafe table and umbrella, over a paving band, a kerb band and two inlay lines; then the older
##   shapes (box, lbox, pier, slab, step run, rail, bar, wedge, flat panel, the lab's round pool).
## FULL pass only. A note says where everything is. --gardens-light-stress=N adds N washes and N lit
## windows 40 m out in front, and times the shape paths (batch against face by face).
static func debug_marks(b, ctx) -> void:
	if String(ctx.pass_) != "full" or String(ctx.face) == "":
		return
	var d: Dictionary = ctx.data
	var strips := Plan.owned_d(d, ctx.piece, "strips")
	if strips.is_empty():
		return
	var s: Dictionary = strips[0]
	var m := int(s.get("m", -1))
	var sr = s.get("r", [])
	var sa = s.get("a", [])
	if m < 0 or not (sr is Array) or sr.size() < 2 or not (sa is Array) or sa.size() < 2:
		return
	var y := float(s.get("y", Plan.lv_d(d, m)))
	var r_in := float(sr[0])
	var r_out := float(sr[1])
	var prm := Plan.table_d(d, "params")
	var a_lo := float(s.get("a_level", sa[0])) if s.get("a_level", null) != null else float(sa[0])
	var ca: Vector2 = ctx.clip_a(a_lo, float(sa[1]))
	if ca.y - ca.x < 125.0:
		ctx.note("light debug: the level street of %s is only %.0f m here, no row" % [String(s.get("id", "?")), ca.y - ca.x])
		return
	var near = ctx.near if ctx.near != null else b
	var fr := Prim.frame(ctx)
	var col := Prim.colours(ctx)
	var sp := Prim.stone(col)
	var rs := Prim.riser(ctx, m)
	if rs.is_empty():
		return
	var nw: Vector3 = rs["n"]
	var lean := float(rs["lean"])
	var r_w := r_in + float(prm.get("arcade", 5.0)) - 0.4
	var r_walk := minf(r_w + 9.0, r_out - 2.5)
	var rs_w := rs.duplicate()
	rs_w["r0"] = r_w
	rs_w["y0"] = y
	var wa0 := ca.y - 18.0
	var wa1 := wa0 - 100.0
	var wh := 8.0
	Prim.hexa(b, [fr.p(wa0, r_w - 0.6, y - Prim.SINK), fr.p(wa1, r_w - 0.6, y - Prim.SINK), fr.p(wa1, r_w, y - Prim.SINK), fr.p(wa0, r_w, y - Prim.SINK),
		fr.p(wa0, r_w - 0.6 - lean * wh, y + wh), fr.p(wa1, r_w - 0.6 - lean * wh, y + wh), fr.p(wa1, r_w - lean * wh, y + wh), fr.p(wa0, r_w - lean * wh, y + wh)],
		{"front": ctx.palette.get("conc_lit_lo", Plan.CONC_LIT_LO), "side": ctx.palette.get("conc_shade", Plan.CONC_SHADE),
		"top": ctx.palette.get("deep", Plan.DEEP), "back": ctx.palette.get("conc_shade", Plan.CONC_SHADE)}, fr.n, false)
	var warm: Color = ctx.palette.get("warm", Plan.WARM)
	var hot: Color = ctx.palette.get("hot", Plan.HOT)
	var shop: Color = ctx.palette.get("shop", Plan.SHOP)
	var g0: int = b.glowbuf.size()
	var halo_p := PackedVector3Array()
	var halo_f := PackedFloat32Array()
	var marks := PackedStringArray()
	var t0 := Time.get_ticks_usec()

	# ---- the wall row, toward lower a
	var w := wa0 - 3.0
	# an arcade bay: a roof slab overhead (soffit 4.1 m), a wall lantern under it
	marks.append("arcade %.0f" % w)
	Prim.slab(b, fr, w + 3.0, w - 3.0, r_w - lean * 4.6 - 0.1, r_w + 4.0, y + 4.6, 0.5, sp)
	var lw_c := Prim.lantern_wall(near, Prim.on_riser(fr, rs_w, w, 3.0), nw, col)
	lamp_light(b, ctx, lw_c, y, warm, {"out": fr.n, "soffit_y": y + 4.1, "wall_p": Prim.on_riser(fr, rs_w, w, 3.25), "wall_n": nw})
	halo_p.append(lw_c)
	halo_f.append(y)
	w -= 9.0
	# a lit shop window under an awning, and its spill field on the paving (7 m, two tones)
	marks.append("shop %.0f" % w)
	var sq: Array = [Prim.on_riser(fr, rs_w, w + 2.6, 0.5, 0.08), Prim.on_riser(fr, rs_w, w - 2.6, 0.5, 0.08),
		Prim.on_riser(fr, rs_w, w - 2.6, 3.7, 0.08), Prim.on_riser(fr, rs_w, w + 2.6, 3.7, 0.08)]
	lit_window(b, sq, nw, "shop")
	Prim.awning(b, Prim.on_riser(fr, rs_w, w, 4.4), fr.t, nw, 6.4, col)
	spill_field(b, fr.p(w + 2.8, r_w + 0.1, y), fr.p(w - 2.8, r_w + 0.1, y), fr.n, FIELD_REACH, shop, FIELD_K)
	w -= 9.0
	# a window group: three tall slots in one reveal, two lit, one slate; slot_light and a porch lamp
	marks.append("window group %.0f" % w)
	var wg := Prim.window_group(b, Prim.on_riser(fr, rs_w, w, 1.2), fr.t, nw, col, 3, 1.3, 5.2, 0.75, 0.6, [true, false, true])
	var porch := Prim.lantern_wall(near, wg["lamp"], nw, col)
	slot_light(b, ctx, wg["panes"], nw, {"lit": wg["lit"], "floor_y": y, "porch": porch})
	w -= 10.0
	# a wide loggia, 12 m, one pier, a low warm wash on its back
	marks.append("wide loggia %.0f" % (w - 6.0))
	var lg := Prim.loggia_wide(b, Prim.on_riser(fr, rs_w, w - 6.0, 0.0), fr.t, nw, col, 12.0, 5.6, 1.2, 1)
	wash(b, lg["foot"][0], lg["foot"][1], nw, 1.6, warm, 0.18)
	w -= 15.0
	# two niches: an urn and a wall fountain, a low wash in each
	marks.append("niches %.0f" % w)
	var n1 := Prim.niche(b, Prim.on_riser(fr, rs_w, w, 0.0), fr.t, nw, col, 2.4, 5.6, 0.9, "urn")
	wash(b, n1["foot"][0], n1["foot"][1], nw, 0.7, warm, 0.2)
	w -= 4.5
	var n2 := Prim.niche(b, Prim.on_riser(fr, rs_w, w, 0.0), fr.t, nw, col, 2.4, 5.6, 0.9, "fountain")
	wash(b, n2["foot"][0], n2["foot"][1], nw, 0.7, warm, 0.2)
	w -= 5.0
	# a 9 m planter against the wall, lit as one plant group (uplight_span)
	marks.append("planter span %.0f" % (w - 4.5))
	Prim.lbox(b, fr, w, w - 9.0, r_w - 0.3, r_w + 1.2, y - Prim.SINK, y + 0.9, sp, false)
	Prim.planter_lip(b, fr.p(w, r_w + 1.08, y + 0.9), fr.p(w - 9.0, r_w + 1.08, y + 0.9), 0.24, sp)
	uplight_span(b, ctx, fr.p(w - 1.0, r_w + 0.6, y + 0.86), fr.p(w - 8.0, r_w + 0.6, y + 0.86), warm, {"wall_r": r_w, "lip_r": r_w + 1.2, "lip_y": y + 0.86})
	w -= 11.0
	# a plumb pilaster on the battered wall (its front vertical, its back on the batter)
	marks.append("plumb pilaster %.0f" % w)
	Prim.plumb_slab(b, fr, rs_w, w + 0.4, w - 0.4, 0.0, 6.5, 0.3, sp)
	w -= 3.5
	# the older shapes: a door with a porch lamp and a lit transom, a lit tall window, a small loggia
	marks.append("door %.0f" % w)
	var dl := Prim.door_leaf(b, Prim.on_riser(fr, rs_w, w, 0.0), fr.t, nw, 1.8, 3.4, col)
	var pl := Prim.lantern_wall(near, dl["lamp"], nw, col)
	halo_p.append(pl)
	halo_f.append(y)
	lit_window(b, dl["transom"], nw, "transom")
	lamp_light(b, ctx, pl, y, warm, {"out": fr.n, "wall_p": dl["lamp"], "wall_n": nw})
	w -= 6.0
	var q := Prim.tall_window(b, Prim.on_riser(fr, rs_w, w, 0.9), fr.t, nw, 1.3, 3.6, col, 0.45, false)
	lit_window(b, q, nw, "flat")
	spill(b, q, nw, 0.16, {"floor_y": y})
	w -= 6.0
	Prim.loggia(b, Prim.on_riser(fr, rs_w, w, 0.0), fr.t, nw, col)

	# ---- the floor row on the walk, toward lower a
	var a0 := wa0 - 1.0
	var a := a0
	marks.append("floor row %.0f at r %.1f" % [a0, r_walk])
	Prim.paving_band(b, fr.p(a0 + 1.0, r_walk - 2.6, y), fr.p(a0 - 29.0, r_walk - 2.6, y), 1.6, col)
	Prim.kerb_band(b, fr.p(a0 + 1.0, r_walk + 2.4, y), fr.p(a0 - 29.0, r_walk + 2.4, y), col)
	for ia in [a0 - 3.5, a0 - 17.5]:
		Prim.inlay(b, fr.p(float(ia), r_walk - 3.6, y), fr.p(float(ia), r_walk + 2.8, y), col)
	var lamp_a := Prim.lantern(near, fr.p(a, r_walk, y), col)
	lamp_light(b, ctx, lamp_a, y, warm, {"along": fr.t, "style": "step"})
	halo_p.append(lamp_a)
	halo_f.append(y)
	a -= 7.0
	var lamp_b := Prim.lantern(near, fr.p(a, r_walk, y), col)
	lamp_light(b, ctx, lamp_b, y, warm, {"along": fr.t, "style": "soft"})
	halo_p.append(lamp_b)
	halo_f.append(y)
	a -= 6.0
	var pp := Prim.palm_planter(b, fr.p(a, r_walk, y), fr.t, col)
	for fc in pp["faces"]:
		if (fc[2] as Vector3).dot(fr.n) > 0.5:
			lip_strip(b, fc[0], fc[1], fc[2], warm, UP_SPAN_K)
	a -= 5.0
	Prim.bench(near, fr.p(a, r_walk, y), fr.t, col, 2.0)
	a -= 5.0
	Prim.umbrella(near, fr.p(a, r_walk, y), col)
	Prim.table_set(near, fr.p(a, r_walk, y), fr.t, col, 2)
	a -= 7.0
	# the older shapes, 3.4 m apart
	var st := 3.4
	Prim.box(b, fr.p(a + 0.5, r_walk - 0.5, y - Prim.SINK), fr.p(a - 0.5, r_walk + 0.5, y + 1.0), sp, false, fr.n)
	a -= st
	Prim.lbox(b, fr, a + 0.6, a - 0.6, r_walk - 0.4, r_walk + 0.4, y - Prim.SINK, y + 1.6, sp, false)
	a -= st
	Prim.pier(b, fr, a, r_walk + 0.4, y, y + 5.5, sp)
	a -= st
	Prim.slab(b, fr, a + 1.0, a - 1.0, r_walk - 1.0, r_walk + 1.0, y + 0.45, 0.43, sp, 0.35)
	a -= st
	var sr8 := Prim.step_run(b, fr, a + 1.2, a - 1.6, y, y + 1.2, r_walk - 1.0, r_walk + 1.0, 8, col)
	a -= st + 0.6
	Prim.rail(near, {"a": fr.p(a + 2.0, r_walk + 0.8, y), "b": fr.p(a - 2.0, r_walk + 0.8, y), "h": 1.1}, col["iron"])
	Prim.rail(near, {"a": fr.p(a - 2.0, r_walk + 0.8, y), "b": fr.p(a - 2.0, r_walk - 0.8, y), "h": 1.1}, col["iron"])
	a -= st + 0.6
	Prim.bar(b, fr.p(a + 0.8, r_walk, y + 0.2), fr.p(a - 0.8, r_walk, y + 1.8), 0.12, 0.12, col["iron"])
	a -= st * 0.6
	Prim.hexa(b, [fr.p(a + 0.6, r_walk - 0.6, y - 0.05), fr.p(a - 0.6, r_walk - 0.6, y - 0.05), fr.p(a - 0.6, r_walk + 0.6, y - 0.05), fr.p(a + 0.6, r_walk + 0.6, y - 0.05),
		fr.p(a + 0.2, r_walk - 0.2, y + 1.4), fr.p(a - 0.2, r_walk - 0.2, y + 1.4), fr.p(a - 0.2, r_walk + 0.2, y + 1.4), fr.p(a + 0.2, r_walk + 0.2, y + 1.4)], sp, fr.n, false)
	a -= st * 0.6
	Prim.two_sided(b, fr.p(a + 0.7, r_walk, y + 0.3), fr.p(a - 0.7, r_walk, y + 0.3), fr.p(a - 0.7, r_walk, y + 1.7), fr.p(a + 0.7, r_walk, y + 1.7), col["umbrella"])
	a -= st * 0.6
	Prim.pool(b, fr.p(a, r_walk, y + 0.03), fr.t * 1.2, fr.n * 1.2, hot, 0.45, 1.4, FOG_ATT)
	halo_rows(ctx, halo_p, 0.55, warm, 0.55, {"floor": halo_f})
	var t1 := Time.get_ticks_usec()
	ctx.note("light debug: on %s, wall at r %.1f from a %.0f, %s; %d glow verts, step run rise %.3f, %.2f ms; emit matches b.quad: %s" % [
		String(s.get("id", "?")), r_w, wa0, ", ".join(marks), b.glowbuf.size() - g0, float(sr8["rise"]), (t1 - t0) / 1000.0, str(_emit_check(sp))])
	var ns := int(String(ctx.opts.get("gardens-light-stress", "0")))
	if ns > 0:
		_stress(b, ctx, fr, ns, r_out + 40.0, y + 20.0, a0, sp)


## True when Prim.emit() writes exactly what b.quad() writes (one box both ways into two scratch
## builders: the same vertices, normals, colours, UV2 and custom data).
static func _emit_check(sp: Dictionary) -> bool:
	var b1 := Builder.new(null, "check", {}, {})
	var b2 := Builder.new(null, "check", {}, {})
	b1.light = 0.0
	b2.light = 0.0
	var cs := Prim.box_corners(Vector3(0.0, 0.0, 0.0), Vector3(1.3, 0.7, 2.1))
	cs[6] = cs[6] + Vector3(0.2, 0.1, -0.1)
	Prim.hexa(b1, cs, sp, Vector3.BACK, true)
	Prim.hexa_by_quad(b2, cs, sp, Vector3.BACK, true)
	return b1.surf.verts == b2.surf.verts and b1.surf.normals == b2.surf.normals and b1.surf.colors == b2.surf.colors \
		and b1.surf.uv2s == b2.surf.uv2s and b1.surf.c0 == b2.surf.c0 and b1.surf.uvs == b2.surf.uvs and b1.surf.verts.size() == 36


## N washes and N lit windows on a plane facing the city 40 m out, timed separately; then the
## shape paths timed into a scratch builder (nothing of it is drawn): N closed boxes through the
## batch writer and face by face, N single quads through b.quad and through Prim.emit.
static func _stress(b, ctx, fr, ns: int, r: float, y0: float, a0: float, sp: Dictionary) -> void:
	var nn: Vector3 = fr.n
	var cols := 40
	var g0: int = b.glowbuf.size()
	var t0 := Time.get_ticks_usec()
	for i in ns:
		var a := a0 - float(i % cols) * 4.0
		var y := y0 + float(i / cols) * 1.5
		wash(b, fr.p(a, r, y), fr.p(a - 3.6, r, y), nn, 1.2, Plan.WARM, WASH_K)
	var t1 := Time.get_ticks_usec()
	var w0: int = b.win.size()
	var y1 := y0 + float(ns / cols + 2) * 1.5
	var n_ok := 0
	for i in ns:
		var a := a0 - float(i % cols) * 4.0
		var y := y1 + float(i / cols) * 4.0
		var q: Array = [fr.p(a, r, y), fr.p(a - 1.2, r, y), fr.p(a - 1.2, r, y + 3.4), fr.p(a, r, y + 3.4)]
		if lit_window(b, q, nn, "flat"):
			n_ok += 1
	var t2 := Time.get_ticks_usec()
	ctx.note("light stress: %d washes, %d glow verts, %.2f ms; %d lit windows (%d drawn), %d window verts, %.2f ms" % [
		ns, b.glowbuf.size() - g0, (t1 - t0) / 1000.0, ns, n_ok, b.win.size() - w0, (t2 - t1) / 1000.0])
	# the shape paths
	var sb := Builder.new(null, "stress", {}, {})
	sb.light = 0.0
	var cs := Prim.box_corners(Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.0))
	var u0 := Time.get_ticks_usec()
	for i in ns:
		Prim.hexa(sb, cs, sp, Vector3.BACK, true)
	var u1 := Time.get_ticks_usec()
	for i in ns:
		Prim.hexa_by_quad(sb, cs, sp, Vector3.BACK, true)
	var u2 := Time.get_ticks_usec()
	var c: Color = sp["front"]
	for i in ns:
		sb.quad(cs[0], cs[1], cs[5], cs[4], c, Vector3.FORWARD)
	var u3 := Time.get_ticks_usec()
	var qp := PackedVector3Array([cs[0], cs[1], cs[5], cs[4]])
	var qn := PackedVector3Array([Vector3.FORWARD])
	var qc := PackedColorArray([c])
	for i in ns:
		Prim.emit(sb, qp, qn, qc)
	var u4 := Time.get_ticks_usec()
	var fl := float(ns)
	ctx.note("prim cost: closed box %.1f us batched against %.1f us face by face; one quad %.1f us through b.quad against %.1f us through Prim.emit (%d each, %d scratch verts)" % [
		(u1 - u0) / fl, (u2 - u1) / fl, (u3 - u2) / fl, (u4 - u3) / fl, ns, sb.surf.size()])
