extends RefCounted
## THE GARDENS' plant kit: plants and lantern halos drawn BY THE THOUSAND as flat painted shapes.
##   const Flora = preload("res://gardens/flora.gd")
##
## How it works
## - Every plant kind is ONE small ArrayMesh per variant (a tall palm is about 200 triangles), built
##   once on the main thread by warm() and cached. Its fronds and leaves are flat blades turned every
##   which way, so the plant reads from every side; both sides of every blade are drawn
##   (gardens/shaders/flora.gdshader, cull_disabled). Meshes are in unit size: the foot at the
##   origin, height 1, diameter 1 (hanging kinds: the hang point at the origin, length 1 downward).
##   An instance is scaled by (w, h, w): w is the plant's diameter in metres, h its height.
## - Colour: every vertex carries the plant's colour in shadow (dark greens, never olive) and its
##   colour when lit by a lamp at its foot (warm yellow-green), plus how much that vertex takes the
##   lamp (low fronds and undersides most, the top of a crown almost nothing); in the fine shapes
##   each leaf is one flat colour. Every instance carries its own lamp amount 0..1, a brightness, a
##   hue jitter and its fog weight. The shader tones every plant colour with the open world's tone
##   (a maroon flower too: plants give no light), the lamp-lit colour a little less.
## - Near the camera an instance shrinks toward its root in the shader, so the follow camera never
##   looks through a leaf: palms over about 3 m; ferns, shrubs and flowers over a short band
##   (gone within 2 m of the leafy part, full size from 2.5 m, NEAR_BAND), so no half-shrunk fern
##   shows beside a walker.
## - Three distance levels, switched plant by plant in the shader (a per-instance gate; a node's
##   own visibility range only culls whole nodes), all inside nodes() and invisible to callers.
##   Every level edge moves per plant by a hash of its root (SOFT_FINE 8 m at 45 m, SOFT_FAR 30 m
##   at 340-350 m and 900 m), so a level changes plant by plant over a band of distance, never in
##   one step:
##   FINE (0 .. FINE_END 45 m): fern, shrub, flowers and vine get finer shapes (pinnate fronds,
##   leaves sitting on a small body, five-petal flower heads on stems, strands of broad leaves, at
##   least as full as the plain vine);
##   PLAIN (45 m .. the caller's range): the simple shapes;
##   FAR (FAR_BEGIN 340 .. FAR_END 900 m): two far kinds that clump() emits by itself, "far_mass"
##   (separate low heads per planted clump, standing on the planter, sized to what the plain plants
##   show at 330 m and growing toward 900 m) and "far_vine" (a ragged hanging band per vine
##   curtain whose strands widen toward 900 m), so ledges keep reading as hanging gardens from
##   400 to 900 m after the low plants leave at 350 m. Palms stay real to 900 m. A kit that plants
##   with rows() directly gets the far masses from far_rows().
##
## Three layers of API
## 1. Worker-safe, pure (no node, no resource, no static cache; safe inside a worker step):
##    rows(kind, pos, h, opts) -> Dictionary      instance rows of one kind (format below)
##    halo_rows(pos, radius, col, k, opts) -> Dictionary   halo rows (kind HALO)
##    clump(mix, where, rng, density) -> Dictionary        planting by rule: seeded clumps, gaps,
##                                                         palm groups, vine curtains, uplight spots
##    far_card(b, spans, n, opts) -> int          kept for old callers: writes nothing unless opts
##                                                legacy is true (the far read is the far kinds now)
##    far_rows(spans, opts) -> Dictionary         "far_mass" rows for spans planted with rows()
##    soft_of(edge) -> float                      how far a level edge moves per plant (m)
##    append(a, b) -> Dictionary, merge(into, add), count(rows) -> int, kind_of(kind) -> int,
##    tone_color(c, tone) -> Color
## 2. Main thread: warm(tone) makes every mesh and material once; nodes(parent, kind, rows, opts)
##    turns rows into MultiMeshInstance3D nodes named detail_flora_<kind>; fine_mesh(kind, v),
##    tri_count_fine(kind, v) and gated_material(kind, tone, gate_lo, gate_hi) are its parts.
## 3. The lab's old calls, kept as they were for gardens/lab/regions/plants.gd: scatter(), halos(),
##    mesh(), tri_count(), material(), reset_stats(), stats.
##
## Row format (what rows() returns and nodes() takes; a plain Dictionary):
##    kind: int; n: int (instances); v: PackedByteArray (variant per instance);
##    x: PackedFloat32Array, 16 floats per instance in the MultiMesh buffer order (TRANSFORM_3D plus
##       custom data, no colours): basis.x.x, basis.y.x, basis.z.x, origin.x, basis.x.y, basis.y.y,
##       basis.z.y, origin.y, basis.x.z, basis.y.z, basis.z.z, origin.z, then the custom data:
##       plants (lamp 0..1, brightness, hue -1..1, fog weight); halos (r, g, b sRGB, intensity).
##    Positions are in the frame of the node the rows are attached to (the Gardens' model frame).

# =============================================================================================
# Kinds, sizes, palette
# =============================================================================================

enum { PALM_TALL, PALM_SMALL, FERN, BUSH, FLOWERS, VINE, HEDGE, PALM_FAR, HALO, BANANA, BASKET, FAR_MASS, FAR_VINE }
const PALM_LOW := PALM_SMALL
const SHRUB := BUSH
const KIND_NAMES := ["palm_tall", "palm_low", "fern", "shrub", "flowers", "vine", "hedge", "palm_far", "halo", "banana", "basket",
	"far_mass", "far_vine"]
const VARIANTS := [3, 2, 2, 2, 2, 3, 1, 1, 1, 2, 1, 3, 3]
const KIND_COUNT := 13

## default diameter as a fraction of the height (a 16 m palm has a crown about 6.7 m across);
## vines and baskets take absolute widths (VINE_W, BASKET_W); far kinds take their length as w
const WIDTH_OF := [0.42, 0.95, 1.15, 1.0, 1.5, 0.0, 1.0, 0.42, 0.0, 0.85, 0.0, 0.0, 0.0]
const VINE_W := 1.3
const BASKET_W := 0.8
## the leafy part of each kind for the near-camera shrink: [from, to] as fractions of the height
## (hanging kinds negative), radius as a fraction of the width
const LEAF_BAND := [[0.62, 1.0, 0.5], [0.3, 1.0, 0.5], [0.0, 1.0, 0.45], [0.0, 1.0, 0.45], [0.0, 1.0, 0.45],
	[-1.0, 0.0, 0.5], [0.0, 1.0, 0.5], [0.62, 1.0, 0.5], [0.0, 0.0, 0.0], [0.25, 1.0, 0.5], [-1.0, 0.0, 0.5],
	[0.0, 1.0, 0.5], [-1.0, 0.0, 0.5]]
## heights clump() draws from, metres [min, max] (banana in a planter line: BANANA_LINE_H)
const H_RANGE := {"palm_tall": [12.0, 20.0], "palm_low": [3.5, 6.0], "fern": [0.7, 1.4], "shrub": [0.8, 1.6],
	"flowers": [0.45, 0.8], "banana": [2.5, 4.5]}
const BANANA_LINE_H := [1.6, 2.8]

## The three distance levels (metres from the camera to a plant's root, per instance in the shader).
const FINE_END := 45.0       ## fern, shrub, flowers, vine: the fine shapes nearer than this
const FAR_BEGIN := 340.0     ## the far kinds start here (the low plants' near range ends at 350 m)
const FAR_END := 900.0       ## ... and end with the mid range
const NEAR_END := 350.0      ## the near range the kits pass for low plants (DESIGN 3.2), for reference
## kinds with a fine level, and its variant count per kind
const FINE_VARIANTS := {FERN: 2, BUSH: 2, FLOWERS: 2, VINE: 2}
## far mass: height = the clump's plants x FAR_H_GAIN (0.5 x (tallest + mean)), clamped. It is
## sized to what the plain plants SHOW at about 330 m (thin tufts), not to what they are, so the
## switch at FAR_BEGIN is no step; the shader then lets it grow by FAR_GROW toward FAR_END, so it
## keeps a few pixels at 900 m.
const FAR_H_GAIN := 0.8
const FAR_H_MIN := 0.7
const FAR_H_MAX := 2.6
const FAR_GROW := 0.7        ## far mass height x (1 + FAR_GROW) at FAR_END
const FAR_VINE_GROW := 0.15  ## far vine drop x (1 + this) at FAR_END
const FAR_VINE_WIDEN := 0.6  ## far vine strands widen about their centres by this share at FAR_END
## Each level edge moves per plant (a hash of its root) by up to +- this many metres, so a level
## changes plant by plant over a band of distance: the fine edge (45 m) and the far edges (340-350 m,
## 900 m). Node visibility ranges are widened by the same amount.
const SOFT_FINE := 8.0
const SOFT_FAR := 30.0
## the near-camera shrink per kind [gone at, full size at] in metres from the leafy part: low plants
## vanish over a short band, so a walker never sees a half-shrunk fern next to the camera
const NEAR_BAND := [[0.35, 3.0], [0.35, 3.0], [2.0, 2.5], [2.0, 2.5], [2.0, 2.5], [0.35, 3.0], [0.35, 3.0],
	[0.35, 3.0], [0.0, 0.0], [1.6, 2.2], [0.35, 3.0], [0.35, 3.0], [0.35, 3.0]]
## on a walkable ledge a palm's crown stays above about 6 m: tall palms of at least this height
const WALK_PALM_H := [10.0, 14.0]

## plant palette (sRGB). Shadow greens sampled from the owner's reference (green pixels: 5 % #141d1a,
## 20 % #1a251d, 40 % #1f2c21), kept blue-green so the tone rule darkens them with the concrete;
## lamp-lit greens are warm yellow-green (the reference's lit leaves #404a30 .. #625d2e), never olive
const G_TOP := Color("#0f1915")       ## the top of a crown, the darkest
const G_DARK := Color("#141f19")
const G_MID := Color("#1a271d")
const G_LOW := Color("#213020")       ## low and inner leaves
const G_LIT := Color("#38461f")       ## lamp-lit leaf (the reference's lit leaves: median #363f1c)
const G_LIT_HI := Color("#455424")    ## lamp-lit underside next to the lamp (reference 90 % #4e4f29)
const G_RIB := Color("#26372a")       ## a broad leaf's midrib, a step lighter than its blade
const T_DARK := Color("#131615")      ## palm trunk
const T_LIT := Color("#5b4630")       ## trunk foot washed by an uplight, warm and still dark
## hanging vines: greener and a step lighter than the low plants, so a curtain reads against the
## grey riser behind it (the reference's vines are lighter than its concrete); still dark green
const V_DARK := Color("#1d2d1f")      ## the top of a curtain, in the planter's shade
const V_MID := Color("#24381f")
const V_LOW := Color("#2b4124")       ## the lower leaves
## maroon blossoms, deep and greyed: the sky on screen is about #8c453d (value 0.55, saturation
## 0.56); these stay clearly below it in both (F_RED value 0.30, saturation 0.45; F_LIT 0.36 / 0.46;
## a flower takes at most half the lamp)
const F_RED := Color("#4c2a2c")
const F_DIM := Color("#351e21")
const F_LIT := Color("#5c3233")
const F_TAKE := 0.5
const POT := Color("#1d2022")         ## a hanging basket's bowl
const FAR_GREEN := Color("#15211a")   ## the far card and the far mass's crown
const FAR_LOW := Color("#1e2d20")     ## the far mass's lower body
const HALO_WARM := Color("#e59949")   ## lamp amber of the place (the same value as gardens/plan.gd WARM)

## the open world's tone rule (openworld/lots/buildings/building.gd _tone, TONE_LO/HI, WARM_LO/HI)
const TONE_LUMA_LO := 0.06
const TONE_LUMA_HI := 0.2
const TONE_WARM_LO := 0.006
const TONE_WARM_HI := 0.03

const FLORA_SHADER := preload("res://gardens/shaders/flora.gdshader")
const HALO_SHADER := preload("res://gardens/shaders/flora_halo.gdshader")
const TONE_META := "gardens_flora_tone"

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _warm_tone := -1.0
static var stats: Dictionary = {}


# =============================================================================================
# Mesh assembly
# =============================================================================================

class _M:
	var v := PackedVector3Array()
	var c := PackedColorArray()   # rgb: colour in shadow, a: lamp take-up
	var l := PackedColorArray()   # rgb: colour lit by the lamp
	var u := PackedVector2Array() # x: the centre a far vine's strand widens about (else the vertex's own x)
	var ux := NAN                 # the centre given to the next vertices (NAN: their own x)

	func vx(p: Vector3, dark: Color, lit: Color, take: float) -> void:
		v.append(p)
		c.append(Color(dark.r, dark.g, dark.b, clampf(take, 0.0, 1.0)))
		l.append(lit)
		u.append(Vector2(p.x if is_nan(ux) else ux, 0.0))

	func tri(a: Vector3, b: Vector3, cc: Vector3, da: Color, db: Color, dc: Color, la: Color, lb: Color, lc: Color, ka: float, kb: float, kc: float) -> void:
		vx(a, da, la, ka)
		vx(b, db, lb, kb)
		vx(cc, dc, lc, kc)

	## flat triangle, one colour pair
	func tri1(a: Vector3, b: Vector3, cc: Vector3, d: Color, lit: Color, ka: float, kb: float, kc: float) -> void:
		tri(a, b, cc, d, d, d, lit, lit, lit, ka, kb, kc)

	## scale x and z so the widest point sits at radius r from the axis, and y so the top is at top
	## (0 leaves that axis alone): every plant mesh is unit size, so w and h of an instance are metres
	func fit(r: float, top: float) -> void:
		var mr := 0.0
		var my := 0.0
		for p in v:
			mr = maxf(mr, Vector2(p.x, p.z).length())
			my = maxf(my, p.y)
		var sx := r / mr if r > 0.0 and mr > 1e-6 else 1.0
		var sy := top / my if top > 0.0 and my > 1e-6 else 1.0
		for i in v.size():
			var p := v[i]
			v[i] = Vector3(p.x * sx, p.y * sy, p.z * sx)
			u[i] = Vector2(u[i].x * sx, 0.0)

	func to_mesh() -> ArrayMesh:
		var n := v.size()
		var nrm := PackedVector3Array()
		nrm.resize(n)
		nrm.fill(Vector3.UP)
		var bytes := PackedByteArray()
		bytes.resize(n * 4)
		for i in n:
			var q: Color = l[i]
			bytes[i * 4] = clampi(int(q.r * 255.0 + 0.5), 0, 255)
			bytes[i * 4 + 1] = clampi(int(q.g * 255.0 + 0.5), 0, 255)
			bytes[i * 4 + 2] = clampi(int(q.b * 255.0 + 0.5), 0, 255)
			bytes[i * 4 + 3] = 255
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_CUSTOM0] = bytes
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _mix(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, clampf(t, 0.0, 1.0))


## The cached mesh of one kind and variant (built on first use; main thread only).
static func mesh(kind: int, variant: int = 0) -> ArrayMesh:
	if kind == HALO:
		return _halo_mesh()
	var key := kind * 100 + variant
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := _M.new()
	var rs := _rng(7919 * (kind + 1) + 104729 * (variant + 1))
	match kind:
		PALM_TALL:
			_palm(m, rs, true, variant)
			m.fit(0.5, 1.0)
		PALM_SMALL:
			_palm(m, rs, false, variant)
			m.fit(0.5, 1.0)
		PALM_FAR:
			_palm_far(m, rs)
			m.fit(0.5, 1.0)
		FERN:
			_fern(m, rs, variant)
			m.fit(0.5, 1.0)
		BUSH:
			_shrub(m, rs, variant)
			m.fit(0.5, 1.0)
		FLOWERS:
			_flowers(m, rs, variant)
			m.fit(0.5, 1.0)
		VINE:
			_vine(m, rs, variant)
		HEDGE:
			_hedge(m, rs)
		BANANA:
			_banana(m, rs, variant)
			m.fit(0.5, 1.0)
		BASKET:
			_basket(m, rs)
		FAR_MASS:
			_far_mass(m, rs, variant)
		FAR_VINE:
			_far_vine(m, rs, variant)
	var am := m.to_mesh()
	_mesh_cache[key] = am
	return am


static func tri_count(kind: int, variant: int = 0) -> int:
	return mesh(kind, variant).surface_get_array_len(0) / 3


## The cached FINE mesh of a kind with a fine level (fern, shrub, flowers, vine; main thread), drawn
## nearer than FINE_END. Other kinds return their plain mesh.
static func fine_mesh(kind: int, variant: int = 0) -> ArrayMesh:
	if not FINE_VARIANTS.has(kind):
		return mesh(kind, variant)
	var v := clampi(variant, 0, int(FINE_VARIANTS[kind]) - 1)
	var key := kind * 100 + 50 + v
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := _M.new()
	var rs := _rng(15013 * (kind + 1) + 7907 * (v + 1))
	match kind:
		FERN:
			_fern_fine(m, rs, v)
			m.fit(0.5, 1.0)
		BUSH:
			_shrub_fine(m, rs, v)
			m.fit(0.5, 1.0)
		FLOWERS:
			_flowers_fine(m, rs, v)
			m.fit(0.5, 1.0)
		VINE:
			_vine_fine(m, rs, v)
	var am := m.to_mesh()
	_mesh_cache[key] = am
	return am


static func tri_count_fine(kind: int, variant: int = 0) -> int:
	return fine_mesh(kind, variant).surface_get_array_len(0) / 3


# =============================================================================================
# The plant shapes (modelled near unit size, then fitted: foot at the origin, height 1, radius 0.5)
# =============================================================================================

## A palm: a thin, gently leaning three-sided trunk and a crown of narrow feathered fronds. Each
## frond is a drooping rachis with one leaflet per piece on each side, angled down and forward
## like a coconut frond, so the frond reads as fine teeth, not a paddle. Upper fronds are the
## darkest and take almost no lamp; hanging fronds and the trunk foot take the uplight.
## Tall: 5 trunk pieces, 12-14 fronds of 7 pieces (about 200 triangles). Low: 3 trunk pieces,
## 9-10 fronds of 5 pieces (about 120).
static func _palm(m: _M, rs: RandomNumberGenerator, tall: bool, variant: int) -> void:
	var top_y := 0.88 if tall else 0.5
	var lean := rs.randf_range(0.03, 0.08) if tall else rs.randf_range(0.0, 0.05)
	var r0 := 0.024 if tall else 0.032
	var r1 := 0.015 if tall else 0.022
	var tsegs := 5 if tall else 3
	var prev: Array = []
	for j in tsegs + 1:
		var t := float(j) / float(tsegs)
		var cpt := Vector3(lean * pow(t, 1.6), top_y * t, 0.0)
		var r := lerpf(r0, r1, t)
		var ring: Array = []
		for k in 3:
			var a := TAU * float(k) / 3.0 + 0.4
			ring.append(cpt + Vector3(cos(a) * r, 0.0, sin(a) * r))
		if j > 0:
			var t0 := float(j - 1) / float(tsegs)
			var ka := _trunk_take(t0, tall)
			var kb := _trunk_take(t, tall)
			for k in 3:
				var k2 := (k + 1) % 3
				m.tri(prev[k], prev[k2], ring[k2], T_DARK, T_DARK, T_DARK, T_LIT, T_LIT, T_LIT, ka, ka, kb)
				m.tri(prev[k], ring[k2], ring[k], T_DARK, T_DARK, T_DARK, T_LIT, T_LIT, T_LIT, ka, kb, kb)
		prev = ring
	var crown := Vector3(lean, top_y, 0.0)
	var nf := (12 + variant) if tall else (9 + variant)
	var segs := 7 if tall else 5
	var az0 := rs.randf() * TAU
	for i in nf:
		var az := az0 + TAU * (float(i) + rs.randf_range(-0.3, 0.3)) / float(nf)
		var el: float
		if i % 4 == 0:
			el = rs.randf_range(0.5, 0.85)       # a young frond, swept up
		elif i % 6 == 3:
			el = rs.randf_range(-0.35, -0.1)     # an old frond, hanging
		else:
			el = rs.randf_range(0.1, 0.45)
		var L := (0.5 if tall else 0.62) * rs.randf_range(0.85, 1.05)
		_frond(m, rs, crown, az, el, L, rs.randf_range(0.22, 0.45), segs)


## the uplight washes the lowest part of a trunk only
static func _trunk_take(t: float, tall: bool) -> float:
	var reach := 0.45 if tall else 0.9
	return 0.04 + 0.86 * pow(clampf(1.0 - t / reach, 0.0, 1.0), 1.5)


## One feathered frond from base: rachis along az / el, drooping; per piece one leaflet a side.
static func _frond(m: _M, rs: RandomNumberGenerator, base: Vector3, az: float, el: float, L: float, droop: float, segs: int) -> void:
	var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
	var side := Vector3(-sin(az), 0.0, cos(az))
	var upper := el > 0.4
	var dk0 := G_TOP if upper else (G_DARK if el > -0.1 else G_MID)
	var dk1 := G_DARK if upper else G_LOW
	var pts: Array = []
	for j in segs + 1:
		var s := lerpf(0.08, 1.0, float(j) / float(segs))
		pts.append(base + dir * L * s + Vector3(0.0, -droop * L * s * s, 0.0))
	for j in segs:
		var s := lerpf(0.08, 1.0, (float(j) + 0.5) / float(segs))
		var a: Vector3 = pts[j]
		var c: Vector3 = pts[j + 1]
		var fwd := c - a
		var ll := L * 0.19 * pow(sin(PI * clampf(s, 0.1, 0.96)), 0.6) * rs.randf_range(0.85, 1.1)
		var col := _mix(dk0, dk1, s)
		var ka := _take(base.y, a.y, upper, s)
		var kc := _take(base.y, c.y, upper, s)
		for sd in [-1.0, 1.0]:
			# leaflets hang down and forward; on an up-swept frond they are short and swept along it,
			# so the young fronds read as fine feathers and not as a row of flags
			var tip: Vector3
			if upper:
				tip = c + fwd * 0.9 + (side * float(sd) + Vector3.DOWN * 0.35).normalized() * ll * 0.55
			else:
				tip = c + fwd * 0.45 + (side * float(sd) * 0.8 + Vector3.DOWN * 0.65).normalized() * ll
			var kt := _take(base.y, tip.y, upper, s)
			m.tri(a, c, tip, col, col, dk1, G_LIT, G_LIT, G_LIT_HI, ka, kc, kt)


## lamp take-up of a crown point: parts below the crown take the uplight, the top stays dark
static func _take(crown_y: float, y: float, upper: bool, s: float) -> float:
	var k := clampf(0.12 + (crown_y - y) / 0.16, 0.0, 1.0) * (1.0 - 0.35 * s)
	return k * (0.3 if upper else 1.0)


## The far palm (PALM_FAR, lab only): a thin trunk of two crossed strips and six plain fronds.
static func _palm_far(m: _M, rs: RandomNumberGenerator) -> void:
	var top := Vector3(0.09, 0.9, 0.0)
	for k in 2:
		var off := Vector3(0.016, 0, 0) if k == 0 else Vector3(0, 0, 0.016)
		var mid := Vector3(0.025, 0.45, 0.0)
		var offt := off * 0.65
		m.tri1(-off, off, mid + offt, T_DARK, T_LIT, 1.0, 1.0, 0.6)
		m.tri1(-off, mid + offt, mid - offt, T_DARK, T_LIT, 1.0, 0.6, 0.6)
		m.tri1(mid - offt, mid + offt, top + offt * 0.7, T_DARK, T_LIT, 0.6, 0.6, 0.2)
		m.tri1(mid - offt, top + offt * 0.7, top - offt * 0.7, T_DARK, T_LIT, 0.6, 0.2, 0.2)
	for i in 6:
		var az := TAU * float(i) / 6.0 + rs.randf_range(-0.2, 0.2)
		var el := 0.5 if i % 2 == 0 else -0.15
		var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
		var perp := Vector3(-sin(az), 0.0, cos(az))
		var bd := (Vector3.DOWN + perp * 0.8).normalized()
		var L := 0.26
		var a := top
		var mid := top + dir * L * 0.5 + Vector3(0, -0.15 * L, 0)
		var e := top + dir * L + Vector3(0, -0.7 * L, 0)
		m.tri(a, mid, mid + bd * L * 0.12, G_DARK, G_DARK, G_MID, G_LIT, G_LIT, G_LIT_HI, 0.5, 0.4, 0.6)
		m.tri(mid, e, mid + bd * L * 0.12, G_DARK, G_DARK, G_MID, G_LIT, G_LIT, G_LIT_HI, 0.4, 0.3, 0.6)


## A fern clump. Variant 0: 8 arching feathered fronds (a rachis with two leaflets per piece and a
## pointed tip, 7 triangles a frond). Variant 1: 9 stiffer sword leaves, narrow lances (4 triangles
## each). Fitted to radius 0.5, so with w no wider than its planter the blades stay inside it.
static func _fern(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var nl := 10 if variant == 0 else 9
	var az0 := rs.randf() * TAU
	for i in nl:
		var az := az0 + TAU * (float(i) + rs.randf_range(-0.3, 0.3)) / float(nl)
		var side := Vector3(-sin(az), 0.0, cos(az))
		if variant == 0:
			var el := rs.randf_range(0.6, 1.15)
			var L := rs.randf_range(0.8, 1.0)
			var droop := rs.randf_range(0.35, 0.6)
			var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
			var pts: Array = []
			for j in 5:
				var s := float(j) / 4.0
				pts.append(dir * L * s + Vector3(0.0, -droop * L * s * s, 0.0))
			for j in 4:
				var s := (float(j) + 0.5) / 4.0
				var a: Vector3 = pts[j]
				var c: Vector3 = pts[j + 1]
				var col := _mix(G_DARK, G_LOW, s)
				var k0 := 0.8 - 0.45 * float(j) / 4.0
				var k1 := 0.8 - 0.45 * float(j + 1) / 4.0
				if j < 3:
					var ll := L * 0.12 * (1.0 - 0.2 * float(j))
					for sd in [-1.0, 1.0]:
						var tip: Vector3 = c + (c - a) * 0.3 + (side * float(sd) + Vector3.DOWN * 0.45).normalized() * ll
						m.tri(a, c, tip, col, col, G_LOW, G_LIT_HI, G_LIT, G_LIT, k0, k1, k1)
				else:
					var w := L * 0.035
					m.tri(a - side * w, a + side * w, c, col, col, G_LOW, G_LIT, G_LIT, G_LIT, k0, k0, k1)
		else:
			var el := rs.randf_range(0.95, 1.4)
			var L := rs.randf_range(0.85, 1.05)
			var droop := rs.randf_range(0.05, 0.2)
			var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
			var wv := (side + dir.cross(side).normalized() * 0.5).normalized()
			var w := L * 0.065
			var p0 := Vector3.ZERO
			var p1 := dir * L * 0.45 + Vector3(0.0, -droop * L * 0.2, 0.0)
			var p2 := dir * L + Vector3(0.0, -droop * L, 0.0)
			m.tri(p0 - wv * w * 0.4, p0 + wv * w * 0.4, p1 + wv * w, G_DARK, G_DARK, G_MID, G_LIT_HI, G_LIT_HI, G_LIT, 0.8, 0.8, 0.65)
			m.tri(p0 - wv * w * 0.4, p1 + wv * w, p1 - wv * w, G_DARK, G_MID, G_MID, G_LIT_HI, G_LIT, G_LIT, 0.8, 0.65, 0.65)
			m.tri(p1 - wv * w, p1 + wv * w, p2, G_MID, G_MID, G_LOW, G_LIT, G_LIT, G_LIT, 0.75, 0.75, 0.5)
			m.tri(p1 - wv * w, p2, p1 - wv * w * 0.2 + (p2 - p1) * 0.5, G_MID, G_LOW, G_LOW, G_LIT, G_LIT, G_LIT, 0.75, 0.5, 0.6)


## FINE fern (nearer than 45 m): 13 (variant 1: 15) arching fronds with a pinnate, serrated
## outline. Each frond is a drooping rachis of 8 (variant 1: 7) pieces; every piece carries one
## leaflet a side whose base is the whole piece, so the leaflets join along the rachis into a
## saw-toothed frond (no gaps, no loose blades). Leaflets are longest at mid-frond, each one flat in
## one colour. Fronds are rolled only a little about their rachis, so from the side they show their
## face: a frond seen edge-on reads as a shard. Variant 0 arches out and droops (a Boston fern);
## variant 1 stands higher and droops less. About 180-200 triangles.
static func _fern_fine(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var nf := 13 if variant == 0 else 15
	var segs := 8 if variant == 0 else 7
	var az0 := rs.randf() * TAU
	for i in nf:
		var az := az0 + TAU * (float(i) + rs.randf_range(-0.35, 0.35)) / float(nf)
		var el: float
		var droop: float
		if variant == 0:
			el = rs.randf_range(0.45, 1.15)
			droop = rs.randf_range(0.45, 0.8)
		else:
			el = rs.randf_range(0.8, 1.25)
			droop = rs.randf_range(0.28, 0.5)
		var L := rs.randf_range(0.78, 1.0) * (1.0 if i % 3 != 0 else 0.8)
		var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
		var side := Vector3(-sin(az), 0.0, cos(az))
		var bin := dir.cross(side).normalized()
		var roll := rs.randf_range(0.05, 0.4) * (1.0 if rs.randf() < 0.5 else -1.0)
		var lside := (side * cos(roll) + bin * sin(roll)).normalized()
		var pts: Array = []
		for j in segs + 1:
			var s := float(j) / float(segs)
			pts.append(dir * L * s + Vector3(0.0, -droop * L * s * s, 0.0))
		var dk0 := G_DARK if el > 0.9 else G_MID
		for j in segs:
			var s := (float(j) + 0.5) / float(segs)
			var a: Vector3 = pts[j]
			var c: Vector3 = pts[j + 1]
			var fwd := c - a
			var col := _mix(dk0, G_LOW, s)
			var k := 0.85 - 0.5 * s
			if j == segs - 1:
				var w := L * 0.035
				m.tri1(a - lside * w, a + lside * w, c + fwd * 0.4, col, G_LIT, k, k, k)
				continue
			if j == 0:
				var w0 := L * 0.025
				m.tri1(a - lside * w0, a + lside * w0, c, G_LOW, G_LIT, 0.9, 0.9, 0.9)
				continue
			var ll := L * (0.19 if variant == 0 else 0.16) * pow(sin(PI * clampf(s * 1.05, 0.08, 0.97)), 0.7)
			for sd in [-1.0, 1.0]:
				var tip: Vector3 = c.lerp(a, 0.1) + fwd * 0.35 + (lside * float(sd) + Vector3.DOWN * 0.2).normalized() * ll
				m.tri1(a, c, tip, col, G_LIT, k, k, k)


## A shrub's body: ncards upright crossed cards, each a fan of nrim triangles round centre cy with
## radii rx and ry (the bottom flattened onto the soil) and a leaf-notched outline (every other rim
## point pulled in). It is a SHADOW GREEN a step lighter than the leaves' darkest (never near-black)
## and it takes a little lamp, so where the leaves part it reads as more leaves, not as a dark ball.
## Kept smaller than the leaves round it, so their tips make the plant's outline.
static func _body(m: _M, rs: RandomNumberGenerator, ncards: int, nrim: int, rx: float, ry: float, cy: float) -> void:
	var az0 := rs.randf() * PI
	for q in ncards:
		var az := az0 + PI * float(q) / float(ncards)
		var u := Vector3(cos(az), 0.0, sin(az))
		var c := Vector3(0.0, cy, 0.0)
		var rim: Array = []
		for k in nrim:
			var a := TAU * float(k) / float(nrim) + rs.randf_range(-0.1, 0.1)
			var bump := rs.randf_range(0.88, 1.06) if k % 2 == 0 else rs.randf_range(0.55, 0.72)
			var p := c + u * cos(a) * rx * bump + Vector3(0.0, sin(a) * ry * bump, 0.0)
			p.y = maxf(p.y, 0.02)
			rim.append(p)
		for k in nrim:
			var p0: Vector3 = rim[k]
			var p1: Vector3 = rim[(k + 1) % nrim]
			var h0 := clampf(p0.y / (cy + ry), 0.0, 1.0)
			var h1 := clampf(p1.y / (cy + ry), 0.0, 1.0)
			m.tri(c, p0, p1, G_MID, _mix(G_LOW, G_MID, h0), _mix(G_LOW, G_MID, h1),
				G_LIT, G_LIT, G_LIT, 0.35, 0.55 - 0.35 * h0, 0.55 - 0.35 * h1)


## A shrub (the plain level). A small body of two crossed notched cards with its leaves sitting on
## it and reaching past it: variant 0, 14 broad oval leaves (philodendron-like) turned outward at
## many heights, each a flat six-point outline (4 triangles); variant 1, 20 smaller pointed leaves
## (2 each). Each leaf is one flat colour.
static func _shrub(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	_body(m, rs, 2, 14, 0.15, 0.19, 0.36)
	var nl := 14 if variant == 0 else 20
	for i in nl:
		var az := rs.randf() * TAU
		var hgt := rs.randf_range(0.2, 0.85)
		var rr := rs.randf_range(0.14, 0.36) * (1.15 - 0.4 * hgt)
		var out := Vector3(cos(az), 0.0, sin(az))
		var c := out * rr + Vector3(0.0, hgt, 0.0)
		var e := rs.randf_range(-0.25, 0.75)
		var lax := (out * cos(e) + Vector3.UP * sin(e)).normalized()
		var wax := Vector3(-sin(az), 0.0, cos(az)).rotated(lax, rs.randf_range(-0.7, 0.7))
		var ll := rs.randf_range(0.22, 0.32) if variant == 0 else rs.randf_range(0.14, 0.2)
		var lw := ll * 0.3
		var dk := G_MID if i % 3 == 0 else _mix(G_LOW, G_DARK, hgt)
		var take := 0.85 - 0.5 * hgt
		var p0 := c - lax * ll * 0.5
		var p1 := c + lax * ll * 0.5 - Vector3(0.0, ll * 0.12, 0.0)
		if variant == 0:
			# a pointed leaf, widest a third of the way up, its tip bent down a little
			var q := [p0, c - lax * ll * 0.15 + wax * lw, c + lax * ll * 0.2 + wax * lw * 0.55, p1,
				c + lax * ll * 0.2 - wax * lw * 0.55, c - lax * ll * 0.15 - wax * lw]
			for j in range(1, 5):
				m.tri1(q[0], q[j], q[j + 1], dk, G_LIT, take, take, take)
		else:
			m.tri1(p0, c + wax * lw, p1, dk, G_LIT, take, take, take)
			m.tri1(p0, p1, c - wax * lw, dk, G_LIT, take, take, take)


## FINE shrub (nearer than 45 m): a small notched core of three crossed cards (about 65 % of the
## leaf mound), hidden by 58 (variant 1: 72) leaves whose bases sit on an ellipsoid round it and
## point out and a little up, overlapping and reaching past the core, so the plant reads as a mound
## of leaves with a broken outline and no leaf floats free. Variant 0: pointed oval leaves of 3
## triangles; variant 1: smaller rounded leaves of 2 (box-leaf). Each leaf is one flat colour.
## About 220 triangles.
static func _shrub_fine(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var rx := 0.26
	var ry := 0.3
	var cy := 0.4
	_body(m, rs, 3, 14, rx * 0.65, ry * 0.65, cy - 0.02)
	var nl := 58 if variant == 0 else 72
	for i in nl:
		# a point on the upper part of the leaf ellipsoid, spread evenly (golden angle)
		var f := (float(i) + 0.5) / float(nl)
		var yy := lerpf(0.97, -0.7, f)
		var az := float(i) * 2.39996 + rs.randf_range(-0.25, 0.25)
		var rr := sqrt(maxf(1.0 - yy * yy, 0.0))
		var nrm := Vector3(cos(az) * rr / rx, yy / ry, sin(az) * rr / rx).normalized()
		var base := Vector3(cos(az) * rr * rx * 0.62, cy + yy * ry * 0.7, sin(az) * rr * rx * 0.62)
		base.y = maxf(base.y, 0.06)
		var lax := (nrm + Vector3.UP * 0.25 + Vector3(rs.randf_range(-0.35, 0.35), rs.randf_range(-0.2, 0.2), rs.randf_range(-0.35, 0.35))).normalized()
		var wax := lax.cross(Vector3.UP).normalized()
		if wax.length() < 0.1:
			wax = Vector3.RIGHT
		wax = wax.rotated(lax, rs.randf_range(-1.0, 1.0))
		var ll := rs.randf_range(0.22, 0.3) if variant == 0 else rs.randf_range(0.16, 0.21)
		var lw := ll * (0.34 if variant == 0 else 0.44)
		var hgt := clampf(base.y / (cy + ry), 0.0, 1.0)
		var dk: Color
		match i % 4:
			0:
				dk = G_MID
			1:
				dk = G_DARK
			_:
				dk = _mix(G_LOW, G_DARK, hgt)
		var take := 0.9 - 0.7 * hgt
		var p0 := base
		var tip := base + lax * ll - Vector3(0.0, ll * 0.18, 0.0)
		var l1 := base + lax * ll * 0.42 + wax * lw
		var r1 := base + lax * ll * 0.42 - wax * lw
		if variant == 0:
			var l2 := base + lax * ll * 0.74 + wax * lw * 0.55
			m.tri1(p0, l1, r1, dk, G_LIT, take, take, take)
			m.tri1(l1, l2, r1, dk, G_LIT, take, take, take)
			m.tri1(l2, tip, r1, dk, G_LIT, take, take, take)
		else:
			m.tri1(p0, l1, tip, dk, G_LIT, take, take, take)
			m.tri1(p0, tip, r1, dk, G_LIT, take, take, take)


## A flower bed clump (the plain level, 45 to 350 m): a low base of 5 strap leaves and maroon
## flower HEADS on thin stems above it, each head two small florets (see _head), so the bed reads
## as a few round maroon clusters, not as loose diamonds. Variant 0: 5 heads; 1: 6.
static func _flowers(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	for i in 5:
		var az := TAU * (float(i) + rs.randf_range(-0.3, 0.3)) / 5.0
		_strap(m, rs, az, rs.randf_range(0.42, 0.5), rs.randf_range(0.3, 0.42), 0.07, 1)
	var nh := 5 + variant
	for i in nh:
		var az := TAU * (float(i) + rs.randf_range(-0.35, 0.35)) / float(nh)
		var rr := rs.randf_range(0.08, 0.33)
		var top := Vector3(cos(az) * rr, rs.randf_range(0.62, 0.86), sin(az) * rr)
		_stem(m, Vector3(cos(az) * rr * 0.4, 0.2, sin(az) * rr * 0.4), top, 0.012)
		_head(m, rs, top, rs.randf_range(0.075, 0.095), 2, i % 3 == 2)


## a strap leaf from the root out along az: rises to height hy at radius reach, then bends down a
## little; width wd; segs 1 (2 triangles) or 2 (4 triangles). One flat colour per leaf.
static func _strap(m: _M, rs: RandomNumberGenerator, az: float, reach: float, hy: float, wd: float, segs: int) -> void:
	var out := Vector3(cos(az), 0.0, sin(az))
	var side := Vector3(-sin(az), 0.0, cos(az)).rotated(out, rs.randf_range(-0.5, 0.5))
	var root := Vector3(0.0, 0.03, 0.0)
	var mid := out * reach * 0.5 + Vector3(0.0, hy * 0.85, 0.0)
	var tip := out * reach + Vector3(0.0, hy * (0.75 if segs == 2 else 1.0), 0.0)
	var dk := _mix(G_LOW, G_DARK, rs.randf())
	if segs == 1:
		var c := out * reach * 0.45 + Vector3(0.0, hy * 0.65, 0.0)
		m.tri1(root, c + side * wd, tip, dk, G_LIT, 0.8, 0.8, 0.8)
		m.tri1(root, tip, c - side * wd, dk, G_LIT, 0.8, 0.8, 0.8)
		return
	m.tri1(root, mid + side * wd, mid - side * wd, dk, G_LIT, 0.8, 0.8, 0.8)
	m.tri1(mid - side * wd, mid + side * wd, tip, dk, G_LIT, 0.8, 0.8, 0.8)


## a thin dark stem from a to b (one sliver triangle)
static func _stem(m: _M, a: Vector3, b: Vector3, wd: float) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized() * wd
	m.tri(a - s, a + s, b, G_DARK, G_DARK, G_DARK, G_LIT, G_LIT, G_LIT, 0.8, 0.8, 0.6)


## a flower head at c: a rounded cluster of nf small florets (each a tiny five-point star, crossed
## in two upright planes so it shows from every side), packed in a dome of radius r. A floret takes
## at most F_TAKE of the lamp, so a lamp-lit bed stays deep maroon.
static func _head(m: _M, rs: RandomNumberGenerator, c: Vector3, r: float, nf: int, dim: bool) -> void:
	for i in nf:
		var a := TAU * float(i) / float(nf) + rs.randf_range(-0.3, 0.3)
		var rr := r * (0.15 if i == 0 else rs.randf_range(0.45, 0.85))
		var p := c + Vector3(cos(a) * rr, (0.5 if i == 0 else rs.randf_range(-0.2, 0.45)) * r, sin(a) * rr)
		var s := r * rs.randf_range(0.42, 0.55)
		var col := F_DIM if (dim or i % 5 == 4) else F_RED
		var az := rs.randf() * TAU
		for q in 2:
			var u := Vector3(cos(az + PI * 0.5 * float(q)), 0.0, sin(az + PI * 0.5 * float(q)))
			var rim: Array = []
			for k in 5:
				var t := TAU * float(k) / 5.0 + 0.3
				rim.append(p + u * cos(t) * s + Vector3(0.0, sin(t) * s, 0.0))
			# a five-point floret: a pentagon fan of 3 triangles
			m.tri1(rim[0], rim[1], rim[2], col, F_LIT, F_TAKE, F_TAKE, F_TAKE)
			m.tri1(rim[0], rim[2], rim[3], col, F_LIT, F_TAKE, F_TAKE, F_TAKE)
			m.tri1(rim[0], rim[3], rim[4], col, F_LIT, F_TAKE, F_TAKE, F_TAKE)


## a FINE flower head at c: nf florets in a dome of radius r, each floret five separate petals (a
## wedge each, with a notch between petals), crossed in two upright planes, so near a walker the
## head reads as small blossoms and not as flat chips. Petals take at most F_TAKE of the lamp.
static func _head_fine(m: _M, rs: RandomNumberGenerator, c: Vector3, r: float, nf: int, dim: bool) -> void:
	for i in nf:
		var a := TAU * float(i) / float(nf) + rs.randf_range(-0.3, 0.3)
		var rr := r * (0.1 if i == 0 else rs.randf_range(0.5, 0.85))
		var p := c + Vector3(cos(a) * rr, (0.45 if i == 0 else rs.randf_range(-0.25, 0.35)) * r, sin(a) * rr)
		var s := r * rs.randf_range(0.5, 0.62)
		var col := F_DIM if (dim or i % 4 == 3) else F_RED
		var az := rs.randf() * TAU
		var t0 := rs.randf() * TAU
		for q in 2:
			var u := Vector3(cos(az + PI * 0.5 * float(q)), 0.0, sin(az + PI * 0.5 * float(q)))
			for k in 5:
				var t := t0 + TAU * float(k) / 5.0
				var e0 := p + u * cos(t - 0.36) * s + Vector3(0.0, sin(t - 0.36) * s, 0.0)
				var e1 := p + u * cos(t + 0.36) * s + Vector3(0.0, sin(t + 0.36) * s, 0.0)
				var ctr := p + u * cos(t) * s * 0.12 + Vector3(0.0, sin(t) * s * 0.12, 0.0)
				m.tri1(ctr, e0, e1, col, F_LIT, F_TAKE, F_TAKE, F_TAKE)


## FINE flowers (nearer than 45 m): a base of 9 arching strap leaves, then 8 (variant 1: 9) heads
## on thin stems at different heights; each head is a cluster of 3 five-petal florets (_head_fine),
## so the outline breaks into small blossoms. About 300 triangles.
static func _flowers_fine(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	for i in 9:
		var az := TAU * (float(i) + rs.randf_range(-0.35, 0.35)) / 9.0
		_strap(m, rs, az, rs.randf_range(0.38, 0.5), rs.randf_range(0.26, 0.4), 0.055, 2)
	var nh := 8 + variant
	for i in nh:
		var az := TAU * (float(i) + rs.randf_range(-0.4, 0.4)) / float(nh)
		var rr := rs.randf_range(0.05, 0.36)
		var top := Vector3(cos(az) * rr, rs.randf_range(0.55, 0.92), sin(az) * rr)
		_stem(m, Vector3(cos(az) * rr * 0.3, 0.15, sin(az) * rr * 0.3), top, 0.008)
		var r := rs.randf_range(0.065, 0.085)
		_head_fine(m, rs, top, r, 3, i % 4 == 3)


## A hanging vine panel (the plain level): a row of 9 leafy lumps of unequal depth along the lip it
## hangs from (a ragged top, no flat band) and 4-6 strands of overlapping leaf lozenges, set apart
## with gaps, with blunt leafy ends (no tapering spikes). Vine greens (V_DARK at the top to V_LOW
## below), a step lighter than the low plants, so a curtain reads against the riser. Hangs from y 0
## down to y -1, width x -0.5..0.5, the wall behind at -z (it faces +z; rows() turns it to face out
## from its wall).
static func _vine(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var ns := 4 + variant
	var nb := 9
	for i in nb:
		var x := -0.5 + (float(i) + 0.5) / float(nb) + rs.randf_range(-0.015, 0.015)
		var hw := 0.5 / float(nb) * rs.randf_range(1.0, 1.35)
		var hh := rs.randf_range(0.035, 0.11)
		var y := 0.03 - hh
		var z := 0.06 + 0.004 * float(i % 3)
		_loz(m, Vector3(x, 0.03, z), Vector3(x + hw, y + hh * 0.2, z), Vector3(x + rs.randf_range(-0.02, 0.02), y - hh, z), Vector3(x - hw, y + hh * 0.1, z),
			V_DARK if i % 2 == 0 else V_MID, 0.65)
	var longest := rs.randi_range(0, ns - 1)
	for k in ns:
		var xc := -0.5 + (float(k) + 0.5) / float(ns) + rs.randf_range(-0.04, 0.04)
		var L := 1.0 if k == longest else rs.randf_range(0.3, 0.92)
		var nleaf := 5 if L > 0.55 else 3
		var hw := (0.4 / float(ns)) * rs.randf_range(0.85, 1.15)
		var zoff := rs.randf_range(0.08, 0.2)
		var step := (L - 0.06) / float(nleaf)
		for j in nleaf:
			var f := float(j) / float(nleaf)
			var cy := -0.06 - step * (float(j) + 0.5)
			var cx := xc + (0.02 if j % 2 == 0 else -0.02)
			var hh := step * 0.8
			var ww := hw * (1.0 - 0.2 * f)
			var cz := zoff + 0.03 * f
			var dk := _mix(V_DARK, V_LOW, f * L + 0.2)
			var take := 0.7 - 0.35 * f
			var top := Vector3(cx, cy + hh, cz)
			var bot := Vector3(cx + rs.randf_range(-0.01, 0.01), cy - hh * (1.0 if j < nleaf - 1 else 0.7), cz + 0.02)
			var rt := Vector3(cx + ww, cy + hh * 0.1, cz + 0.03)
			var lt := Vector3(cx - ww, cy - hh * 0.05, cz - 0.02)
			_loz(m, top, rt, bot, lt, dk, take)


## FINE vine (nearer than 45 m): at least as full as the plain vine. 14 leafy lumps over the lip,
## then 12 (variant 1: 14) strands of unequal length (many short, a few long, so the curtain is
## densest at the top and ragged below), each a column of broad overlapping leaf lozenges set left
## and right of a wandering line; neighbouring strands overlap near the top. Each leaf is one flat
## colour (V_DARK at the top, V_MID and V_LOW lower). The hang point at y 0, down to y -1, width
## x -0.5..0.5, facing +z. About 400-480 triangles.
static func _vine_fine(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	for i in 14:
		var x := -0.5 + (float(i) + 0.5) / 14.0 + rs.randf_range(-0.01, 0.01)
		var hw := rs.randf_range(0.04, 0.055)
		var hh := rs.randf_range(0.03, 0.08)
		var z := 0.05 + 0.003 * float(i % 4)
		_loz(m, Vector3(x, 0.03, z), Vector3(x + hw, 0.03 - hh * 0.8, z), Vector3(x + rs.randf_range(-0.015, 0.015), 0.03 - hh * 2.0, z),
			Vector3(x - hw, 0.03 - hh * 0.9, z), V_DARK if i % 3 != 1 else V_MID, 0.65)
	var ns := 12 + 2 * variant
	var longest := rs.randi_range(1, ns - 2)
	for k in ns:
		var xc := -0.46 + 0.92 * (float(k) + 0.5) / float(ns) + rs.randf_range(-0.02, 0.02)
		var L := 1.0 if k == longest else lerpf(0.22, 0.95, pow(rs.randf(), 1.25))
		var zc := rs.randf_range(0.07, 0.16)
		var ph := rs.randf() * TAU
		var nleaf := maxi(3, int(round((L - 0.04) / 0.034)))
		for j in nleaf:
			var f := (float(j) + 0.5) / float(nleaf)
			var y := -0.04 - (L - 0.06) * f
			var x := xc + 0.014 * sin(ph + (-y) * 9.0) + (0.016 if j % 2 == 0 else -0.016)
			var big := 1.0 - 0.3 * f
			var hw := rs.randf_range(0.036, 0.048) * big
			var hh := rs.randf_range(0.022, 0.028)
			var dk: Color
			if f * L < 0.12:
				dk = V_DARK
			else:
				dk = [V_MID, V_LOW, _mix(V_MID, V_DARK, 0.5)][j % 3]
			var take := 0.7 - 0.35 * f
			var z := zc + 0.003 * float(j)
			_loz(m, Vector3(x, y + hh, z), Vector3(x + hw, y + hh * 0.15, z), Vector3(x + rs.randf_range(-0.01, 0.01), y - hh, z), Vector3(x - hw, y, z), dk, take)


## a small leaf lozenge (2 triangles) hanging from p, turned by tilt (radians from straight down
## toward +x), length lw across x and lh down in the unit vine frame
static func _leaf(m: _M, p: Vector3, tilt: float, lw: float, lh: float, dk: Color, take: float) -> void:
	var d := Vector3(sin(tilt) * lw, -cos(tilt) * lh * 1.6, 0.0)
	var sdv := Vector3(-d.y, d.x, 0.0).normalized() * lh * 0.5
	var mid := p + d * 0.5
	m.tri(p, mid + sdv, p + d, dk, dk, dk, G_LIT, G_LIT_HI, G_LIT, take, take, take - 0.05)
	m.tri(p, p + d, mid - sdv + Vector3(0, 0, 0.01), dk, dk, dk, G_LIT, G_LIT, G_LIT_HI, take, take - 0.05, take)


## a flat leaf lozenge in the unit vine frame: top, right, bottom and left points; one colour
static func _loz(m: _M, top: Vector3, rt: Vector3, bot: Vector3, lt: Vector3, dk: Color, take: float) -> void:
	m.tri1(top, rt, bot, dk, G_LIT, take, take, take)
	m.tri1(top, bot, lt, dk, G_LIT, take, take, take)


## The FAR MASS (340 to 900 m): one per planted clump, standing on the planter where the low plants
## stood: 4-6 separate HEADS of unequal width and height with low gaps of bare planter between
## them, so it reads as the thin tufts the plain plants show at 330 m and not as a hedge. Each head
## is a lumpy crest of 6 pieces (a notch near its middle) with two faces leaning in from the
## planter's edges, length along x (-0.5..0.5), height 1, depth 1 (z -0.5..0.5). The lower body
## takes the clump's uplight. 96-144 triangles. The shader grows it by FAR_GROW toward 900 m.
static func _far_mass(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var nh := 4 + (variant % 3)
	var ws := PackedFloat32Array()
	var tot := 0.0
	for i in nh:
		ws.append(rs.randf_range(0.6, 1.4))
		tot += ws[i]
	var fill := 0.7
	var gap := (1.0 - fill) / float(nh)
	var x := -0.5 + gap * 0.5
	var PROF := [0.08, 0.62, 0.95, 0.7, 1.0, 0.6, 0.08]
	for i in nh:
		var wd := ws[i] / tot * fill
		var hh := rs.randf_range(0.55, 1.0)
		var xs := PackedFloat32Array()
		var ys := PackedFloat32Array()
		for q in 7:
			var f := float(q) / 6.0
			xs.append(x + wd * f + (rs.randf_range(-0.08, 0.08) * wd if q > 0 and q < 6 else 0.0))
			ys.append(hh * float(PROF[q]) * (rs.randf_range(0.85, 1.1) if q > 0 and q < 6 else 1.0))
		for q in 6:
			for sd in [1.0, -1.0]:
				var a := Vector3(xs[q], 0.0, 0.5 * float(sd))
				var b := Vector3(xs[q + 1], 0.0, 0.5 * float(sd))
				var c := Vector3(xs[q + 1], ys[q + 1], 0.08 * float(sd))
				var d := Vector3(xs[q], ys[q], 0.08 * float(sd))
				m.tri(a, b, c, FAR_LOW, FAR_LOW, FAR_GREEN, G_LIT, G_LIT, G_LIT, 0.5, 0.5, 0.08)
				m.tri(a, c, d, FAR_LOW, FAR_GREEN, FAR_GREEN, G_LIT, G_LIT, G_LIT, 0.5, 0.08, 0.08)
		x += wd + gap


## The FAR VINE (340 to 900 m): one per vine curtain, a ragged hanging band of the curtain's width
## (x -0.5..0.5) and drop (y 0 to -1), 0.15 off the wall (it faces +z): 16 strands side by side,
## each with a leafy shoulder at the lip and a blunt end, of unequal length (0.3 to 1.0), so the top
## is broken and the lower edge ragged. Vine greens, so it reads against the riser. Every vertex
## carries its strand's centre in UV.x: the shader widens the strands about it toward 900 m
## (FAR_VINE_WIDEN). 80 triangles.
static func _far_vine(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var z := 0.15
	var ns := 16
	var longest := rs.randi_range(2, ns - 3)
	for k in ns:
		var xc := -0.5 + (float(k) + 0.5) / float(ns) + rs.randf_range(-0.006, 0.006)
		var hw := 0.4 / float(ns) * rs.randf_range(0.9, 1.15)
		var L := 1.0 if k == longest else lerpf(0.3, 0.95, pow(rs.randf(), 1.3 + 0.2 * variant))
		if k == 0 or k == ns - 1:
			L = minf(L, 0.55)
		var top := rs.randf_range(-0.03, 0.03)
		var sh := -0.1 - rs.randf_range(0.0, 0.05)
		m.ux = xc
		var tl := Vector3(xc - hw * 0.9, top, z)
		var tr := Vector3(xc + hw * 0.9, top, z)
		var sl := Vector3(xc - hw * 1.25, sh, z)
		var sr := Vector3(xc + hw * 1.25, sh, z)
		var el := Vector3(xc - hw * 0.6, -L + 0.07, z)
		var er := Vector3(xc + hw * 0.6, -L + 0.07, z)
		var tip := Vector3(xc + rs.randf_range(-0.3, 0.3) * hw, -L, z)
		m.tri(tl, tr, sr, V_DARK, V_DARK, V_DARK, G_LIT, G_LIT, G_LIT, 0.55, 0.55, 0.5)
		m.tri(tl, sr, sl, V_DARK, V_DARK, V_DARK, G_LIT, G_LIT, G_LIT, 0.55, 0.5, 0.5)
		m.tri(sl, sr, er, V_MID, V_MID, V_LOW, G_LIT, G_LIT, G_LIT, 0.5, 0.5, 0.3)
		m.tri(sl, er, el, V_MID, V_LOW, V_LOW, G_LIT, G_LIT, G_LIT, 0.5, 0.3, 0.3)
		m.tri(el, er, tip, V_LOW, V_LOW, V_LOW, G_LIT, G_LIT, G_LIT, 0.3, 0.3, 0.3)
		m.ux = NAN


## A low hedge strip (lab only): a closed block with a bumpy top, length 1 along x, height 1, depth 1.
static func _hedge(m: _M, rs: RandomNumberGenerator) -> void:
	var n := 8
	var xs: Array = []
	var ys: Array = []
	for i in n + 1:
		xs.append(-0.5 + float(i) / float(n))
		ys.append((1.0 if i % 2 == 0 else 0.86) * rs.randf_range(0.94, 1.0))
	for f in 2:
		var z := 0.5 if f == 0 else -0.5
		for i in n:
			var a := Vector3(xs[i], 0.0, z)
			var bb := Vector3(xs[i + 1], 0.0, z)
			var c2 := Vector3(xs[i + 1], ys[i + 1], z)
			var d := Vector3(xs[i], ys[i], z)
			m.tri(a, bb, c2, G_LOW, G_LOW, G_DARK, G_LIT_HI, G_LIT_HI, G_LIT, 1.0, 1.0, 0.45)
			m.tri(a, c2, d, G_LOW, G_DARK, G_DARK, G_LIT_HI, G_LIT, G_LIT, 1.0, 0.45, 0.45)
	for i in n:
		var a := Vector3(xs[i], ys[i], 0.5)
		var bb := Vector3(xs[i + 1], ys[i + 1], 0.5)
		var c2 := Vector3(xs[i + 1], ys[i + 1] * 0.97, -0.5)
		var d := Vector3(xs[i], ys[i] * 0.97, -0.5)
		m.tri1(a, bb, c2, G_DARK, G_LIT, 0.35, 0.35, 0.35)
		m.tri1(a, c2, d, G_DARK, G_LIT, 0.35, 0.35, 0.35)
	for e in 2:
		var x: float = xs[0] if e == 0 else xs[n]
		var y: float = ys[0] if e == 0 else ys[n]
		m.tri(Vector3(x, 0, 0.5), Vector3(x, 0, -0.5), Vector3(x, y, -0.5), G_LOW, G_LOW, G_DARK, G_LIT_HI, G_LIT_HI, G_LIT, 1.0, 1.0, 0.45)
		m.tri(Vector3(x, 0, 0.5), Vector3(x, y, -0.5), Vector3(x, y, 0.5), G_LOW, G_DARK, G_DARK, G_LIT_HI, G_LIT, G_LIT, 1.0, 0.45, 0.45)


## A banana-like broad-leaf plant (hall beds and lush planters): a short three-sided pseudostem and
## 6 (variant 1: 7) broad leaves that rise and then droop. Each leaf is two flat halves of slightly
## different green meeting at a lighter midrib strip, each half folded down a little and rolled by
## the leaf's own angle; most halves carry one tear, a narrow notch cut from the edge toward the
## midrib. About 150-175 triangles.
static func _banana(m: _M, rs: RandomNumberGenerator, variant: int) -> void:
	var st := 0.2
	for k in 3:
		var a0 := TAU * float(k) / 3.0
		var a1 := TAU * float(k + 1) / 3.0
		var p0 := Vector3(cos(a0) * 0.05, 0.0, sin(a0) * 0.05)
		var p1 := Vector3(cos(a1) * 0.05, 0.0, sin(a1) * 0.05)
		var q0 := Vector3(cos(a0) * 0.035, st, sin(a0) * 0.035)
		var q1 := Vector3(cos(a1) * 0.035, st, sin(a1) * 0.035)
		m.tri(p0, p1, q1, G_MID, G_MID, G_DARK, G_LIT_HI, G_LIT_HI, G_LIT, 0.9, 0.9, 0.5)
		m.tri(p0, q1, q0, G_MID, G_DARK, G_DARK, G_LIT_HI, G_LIT, G_LIT, 0.9, 0.5, 0.5)
	var nl := 7 + variant
	var az0 := rs.randf() * TAU
	var prof := [0.0, 0.16, 0.22, 0.23, 0.17, 0.0]
	for i in nl:
		var az := az0 + TAU * (float(i) + rs.randf_range(-0.3, 0.3)) / float(nl)
		# alternate higher young leaves and wide low ones, so the plant reads as a broad fan of leaves;
		# the young leaves arch over (not upright), so against the sky they never stand up as two ears
		var el := rs.randf_range(0.45, 0.75) if i % 3 == 0 else rs.randf_range(0.0, 0.42)
		var L := rs.randf_range(0.56, 0.7)
		var droop := rs.randf_range(0.38, 0.58) if i % 3 == 0 else rs.randf_range(0.18, 0.4)
		var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
		var side := Vector3(-sin(az), 0.0, cos(az))
		var bin := dir.cross(side).normalized()
		var roll := rs.randf_range(-0.6, 0.6)
		var lside := (side * cos(roll) + bin * sin(roll)).normalized()
		var base := Vector3(0.0, st + 0.05 * float(i % 3), 0.0)
		var rib: Array = []
		for j in 6:
			var s := float(j) / 5.0
			rib.append(base + dir * L * s + Vector3(0.0, -droop * L * s * s, 0.0))
		var upright := el > 0.6
		for sd in [-1.0, 1.0]:
			var dk: Color
			if sd < 0.0:
				dk = G_TOP if upright else G_DARK
			else:
				dk = G_DARK if upright else G_MID
			var wv: Vector3 = (lside * float(sd) + Vector3.DOWN * 0.28).normalized()
			var tear := rs.randi_range(1, 3) if rs.randf() < 0.75 else -1
			for j in 5:
				var a: Vector3 = rib[j]
				var c: Vector3 = rib[j + 1]
				var wa: float = L * float(prof[j])
				var wc: float = L * float(prof[j + 1])
				var ka := 0.85 - 0.5 * float(j) / 5.0
				var kc := 0.85 - 0.5 * float(j + 1) / 5.0
				var ea := a + wv * wa
				var ec := c + wv * wc
				if wa <= 0.0:
					m.tri(a, c, ec, dk, dk, G_LOW, G_LIT, G_LIT, G_LIT_HI, ka, kc, kc)
				elif wc <= 0.0:
					m.tri(a, c, ea, dk, dk, G_LOW, G_LIT, G_LIT, G_LIT_HI, ka, kc, ka)
				elif j == tear:
					# a tear: a narrow notch from the edge to near the midrib, leaning toward the tip
					var fwd := (c - a) * 0.12
					var em := (ea + ec) * 0.5
					var e1 := em - fwd
					var e2 := em + fwd
					var mr := a.lerp(c, 0.62) + wv * (wa + wc) * 0.5 * 0.18
					m.tri(a, c, mr, dk, dk, dk, G_LIT, G_LIT, G_LIT, ka, kc, ka)
					m.tri(c, ec, e2, dk, G_LOW, G_LOW, G_LIT, G_LIT_HI, G_LIT_HI, kc, kc, kc)
					m.tri(c, e2, mr, dk, G_LOW, dk, G_LIT, G_LIT_HI, G_LIT, kc, kc, ka)
					m.tri(a, mr, e1, dk, dk, G_LOW, G_LIT, G_LIT, G_LIT_HI, ka, ka, ka)
					m.tri(a, e1, ea, dk, G_LOW, G_LOW, G_LIT, G_LIT_HI, G_LIT_HI, ka, ka, ka)
				else:
					m.tri(a, c, ec, dk, dk, G_LOW, G_LIT, G_LIT, G_LIT_HI, ka, kc, kc)
					m.tri(a, ec, ea, dk, G_LOW, G_LOW, G_LIT, G_LIT_HI, G_LIT_HI, ka, kc, ka)
		# the midrib: a thin lighter strip on the blade's upper side
		for j in 4:
			var a: Vector3 = rib[j]
			var c: Vector3 = rib[j + 1]
			var w := L * 0.012
			var lift := bin * 0.004
			m.tri(a - lside * w + lift, a + lside * w + lift, c + lift, G_RIB, G_RIB, G_RIB, G_LIT_HI, G_LIT_HI, G_LIT_HI, 0.8, 0.8, 0.7)


## A hanging basket: a short dark hanger, a six-sided bowl, a leafy mound on it and six trailing
## strands of leaves. The hang point at the origin, length 1 downward, diameter about 1.
static func _basket(m: _M, rs: RandomNumberGenerator) -> void:
	for k in 2:
		var off := Vector3(0.012, 0, 0) if k == 0 else Vector3(0, 0, 0.012)
		m.tri1(-off, off, off + Vector3(0, -0.3, 0), T_DARK, T_DARK, 0.0, 0.0, 0.0)
		m.tri1(-off, off + Vector3(0, -0.3, 0), -off + Vector3(0, -0.3, 0), T_DARK, T_DARK, 0.0, 0.0, 0.0)
	var rim := -0.32
	var low := Vector3(0, -0.46, 0)
	var ring: Array = []
	for k in 6:
		var a := TAU * float(k) / 6.0
		ring.append(Vector3(cos(a) * 0.28, rim, sin(a) * 0.28))
	for k in 6:
		m.tri1(ring[k], ring[(k + 1) % 6], low, POT, POT, 0.2, 0.2, 0.4)
	for i in 6:
		var az := TAU * (float(i) + rs.randf_range(-0.2, 0.2)) / 6.0
		var out := Vector3(cos(az), 0.0, sin(az))
		var side := Vector3(-sin(az), 0.0, cos(az))
		var c := Vector3(0, rim + 0.02, 0)
		var tip := out * 0.42 + Vector3(0, rim + 0.14, 0)
		m.tri(c, tip, out * 0.2 + side * 0.09 + Vector3(0, rim + 0.12, 0), G_LOW, G_DARK, G_DARK, G_LIT, G_LIT, G_LIT, 0.6, 0.5, 0.5)
		m.tri(c, out * 0.2 - side * 0.09 + Vector3(0, rim + 0.12, 0), tip, G_LOW, G_DARK, G_DARK, G_LIT, G_LIT, G_LIT, 0.6, 0.5, 0.5)
	for k in 6:
		var a := TAU * (float(k) + 0.5) / 6.0
		var p := Vector3(cos(a) * 0.3, rim, sin(a) * 0.3)
		var side := Vector3(-sin(a), 0.0, cos(a))
		var L := rs.randf_range(0.35, 0.68)
		for j in 3:
			var cy := p.y - L * (float(j) + 0.5) / 3.0
			var hh := L / 3.0 * 0.75
			var c := Vector3(p.x * (1.0 + 0.1 * float(j)), cy, p.z * (1.0 + 0.1 * float(j)))
			m.tri(c + Vector3(0, hh, 0), c + side * 0.06, c - Vector3(0, hh, 0), G_DARK, G_DARK, G_MID, G_LIT, G_LIT, G_LIT, 0.5, 0.5, 0.4)
			m.tri(c + Vector3(0, hh, 0), c - Vector3(0, hh, 0), c - side * 0.06, G_DARK, G_MID, G_DARK, G_LIT, G_LIT, G_LIT, 0.5, 0.4, 0.5)


static func _halo_mesh() -> ArrayMesh:
	var key := HALO * 100
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st := PackedVector3Array([Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
	var uv := PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st
	arr[Mesh.ARRAY_TEX_UV] = uv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	_mesh_cache[key] = am
	return am


# =============================================================================================
# Materials (main thread)
# =============================================================================================

static func tone_of(opts: Dictionary) -> float:
	if opts.has("tone"):
		return float(opts["tone"])
	return float(Engine.get_meta(TONE_META, 1.0))


static func material(kind: int, tone: float = 1.0) -> ShaderMaterial:
	return gated_material(kind, tone, 0.0, 0.0)


## The plant material with a per-instance distance gate (main thread, cached): an instance is drawn
## only when gate_lo <= its root's distance to the camera < gate_hi (gate_hi 0 = no upper end).
## Each edge moves per plant by up to +- soft_lo / soft_hi metres (a hash of its root, the same in
## every node that draws the plant); -1 (the default) picks soft_of(edge): SOFT_FINE at the fine
## edge, SOFT_FAR at the far edges, 0 at 0. The far kinds also grow toward FAR_END (FAR_GROW).
static func gated_material(kind: int, tone: float, gate_lo: float, gate_hi: float, soft_lo: float = -1.0, soft_hi: float = -1.0) -> ShaderMaterial:
	if kind == HALO:
		return halo_material()
	var sl := soft_of(gate_lo) if soft_lo < 0.0 else soft_lo
	var sh := soft_of(gate_hi) if soft_hi < 0.0 else soft_hi
	var key := "%d_%.3f_%.1f_%.1f_%.1f_%.1f" % [kind, tone, gate_lo, gate_hi, sl, sh]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = FLORA_SHADER
	mat.set_shader_parameter("tone", tone)
	var band: Array = LEAF_BAND[kind]
	mat.set_shader_parameter("leaf_lo", float(band[0]))
	mat.set_shader_parameter("leaf_hi", float(band[1]))
	mat.set_shader_parameter("leaf_r", float(band[2]))
	var nb: Array = NEAR_BAND[kind]
	mat.set_shader_parameter("near_in", float(nb[0]))
	mat.set_shader_parameter("near_out", float(nb[1]))
	mat.set_shader_parameter("gate_lo", gate_lo)
	mat.set_shader_parameter("gate_hi", gate_hi)
	mat.set_shader_parameter("gate_soft_lo", sl)
	mat.set_shader_parameter("gate_soft_hi", sh)
	if kind == FAR_MASS:
		mat.set_shader_parameter("far_grow", FAR_GROW)
	elif kind == FAR_VINE:
		mat.set_shader_parameter("far_grow", FAR_VINE_GROW)
		mat.set_shader_parameter("far_widen", FAR_VINE_WIDEN)
	_mat_cache[key] = mat
	return mat


## How far (m) a level edge at distance `edge` moves per plant: 0 at 0, SOFT_FINE up to 100 m,
## SOFT_FAR beyond (pure).
static func soft_of(edge: float) -> float:
	if edge <= 0.0:
		return 0.0
	return SOFT_FINE if edge < 100.0 else SOFT_FAR


static func halo_material(falloff: float = 2.2, fog_att: float = 0.6) -> ShaderMaterial:
	var key := "halo_%.2f_%.2f" % [falloff, fog_att]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = HALO_SHADER
	mat.set_shader_parameter("falloff", falloff)
	mat.set_shader_parameter("fog_att", fog_att)
	_mat_cache[key] = mat
	return mat


## Main thread, once before the first nodes() (the detail actor calls it at setup): builds every
## kind's meshes and the materials for this tone (1.0 stand-alone, the installer's tone in the
## open world). Calling it again with the same tone does nothing.
static func warm(tone: float = 1.0) -> void:
	if is_equal_approx(_warm_tone, tone):
		return
	for k in KIND_COUNT:
		for v in int(VARIANTS[k]):
			mesh(k, v)
		material(k, tone)
		if FINE_VARIANTS.has(k):
			for v in int(FINE_VARIANTS[k]):
				fine_mesh(k, v)
	for k in [FAR_MASS, FAR_VINE]:
		gated_material(k, tone, FAR_BEGIN, FAR_END)
	halo_material()
	_warm_tone = tone


## The dark colour of the far card or any flat plant colour, toned like the open world's installer
## does (pure; the shader does the same per pixel for the plant meshes).
static func tone_color(c: Color, tone: float) -> Color:
	if is_equal_approx(tone, 1.0):
		return c
	var l := c.srgb_to_linear()
	var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var warm := smoothstep(TONE_WARM_LO, TONE_WARM_HI, l.r - l.b)
	var k := lerpf(tone, 1.0, maxf(smoothstep(TONE_LUMA_LO, TONE_LUMA_HI, luma), warm))
	var o := Color(l.r * k, l.g * k, l.b * k).linear_to_srgb()
	return Color(o.r, o.g, o.b, c.a)


## stats: "instances" the rows handed to nodes() (each plant once), "nodes" the nodes made, "tris"
## the triangles of every level built (plain, fine and far); "fine_instances" and "fine_tris" the
## share of the fine level (its nodes draw the same plants again, nearer than FINE_END).
static func reset_stats() -> void:
	stats = {"instances": 0, "nodes": 0, "tris": 0, "fine_instances": 0, "fine_tris": 0}


static func _count(n: int, nodes: int, tris: int, fine_n: int = 0, fine_tris: int = 0) -> void:
	if stats.is_empty() or not stats.has("fine_instances"):
		var keep := stats.duplicate()
		reset_stats()
		for key in keep:
			stats[key] = keep[key]
	stats["instances"] = int(stats["instances"]) + n
	stats["nodes"] = int(stats["nodes"]) + nodes
	stats["tris"] = int(stats["tris"]) + tris + fine_tris
	stats["fine_instances"] = int(stats["fine_instances"]) + fine_n
	stats["fine_tris"] = int(stats["fine_tris"]) + fine_tris


# =============================================================================================
# Rows (pure: safe in a worker step)
# =============================================================================================

## The kind as an int from an int or a name ("palm_tall", "palm_low", "fern", "shrub", "flowers",
## "vine", "banana", "basket", "halo", "hedge"; "palm_small" and "bush" also work). -1 if unknown.
static func kind_of(kind) -> int:
	if kind is int:
		return kind if kind >= 0 and kind < KIND_COUNT else -1
	var s := String(kind)
	if s == "palm_small":
		return PALM_SMALL
	if s == "bush":
		return BUSH
	return KIND_NAMES.find(s)


static func _arr_at(v, i: int, dflt: float) -> float:
	if v is PackedFloat32Array or v is Array:
		return float(v[i]) if i < v.size() else dflt
	if v == null:
		return dflt
	return float(v)


static func _vec_at(v, i: int) -> Vector3:
	if v is PackedVector3Array or v is Array:
		return v[i] if i < v.size() else (v[v.size() - 1] if v.size() > 0 else Vector3.ZERO)
	if v is Vector3:
		return v
	return Vector3.ZERO


static func _empty(k: int) -> Dictionary:
	return {"kind": k, "n": 0, "x": PackedFloat32Array(), "v": PackedByteArray()}


## Instance rows of one kind (pure, worker-safe). pos: the foot of each plant (vines and baskets:
## the point they hang from); h: heights in metres (vines and baskets: the hanging length), the
## last value repeats for a short array. opts (all optional):
##   seed: int (1); w: float or array, the diameter in metres (default h x WIDTH_OF; vine width
##   VINE_W, basket BASKET_W); max_w: cap on w (a planter's width, so blades stay inside it);
##   yaw: float or array (radians about +y, 0 = facing +z; a short array repeats its last value;
##   default random, vines and baskets face `out`); out: Vector3 or array, the outward normal of the wall a vine hangs on (a vine with no
##   yaw and no out faces +z); lit: float or array, the lamp at the foot 0..1 (0.1); lit_jitter
##   (0.12); bright (0.1, brightness jitter); hue (0.5, hue jitter); fog (1.0, fog weight); sink
##   (0.12 m into the bed; vines and baskets 0); variant: int to force one (-1 random).
## The far kinds (clump() makes them; a kit may also call rows() for them):
##   "far_mass": pos the middle of a planted stretch at soil height, h the band's height, w its
##   LENGTH along the planter, d its depth across (opts "d", float or array, 1.2 m); it lies along
##   the planter: yaw, or with no yaw its depth axis faces `out`; sink 0.05.
##   "far_vine": pos the middle of a curtain's hang line, h its drop, w its width; faces `out`.
static func rows(kind, pos: PackedVector3Array, h: PackedFloat32Array, opts: Dictionary = {}) -> Dictionary:
	var k := kind_of(kind)
	if k < 0:
		return _empty(0)
	if k == HALO:
		return halo_rows(pos, h, opts.get("col", HALO_WARM), float(opts.get("k", 0.5)), opts)
	var n := pos.size()
	var out := _empty(k)
	if n == 0:
		return out
	var rs := _rng(int(opts.get("seed", 1)) * 7919 + k)
	var nvar: int = int(VARIANTS[k])
	var force_v: int = int(opts.get("variant", -1))
	var hanging := k == VINE or k == BASKET or k == FAR_VINE
	var far := k == FAR_MASS or k == FAR_VINE
	var dv = opts.get("d", null)
	var wv = opts.get("w", null)
	var max_w: float = float(opts.get("max_w", 0.0))
	var yaw = opts.get("yaw", null)
	var outv = opts.get("out", null)
	var lit = opts.get("lit", 0.1)
	var lit_j: float = float(opts.get("lit_jitter", 0.12))
	var br_j: float = float(opts.get("bright", 0.1))
	var hue_j: float = float(opts.get("hue", 0.5))
	var fogw: float = float(opts.get("fog", 1.0))
	var sink: float = float(opts.get("sink", 0.0 if hanging else (0.05 if far else 0.12)))
	var x := PackedFloat32Array()
	x.resize(n * 16)
	var vv := PackedByteArray()
	vv.resize(n)
	for i in n:
		var hh: float = h[i] if i < h.size() else (h[h.size() - 1] if h.size() > 0 else 1.0)
		var dflt_w: float = VINE_W if k == VINE else (BASKET_W if k == BASKET else (4.0 if far else hh * float(WIDTH_OF[k])))
		var ww := _arr_at(wv, i, dflt_w)
		if max_w > 0.0:
			ww = minf(ww, max_w)
		var a: float
		if yaw != null:
			var rnd_a := rs.randf() * TAU
			if (yaw is PackedFloat32Array or yaw is Array) and yaw.size() > 0:
				a = float(yaw[mini(i, yaw.size() - 1)])
			else:
				a = _arr_at(yaw, i, rnd_a)
		elif (hanging or far) and outv != null:
			var o := _vec_at(outv, i)
			a = atan2(o.x, o.z) + (rs.randf_range(-0.08, 0.08) if k == VINE else (0.0 if far else rs.randf() * TAU))
		elif k == VINE or far:
			a = 0.0
		else:
			a = rs.randf() * TAU
		var sx: float
		var sz: float
		if k == VINE or k == FAR_VINE:
			sx = ww
			sz = 1.0
		elif k == FAR_MASS:
			sx = ww
			sz = _arr_at(dv, i, 1.2)
		elif k == HEDGE:
			sx = ww
			sz = float(opts.get("d", 0.8))
		else:
			sx = ww * rs.randf_range(0.92, 1.08)
			sz = ww * rs.randf_range(0.92, 1.08)
		var bas := Basis(Vector3.UP, a) * Basis.from_scale(Vector3(sx, hh, sz))
		var p := pos[i] - Vector3(0.0, sink, 0.0)
		var lamp := clampf(_arr_at(lit, i, 0.1) + rs.randf_range(-lit_j, lit_j), 0.0, 1.0)
		var s := i * 16
		x[s] = bas.x.x
		x[s + 1] = bas.y.x
		x[s + 2] = bas.z.x
		x[s + 3] = p.x
		x[s + 4] = bas.x.y
		x[s + 5] = bas.y.y
		x[s + 6] = bas.z.y
		x[s + 7] = p.y
		x[s + 8] = bas.x.z
		x[s + 9] = bas.y.z
		x[s + 10] = bas.z.z
		x[s + 11] = p.z
		x[s + 12] = lamp
		x[s + 13] = 1.0 + rs.randf_range(-br_j, br_j)
		x[s + 14] = rs.randf_range(-hue_j, hue_j)
		x[s + 15] = fogw
		vv[i] = force_v if force_v >= 0 and force_v < nvar else rs.randi() % nvar
	out["n"] = n
	out["x"] = x
	out["v"] = vv
	return out


## Halo rows (pure, worker-safe): one camera-facing soft quad per light. pos: the light points;
## radius: float or array (m; keep them small, about 0.6-1.6 m); col: sRGB colour; k: intensity.
## Every centre is lifted to at least `floor` + radius x `lift`, so the ground never cuts a halo
## (the shader also fades it where it meets a wall). opts: floor (float or array: the surface under
## each light; default its own y, for lights standing on the ground), lift (1.0), seed, jitter
## (0.25, intensity), r_jitter (0.12, radius). Never place them in even rows: the kits choose
## where (one under a feature plant, at a porch, a lamp every 15 m with dark gaps).
static func halo_rows(pos: PackedVector3Array, radius, col: Color, k: float, opts: Dictionary = {}) -> Dictionary:
	var n := pos.size()
	var out := _empty(HALO)
	if n == 0:
		return out
	var rs := _rng(int(opts.get("seed", 1)) * 13 + 5)
	var jit: float = float(opts.get("jitter", 0.25))
	var rj: float = float(opts.get("r_jitter", 0.12))
	var fl = opts.get("floor", null)
	var lift: float = float(opts.get("lift", 1.0))
	var x := PackedFloat32Array()
	x.resize(n * 16)
	var vv := PackedByteArray()
	vv.resize(n)
	for i in n:
		var r := _arr_at(radius, i, 1.0) * (1.0 + rs.randf_range(-rj, rj))
		var p := pos[i]
		var fy := _arr_at(fl, i, p.y)
		p.y = maxf(p.y, fy + r * lift)
		var s := i * 16
		x[s] = r
		x[s + 3] = p.x
		x[s + 5] = r
		x[s + 7] = p.y
		x[s + 10] = r
		x[s + 11] = p.z
		x[s + 12] = col.r
		x[s + 13] = col.g
		x[s + 14] = col.b
		x[s + 15] = k * (1.0 + rs.randf_range(-jit, jit))
	out["n"] = n
	out["x"] = x
	out["v"] = vv
	return out


## Rows a followed by rows b of the same kind (pure). Either may be empty.
static func append(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty() or int(a.get("n", 0)) == 0:
		return b.duplicate()
	if b.is_empty() or int(b.get("n", 0)) == 0:
		return a.duplicate()
	var x: PackedFloat32Array = a["x"].duplicate()
	x.append_array(b["x"])
	var v: PackedByteArray = a["v"].duplicate()
	v.append_array(b["v"])
	return {"kind": a["kind"], "n": int(a["n"]) + int(b["n"]), "x": x, "v": v}


## Add rows (or a clump()'s "rows" Dictionary of kind name -> rows) into a Dictionary keyed by
## kind name, as a job collects them in ctx.flora (pure).
## `into` may also be the detail job's list (ctx.flora in gardens/detail/jobs.gd: [[kind, range
## key, rows], ...]): then every kind is appended as [kind name, range key, rows], the range key
## `rk` or, when it is "", range_key(kind) ("near" for low plants and vines, "mid" for the rest).
static func merge(into, add: Dictionary, rk: String = "") -> void:
	if into is Array:
		if add.has("x"):
			if int(add.get("n", 0)) > 0:
				var nm0: String = KIND_NAMES[int(add["kind"])]
				into.append([nm0, rk if rk != "" else range_key(nm0), add])
			return
		for nm in add:
			var r: Dictionary = add[nm]
			if int(r.get("n", 0)) > 0:
				into.append([nm, rk if rk != "" else range_key(nm), r])
		return
	if add.has("x"):
		var nm: String = KIND_NAMES[int(add["kind"])]
		into[nm] = append(into.get(nm, {}), add)
		return
	for nm in add:
		into[nm] = append(into.get(nm, {}), add[nm])


## The detail range key a kind belongs to (pure): "near" (350 m) for fern, shrub, flowers, vine and
## basket; "mid" (900 m) for palms, banana and the rest. The far kinds report "mid"; nodes() draws
## them from FAR_BEGIN to FAR_END whatever range it gets.
static func range_key(kind) -> String:
	var k := kind_of(kind)
	return "near" if k in [FERN, BUSH, FLOWERS, VINE, BASKET] else "mid"


static func count(r: Dictionary) -> int:
	return int(r.get("n", 0))


# =============================================================================================
# Planting by rule (pure: safe in a worker step)
# =============================================================================================

const _LOW_KINDS := ["fern", "shrub", "flowers", "banana"]
const _PALM_KINDS := ["palm_tall", "palm_low"]


## Plant a planter, a bed or a ledge by rule (pure, worker-safe). The kits call this; plants never
## stand on a walk floor (only inside `where`), and between clumps the stone stays bare.
##   mix: kind name -> weight, e.g. {"fern": 3, "shrub": 2, "flowers": 1, "palm_tall": 1, "vine": 1}.
##        Low kinds (fern, shrub, flowers, banana) fill the clumps by weight; the palm share decides
##        how often a clump carries a palm group (2 or 3 palms); "vine" adds curtains along a line.
##   where: one of
##        {"line": [p0, p1], "w": planter width (1.2)} - a planter strip, p0 and p1 on its centre
##            line at soil height; vines hang from the line pushed `w`/2 out along "out";
##        {"rect": [x0, x1, z0, z1], "y": soil height} - a bed (hall beds, gardens areas);
##     plus optional keys: "out" (Vector3, the outward normal; needed for vines), "walk" (true on a
##     walkable ledge: palms only as tall palms with crowns above about 6 m), "palms" (int: exactly
##     this many palms, from the plan's palm counts), "uplit" (share of clumps with an uplight,
##     0.35), "drop" (the longest vine, m, 4.0), "lip" (vine hang height above the line, 0.0),
##     "h_scale" (1.0, scales every height), "fog" (fog weight, 1.0), "riser" (the height of the
##     riser below the planter, m: vines then never hang longer than 60 % of it), "far" (true: also
##     emit the far kinds; false leaves them out).
##   rng: a seeded RandomNumberGenerator (from Plan.seed_d(data, id, salt)).
##   density: 1.0 = the calm default: clumps 2.5-6 m long of 3-7 plants per 4 m, gaps of 4-15 m
##     drawn toward the short end, bare stone between. Higher density halves the gaps at 2 and, from
##     1 toward 2, makes the clumps longer (up to 5-11 m) and fuller (up to 7-12 plants per 4 m).
##     LUSH: with density 2 and a vine weight of about half the mix or more (for example
##     {"fern": 3, "banana": 1.5, "shrub": 1, "vine": 6}), the vine curtains become 6-14 m wide
##     with gaps of 2-6 m and hang 55-100 % of "drop" (cap it with "drop" and "riser").
## Returns {"rows": {kind name: rows}, "spans": [[a, b], ...] (each planted stretch),
##          "lamps": PackedVector3Array (an uplight at the soil of each lit clump, for the light kit),
##          "n": plants, "far_n": far instances}.
## "rows" also holds the far kinds "far_mass" (one per clump with low plants) and "far_vine" (one
## per curtain); give them to nodes() like the others, with any range: nodes() draws them only from
## FAR_BEGIN to FAR_END whatever range it is handed, so a walker never sees them.
static func clump(mix: Dictionary, where: Dictionary, rng: RandomNumberGenerator, density: float = 1.0) -> Dictionary:
	var acc := {}   # kind name -> {p: PackedVector3Array, h: PackedFloat32Array, w: PackedFloat32Array, l: PackedFloat32Array}
	var res := {"rows": {}, "spans": [], "lamps": PackedVector3Array(), "n": 0, "far_n": 0}
	var spans: Array = []
	var lamps := PackedVector3Array()
	var masses: Array = []     # [centre, along, length, height, depth, lit]
	var curtains: Array = []   # [centre, width, drop, lit]
	var low_w := 0.0
	var palm_w := 0.0
	for nm in mix:
		if _LOW_KINDS.has(nm):
			low_w += float(mix[nm])
		elif _PALM_KINDS.has(nm):
			palm_w += float(mix[nm])
	var dens := maxf(density, 0.05)
	var dl := clampf(dens - 1.0, 0.0, 1.0)   # 0 calm (density 1 or less) .. 1 lush (density 2 or more)
	var gmin := 4.0 / dens
	var gmax := 15.0 / dens
	var uplit: float = float(where.get("uplit", 0.35))
	var walk: bool = bool(where.get("walk", false))
	var hs: float = float(where.get("h_scale", 1.0))
	var far: bool = bool(where.get("far", true))
	var p_palm := clampf(2.0 * palm_w / maxf(low_w + palm_w, 1e-6), 0.0, 0.9)
	var palms_left: int = int(where.get("palms", -1))
	var is_line := where.has("line")
	# clump centres along a line or over a rect
	var centres: Array = []   # [centre Vector3, along Vector3 (unit), half length, lateral half width]
	if is_line:
		var a: Vector3 = where["line"][0]
		var b: Vector3 = where["line"][1]
		var L := a.distance_to(b)
		if L < 0.5:
			return res
		var dir := (b - a) / L
		var pw: float = float(where.get("w", 1.2))
		var t := rng.randf_range(0.0, gmax * 0.5)
		while t < L - 1.0:
			var cl := minf(rng.randf_range(lerpf(2.5, 5.0, dl), lerpf(6.0, 11.0, dl)), L - t)
			var c := a + dir * (t + cl * 0.5)
			centres.append([c, dir, cl * 0.5, pw * 0.5])
			spans.append([a + dir * maxf(t - 0.4, 0.0), a + dir * minf(t + cl + 0.4, L)])
			t += cl + gmin + (gmax - gmin) * pow(rng.randf(), 1.6)
	elif where.has("rect"):
		var r: Array = where["rect"]
		var y: float = float(where.get("y", 0.0))
		var cell := (gmin + gmax) * 0.5 + 4.0
		var nx := maxi(1, int(round((float(r[1]) - float(r[0])) / cell)))
		var nz := maxi(1, int(round((float(r[3]) - float(r[2])) / cell)))
		var cx := (float(r[1]) - float(r[0])) / float(nx)
		var cz := (float(r[3]) - float(r[2])) / float(nz)
		for ix in nx:
			for iz in nz:
				if rng.randf() > 0.75:
					continue
				var rad := minf(rng.randf_range(1.2, 3.0), minf(cx, cz) * 0.5)
				var px := float(r[0]) + cx * (float(ix) + 0.5) + rng.randf_range(-0.5, 0.5) * maxf(cx - 2.0 * rad, 0.0)
				var pz := float(r[2]) + cz * (float(iz) + 0.5) + rng.randf_range(-0.5, 0.5) * maxf(cz - 2.0 * rad, 0.0)
				var az := rng.randf() * TAU
				centres.append([Vector3(px, y, pz), Vector3(cos(az), 0.0, sin(az)), rad, rad])
	# fill every clump
	var ncl := centres.size()
	var np_cap := int(round(lerpf(9.0, 30.0, dl)))
	for ci in ncl:
		var cc: Array = centres[ci]
		var c: Vector3 = cc[0]
		var along: Vector3 = cc[1]
		var half: float = cc[2]
		var lat: float = cc[3]
		var side := Vector3.UP.cross(along).normalized()
		var lit_level := 0.05
		if rng.randf() < uplit:
			lit_level = rng.randf_range(0.75, 1.0)
			lamps.append(c + along * rng.randf_range(-0.3, 0.3) * half)
		var per4 := rng.randf_range(lerpf(3.0, 7.0, dl), lerpf(7.0, 12.0, dl))
		var np := clampi(int(round(per4 * maxf(half * 2.0, 2.5) / 4.0)), 3, np_cap)
		# a palm group of 2 or 3
		var want_palms := false
		if palms_left >= 0:
			want_palms = palms_left > 0 and (rng.randf() < float(palms_left) / maxf(float(ncl - ci), 1.0) * 1.5 or ci == ncl - 1)
		elif palm_w > 0.0:
			want_palms = rng.randf() < p_palm
		if want_palms:
			var ng := rng.randi_range(2, 3)
			if palms_left >= 0:
				ng = mini(ng, palms_left)
				palms_left -= ng
			for g in ng:
				var nm := _pick(mix, _PALM_KINDS, rng)
				var hh: float
				if walk or nm == "palm_tall":
					var hr: Array = WALK_PALM_H if walk else H_RANGE["palm_tall"]
					nm = "palm_tall"
					hh = rng.randf_range(float(hr[0]), float(hr[1]))
				else:
					hh = rng.randf_range(float(H_RANGE["palm_low"][0]), float(H_RANGE["palm_low"][1]))
				var u := (float(g) + 0.5) / float(ng) * 2.0 - 1.0
				var p := c + along * (u * half * 0.7 + rng.randf_range(-0.3, 0.3)) + side * rng.randf_range(-0.25, 0.25) * lat
				_acc(acc, nm, p, hh * hs * rng.randf_range(0.9, 1.1), -1.0, _lamp_at(lit_level, p, c))
			np = maxi(np - ng, 2)
		# the low plants (flowers come as a small bed of 2-3)
		var placed := 0
		var h_max := 0.0
		var h_sum := 0.0
		while placed < np and low_w > 0.0:
			var nm := _pick(mix, _LOW_KINDS, rng)
			var reps := rng.randi_range(2, 3) if nm == "flowers" else 1
			var u0 := rng.randf_range(-1.0, 1.0) * half
			for q in reps:
				var hr: Array = BANANA_LINE_H if (nm == "banana" and is_line) else H_RANGE[nm]
				var hh := rng.randf_range(float(hr[0]), float(hr[1])) * hs
				# a banana's broad leaves may arch out over the planter's lip, the rest stay inside it
				var ww := minf(hh * float(WIDTH_OF[kind_of(nm)]), lat * 2.0 * (1.7 if nm == "banana" else 0.92))
				var room := maxf(lat - minf(ww, lat * 2.0 * 0.92) * 0.5, 0.0)
				var p := c + along * clampf(u0 + float(q) * ww * 0.8, -half, half) + side * rng.randf_range(-room, room)
				_acc(acc, nm, p, hh, ww, _lamp_at(lit_level, p, c))
				placed += 1
				h_max = maxf(h_max, hh)
				h_sum += hh
		if far and placed > 0:
			var fh := clampf(0.5 * (h_max + h_sum / float(placed)) * FAR_H_GAIN, FAR_H_MIN * hs, FAR_H_MAX * hs)
			masses.append([c, along, half * 2.0 + 0.6, fh, lat * 2.0 * 0.85, lit_level])
	# vine curtains along a line: panels side by side, then a gap
	if mix.has("vine") and is_line:
		var a: Vector3 = where["line"][0]
		var b: Vector3 = where["line"][1]
		var L := a.distance_to(b)
		var dir := (b - a) / maxf(L, 1e-6)
		var o: Vector3 = where.get("out", Vector3(0, 0, 1))
		var lip: float = float(where.get("lip", 0.0))
		var drop: float = float(where.get("drop", 4.0)) * hs
		if where.has("riser"):
			drop = minf(drop, 0.6 * float(where["riser"]))
		var pw: float = float(where.get("w", 1.2))
		var base := a + o * (pw * 0.5 + 0.04) + Vector3(0.0, lip, 0.0)
		var vw := float(mix["vine"]) / maxf(low_w + palm_w + float(mix["vine"]), 1e-6)
		var vgap := 1.0 / maxf(vw * 2.0, 0.25)
		var lv := smoothstep(0.2, 0.5, vw) * dl   # 0 calm .. 1 lush curtains
		var t := rng.randf_range(0.0, lerpf(gmax, 3.0, lv))
		while t < L - 1.0:
			var t0 := t
			var t_end := t
			var target := lerpf(rng.randf_range(2.6, 8.0), rng.randf_range(6.0, 14.0), lv)
			var np := rng.randi_range(3, 7)
			var q := 0
			var h_max := 0.0
			var l_sum := 0.0
			while true:
				var w := rng.randf_range(0.9, 1.5)
				if t + w * 0.5 > L:
					break
				if lv > 0.0:
					if q > 0 and t + w - t0 > target:
						break
				elif q >= np:
					break
				var p := base + dir * (t + w * 0.5)
				var ends := q == 0 or (lv <= 0.0 and q == np - 1)
				var hh := drop * rng.randf_range(lerpf(0.35, 0.55, lv), 1.0) * (lerpf(0.6, 0.8, lv) if ends else 1.0)
				var lit := 0.05 if rng.randf() > uplit * 0.5 else 0.45
				_acc(acc, "vine", p, hh, w, lit)
				h_max = maxf(h_max, hh)
				l_sum += lit
				t_end = t + w
				q += 1
				t += w * lerpf(0.85, 0.7, lv)
			if q == 0:
				break
			if far:
				curtains.append([base + dir * (t0 + t_end) * 0.5, t_end - t0, h_max * 0.92, l_sum / float(q)])
			t += lerpf(rng.randf_range(gmin, gmax) * vgap, rng.randf_range(2.0, 6.0), lv)
	# rows per kind
	res["spans"] = spans
	res["lamps"] = lamps
	var fogw: float = float(where.get("fog", 1.0))
	for nm in acc:
		var e: Dictionary = acc[nm]
		var o := {"seed": rng.randi(), "lit": e["l"], "lit_jitter": 0.06, "fog": fogw}
		var ws: PackedFloat32Array = e["w"]
		var any_w := false
		for wq in ws:
			if wq > 0.0:
				any_w = true
				break
		if any_w:
			var w2 := PackedFloat32Array()
			w2.resize(ws.size())
			var hs2: PackedFloat32Array = e["h"]
			var k := kind_of(nm)
			for i in ws.size():
				w2[i] = ws[i] if ws[i] > 0.0 else hs2[i] * float(WIDTH_OF[k])
			o["w"] = w2
		if nm == "vine":
			o["out"] = where.get("out", Vector3(0, 0, 1))
		res["rows"][nm] = rows(nm, e["p"], e["h"], o)
		res["n"] = int(res["n"]) + (e["p"] as PackedVector3Array).size()
	# the far kinds: one mass per clump, one ragged band per curtain
	if not masses.is_empty():
		var pp := PackedVector3Array()
		var hh := PackedFloat32Array()
		var ww := PackedFloat32Array()
		var dd := PackedFloat32Array()
		var yy := PackedFloat32Array()
		var ll := PackedFloat32Array()
		for m in masses:
			var sd: Vector3 = Vector3.UP.cross(m[1] as Vector3).normalized()
			pp.append(m[0])
			ww.append(float(m[2]))
			hh.append(float(m[3]))
			dd.append(float(m[4]))
			yy.append(atan2(sd.x, sd.z))
			ll.append(float(m[5]))
		res["rows"]["far_mass"] = rows("far_mass", pp, hh, {"seed": rng.randi(), "w": ww, "d": dd, "yaw": yy, "lit": ll,
			"lit_jitter": 0.04, "bright": 0.06, "hue": 0.3, "fog": fogw})
		res["far_n"] = int(res["far_n"]) + pp.size()
	if not curtains.is_empty():
		var pp := PackedVector3Array()
		var hh := PackedFloat32Array()
		var ww := PackedFloat32Array()
		var ll := PackedFloat32Array()
		for cu in curtains:
			pp.append(cu[0])
			ww.append(float(cu[1]))
			hh.append(float(cu[2]))
			ll.append(float(cu[3]))
		res["rows"]["far_vine"] = rows("far_vine", pp, hh, {"seed": rng.randi(), "w": ww, "out": where.get("out", Vector3(0, 0, 1)),
			"lit": ll, "lit_jitter": 0.04, "bright": 0.06, "hue": 0.3, "fog": fogw})
		res["far_n"] = int(res["far_n"]) + pp.size()
	return res


static func _pick(mix: Dictionary, among: Array, rng: RandomNumberGenerator) -> String:
	var tot := 0.0
	for nm in among:
		tot += float(mix.get(nm, 0.0))
	if tot <= 0.0:
		return among[0]
	var r := rng.randf() * tot
	for nm in among:
		r -= float(mix.get(nm, 0.0))
		if r <= 0.0:
			return nm
	return among[among.size() - 1]


static func _lamp_at(level: float, p: Vector3, c: Vector3) -> float:
	if level < 0.2:
		return level
	return level * clampf(1.15 - p.distance_to(c) / 4.0, 0.35, 1.0)


static func _acc(acc: Dictionary, nm: String, p: Vector3, h: float, w: float, lit: float) -> void:
	if not acc.has(nm):
		acc[nm] = {"p": PackedVector3Array(), "h": PackedFloat32Array(), "w": PackedFloat32Array(), "l": PackedFloat32Array()}
	var e: Dictionary = acc[nm]
	# packed arrays are values with copy on write: append to a local and store it back
	var pp: PackedVector3Array = e["p"]
	pp.append(p)
	e["p"] = pp
	var hh: PackedFloat32Array = e["h"]
	hh.append(h)
	e["h"] = hh
	var ww: PackedFloat32Array = e["w"]
	ww.append(w)
	e["w"] = ww
	var ll: PackedFloat32Array = e["l"]
	ll.append(lit)
	e["l"] = ll


## The far card (pure, worker-safe; kept for the callers written against it). It now WRITES
## NOTHING and returns 0 by default: the far read of a planted ledge is clump()'s own far kinds
## ("far_mass", "far_vine"), drawn only from FAR_BEGIN to FAR_END, while a band in a builder buffer
## is visible from 0 m and read as a dark mound behind the plants near a walker. opts "legacy":
## true still writes the old band through b.quad (for the lab): a flat dark-green band with a soft
## top along each span, both sides; spans [[a, b], ...] at soil height; n the face's outward
## normal; h (0.45 m), step (0.35 m), seed, col (an already toned Color; default FAR_GREEN toned
## with opts.tone), tone (1.0). Returns the vertex count.
static func far_card(b, spans: Array, n: Vector3, opts: Dictionary = {}) -> int:
	if not bool(opts.get("legacy", false)):
		return 0
	var hh: float = float(opts.get("h", 0.45))
	var stp: float = float(opts.get("step", 0.35))
	var rs := _rng(int(opts.get("seed", 1)) * 31 + 3)
	var col: Color = opts.get("col", tone_color(FAR_GREEN, float(opts.get("tone", 1.0))))
	var nn := Vector3(n.x, 0.0, n.z).normalized()
	var verts := 0
	for sp in spans:
		var a: Vector3 = sp[0]
		var c: Vector3 = sp[1]
		var L := a.distance_to(c)
		if L < 0.2:
			continue
		var segs := maxi(1, int(ceil(L / stp)))
		# a soft broken top: two slow waves of random phase, low at both ends (mounds, not teeth)
		var tops := PackedFloat32Array()
		tops.resize(segs + 1)
		var ph0 := rs.randf() * TAU
		var ph1 := rs.randf() * TAU
		for i in segs + 1:
			var d := L * float(i) / float(segs)
			var wave := 0.62 + 0.25 * sin(d * 1.7 + ph0) + 0.13 * sin(d * 4.3 + ph1)
			var ends := clampf(minf(d, L - d) / 0.6, 0.25, 1.0)
			tops[i] = hh * wave * ends
		for i in segs:
			var p0 := a.lerp(c, float(i) / float(segs))
			var p1 := a.lerp(c, float(i + 1) / float(segs))
			var q0 := p0 + Vector3(0.0, tops[i], 0.0)
			var q1 := p1 + Vector3(0.0, tops[i + 1], 0.0)
			b.quad(p0, p1, q1, q0, col, nn)
			b.quad(p0, p1, q1, q0, col, -nn)
			verts += 12
	return verts


## Far masses for planted spans (pure, worker-safe), for a kit that plants with rows() directly and
## not through clump() (clump() emits its far kinds by itself): one "far_mass" per span, drawn only
## from FAR_BEGIN to FAR_END, so ledges planted that way keep their far read past the low plants'
## 350 m. spans [[a, b], ...] at soil height (as clump() returns them). opts: h (the plants' height,
## 1.2 m; the mass is h x FAR_H_GAIN, clamped to FAR_H_MIN .. FAR_H_MAX), d (depth across the planter,
## 1.2 m), lit (lamp 0..1, 0.05), seed (1), fog (1.0). Returns rows; give them to nodes() as
## "far_mass" with any range.
static func far_rows(spans: Array, opts: Dictionary = {}) -> Dictionary:
	var pp := PackedVector3Array()
	var hh := PackedFloat32Array()
	var ww := PackedFloat32Array()
	var yy := PackedFloat32Array()
	var fh := clampf(float(opts.get("h", 1.2)) * FAR_H_GAIN, FAR_H_MIN, FAR_H_MAX)
	for sp in spans:
		var a: Vector3 = sp[0]
		var b: Vector3 = sp[1]
		var L := a.distance_to(b)
		if L < 0.3:
			continue
		var sd := Vector3.UP.cross((b - a) / L).normalized()
		pp.append((a + b) * 0.5)
		ww.append(L)
		hh.append(fh)
		yy.append(atan2(sd.x, sd.z))
	return rows("far_mass", pp, hh, {"seed": int(opts.get("seed", 1)), "w": ww, "d": float(opts.get("d", 1.2)), "yaw": yy,
		"lit": float(opts.get("lit", 0.05)), "lit_jitter": 0.04, "bright": 0.06, "hue": 0.3, "fog": float(opts.get("fog", 1.0))})


# =============================================================================================
# Nodes (main thread)
# =============================================================================================

## Main thread: MultiMeshInstance3D nodes under parent for rows of one kind; returns them.
## opts: range (0 = always; else the distance in m where these plants end, as the detail passes use:
## 350 near, 900 mid; "range_end" is read the same way when "range" is not given); all_variants
## (false: one node drawing variant `variant` (0) for every row, the mid-range rule; true: one node
## per variant used, for near passes); name (node name prefix, default "detail_flora_<kind>"); tone
## (default the tone of the last warm(), else 1.0); falloff, fog_att (halos only); fine (true: fern,
## shrub, flowers and vine also get their fine shapes nearer than FINE_END; false: plain only).
## Never named "surfaces", so no collider or camera blocker is made from them.
## How the distances work: every plant is switched by its OWN distance in the shader (a gate per
## material), and each node's visibility range is set wide enough (the range plus the node's own
## radius) that it only culls whole nodes. So:
##   - plain shapes: drawn from FINE_END (fine kinds; else 0) to `range`;
##   - fine shapes (fine kinds, when range is 0 or beyond FINE_END): drawn nearer than FINE_END, in
##     extra nodes named <prefix>_fine..., split into 40 m cells when the rows are spread wide;
##   - the far kinds (far_mass, far_vine): drawn from FAR_BEGIN to FAR_END WHATEVER range is handed,
##     every variant, nodes named <prefix>_<variant>.
## A node that has a visibility end gets it here, so a caller that sets a range only on nodes
## without one (the detail actor) leaves these alone.
static func nodes(parent: Node3D, kind, r: Dictionary, opts: Dictionary = {}) -> Array:
	var made: Array = []
	var k := kind_of(kind)
	var n := int(r.get("n", 0))
	if k < 0 or n == 0 or parent == null:
		return made
	var tone: float = float(opts.get("tone", _warm_tone if _warm_tone > 0.0 else 1.0))
	if not is_equal_approx(tone, _warm_tone):
		warm(tone)
	var rng_end: float = float(opts.get("range", opts.get("range_end", 0.0)))
	var prefix: String = String(opts.get("name", "detail_flora_" + KIND_NAMES[k]))
	var x: PackedFloat32Array = r["x"]
	var vv: PackedByteArray = r["v"]
	var tris := 0
	if k == HALO:
		var hm := mesh(k, 0)
		var mat_h := halo_material(float(opts.get("falloff", 2.2)), float(opts.get("fog_att", 0.6)))
		made.append(_mm(parent, prefix, hm, mat_h, x, n, rng_end))
		_count(n, made.size(), n * 2)
		return made
	if k == FAR_MASS or k == FAR_VINE:
		var mat_f := gated_material(k, tone, FAR_BEGIN, FAR_END)
		for v in int(VARIANTS[k]):
			var sub := _subset(x, vv, n, v, Vector2i.ZERO, 0.0)
			var cnt := sub.size() / 16
			if cnt == 0:
				continue
			var m := mesh(k, v)
			var rad := _radius(sub, cnt)
			var mi := _mm(parent, "%s_%d" % [prefix, v], m, mat_f, sub, cnt, 0.0)
			_ranges(mi, FAR_BEGIN, FAR_END, rad)
			made.append(mi)
			tris += cnt * (m.surface_get_array_len(0) / 3)
		_count(n, made.size(), tris)
		return made
	var fine: bool = FINE_VARIANTS.has(k) and bool(opts.get("fine", true)) and (rng_end <= 0.0 or rng_end > FINE_END)
	var mat := gated_material(k, tone, FINE_END if fine else 0.0, rng_end)
	if not bool(opts.get("all_variants", false)) or int(VARIANTS[k]) == 1:
		var m := mesh(k, clampi(int(opts.get("variant", 0)), 0, int(VARIANTS[k]) - 1))
		var mi := _mm(parent, prefix, m, mat, x, n, 0.0)
		_ranges(mi, 0.0, rng_end, _radius(x, n))
		made.append(mi)
		tris = n * (m.surface_get_array_len(0) / 3)
	else:
		for v in int(VARIANTS[k]):
			var sub := _subset(x, vv, n, v, Vector2i.ZERO, 0.0)
			var cnt := sub.size() / 16
			if cnt == 0:
				continue
			var m := mesh(k, v)
			var mi := _mm(parent, "%s_%d" % [prefix, v], m, mat, sub, cnt, 0.0)
			_ranges(mi, 0.0, rng_end, _radius(sub, cnt))
			made.append(mi)
			tris += cnt * (m.surface_get_array_len(0) / 3)
	var fine_n := 0
	var fine_tris := 0
	if fine:
		var mat_n := gated_material(k, tone, 0.0, FINE_END)
		var nfv: int = int(FINE_VARIANTS[k])
		# cells of FINE_CELL m when the rows are spread wider than that, so a node's centre is never
		# far from its plants (a node is culled by the distance to its centre)
		var cells := {}   # [cell, fine variant] -> PackedInt32Array of instance indices
		var wide := _radius(x, n) > FINE_CELL
		for i in n:
			var key := Vector2i(int(floor(x[i * 16 + 3] / FINE_CELL)), int(floor(x[i * 16 + 11] / FINE_CELL))) if wide else Vector2i.ZERO
			var ck := Vector3i(key.x, key.y, int(vv[i]) % nfv)
			if not cells.has(ck):
				cells[ck] = PackedInt32Array()
			var arr: PackedInt32Array = cells[ck]
			arr.append(i)
			cells[ck] = arr
		for ck in cells:
			var idx: PackedInt32Array = cells[ck]
			var cnt := idx.size()
			var sub := PackedFloat32Array()
			sub.resize(cnt * 16)
			var j := 0
			for i in idx:
				var s0 := i * 16
				for q in 16:
					sub[j + q] = x[s0 + q]
				j += 16
			var m := fine_mesh(k, ck.z)
			var mi := _mm(parent, "%s_fine_%d_%d_%d" % [prefix, ck.z, ck.x, ck.y], m, mat_n, sub, cnt, 0.0)
			_ranges(mi, 0.0, FINE_END, _radius(sub, cnt))
			made.append(mi)
			fine_n += cnt
			fine_tris += cnt * (m.surface_get_array_len(0) / 3)
	_count(n, made.size(), tris, fine_n, fine_tris)
	return made


const FINE_CELL := 50.0


## The rows of variant v (of nvar variants: an instance's variant is v % nvar) in cell `key` of size
## `cell` m (0 = every cell) as a new 16-floats-per-instance buffer.
static func _subset(x: PackedFloat32Array, vv: PackedByteArray, n: int, v: int, key: Vector2i, cell: float, nvar: int = 0) -> PackedFloat32Array:
	var idx := PackedInt32Array()
	for i in n:
		var vi: int = vv[i] % nvar if nvar > 0 else vv[i]
		if vi != v:
			continue
		if cell > 0.0 and (int(floor(x[i * 16 + 3] / cell)) != key.x or int(floor(x[i * 16 + 11] / cell)) != key.y):
			continue
		idx.append(i)
	var sub := PackedFloat32Array()
	sub.resize(idx.size() * 16)
	var j := 0
	for i in idx:
		var s := i * 16
		for q in 16:
			sub[j + q] = x[s + q]
		j += 16
	return sub


## The radius of a node's box measured from its centre: half the diagonal of the instances' roots
## plus the largest instance size (its basis columns), in metres.
static func _radius(x: PackedFloat32Array, n: int) -> float:
	if n == 0:
		return 0.0
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var big := 0.0
	for i in n:
		var s := i * 16
		var p := Vector3(x[s + 3], x[s + 7], x[s + 11])
		lo = lo.min(p)
		hi = hi.max(p)
		var e := maxf(maxf(absf(x[s]) + absf(x[s + 4]) + absf(x[s + 8]), absf(x[s + 1]) + absf(x[s + 5]) + absf(x[s + 9])), absf(x[s + 2]) + absf(x[s + 6]) + absf(x[s + 10]))
		big = maxf(big, e)
	return (hi - lo).length() * 0.5 + big


## A node's visibility range for plants gated per instance from lo to hi (m; hi 0 = no end): wide
## enough by the node's radius that the shader's gate decides, with a 5 % hysteresis margin that
## never cuts inside the gate. No fade.
static func _ranges(mi: GeometryInstance3D, lo: float, hi: float, rad: float) -> void:
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if hi > 0.0:
		var e := (hi + soft_of(hi) + rad + 2.0) * 1.06
		mi.visibility_range_end = e
		mi.visibility_range_end_margin = e * 0.05
	if lo > 0.0:
		var bgn := maxf((lo - soft_of(lo) - rad - 2.0) / 1.06, 0.0)
		if bgn > 0.0:
			mi.visibility_range_begin = bgn
			mi.visibility_range_begin_margin = bgn * 0.05


static func _mm(parent: Node3D, nm: String, m: Mesh, mat: Material, buf: PackedFloat32Array, n: int, rng_end: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = n
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if rng_end > 0.0:
		mi.visibility_range_end = rng_end
		mi.visibility_range_end_margin = rng_end * 0.05
	parent.add_child(mi)
	return mi


# =============================================================================================
# The lab's scatter() and halos() (gardens/lab/regions/plants.gd), kept as they were
# =============================================================================================

## One MultiMeshInstance3D from per-instance rows (16 floats each: 3x4 transform + custom).
static func _node(b, nm: String, m: Mesh, mat: Material, rows_: PackedFloat32Array, n: int, origin: Vector3, rng_end: float, rng_begin: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = n
	mm.buffer = rows_
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = origin
	if rng_end > 0.0:
		mi.visibility_range_end = rng_end
		mi.visibility_range_end_margin = rng_end * 0.05
	if rng_begin > 0.0:
		mi.visibility_range_begin = rng_begin
		mi.visibility_range_begin_margin = rng_begin * 0.05
	b.root.add_child(mi)
	return mi


## Split per-instance rows (origin in world) into nodes: one per (variant, chunk).
static func _bucket(rows_: PackedFloat32Array, keys: Array, ys: PackedFloat32Array, chunk: float) -> Array:
	var groups := {}
	for i in keys.size():
		var k: Vector3i = keys[i]
		if not groups.has(k):
			groups[k] = []
		(groups[k] as Array).append(i)
	var out: Array = []
	for k in groups:
		var idx: Array = groups[k]
		var org := Vector3.ZERO
		if chunk > 0.0:
			var i0: int = idx[0]
			org = Vector3((float(k.y) + 0.5) * chunk, ys[i0], (float(k.z) + 0.5) * chunk)
		var cnt := idx.size()
		var r := PackedFloat32Array()
		r.resize(cnt * 16)
		var j := 0
		for i in idx:
			var s: int = i * 16
			for q in 16:
				r[j + q] = rows_[s + q]
			r[j + 3] -= org.x
			r[j + 7] -= org.y
			r[j + 11] -= org.z
			j += 16
		out.append([k.x, org, r, cnt])
	return out


## Lab: scatter many plants of one kind under b.root (one node per kind and variant, or per chunk).
## opts as rows() plus chunk, range, far_range (PALM_TALL only), variants, name, tone, d (hedge).
static func scatter(b, kind: int, pos: PackedVector3Array, h: PackedFloat32Array, opts: Dictionary = {}) -> Array:
	var made: Array = []
	var n := pos.size()
	if n == 0:
		return made
	var rs := _rng(int(opts.get("seed", 1)) * 7 + kind)
	var nvar: int = int(opts.get("variants", VARIANTS[kind]))
	var chunk: float = float(opts.get("chunk", 0.0))
	var rng_end: float = float(opts.get("range", 0.0))
	var far_end: float = float(opts.get("far_range", 0.0))
	var tone := tone_of(opts)
	var mat := material(kind, tone)
	var yaw = opts.get("yaw", null)
	var wv = opts.get("w", null)
	var dd: float = float(opts.get("d", 0.8))
	var lit = opts.get("lit", 0.6)
	var lit_j: float = float(opts.get("lit_jitter", 0.25))
	var br_j: float = float(opts.get("bright", 0.12))
	var hue_j: float = float(opts.get("hue", 0.6))
	var fogw: float = float(opts.get("fog", 1.0))
	var sink: float = float(opts.get("sink", 0.15 if kind != VINE else -0.05))
	var prefix: String = String(opts.get("name", "flora_" + KIND_NAMES[kind]))
	var plant := kind != VINE and kind != HEDGE
	var rows_ := PackedFloat32Array()
	rows_.resize(n * 16)
	var ys := PackedFloat32Array()
	ys.resize(n)
	var keys: Array = []
	keys.resize(n)
	for i in n:
		var hh: float = h[i] if i < h.size() else 1.0
		var ww := _arr_at(wv, i, hh * float(WIDTH_OF[kind]) if plant else 1.5)
		var rnd_yaw := rs.randf() * TAU
		var a: float
		if yaw == null:
			a = rnd_yaw if kind != VINE else 0.0
		else:
			var ys_n: int = yaw.size() if (yaw is PackedFloat32Array or yaw is Array) else 1
			a = _arr_at(yaw, mini(i, ys_n - 1), rnd_yaw)
		var sx := ww * rs.randf_range(0.9, 1.1) if plant else ww
		var sz := ww * rs.randf_range(0.9, 1.1) if plant else (dd if kind == HEDGE else 1.0)
		var bas := Basis(Vector3.UP, a) * Basis.from_scale(Vector3(sx, hh, sz))
		var p := pos[i] - Vector3(0.0, sink, 0.0)
		var v := rs.randi() % nvar
		keys[i] = Vector3i(v, int(floor(p.x / chunk)), int(floor(p.z / chunk))) if chunk > 0.0 else Vector3i(v, 0, 0)
		ys[i] = p.y
		var lamp := clampf(_arr_at(lit, i, 0.6) + rs.randf_range(-lit_j, lit_j), 0.0, 1.0)
		var s := i * 16
		rows_[s] = bas.x.x
		rows_[s + 1] = bas.y.x
		rows_[s + 2] = bas.z.x
		rows_[s + 3] = p.x
		rows_[s + 4] = bas.x.y
		rows_[s + 5] = bas.y.y
		rows_[s + 6] = bas.z.y
		rows_[s + 7] = p.y
		rows_[s + 8] = bas.x.z
		rows_[s + 9] = bas.y.z
		rows_[s + 10] = bas.z.z
		rows_[s + 11] = p.z
		rows_[s + 12] = lamp
		rows_[s + 13] = 1.0 + rs.randf_range(-br_j, br_j)
		rows_[s + 14] = rs.randf_range(-hue_j, hue_j)
		rows_[s + 15] = fogw
	var tris := 0
	var idx := 0
	for g in _bucket(rows_, keys, ys, chunk):
		var m := mesh(kind, int(g[0]))
		made.append(_node(b, "%s_%d" % [prefix, idx], m, mat, g[2], int(g[3]), g[1], rng_end, 0.0))
		tris += int(g[3]) * (m.surface_get_array_len(0) / 3)
		if kind == PALM_TALL and far_end > rng_end and rng_end > 0.0:
			var fm := mesh(PALM_FAR, 0)
			made.append(_node(b, "%s_far_%d" % [prefix, idx], fm, material(PALM_FAR, tone), g[2], int(g[3]), g[1], far_end, rng_end))
		idx += 1
	_count(n, made.size(), tris)
	return made


## Lab: many small lantern halos (one camera-facing quad each) under b.root.
static func halos(b, pos: PackedVector3Array, radius, col: Color, inten: float, opts: Dictionary = {}) -> Array:
	var made: Array = []
	var n := pos.size()
	if n == 0:
		return made
	var r := halo_rows(pos, radius, col, inten, opts)
	var chunk: float = float(opts.get("chunk", 0.0))
	var rng_end: float = float(opts.get("range", 0.0))
	var mat := halo_material(float(opts.get("falloff", 2.2)), float(opts.get("fog_att", 0.6)))
	var prefix: String = String(opts.get("name", "flora_halos"))
	var x: PackedFloat32Array = r["x"]
	var ys := PackedFloat32Array()
	ys.resize(n)
	var keys: Array = []
	keys.resize(n)
	for i in n:
		var p := Vector3(x[i * 16 + 3], x[i * 16 + 7], x[i * 16 + 11])
		keys[i] = Vector3i(0, int(floor(p.x / chunk)), int(floor(p.z / chunk))) if chunk > 0.0 else Vector3i.ZERO
		ys[i] = p.y
	var idx := 0
	for g in _bucket(x, keys, ys, chunk):
		made.append(_node(b, "%s_%d" % [prefix, idx], _halo_mesh(), mat, g[2], int(g[3]), g[1], rng_end, 0.0))
		idx += 1
	_count(n, made.size(), n * 2)
	return made
