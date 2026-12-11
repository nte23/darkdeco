extends RefCounted
## Part "shell" of scene "gardens": THE GARDENS as plain closed solids in plain colours, built at
## the start straight from the exported plan (read only through gardens/plan.gd). DESIGN.md
## section 2.2. No detail, plants, light or people: those are the detail actor's (section 3), which
## never redraws what is here.
##
## What it draws, in the order of DESIGN.md 2.2:
##   1  the plinth: a battered block from plinth.foot (y0) to plinth.top (y1), bottom skipped
##   2  every cell: its top and every side not named in `skip` (the bottom never)
##   3  the exposed cut walls, with their own normals
##   4  the soffits of the derived table (game.soffits), facing down
##   5  the corner flight blocks: the stair band (flights and landings, BAND_DROP under the stair
##      line), the sloped planter top, its outer wall, head and foot; the side walls are barriers.
##      A screened block (corner 20, in its trench) is the band only: its screen wall is cells
##   6  halls A, B, C: fins and shoulders come with the solids (item 9); here the warm front above
##      the springing line and the warm vault (HALL_FRONT_K of their first brightness, DESIGN 20);
##      the low bays under the springing stay open (clear glass, decision 6). Inside, each vault
##      gets a painted sky (its own mesh "hall_sky", facing in) that closes the hall to the eye
##   7  with Plan.railway() only: the viaduct deck with its parapets, piers and frames, its arches
##      (segmental, round, girder) with solid spandrels, the platforms outside the glass, buffers,
##      train and portal. The halt floor HALT (the palm galleries) is built in both states when the
##      data names galleries_off (DESIGN 15.4), as are the gallery columns (solids)
##   8  the crown: the battered guild hall and its frontispiece (solids, rect to rect_top), podium
##      and bar, the broad guild steps (stair pieces, filled down to the forecourt), the lookout,
##      the lit door, the bronze shell inside a closed round rim, the clock, and the sign THE
##      GARDENS through press/letters.gd. The summit garden's basins and beds are low boxes, its
##      pergolas and pavilion a roof on four posts
##   9  the solids (towers, fins, shoulders, guild hall, footbridge piers ...), bridges with their
##      arches (FOOTBRIDGE_L4 in both states when the data says railway false), berths, tower
##      galleries, and the lift slots as dark quads. A solid that a barrier box draws (its "solid"
##      field, the trench parapets) is not drawn a second time
##   10 the barrier boxes of game.barriers: planters (soil tops in MOSS, DESIGN 17.3), parapets,
##      flight walls, the model's own parapets and rails; "when" honoured, "until" ignored
##   11 the stair halls of every band and the palm wells, from the generic piece tables
##      (band_pieces, well_pieces; court_bridges, lintels): a flight is a closed sloped slab under
##      its stair line, a landing a slab, a spine and a lintel a box; each flight gets a run of
##      plain steps on its line in a separate mesh "stair_steps" (no collider; no distance range:
##      Godot measures that from the node, not the mesh); the frames of the band head doors and the well exit doors. Pieces of kind
##      parapet and the rail pieces are barriers (item 10) and are never built here
## Everything except the hall skies and the steps goes into meshes named "surfaces" (the speeder
## collider and the play camera's walls). b.light is 0: the plain colours are what is seen.
##
## WHEN (decision 4 of the integration round): at the start the outside of the mountain and, of
## every stair hall, what shows through its slot from outside: the landings flush with a ledge or
## street that lie wholly out on that level's tread (r >= levels.foot of that level), the
## lintels, the court bridges, the head door frames, and the stair barriers standing on such a
## floor. Everything else of the stair halls (flights, inner landings, spines, steps, the wells and
## their rails) is built after the start in slices of at most SLICE_MS per frame, nearest to the
## camera first (groups of GROUP_CELL cubes), as meshes under the node "stair_halls"; one line
## "[gardens] shell: stair halls complete, N pieces in M frames" says when all are in.
## --gardens-shell=sync builds everything before the first frame (the default of a still render,
## a run with --shot= or --gardens-shots=), =slices forces the slices, =start builds only the
## start part (the far-viewer proof). --gardens-shell-steps=0 leaves the steps out.
##
## Speed: the plain faces go into a Soup (packed arrays in the builder's vertex contract) and are
## appended to b.surf once. The large tables (cells, exposed, barriers, stair pieces) are read as
## rows (Plan.rows: float32 columns), never as Dictionaries. One line "[gardens] shell: ..." gives
## the vertex count and the time by part.
##
## Tone (DESIGN.md 15.1): every colour constant is toned ONCE with Plan.toned(c, Plan.tone()) into
## the palette members before anything is built, never per vertex. While the open world's entry
## lacks "tone": 1.0, building.gd tones b.surf itself: then b.surf's colours are not toned here,
## but the meshes of this region that building.gd does not touch (hall skies, steps, the stair
## halls built later) are.
##
## Every number comes from the data through Plan, or from a named constant below. A table that is
## missing builds nothing for its part; a table that is new is ignored. The derived tables under
## "game" are used only when game.about.for_export matches the file's about.export_time.
##
## Axes: the model's (x east, z SOUTH, y height, origin at the plinth centre); a plan rect is
## [x0, x1, z0, z1]. The region's root stands at Plan.site_offset() (DESIGN.md rule 0).

const Plan = preload("res://gardens/plan.gd")
const Letters = preload("res://press/letters.gd")
const GeoBuffer = preload("res://scripts/geo_buffer.gd")

# ------------------------------------------------------------------------------------------
# plain colours (DESIGN.md 2.2; the reference's warm grey, gardens/concepts/README.md section 5)

## risers per face, [at the plinth top, at the summit]: #2c3337 in shade, #454546 .. #5b5754 lit.
## The light comes from the west (the concept painter's lit side is the one turned to the left of
## the city's view), so W is the lit face, the city face S warms toward the lit grey higher up.
const TONE := {
	"S": [Color("#2c3337"), Color("#53504f")],
	"W": [Color("#454546"), Color("#5b5754")],
	"N": [Color("#2c3337"), Color("#3e3f40")],
	"E": [Color("#2c3337"), Color("#454546")],
}
const LEDGE_TOP := Color("#10191e")     ## garden ledge treads and other faces looking up (Plan.DEEP)
const STREET_TOP := Color("#2b2c2b")    ## street floors, the ring, bridge decks, stair landings (DESIGN C_FLOOR, 17.4)
const SOFFIT := Color("#10191e")        ## faces looking down
const HALL_WASH := Color("#5a5049")     ## walls inside a hall, under its arch (Plan.CONC_WASH_DIM)
const STAIR := Color("#53504f")         ## flight tops and treads (the corner flights' band)
const BARRIER_SIDE := Color("#4a4847")  ## planter walls, parapets, flight side walls
const BARRIER_TOP := Color("#3a3b3a")   ## parapet and flight wall copings, spine and lintel tops
const MOSS := Color("#16221a")          ## planter soil tops: a dark moss green beside flora.gd's darkest leaves G_DARK #141f19 and G_LOW #213020 (DESIGN 17.3)
const SLAB := Color("#2e3638")          ## bridge, berth and gallery slab sides (the concept's fascia)
const GABLE := [Color("#9a6a40"), Color("#d89654")]   ## hall front above the springing [springing, crest]
const VAULT := [Color("#8a5a36"), Color("#d6965a")]   ## the glass vault [springing, crest]
const HALL_FRONT_K := 0.7               ## GABLE and VAULT at this share of their brightness: the undressed front (DESIGN 20)
const SKY := [Color("#4f5c64"), Color("#5c3735")]     ## painted inner sky [horizon, streaks] (SKILL.md)
const SLOT := Color("#141b20")          ## lift slots
const DOOR := Color("#e59949")          ## the guild hall's lit door (Plan.WARM)
const BRONZE := [Color("#a07a44"), Color("#8a6a3c")]  ## the fan's ribs, alternating
const BRONZE_RIM := Color("#5e472b")    ## the fan's rim and underside
const CLOCK := Color("#efd39a")
const SIGN := Color("#fcd16f")          ## the sign's letters (Plan.HOT_CORE)
const SIGN_SIDE := Color("#825c37")     ## their sides (Plan.WARM_DIM)
const SIGN_FRAME := Color("#151a1e")    ## the bar under each sign line, and the letters' backs
const TRAIN := Color("#1f272d")
const TRANSOM := Color("#2a221c")       ## the bar along a hall front's springing line (the concept's rib)

# ------------------------------------------------------------------------------------------
# sizes the data does not carry

const BAND_DROP := 0.06      ## the corner flight band lies this far under the stair line (detail steps sit on it)
const GLASS_OUT := 0.03      ## hall front glass this far in front of z_front, clear of the shoulders' fronts
const SKY_IN := 0.2          ## the painted sky this far inside the vault and the front glass
const SOLID_INSET := 0.02    ## solids on the mountain drawn this much smaller and lower: fins and
                             ## shoulders share planes with cut walls and treads, the mass must win
const SLOT_OUT := 0.08       ## lift slots this far out of their wall (the concept's offset)
const DOOR_OUT := 0.05       ## the lit door this far out of the guild hall's front
const SINK := 0.05           ## closed pieces set on a wall reach this far into it
const FAN_LIP := 0.3         ## the fan's hub stands this far out of the wall (the concept's offset)
const FAN_SUB := 4           ## arc pieces per fan rib, so the rim is round (no spiky outline)
const LETTER_D := 0.4        ## depth of the sign's letters
const FRAME_D := 0.3         ## depth of the sign's frame bars
const ARC_SEGS := 32         ## arch segments when massing.hall_vault does not say
const TRANSOM_H := 0.8       ## height of the springing bar when massing.hall_front does not say
const FALLBACK_RAISE := 1.2  ## planter raise when neither massing nor surface_rules say
const PAST_FALLBACK := 0.5   ## the vault runs this far past z_vault beyond the batter, when
                             ## massing.hall_vault.past_z_vault does not say
const FAN_RIBS := 9          ## the fan's ribs when massing.crown.shell_ribs does not say
const CLOCK_SEGS := 16       ## the clock's segments when massing.crown.clock_segments does not say
const CLOCK_SEGS_MIN := 6
const ARC_SEGS_MIN := 4
const RAMP := Color(0, 0, 0, 0)   ## _box: a side colour of alpha 0 means "the face's tone ramp"
const EPS := 0.001
const STREET_TOL := 0.5      ## a tread reaching this close to a street's outer edge is that street
const SLAB_FALLBACK := 0.45  ## a flight's slab when neither the piece nor constants.slab say
const MOUTH_Y := 0.6         ## a stair floor this close to a level's height is flush with that ledge or street
const MOUTH_SINK := 0.5      ## barrier boxes stand this far under their floor (plan_game's OVERLAP)
const MOUTH_TOL := 0.05      ## a piece lies out on a level's tread when its inner edge is this close to the riser foot
const SLICE_MS := 4.0        ## the stair halls after the start: at most this much work per frame
const SLICE_BUILD_MS := 2.5  ## of each slice, the building part; the rest is kept for a flush
const SLAB_CHUNK := 16000    ## a later "surfaces" mesh is flushed at this many vertices
const STEP_CHUNK := 32000    ## a later "stair_steps" mesh is flushed at this many vertices
const FAST_FRAMES := 8       ## the first slices flush at every frame end (the nearest halls show at once)
const GROUP_CELL := 32.0     ## later work is grouped in cubes of this size, nearest cube first
const FRAME_W := 0.8         ## door frames: jamb and head width
const FRAME_OUT := 0.3       ## door frames stand this far out of their wall
const DECK_PARAPET_W := 0.4  ## the viaduct deck's parapet walls
const POST_W := 0.5          ## pergola and pavilion posts
const ROOF_D := 0.4          ## pergola and pavilion roofs
const ARCH_SUB := 16         ## pieces of a bridge or viaduct arch's curve
const STAIR_SRC := ["band_pieces", "well_pieces", "rail_pieces"]   ## barriers of a stair hall (src)
const CLOSED_SRC := ["band_parapets"]   ## with STAIR_SRC: barrier boxes drawn with a bottom (they can overhang a slot)
const T_BAND := 0            ## later work items: table << 24 | row
const T_WELL := 1
const T_BAR := 2

## outward direction of each side letter of a cell's `skip` ("n" is -z, "s" is +z)
const OUT := {"n": Vector3(0, 0, -1), "s": Vector3(0, 0, 1), "w": Vector3(-1, 0, 0), "e": Vector3(1, 0, 0)}
## the two rect_pts corners of each side ((x0, z0), (x1, z0), (x1, z1), (x0, z1))
const SIDES := {"n": [0, 1], "e": [1, 2], "s": [2, 3], "w": [3, 0]}
## the bit of each side in the cells' skip_mask (plan_pack.py / Plan.DERIVED: b1 n2 s4 e8 w16)
const SIDE_BIT := {"n": 2, "e": 8, "s": 4, "w": 16}


## Flat triangle soup in the builder's vertex contract (scripts/geo_buffer.gd), filled without the
## builder's per-vertex shade calls. Colours carry alpha 1 (= fog weight b.fog 1.0); UV2 (lamp
## receptivity) stays 0, as b.light 0 would write.
class Soup:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func size() -> int:
		return v.size()

	func clear() -> void:
		v = PackedVector3Array()
		n = PackedVector3Array()
		c = PackedColorArray()

	## Quad p0-p1-p2-p3 (in order round its edge) facing nn, one colour per corner, wound clockwise
	## seen from the normal's side (as scripts/builder.gd _tri does).
	func q4(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
		if (p1 - p0).cross(p2 - p0).dot(nn) > 0.0:
			v.append(p0); v.append(p2); v.append(p1); v.append(p0); v.append(p3); v.append(p2)
			c.append(c0); c.append(c2); c.append(c1); c.append(c0); c.append(c3); c.append(c2)
		else:
			v.append(p0); v.append(p1); v.append(p2); v.append(p0); v.append(p2); v.append(p3)
			c.append(c0); c.append(c1); c.append(c2); c.append(c0); c.append(c2); c.append(c3)
		n.append(nn); n.append(nn); n.append(nn); n.append(nn); n.append(nn); n.append(nn)

	func q(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3, col: Color) -> void:
		q4(p0, p1, p2, p3, nn, col, col, col, col)

	func t(p0: Vector3, p1: Vector3, p2: Vector3, nn: Vector3, col: Color) -> void:
		if (p1 - p0).cross(p2 - p0).dot(nn) > 0.0:
			v.append(p0); v.append(p2); v.append(p1)
		else:
			v.append(p0); v.append(p1); v.append(p2)
		c.append(col); c.append(col); c.append(col)
		n.append(nn); n.append(nn); n.append(nn)

	## Append everything to a GeoBuffer in one go (the builder's buffers keep their arrays aligned).
	func into(g) -> void:
		var k := v.size()
		if k == 0:
			return
		g.verts.append_array(v)
		g.normals.append_array(n)
		g.colors.append_array(c)
		var uv := PackedVector2Array()
		uv.resize(k)
		uv.fill(Vector2.ZERO)
		g.uvs.append_array(uv)
		g.uv2s.append_array(uv)
		var cz := PackedFloat32Array()
		cz.resize(k * 4)
		cz.fill(0.0)
		g.c0.append_array(cz)
		g.c1.append_array(cz)

	## A lean mesh of this soup (vertex, normal, colour, UV2: the detail kits' lean format), or null.
	func lean() -> ArrayMesh:
		var k := v.size()
		if k == 0:
			return null
		var uv := PackedVector2Array()
		uv.resize(k)
		uv.fill(Vector2.ZERO)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_TEX_UV2] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return m


## The node that builds the stair halls after the start, one slice per frame (decision 4). It
## holds the region, which holds everything a slice needs; freed with the region's root.
class Slicer extends Node:
	var shell = null

	func _process(_dt: float) -> void:
		if shell == null or shell._slice_frame():
			set_process(false)
			shell = null


var b
var s: Soup                  ## everything of the mesh "surfaces" built at the start
var sky: Soup                ## the halls' painted inner skies (the mesh "hall_sky")
var st: Soup                 ## the steps built at the start (the mesh "stair_steps")
var massing: Dictionary = {}
var face_dir: Array = []     ## Plan.out_n of the faces 0..3 (S, W, N, E)
var tone_lo: Array = []
var tone_hi: Array = []
var y_lo := 0.0              ## the riser ramp runs from the plinth top ...
var y_hi := 1.0              ## ... to the summit
var plinth_top: Array = []   ## plan rect; solids inside it are on the mountain (SOLID_INSET)
var halls_in: Array = []     ## [front_rect, y0, crest, xc, R, spring] of every hall: walls inside get hall_wash
var hall_y := Vector2(INF, -INF)   ## the halls' height range (a quick reject for _in_hall)
var street_face: Array = []  ## per level m: the face (0..3) on which m is a street, else -1
var street_edge: Array = []  ## per level m: that street's outer edge (Plan.edge), else NAN
var r_axis: Array = []       ## per face: Vector2 with r = r_axis . (x, z)
var lv_y := PackedFloat32Array()   ## the level heights lv[m]
var foot_r: Array = []       ## per face: PackedFloat32Array of levels.foot (the riser foot on tread m)
var side_face := {}          ## cell side letter -> the face its outward normal turns to
var counts := {}
var times := {}
var _mark := 0
var _tmark := 0
var game_state := "missing"
var rail_on := false         ## Plan.railway(), read once
var mode := "sync"           ## "sync", "slices" or "start" (see the header)
var steps_on := true
var slab_default := SLAB_FALLBACK
var skip_solids := {}        ## solids ids a barrier box draws (field "solid")
var bc := {}                 ## the barrier rows and their columns (_bar_setup)
var pcs: Array = [{}, {}]    ## the band and well piece rows and their columns (_piece_cols)
var n_start_pieces := 0
var n_late_pieces := 0

## later work (the stair halls after the start): groups of items by GROUP_CELL cube
var g_index := {}            ## Vector3i cube -> group
var g_centre := PackedVector3Array()
var g_items: Array = []      ## per group: Array of int items (table << 24 | row)
var g_done := PackedByteArray()
var late_s: Soup             ## the slab soup being filled after the start
var late_st: Soup            ## the steps soup being filled after the start
var late_node: Node3D
var late_cur := -1           ## the group in work, and its next item
var late_pos := 0
var late_left := 0           ## groups not yet done
var late_frames := 0
var late_max_ms := 0.0
var late_flush_max := 0.0
var late_meshes := 0
var late_verts := 0
var late_step_verts := 0
var late_total_ms := 0.0
var late_mat: Material = null
var twin_mat: Material = null     ## the inside check's magenta (--inside-check), else null

## the palette: the colour constants above, toned once (_palette)
var k_tone := 1.0             ## the factor of the colours in b.surf (1.0 when the host tones b.surf)
var k_sky := 1.0              ## the factor of every mesh building.gd does not tone (always Plan.tone())
var ledge_top: Color
var street_top: Color
var soffit: Color
var hall_wash: Color
var stair: Color
var barrier_side: Color
var barrier_top: Color
var moss: Color
var slab: Color
var gable: Array
var vault: Array
var sky_cols: Array
var slot: Color
var door: Color
var bronze: Array
var bronze_rim: Color
var clock: Color
var sign_lit: Color
var sign_side: Color
var sign_frame: Color
var train: Color
var transom: Color


## Parse the plan when the region is made: scripts/world.gd makes a region before it starts the
## region's clock, so the stand-alone "[world] built region shell" line no longer holds the parse,
## which has its own row (the "[gardens] plan ... loaded" line). In the open world building.gd
## times new() and build() together, so there the parse stays in the first region's time.
func _init() -> void:
	Plan.ok()


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0             # the open world fogs it like every building; the stand-alone scene has no fog
	b.light = 0.0            # no engine light: the plain colours are what is seen
	if not Plan.ok():
		return
	b.root.position = Plan.site_offset()
	var t0 := Time.get_ticks_usec()
	_tmark = t0
	s = Soup.new()
	sky = Soup.new()
	st = Soup.new()
	_setup()
	var fresh := _game_fresh()
	if fresh:
		_bar_setup()
	_tally("setup")
	_plinth()
	_tally("plinth")
	_cells()
	_tally("cells")
	_exposed()
	_tally("exposed")
	if fresh:
		_soffits()
	_tally("soffits")
	for cf in Plan.items("corner_flights"):
		if cf is Dictionary:
			_flight_block(cf)
	_tally("flights")
	_halls()
	_tally("halls")
	if rail_on:
		_railway()
	_tally("railway")
	_crown()
	_sign_frame()
	_tally("crown")
	_solids()
	_tally("solids")
	_bridges_berths_galleries()
	_tally("bridges")
	_lift_slots()
	_tally("slots")
	if fresh:
		_barriers()
	_tally("barriers")
	_band_and_well_stairs()
	_tally("stairs")
	if mode == "sync":
		_late_all()
	_tally("stairs_late")
	s.into(b.surf)
	var n0: int = b.surf.size()
	_sign_letters()
	counts["sign"] = b.surf.size() - n0
	counts["hall_sky"] = sky.size()
	counts["steps"] = st.size()
	_sky_mesh()
	_steps_mesh(st, b.root, "stair_steps")
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	if mode == "slices" and late_left > 0:
		_late_start()
	_report(ms)


func _setup() -> void:
	massing = Plan.table("massing")
	rail_on = Plan.railway()
	mode = _shell_mode()
	steps_on = _arg("gardens-shell-steps", "1") != "0"
	slab_default = _f(Plan.table("constants").get("slab", null), SLAB_FALLBACK)
	_palette()
	face_dir = []
	tone_lo = []
	tone_hi = []
	for i in 4:
		var k := Plan.face_key(i)
		face_dir.append(Plan.out_n(k))
		var tn: Array = TONE.get(k, TONE["S"])
		tone_lo.append(_t(tn[0]))
		tone_hi.append(_t(tn[1]))
	side_face = {}
	for k in OUT:
		side_face[k] = _face_of(OUT[k])
	var pl := Plan.table("plinth")
	y_lo = _f(pl.get("y1", null), Plan.lv(0))
	y_hi = Plan.lv(1 << 20)          # lv clamps m: the highest level, the summit
	if not (y_hi > y_lo + 1.0):
		y_hi = y_lo + 1.0
	plinth_top = pl.get("top", []) if pl.get("top", null) is Array else []
	r_axis = []
	for i in 4:
		r_axis.append(Vector2(Plan.AR(i, Vector2(1, 0)).y, Plan.AR(i, Vector2(0, 1)).y))
	street_face = []
	street_edge = []
	var lvs = Plan.table("levels").get("lv", [])
	var nlev: int = lvs.size() if lvs is Array else 0
	lv_y = PackedFloat32Array()
	for m in nlev:
		lv_y.append(_f(lvs[m], NAN))
		var sf := -1
		for i in 4:
			if Plan.is_street(i, m):
				sf = i
		street_face.append(sf)
		street_edge.append(Plan.edge(sf, m) if sf >= 0 else NAN)
	foot_r = []
	for i in 4:
		var fr := PackedFloat32Array()
		for m in nlev:
			fr.append(Plan.foot(i, m))
		foot_r.append(fr)
	halls_in = []
	hall_y = Vector2(INF, -INF)
	for h in Plan.items("halls"):
		if not (h is Dictionary):
			continue
		var fr = h.get("front_rect", null)
		var xr = h.get("x", null)
		var sf := _spring(h)
		if fr is Array and fr.size() == 4 and xr is Array and xr.size() == 2 and not is_nan(sf):
			var r := (float(xr[1]) - float(xr[0])) * 0.5
			var hy0 := _f(h.get("y0", null), sf)
			halls_in.append([fr, hy0, sf + r, (float(xr[0]) + float(xr[1])) * 0.5, r, sf])
			hall_y = Vector2(minf(hall_y.x, hy0), maxf(hall_y.y, sf + r))


## sync, slices or start (see the header): --gardens-shell=..., else sync for a still render.
func _shell_mode() -> String:
	var a := _arg("gardens-shell", "")
	if a == "sync" or a == "slices" or a == "start":
		return a
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--shot=") or x.begins_with("--gardens-shots="):
			return "sync"
	return "slices"


## The value of game argument --KEY=VALUE, else def.
func _arg(key: String, def: String) -> String:
	var pre := "--" + key + "="
	for x in OS.get_cmdline_user_args():
		if x.begins_with(pre):
			return x.substr(pre.length())
	return def


## Every colour constant toned once by Plan.tone() (DESIGN.md 15.1), never per vertex.
func _palette() -> void:
	k_sky = Plan.tone()
	k_tone = k_sky if is_equal_approx(Plan.host_tone(), 1.0) else 1.0
	ledge_top = _t(LEDGE_TOP)
	street_top = _t(STREET_TOP)
	soffit = _t(SOFFIT)
	hall_wash = _t(HALL_WASH)
	stair = _t(STAIR)
	barrier_side = _t(BARRIER_SIDE)
	barrier_top = _t(BARRIER_TOP)
	moss = _t(MOSS)
	slab = _t(SLAB)
	gable = [_t(_dim(GABLE[0], HALL_FRONT_K)), _t(_dim(GABLE[1], HALL_FRONT_K))]
	vault = [_t(_dim(VAULT[0], HALL_FRONT_K)), _t(_dim(VAULT[1], HALL_FRONT_K))]
	sky_cols = [Plan.toned(SKY[0], k_sky), Plan.toned(SKY[1], k_sky)]
	slot = _t(SLOT)
	door = _t(DOOR)
	bronze = [_t(BRONZE[0]), _t(BRONZE[1])]
	bronze_rim = _t(BRONZE_RIM)
	clock = _t(CLOCK)
	sign_lit = _t(SIGN)
	sign_side = _t(SIGN_SIDE)
	sign_frame = _t(SIGN_FRAME)
	train = _t(TRAIN)
	transom = _t(TRANSOM)


func _t(c: Color) -> Color:
	return Plan.toned(c, k_tone)


## Colour c with its red, green and blue times k (alpha kept).
func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## The derived tables are used only when plan_game.py wrote them for this very export.
func _game_fresh() -> bool:
	var g := Plan.table("game")
	if g.is_empty():
		game_state = "missing"
		print("[gardens] warning: shell: the plan has no derived tables (game): no soffits and no barriers; run python gardens/tools/plan_game.py --preset all --verify")
		return false
	var ab = g.get("about", {})
	var made := String(Plan.table("about").get("export_time", "?"))
	if not (ab is Dictionary) or int(_f(ab.get("format", null), -1.0)) != 1 or String(ab.get("for_export", "")) != made:
		game_state = "stale"
		print("[gardens] warning: shell: the derived tables (game) were made for another export: no soffits and no barriers; run python gardens/tools/plan_game.py --preset all --verify")
		return false
	game_state = "fresh"
	return true

# ------------------------------------------------------------------------------------------
# 1 to 4: plinth, cells, cut walls, soffits

func _plinth() -> void:
	var p := Plan.table("plinth")
	var top = p.get("top", null)
	var ft = p.get("foot", null)
	if not (top is Array and ft is Array and top.size() == 4 and ft.size() == 4):
		return
	var y0 := _f(p.get("y0", null), 0.0)
	var y1 := _f(p.get("y1", null), y0)
	var pt := Plan.rect_pts(top, y1)
	s.q(pt[0], pt[1], pt[2], pt[3], Vector3.UP, street_top)   # the ring is its top edge
	_sides(Plan.rect_pts(ft, y0), pt, "")


## Every cell (rows of "cells"): its top (a street or a ledge tread) and the sides its skip_mask
## does not name. Same faces, order and colours as the Dictionary form of milestone 1.
func _cells() -> void:
	var t := Plan.rows("cells")
	var nr := int(t.get("n", 0))
	var cb := Plan.col(t, "bottom")
	var ct := Plan.col(t, "top")
	if nr == 0 or cb < 0 or ct < 0:
		return
	var f: PackedFloat32Array = t["f"]
	var w: int = int(t["w"])
	var cy0 := Plan.col(t, "y0")
	var cy1 := Plan.col(t, "y1")
	var cm := Plan.col(t, "m")
	var ck := Plan.col(t, "skip_mask")
	var fn: int = side_face["n"]
	var fe: int = side_face["e"]
	var fs: int = side_face["s"]
	var fw: int = side_face["w"]
	for i in nr:
		var o := i * w
		var bx0 := f[o + cb]
		var tx0 := f[o + ct]
		if is_nan(bx0) or is_nan(tx0):
			continue
		var bx1 := f[o + cb + 1]
		var bz0 := f[o + cb + 2]
		var bz1 := f[o + cb + 3]
		var tx1 := f[o + ct + 1]
		var tz0 := f[o + ct + 2]
		var tz1 := f[o + ct + 3]
		var y0 := _fv(f, o, cy0, 0.0)
		var y1 := _fv(f, o, cy1, y0)
		var mm := int(_fv(f, o, cm, 0.0))
		var mask := int(_fv(f, o, ck, 0.0))
		var t0 := Vector3(tx0, y1, tz0)
		var t1 := Vector3(tx1, y1, tz0)
		var t2 := Vector3(tx1, y1, tz1)
		var t3 := Vector3(tx0, y1, tz1)
		s.q(t0, t1, t2, t3, Vector3.UP, _tread4(tx0, tx1, tz0, tz1, mm + 1))
		var b0 := Vector3(bx0, y0, bz0)
		var b1 := Vector3(bx1, y0, bz0)
		var b2 := Vector3(bx1, y0, bz1)
		var b3 := Vector3(bx0, y0, bz1)
		# the sides in the order of SIDES (n, e, s, w), each from its bottom edge to its top edge
		if (mask & 2) == 0:
			_cell_side(b0, b1, t1, t0, OUT["n"], fn)
		if (mask & 8) == 0:
			_cell_side(b1, b2, t2, t1, OUT["e"], fe)
		if (mask & 4) == 0:
			_cell_side(b2, b3, t3, t2, OUT["s"], fs)
		if (mask & 16) == 0:
			_cell_side(b3, b0, t0, t3, OUT["w"], fw)


## One cell side p0 p1 (bottom) p2 p3 (top), turned to `out`, on face fc: _wall without the face
## search (a cell side's horizontal normal is its side letter's, so the face is known).
func _cell_side(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, out: Vector3, fc: int) -> void:
	var nn := (p1 - p0).cross(p3 - p0).normalized()
	if nn == Vector3.ZERO:
		return
	if nn.dot(out) < 0.0:
		nn = -nn
	if p3.y >= hall_y.x - EPS and p0.y <= hall_y.y + EPS and _in_hall((p0 + p1 + p2 + p3) * 0.25):
		s.q(p0, p1, p2, p3, nn, hall_wash)
		return
	var ca := _tone(fc, p0.y)
	var cc := _tone(fc, p2.y)
	s.q4(p0, p1, p2, p3, nn, ca, ca, cc, cc)


## The four leaning sides between a bottom rect's corners pb and a top rect's corners pt, except
## those named in skip; each normal is the quad's own, turned outward (tilted up where battered).
func _sides(pb: PackedVector3Array, pt: PackedVector3Array, skip: String) -> void:
	for k in SIDES:
		if skip.contains(k):
			continue
		var ix: Array = SIDES[k]
		var p0: Vector3 = pb[ix[0]]
		var p1: Vector3 = pb[ix[1]]
		var p2: Vector3 = pt[ix[1]]
		var p3: Vector3 = pt[ix[0]]
		var nn := (p1 - p0).cross(p3 - p0).normalized()
		if nn == Vector3.ZERO:
			continue
		if nn.dot(OUT[k]) < 0.0:
			nn = -nn
		_wall(p0, p1, p2, p3, nn)


## The exposed cut walls (rows of "exposed"): pts (a ring of points, quads in fours, a longer
## ring fanned from its first point) and the outward normal n.
func _exposed() -> void:
	var t := Plan.rows("exposed")
	var nr := int(t.get("n", 0))
	var cp := Plan.col(t, "pts")
	var cn := Plan.col(t, "n")
	if nr == 0 or cp < 0 or cn < 0:
		return
	var sh: Array = t["fields"]["pts"]["shape"]
	var np: int = int(sh[0]) if sh.size() == 2 else 0
	if np < 3:
		return
	var f: PackedFloat32Array = t["f"]
	var w: int = int(t["w"])
	for i in nr:
		var o := i * w
		if is_nan(f[o + cp]) or is_nan(f[o + cn]):
			continue
		var nn := Vector3(f[o + cn], f[o + cn + 1], f[o + cn + 2]).normalized()
		var p0 := Vector3(f[o + cp], f[o + cp + 1], f[o + cp + 2])
		for k in range(1, np - 1, 2):
			var p1 := Vector3(f[o + cp + 3 * k], f[o + cp + 3 * k + 1], f[o + cp + 3 * k + 2])
			var p2 := Vector3(f[o + cp + 3 * k + 3], f[o + cp + 3 * k + 4], f[o + cp + 3 * k + 5])
			var p3 := p2
			if k + 2 < np:
				p3 = Vector3(f[o + cp + 3 * k + 6], f[o + cp + 3 * k + 7], f[o + cp + 3 * k + 8])
			_wall(p0, p1, p2, p3, nn)


## A riser or cut wall: the face's tone ramp by height, or the warm wash inside a hall.
func _wall(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3) -> void:
	if _in_hall((p0 + p1 + p2 + p3) * 0.25):
		s.q(p0, p1, p2, p3, nn, hall_wash)
		return
	var f := _face_of(nn)
	s.q4(p0, p1, p2, p3, nn, _tone(f, p0.y), _tone(f, p1.y), _tone(f, p2.y), _tone(f, p3.y))


func _soffits() -> void:
	for so in Plan.soffits():
		if not (so is Dictionary):
			continue
		var r = so.get("rect", null)
		if not (r is Array and r.size() == 4):
			continue
		var p := Plan.rect_pts(r, _f(so.get("y", null), 0.0))
		s.q(p[0], p[1], p[2], p[3], Vector3.DOWN, soffit)

# ------------------------------------------------------------------------------------------
# 5: corner flight blocks

## One corner block, in its face's frame (a along the walk, r out from the centre): the band over
## stair_r and the side wall's foot (flights as ramps, landings flat, BAND_DROP under the stair
## line), the planter's inner face, its top, the outer wall, the head at the top and the foot at
## the bottom. The side walls themselves are barrier boxes (item 10), raise above the stair line
## on every flight and landing; the planter's top and the outer wall's top follow that same line
## piece by piece (raise above each flight and landing), so the block's top edge is one line and
## never a sawtooth of wall teeth over a straight planter. A screened block (in a trench, its side
## wall and planter null) is the band alone: the trench's walls are cells, its rims barriers.
func _flight_block(cf: Dictionary) -> void:
	var f := Plan.face_key(cf.get("face", "S"))
	var ar = cf.get("a", null)
	var yr = cf.get("y", null)
	var sr = cf.get("stair_r", null)
	if not (ar is Array and yr is Array and sr is Array and ar.size() == 2 and yr.size() == 2 and sr.size() == 2):
		return
	var screened: bool = cf.get("screened", false) == true
	var a0 := float(ar[0])
	var a1 := float(ar[1])
	var y0 := float(yr[0])
	var y1 := float(yr[1])
	var r0 := float(sr[0])
	var sw = cf.get("side_wall_r", null)
	var rw := float(sw[1]) if sw is Array and sw.size() == 2 else float(sr[1])
	var r1 := _f(cf.get("r_out", null), rw)
	var pr = cf.get("planter_r", null)
	var rp := float(pr[0]) if pr is Array and pr.size() == 2 else rw
	var fb = massing.get("flight_block", {})
	var raise := _f(fb.get("planter_raise", null) if fb is Dictionary else null, _f(Plan.table("surface_rules").get("planter_raise", null), FALLBACK_RAISE))
	var out := Plan.out_n(f)
	var walk := Plan.walk_n(f)
	var planted := r1 > rp + EPS and not screened
	var fo := _face_of(out)
	var fw := _face_of(walk)
	var top_lo := y0 + (raise if planted else 0.0)   # the top line at the block's low end ...
	var top_hi := y1 + (raise if planted else 0.0)   # ... and at its high end

	# the band, piece by piece; the planter and the outer wall over each piece
	var segs: Array = []
	for fl in cf.get("flights", []):
		if fl is Dictionary and fl.get("a", null) is Array and fl.get("y", null) is Array:
			segs.append([float(fl["a"][0]), float(fl["a"][1]), float(fl["y"][0]), float(fl["y"][1])])
	for ld in cf.get("landings", []):
		if ld is Dictionary and ld.get("a", null) is Array:
			var ly := _f(ld.get("y", null), y0)
			segs.append([float(ld["a"][0]), float(ld["a"][1]), ly, ly])
	if segs.is_empty():
		segs.append([a0, a1, y0, y1])
	segs.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for g in segs:
		var sa: float = g[0]
		var sb: float = g[1]
		var ya: float = g[2] - BAND_DROP
		var yb: float = g[3] - BAND_DROP
		var q0 := Plan.P(f, sa, r0, ya)
		var q1 := Plan.P(f, sb, r0, yb)
		var q2 := Plan.P(f, sb, rw, yb)
		var q3 := Plan.P(f, sa, rw, ya)
		s.q(q0, q1, q2, q3, _up_n(q0, q1, q3), stair)
		if screened:
			continue
		var ta: float = g[2] + (raise if planted else 0.0)
		var tb: float = g[3] + (raise if planted else 0.0)
		if planted:
			# the planter's inner face from the band up to its top, and the top out to the outer wall
			s.q4(Plan.P(f, sa, rp, ya), Plan.P(f, sb, rp, yb), Plan.P(f, sb, rp, tb), Plan.P(f, sa, rp, ta), -out,
				_tone_n(-out, ya), _tone_n(-out, yb), _tone_n(-out, tb), _tone_n(-out, ta))
			var t0 := Plan.P(f, sa, rp, ta)
			var t1 := Plan.P(f, sb, rp, tb)
			var t3 := Plan.P(f, sa, r1, ta)
			s.q(t0, t1, Plan.P(f, sb, r1, tb), t3, _up_n(t0, t1, t3), ledge_top)
		# the outer wall under this piece, from the block's foot level up to the top line
		s.q4(Plan.P(f, sa, r1, y0), Plan.P(f, sb, r1, y0), Plan.P(f, sb, r1, tb), Plan.P(f, sa, r1, ta), out,
			_tone(fo, y0), _tone(fo, y0), _tone(fo, tb), _tone(fo, ta))
	if screened:
		return
	if planted:
		# the foot of the planter at the block's low end
		_q_tone(Plan.P(f, a0, rp, y0), Plan.P(f, a0, r1, y0), Plan.P(f, a0, r1, top_lo), Plan.P(f, a0, rp, top_lo), -walk)
	# the head over the ledges that resume beyond the block
	s.q4(Plan.P(f, a1, r0, y0), Plan.P(f, a1, rp, y0), Plan.P(f, a1, rp, y1), Plan.P(f, a1, r0, y1), walk,
		_tone(fw, y0), _tone(fw, y0), _tone(fw, y1), _tone(fw, y1))
	if planted:
		_q_tone(Plan.P(f, a1, rp, y0), Plan.P(f, a1, r1, y0), Plan.P(f, a1, r1, top_hi), Plan.P(f, a1, rp, top_hi), walk)

# ------------------------------------------------------------------------------------------
# 6: halls

func _halls() -> void:
	var hv = massing.get("hall_vault", {})
	if not (hv is Dictionary):
		hv = {}
	var nseg := maxi(ARC_SEGS_MIN, int(_f(hv.get("arc_segments", null), ARC_SEGS)))
	var past := _f(hv.get("past_z_vault", null), _f(Plan.table("params").get("batter", null), 0.0) + PAST_FALLBACK)
	var halt := Plan.halt()
	for h in Plan.items("halls"):
		if not (h is Dictionary):
			continue
		var hole: Array = []
		if rail_on and String(halt.get("hall", "")) == String(h.get("id", "")):
			var po = halt.get("portal", null)
			if po is Dictionary and po.get("x", null) is Array and po.get("y", null) is Array:
				hole = [float(po["x"][0]), float(po["x"][1]), float(po["y"][0]), float(po["y"][1])]
		_hall(h, nseg, past, hole)


## One hall: the warm front from the springing line up to the arch (GLASS_OUT out), the warm vault
## from the front back into the slope (past_z_vault beyond z_vault), and inside both, the painted
## sky: the front lune SKY_IN behind the glass (full radius, so the vault's inside never shows
## past it), the barrel SKY_IN inside the vault, and two strips along the springing line; a
## closed bar under the springing line closes the gap between the glass and the lune.
## hole = [x0, x1, y0, y1] of hall A's portal (railway only), else [].
func _hall(h: Dictionary, nseg: int, past: float, hole: Array) -> void:
	var xr = h.get("x", null)
	var sf := _spring(h)
	if not (xr is Array and xr.size() == 2) or is_nan(sf):
		return
	var x0 := float(xr[0])
	var x1 := float(xr[1])
	var xc := (x0 + x1) * 0.5
	var R := (x1 - x0) * 0.5
	var zf := _f(h.get("z_front", null), 0.0)
	var zend := _f(h.get("z_vault", null), zf) - past
	_arch(s, xc, R, sf, zf + GLASS_OUT, Vector3(0, 0, 1), gable, hole, nseg)
	_arch(sky, xc, R, sf, zf - SKY_IN, Vector3(0, 0, -1), sky_cols, hole, nseg)
	var ri := R - SKY_IN
	for i in nseg:
		var u0 := PI * float(i) / nseg
		var u1 := PI * float(i + 1) / nseg
		var um := (u0 + u1) * 0.5
		var nn := Vector3(cos(um), sin(um), 0.0)
		var ya := sf + R * sin(u0)
		var yb := sf + R * sin(u1)
		var ca := _ramp(vault, sf, R, ya)
		var cb := _ramp(vault, sf, R, yb)
		s.q4(Vector3(xc + R * cos(u0), ya, zf), Vector3(xc + R * cos(u1), yb, zf), Vector3(xc + R * cos(u1), yb, zend), Vector3(xc + R * cos(u0), ya, zend), nn, ca, cb, cb, ca)
		var yi0 := sf + ri * sin(u0)
		var yi1 := sf + ri * sin(u1)
		var ka := _ramp(sky_cols, sf, R, yi0)
		var kb := _ramp(sky_cols, sf, R, yi1)
		sky.q4(Vector3(xc + ri * cos(u0), yi0, zf - SKY_IN), Vector3(xc + ri * cos(u1), yi1, zf - SKY_IN), Vector3(xc + ri * cos(u1), yi1, zend), Vector3(xc + ri * cos(u0), yi0, zend), -nn, ka, kb, kb, ka)
	# the bar along the springing line, from behind the painted sky to in front of the glass: from
	# under the springing (the low bays) neither the glass's back nor a gap shows between the two
	var hf = massing.get("hall_front", {})
	var th := TRANSOM_H
	if hf is Dictionary and hf.get("transom_half_w", null) != null:
		th = 2.0 * float(hf["transom_half_w"])
	_box(xc - R, xc + R, sf - th, sf, zf - SKY_IN - SINK, zf + GLASS_OUT + SINK, transom, transom, true)
	var k0 := sky_cols[0] as Color
	for sx in [-1.0, 1.0]:
		var xa: float = xc + sx * R
		var xb: float = xc + sx * ri
		sky.q(Vector3(xa, sf, zf - SKY_IN), Vector3(xb, sf, zf - SKY_IN), Vector3(xb, sf, zend), Vector3(xa, sf, zend), Vector3.DOWN, k0)
	if not hole.is_empty():
		_portal_frame(hole, zf)


## The half-round face of radius R over the springing line sf, in the plane z, facing nn, as
## vertical strips between the arc's x values (and the hole's edges), coloured by the ramp cols
## from the springing to the crest. Strips inside the hole's x range skip its y range.
func _arch(sp: Soup, xc: float, R: float, sf: float, z: float, nn: Vector3, cols: Array, hole: Array, nseg: int) -> void:
	var xs: Array = []
	for i in nseg + 1:
		xs.append(xc + R * cos(PI * float(i) / nseg))
	if not hole.is_empty():
		for hx in [hole[0], hole[1]]:
			if hx > xc - R and hx < xc + R:
				xs.append(hx)
	xs.sort()
	for i in xs.size() - 1:
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		if xb - xa < EPS:
			continue
		var ta := sf + sqrt(maxf(0.0, R * R - (xa - xc) * (xa - xc)))
		var tb := sf + sqrt(maxf(0.0, R * R - (xb - xc) * (xb - xc)))
		var spans: Array = [[sf, sf, ta, tb]]
		if not hole.is_empty() and xa >= float(hole[0]) - EPS and xb <= float(hole[1]) + EPS:
			spans = []
			if float(hole[2]) > sf + EPS:
				spans.append([sf, sf, float(hole[2]), float(hole[2])])
			if float(hole[3]) < minf(ta, tb) - EPS:
				spans.append([float(hole[3]), float(hole[3]), ta, tb])
		for sp_ in spans:
			var ba: float = sp_[0]
			var bb: float = sp_[1]
			var ua: float = sp_[2]
			var ub: float = sp_[3]
			sp.q4(Vector3(xa, ba, z), Vector3(xb, bb, z), Vector3(xb, ub, z), Vector3(xa, ua, z), nn,
				_ramp(cols, sf, R, ba), _ramp(cols, sf, R, bb), _ramp(cols, sf, R, ub), _ramp(cols, sf, R, ua))


## Hall A's portal frame (railway only): two jambs and a head round the hole, closed boxes from
## behind the painted sky to the frame's own z_in_front (massing.portal_frame).
func _portal_frame(hole: Array, zf: float) -> void:
	var pf = massing.get("portal_frame", {})
	if not (pf is Dictionary):
		return
	var side := _f(pf.get("side", null), 0.0)
	var head := _f(pf.get("head", null), 0.0)
	var zo := zf + _f(pf.get("z_in_front", null), 0.0)
	var zb := zf - SKY_IN - SINK
	var hx0: float = hole[0]
	var hx1: float = hole[1]
	var hy0: float = hole[2]
	var hy1: float = hole[3]
	if side > 0.0:
		_box(hx0 - side, hx0, hy0, hy1 + side, zb, zo, RAMP, barrier_top, true)
		_box(hx1, hx1 + side, hy0, hy1 + side, zb, zo, RAMP, barrier_top, true)
	if head > 0.0:
		_box(hx0 - side, hx1 + side, hy1, hy1 + head, zb, zo, RAMP, barrier_top, true)

# ------------------------------------------------------------------------------------------
# 7: the railway (only with Plan.railway())

func _railway() -> void:
	var rail := Plan.table("rail")
	var halt := Plan.halt()
	var mh = massing.get("halt", {})
	if not (mh is Dictionary):
		mh = {}
	var tx := _f(rail.get("track_x", halt.get("track_x", null)), 0.0)
	var zbuf := _f(halt.get("z_buffers", null), 0.0)
	var dy = rail.get("deck_y", null)
	var dw := _f(rail.get("deck_w", null), 0.0)
	if dy is Array and dy.size() == 2 and dw > 0.0 and rail.has("end_z"):
		var ze := float(rail["end_z"])
		_box(tx - dw * 0.5, tx + dw * 0.5, float(dy[0]), float(dy[1]), minf(zbuf, ze), maxf(zbuf, ze), slab, street_top, true)
		# the deck's parapets (viaduct.deck.parapet_y), both sides, the whole length
		var vd = Plan.table("viaduct").get("deck", {})
		var py_ := _f(vd.get("parapet_y", null) if vd is Dictionary else null, NAN)
		if not is_nan(py_) and py_ > float(dy[1]) + EPS:
			for sx in [-1.0, 1.0]:
				var xe: float = tx + sx * dw * 0.5
				_box(minf(xe, xe - sx * DECK_PARAPET_W), maxf(xe, xe - sx * DECK_PARAPET_W), float(dy[1]) - SINK, py_, minf(zbuf, ze), maxf(zbuf, ze), RAMP, barrier_top, false)
	for p in Plan.items("piers"):
		if not (p is Dictionary) or not (p.get("z_range", null) is Array):
			continue
		var zr: Array = p["z_range"]
		for lg in p.get("legs", []):
			if lg is Array and lg.size() == 2:
				_box(float(lg[0]), float(lg[1]), _f(p.get("y0", null), 0.0), _f(p.get("y1", null), 0.0), float(zr[0]), float(zr[1]), slab, ledge_top, false)
		var ch = p.get("crosshead", null)
		if ch is Array and ch.size() == 4:
			_box(float(ch[0]), float(ch[1]), float(ch[2]), float(ch[3]), float(zr[0]), float(zr[1]), slab, ledge_top, true)
	# the viaduct's arches with their solid spandrels up to the deck's underside
	for ac in Plan.table("viaduct").get("arches", []):
		if ac is Dictionary:
			_arch_span(ac, _f(ac.get("spandrel_to", null), float(dy[0]) if dy is Array and dy.size() == 2 else NAN))
	var deck_top := _f(halt.get("deck_top", rail.get("deck_top", null)), 0.0)
	var tr = halt.get("train", null)
	if tr is Dictionary and tr.get("z", null) is Array:
		var w := _f(tr.get("width", null), 0.0) * 0.5
		var floor_y := _f(mh.get("train_floor", null), deck_top)
		_box(tx - w, tx + w, floor_y, _f(tr.get("roof_y", null), floor_y), float(tr["z"][0]), float(tr["z"][1]), train, train, false)
	var bf = mh.get("buffers", null)
	if bf is Dictionary and bf.get("x", null) is Array:
		_box(tx + float(bf["x"][0]), tx + float(bf["x"][1]), deck_top, deck_top + _f(bf.get("h", null), 0.0), zbuf, zbuf + _f(bf.get("depth", null), 0.0), train, train, false)
	var slab_d := _f(mh.get("slab", null), 0.0)
	var py := _f(halt.get("platform_y", null), 0.0)
	if slab_d <= 0.0:
		return
	if _galleries_both():
		# the galleries inside the glass are the halt floor HALT, built in both states
		# (_bridges_berths_galleries); the railway adds only the platform parts outside the glass
		for pc in Plan.table("railway").get("pieces", []):
			if pc is Dictionary and pc.get("rects", null) is Array:
				for r in pc["rects"]:
					_slab(r, py, slab_d)
		return
	# an older plan: the halt galleries at platform level: concourse, the two platforms out to
	# their far end, the east gallery
	var hx = halt.get("x", null)
	if hx is Array and hx.size() == 2 and _f(halt.get("concourse", null), 0.0) > 0.0:
		_slab([float(hx[0]), float(hx[1]), _f(halt.get("z_back", null), zbuf), zbuf], py, slab_d)
	var zp = halt.get("z_platform", null)
	if zp is Array and zp.size() == 2:
		for pl in halt.get("platforms", []):
			if pl is Array and pl.size() == 2:
				_slab([float(pl[0]), float(pl[1]), float(zp[0]), float(zp[1])], py, slab_d)
	var ge = halt.get("gallery_east", null)
	if ge is Array and ge.size() == 4:
		_slab(ge, py, slab_d)


## True when the data keeps hall A's platform level as palm galleries in both railway states
## (railway.galleries_off, DESIGN 15.4): the halt floor HALT is then built always.
func _galleries_both() -> bool:
	return Plan.table("railway").get("galleries_off", null) is Dictionary


## One arch of a bridge or the viaduct ({z, x, kind, spring_y, crown_y} or a girder {z, x, y}):
## the spandrel walls on both sides between the arch curve and `top`, and the curve's underside
## (intrados), closed with the springing; a girder is a closed box.
func _arch_span(ac: Dictionary, top: float) -> void:
	var zr = ac.get("z", null)
	var xr = ac.get("x", null)
	if not (zr is Array and xr is Array and zr.size() == 2 and xr.size() == 2):
		return
	var z0 := float(zr[0])
	var z1 := float(zr[1])
	var x0 := float(xr[0])
	var x1 := float(xr[1])
	var gy = ac.get("y", null)
	if String(ac.get("kind", "")) == "girder" or gy is Array:
		if gy is Array and gy.size() == 2:
			_box(x0, x1, float(gy[0]), float(gy[1]), z0, z1, slab, street_top, true)
		return
	var sy := _f(ac.get("spring_y", null), NAN)
	var cy := _f(ac.get("crown_y", null), NAN)
	if is_nan(sy) or is_nan(cy) or is_nan(top) or z1 <= z0 + EPS or cy <= sy + EPS or top <= sy + EPS:
		return
	var half := (z1 - z0) * 0.5
	var rise := cy - sy
	var R := (half * half + rise * rise) / (2.0 * rise)    # the circle through both springings and the crown
	var zc := (z0 + z1) * 0.5
	var yc := cy - R
	var zs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	for i in ARCH_SUB + 1:
		var z := z0 + (z1 - z0) * float(i) / ARCH_SUB
		zs.append(z)
		ys.append(minf(top, yc + sqrt(maxf(0.0, R * R - (z - zc) * (z - zc)))))
	for i in ARCH_SUB:
		var za := zs[i]
		var zb := zs[i + 1]
		var ya := ys[i]
		var yb := ys[i + 1]
		# spandrels: west and east faces from the curve up to the top
		if top > minf(ya, yb) + EPS:
			_q_tone(Vector3(x0, ya, za), Vector3(x0, yb, zb), Vector3(x0, top, zb), Vector3(x0, top, za), Vector3(-1, 0, 0))
			_q_tone(Vector3(x1, ya, za), Vector3(x1, yb, zb), Vector3(x1, top, zb), Vector3(x1, top, za), Vector3(1, 0, 0))
		# the underside of the arch ring, facing down into the opening
		var a := Vector3(x0, ya, za)
		var bq := Vector3(x0, yb, zb)
		var d := Vector3(x1, ya, za)
		var nn := (bq - a).cross(d - a).normalized()
		if nn.y > 0.0:
			nn = -nn
		s.q(a, bq, Vector3(x1, yb, zb), d, nn, soffit)
	# the springing faces at both ends, from the springing line up to the top
	if top > sy + EPS:
		_q_tone(Vector3(x0, sy, z0), Vector3(x1, sy, z0), Vector3(x1, top, z0), Vector3(x0, top, z0), Vector3(0, 0, -1))
		_q_tone(Vector3(x0, sy, z1), Vector3(x1, sy, z1), Vector3(x1, top, z1), Vector3(x0, top, z1), Vector3(0, 0, 1))

# ------------------------------------------------------------------------------------------
# 8: the crown

## The guild hall, its podium and the bar when the solids do not list them, the guild steps, the
## lookout slab, the lit door, the bronze fan and the clock (the sign's frame and letters are
## separate: they need the builder's letters).
func _crown() -> void:
	var cr := Plan.crown()
	var t = cr.get("temple", {})
	if not (t is Dictionary):
		t = {}
	var ty0 := _f(t.get("y0", null), 0.0)
	var steps = t.get("steps", {})
	var sill := ty0
	if steps is Dictionary and steps.get("y", null) is Array:
		sill = float(steps["y"][1])
	_crown_box(t.get("podium", null), ty0, sill)
	_crown_box(t.get("rect", null), sill, _f(t.get("y1", null), sill))
	# the broad steps as stair pieces, filled down to the forecourt they rise from
	if steps is Dictionary and steps.get("pieces", null) is Array and steps.get("y", null) is Array:
		for p in steps["pieces"]:
			if p is Dictionary:
				_piece_dict(p, s, st, float(steps["y"][0]))
	var bar = cr.get("bar", {})
	if bar is Dictionary:
		_crown_box(bar.get("rect", null), _f(bar.get("y0", null), 0.0), _f(bar.get("y1", null), 0.0))
	var lk = cr.get("lookout", {})
	var sl = massing.get("slabs", {})
	if lk is Dictionary and lk.get("rect", null) is Array and sl is Dictionary and sl.get("lookout", null) is Array:
		var r: Array = lk["rect"]
		var ly: Array = sl["lookout"]
		_box(float(r[0]), float(r[1]), float(ly[0]), float(ly[1]), float(r[2]), float(r[3]), slab, street_top, true)
	var front := _f(cr.get("temple_front", null), NAN)
	if is_nan(front) and t.get("rect", null) is Array:
		front = float(t["rect"][3])
	if is_nan(front):
		return
	var dd = t.get("door", null)
	if dd is Dictionary and dd.get("x", null) is Array and dd.get("y", null) is Array:
		var dz := _f(dd.get("z", null), front) + DOOR_OUT
		var dx: Array = dd["x"]
		var dyr: Array = dd["y"]
		s.q(Vector3(float(dx[0]), float(dyr[0]), dz), Vector3(float(dx[1]), float(dyr[0]), dz), Vector3(float(dx[1]), float(dyr[1]), dz), Vector3(float(dx[0]), float(dyr[1]), dz), Vector3(0, 0, 1), door)
	_fan(t.get("shell", null), front)
	_clock(t.get("clock", null), front)


## A crown box from the data (rect, y0, y1), skipped when the solids already hold that rect.
func _crown_box(r, y0: float, y1: float) -> void:
	if not (r is Array and r.size() == 4) or y1 <= y0 + EPS:
		return
	for so in Plan.items("solids"):
		if so is Dictionary and so.get("rect", null) is Array and _same_rect(so["rect"], r):
			return
	_box(float(r[0]), float(r[1]), y0, y1, float(r[2]), float(r[3]), RAMP, ledge_top, false)


## The bronze fan over the door: a half-round of `ribs` ribs (alternating bronzes) leaning out of
## the wall to proj at the top, its hub FAN_LIP proud; closed by a round rim band back to the wall
## (each rib in FAN_SUB arc pieces, so the outline is round) and a strip under its flat edge.
func _fan(sh, front: float) -> void:
	if not (sh is Dictionary):
		return
	var r := _f(sh.get("r", null), 0.0)
	if r <= 0.0:
		return
	var y := _f(sh.get("y", null), 0.0)
	var x := _f(sh.get("x", null), 0.0)
	var proj := _f(sh.get("proj", null), 0.0)
	var mc = massing.get("crown", {})
	var ribs := FAN_RIBS
	if mc is Dictionary:
		ribs = maxi(1, int(_f(mc.get("shell_ribs", null), FAN_RIBS)))
	var zw := front - SINK
	var zh := front + FAN_LIP
	var nseg := ribs * FAN_SUB
	var rim: Array = []
	var wall: Array = []
	for k in nseg + 1:
		var u := PI * float(k) / nseg
		rim.append(Vector3(x + r * cos(u), y + r * sin(u), zh + proj * sin(u)))
		wall.append(Vector3(x + r * cos(u), y + r * sin(u), zw))
	var hub := Vector3(x, y, zh)
	for k in nseg:
		var pa: Vector3 = rim[k]
		var pb: Vector3 = rim[k + 1]
		var nn := (pa - hub).cross(pb - hub).normalized()
		if nn.z < 0.0:
			nn = -nn
		s.t(hub, pa, pb, nn, bronze[floori(float(k) / FAN_SUB) % 2])
		var um := PI * (float(k) + 0.5) / nseg
		s.q(wall[k], wall[k + 1], pb, pa, Vector3(cos(um), sin(um), 0.0), bronze_rim)
	s.q(Vector3(x - r, y, zw), Vector3(x + r, y, zw), Vector3(x + r, y, zh), Vector3(x - r, y, zh), Vector3.DOWN, bronze_rim)


## The clock: a disc of clock_segments segments at its z, with a band back into the wall.
func _clock(ck, front: float) -> void:
	if not (ck is Dictionary):
		return
	var r := _f(ck.get("r", null), 0.0)
	if r <= 0.0:
		return
	var x := _f(ck.get("x", null), 0.0)
	var y := _f(ck.get("y", null), 0.0)
	var z := _f(ck.get("z", null), front)
	var mc = massing.get("crown", {})
	var n := CLOCK_SEGS
	if mc is Dictionary:
		n = maxi(CLOCK_SEGS_MIN, int(_f(mc.get("clock_segments", null), CLOCK_SEGS)))
	var c := Vector3(x, y, z)
	for k in n:
		var u0 := TAU * float(k) / n
		var u1 := TAU * float(k + 1) / n
		var pa := Vector3(x + r * cos(u0), y + r * sin(u0), z)
		var pb := Vector3(x + r * cos(u1), y + r * sin(u1), z)
		s.t(c, pa, pb, Vector3(0, 0, 1), clock)
		var um := (u0 + u1) * 0.5
		s.q(Vector3(pa.x, pa.y, front - SINK), Vector3(pb.x, pb.y, front - SINK), pb, pa, Vector3(cos(um), sin(um), 0.0), bronze_rim)


## The sign: the first sign with lines (THE GARDENS on the guild hall's roof edge).
func _roof_sign() -> Dictionary:
	for it in Plan.items("signs"):
		if it is Dictionary and it.get("lines", null) is Array and it.has("z"):
			return it
	return {}


## The thin dark bar under each line of the sign (massing.crown.sign_frame), a closed box behind
## the letters' plane.
func _sign_frame() -> void:
	var sg := _roof_sign()
	if sg.is_empty():
		return
	var mc = massing.get("crown", {})
	var fr = mc.get("sign_frame", {}) if mc is Dictionary else {}
	if not (fr is Dictionary):
		fr = {}
	var fh := _f(fr.get("h", null), 0.0)
	var past := _f(fr.get("past_ends", null), 0.0)
	var behind := _f(fr.get("behind", null), 0.0)
	var gz := float(sg["z"])
	if fh <= 0.0:
		return
	for ln in sg["lines"]:
		if not (ln is Dictionary and ln.get("x", null) is Array and ln.get("y", null) is Array):
			continue
		var y0 := float(ln["y"][0])
		_box(float(ln["x"][0]) - past, float(ln["x"][1]) + past, y0 - fh, y0, gz - behind - FRAME_D, gz - behind, sign_frame, sign_frame, true)


## The sign's letters, each at its own x range from the data, closed and LETTER_D deep, through
## press/letters.gd (builder quads into b.surf).
func _sign_letters() -> void:
	var sg := _roof_sign()
	if sg.is_empty():
		return
	var gz := float(sg["z"])
	for ln in sg["lines"]:
		if not (ln is Dictionary and ln.get("y", null) is Array and ln.get("letters", null) is Array):
			continue
		var y0 := float(ln["y"][0])
		var h := _f(ln.get("letter_h", null), float(ln["y"][1]) - y0)
		for L in ln["letters"]:
			if not (L is Dictionary and L.get("x", null) is Array):
				continue
			var ch := String(L.get("ch", ""))
			var lx: Array = L["x"]
			# Letters' advance is glyph width x (h - stroke) x wide + stroke: solve for wide
			var stw: float = Letters.width("I", h, {})
			var w1: float = Letters.width(ch, h, {})
			var want := float(lx[1]) - float(lx[0])
			var opts := {"depth": LETTER_D, "side": sign_side, "wide": (want - stw) / (w1 - stw) if w1 - stw > 0.01 else 1.0}
			var anchor := Vector3((float(lx[0]) + float(lx[1])) * 0.5, y0, gz - LETTER_D)
			Letters.emit(b, ch, anchor, Vector3(0, 0, 1), h, sign_lit, opts)
			# letters.gd leaves the back open: close it in the anchor plane, facing north, near-black,
			# so that from behind the letters read as a dark silhouette, never as mirrored lit letters
			var x0: float = anchor.x - Letters.width(ch, h, opts) * 0.5
			for poly: PackedVector2Array in Letters.shapes(ch, h, opts):
				var back := PackedVector3Array()
				for v in poly:
					back.append(Vector3(x0 + v.x, y0 + v.y, anchor.z))
				b.poly(back, sign_frame, Vector3(0, 0, -1))

# ------------------------------------------------------------------------------------------
# 9: solids, bridges, berths, tower galleries, lift slots

## Every solid as a closed box (battered from rect to rect_top where the data says). Those on the
## mountain (inside the plinth top) are drawn SOLID_INSET smaller and lower, so the cells' faces
## they share a plane with win. A solid a barrier box draws is skipped. The summit garden's
## pergolas and pavilions (crown.summit_garden kinds) are a roof on four posts.
func _solids() -> void:
	var open_kinds := {}
	var sg = Plan.crown().get("summit_garden", [])
	if sg is Array:
		for p in sg:
			if p is Dictionary:
				var kd := String(p.get("kind", ""))
				if kd.contains("pergola") or kd.contains("pavilion"):
					open_kinds[String(p.get("id", ""))] = true
	var ids := {}
	for so in Plan.items("solids"):
		if not (so is Dictionary and so.get("rect", null) is Array and so["rect"].size() == 4):
			continue
		var sid := String(so.get("id", ""))
		ids[sid] = true
		if skip_solids.has(sid):
			continue
		var r: Array = so["rect"]
		var x0 := float(r[0])
		var x1 := float(r[1])
		var z0 := float(r[2])
		var z1 := float(r[3])
		var y0 := _f(so.get("y0", null), 0.0)
		var y1 := _f(so.get("y1", null), y0)
		var rt = so.get("rect_top", null)
		var inset := SOLID_INSET if _on_mountain(r) else 0.0
		if rt is Array and rt.size() == 4:
			_frustum([x0 + inset, x1 - inset, z0 + inset, z1 - inset],
				[float(rt[0]) + inset, float(rt[1]) - inset, float(rt[2]) + inset, float(rt[3]) - inset], y0 - inset, y1 - inset)
			continue
		x0 += inset
		x1 -= inset
		z0 += inset
		z1 -= inset
		y0 -= inset
		y1 -= inset
		if open_kinds.has(sid):
			_roof_on_posts(x0, x1, z0, z1, y0, y1)
			continue
		_box(x0, x1, y0, y1, z0, z1, RAMP, ledge_top, true)
	# towers the solids do not list
	var py0 := _f(Plan.table("plinth").get("y0", null), 0.0)
	for tw in Plan.items("towers"):
		if tw is Dictionary and not ids.has(String(tw.get("id", ""))) and tw.get("rect", null) is Array:
			var tr: Array = tw["rect"]
			_box(float(tr[0]), float(tr[1]), py0, _f(tw.get("top", null), py0), float(tr[2]), float(tr[3]), RAMP, ledge_top, false)


## A battered block: the plan rect rb at y0 narrowing to rt at y1, closed, bottom skipped.
func _frustum(rb: Array, rt: Array, y0: float, y1: float) -> void:
	if y1 <= y0 + EPS:
		return
	var pb := Plan.rect_pts(rb, y0)
	var pt := Plan.rect_pts(rt, y1)
	s.q(pt[0], pt[1], pt[2], pt[3], Vector3.UP, ledge_top)
	_sides(pb, pt, "")


## A pergola or pavilion: a roof slab ROOF_D thick over the rect on four POST_W posts.
func _roof_on_posts(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 2.0 * POST_W + EPS or z1 - z0 < 2.0 * POST_W + EPS or y1 - y0 < ROOF_D + EPS:
		_box(x0, x1, y0, y1, z0, z1, RAMP, ledge_top, true)
		return
	_box(x0, x1, y1 - ROOF_D, y1, z0, z1, RAMP, ledge_top, true)
	for px in [x0, x1 - POST_W]:
		for pz in [z0, z1 - POST_W]:
			_box(px, px + POST_W, y0, y1 - ROOF_D + SINK, pz, pz + POST_W, RAMP, ledge_top, false)


func _bridges_berths_galleries() -> void:
	# without the railway, leave out the bridges of a railway piece (an older plan's L4 footbridge
	# hangs under the viaduct deck); nav skips the same piece, so drawing and collider agree
	var off := {}
	if not rail_on and game_state == "fresh":
		for pc in Plan.pieces():
			if pc is Dictionary and pc.get("railway", false) == true and pc.get("owns", null) is Dictionary:
				for i in pc["owns"].get("bridges", []):
					off[int(i)] = true
	var bl := Plan.items("bridges")
	for bi in bl.size():
		var br = bl[bi]
		if off.has(bi):
			continue
		if br is Dictionary and br.get("rect", null) is Array and br["rect"].size() == 4:
			var y := _f(br.get("y", null), 0.0)
			var beam := _f(br.get("beam", null), 0.0)
			_slab(br["rect"], y, beam)
			# its masonry arches, spandrels up to the beam's underside, and the solid between two
			# arches over their pier (from the lower springing up to the beam)
			if br.get("arches", null) is Array:
				var spans: Array = []
				for ac in br["arches"]:
					if ac is Dictionary and ac.get("z", null) is Array and ac["z"].size() == 2:
						_arch_span(ac, _f(ac.get("spandrel_to", null), y - beam))
						spans.append(ac)
				spans.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["z"][0]) < float(q["z"][0]))
				var rr: Array = br["rect"]
				for k in range(1, spans.size()):
					var za := float(spans[k - 1]["z"][1])
					var zb := float(spans[k]["z"][0])
					var sy := minf(_f(spans[k - 1].get("spring_y", null), y - beam), _f(spans[k].get("spring_y", null), y - beam))
					_box(float(rr[0]), float(rr[1]), sy, y - beam, za, zb, RAMP, ledge_top, false)
	var sl = massing.get("slabs", {})
	if not (sl is Dictionary):
		sl = {}
	# berths: the jetties; the summit pads are marks on the summit floor, not slabs
	var summit = Plan.table("footprint").get("summit_L8", Plan.crown().get("summit_rect", null))
	var berth := _f(sl.get("berth", null), 0.0)
	for be in Plan.items("berths"):
		if be is Dictionary and be.get("rect", null) is Array and be["rect"].size() == 4:
			if summit is Array and summit.size() == 4 and _inside(be["rect"], summit):
				continue
			_slab(be["rect"], _f(be.get("y", null), 0.0), berth)
	# tower galleries: the floors that touch a tower
	var gal := _f(sl.get("tower_gallery", null), 0.0)
	for fl in Plan.items("floors"):
		if not (fl is Dictionary and fl.get("rects", null) is Array):
			continue
		for r in fl["rects"]:
			if r is Array and r.size() == 4 and _touches_tower(r):
				_slab(r, _f(fl.get("y", null), 0.0), gal)
	# hall A's palm galleries (the halt floor HALT) in both railway states, on their columns
	# (solids), when the data keeps them without the railway (DESIGN 15.4)
	if _galleries_both():
		var mh = massing.get("halt", {})
		var hd := _f(mh.get("slab", null) if mh is Dictionary else null, 0.0)
		var hid := String(Plan.halt().get("id", "HALT"))
		var hf := Plan.by_id("floors", hid)
		if hf.get("rects", null) is Array:
			for r in hf["rects"]:
				_slab(r, _f(hf.get("y", null), 0.0), hd)


## A walkable slab: a closed box from y - depth up to y over a plan rect (deck top STREET_TOP).
func _slab(r, y: float, depth: float) -> void:
	if depth <= 0.0 or not (r is Array and r.size() == 4):
		return
	_box(float(r[0]), float(r[1]), y - depth, y, float(r[2]), float(r[3]), slab, street_top, true)


## Every lift's slot as a dark quad SLOT_OUT out of its wall, massing.lift_slot.half_w either side
## of its foot point, from the first stop up to above_top_stop over the last.
func _lift_slots() -> void:
	var ls = massing.get("lift_slot", {})
	if not (ls is Dictionary):
		return
	var hw := _f(ls.get("half_w", null), 0.0)
	var above := _f(ls.get("above_top_stop", null), 0.0)
	if hw <= 0.0:
		return
	for lf in Plan.items("lifts"):
		if not (lf is Dictionary and lf.get("at", null) is Array and lf.get("normal", null) is Array and lf.get("stops", null) is Array):
			continue
		var stp: Array = lf["stops"]
		if stp.size() < 2 or not (stp[0] is Dictionary and stp[-1] is Dictionary):
			continue
		var at := Vector3(float(lf["at"][0]), 0.0, float(lf["at"][1]))
		var nn := Vector3(float(lf["normal"][0]), 0.0, float(lf["normal"][1])).normalized()
		var tt := Vector3(-nn.z, 0.0, nn.x) * hw
		var y0 := _f(stp[0].get("y", null), 0.0)
		var y1 := _f(stp[-1].get("y", null), y0) + above
		var o := at + nn * SLOT_OUT
		s.q(o - tt + Vector3(0, y0, 0), o + tt + Vector3(0, y0, 0), o + tt + Vector3(0, y1, 0), o - tt + Vector3(0, y1, 0), nn, slot)

# ------------------------------------------------------------------------------------------
# 10: barriers (rows of game.barriers)

## The barrier rows, their columns and the flags of their text codes; the solids ids a barrier
## draws (skip_solids). On a plan without a pack Plan.rows() converts the table once (logged).
func _bar_setup() -> void:
	var t := Plan.rows("game.barriers")
	bc = {"n": int(t.get("n", 0))}
	if int(bc["n"]) == 0:
		return
	bc["f"] = t["f"]
	bc["w"] = int(t["w"])
	for k in ["p0", "p1", "w", "y0", "y1", "bottom", "top", "kind", "when", "src", "solid"]:
		bc["c_" + k] = Plan.col(t, k)
	var leg: Dictionary = t.get("legend", {})
	var planter := PackedByteArray()
	for tx in leg.get("kind", PackedStringArray()):
		planter.append(1 if String(tx).contains("planter") else 0)
	bc["planter"] = planter
	var on := PackedByteArray()
	for tx in leg.get("when", PackedStringArray()):
		var wv := String(tx)
		on.append(0 if (wv == "railway" and not rail_on) or (wv == "no_railway" and rail_on) else 1)
	bc["on"] = on
	var stair_src := PackedByteArray()
	var closed := PackedByteArray()
	for tx in leg.get("src", PackedStringArray()):
		stair_src.append(1 if STAIR_SRC.has(String(tx)) else 0)
		closed.append(1 if STAIR_SRC.has(String(tx)) or CLOSED_SRC.has(String(tx)) else 0)
	bc["stair_src"] = stair_src
	bc["closed"] = closed
	var cs: int = bc["c_solid"]
	if cs >= 0:
		var f: PackedFloat32Array = t["f"]
		var w: int = bc["w"]
		var sl: PackedStringArray = leg.get("solid", PackedStringArray())
		for i in int(bc["n"]):
			var k := int(f[i * w + cs])
			if k >= 0 and k < sl.size():
				skip_solids[String(sl[k])] = true


## Every barrier box that is on (its "when"), in the order of the table: built now, or, for a box
## of a stair hall (src band_pieces, well_pieces, rail_pieces) that does not stand on a floor
## flush with a ledge or street out on its tread, handed to the later stair halls.
func _barriers() -> void:
	var nr: int = int(bc.get("n", 0))
	if nr == 0:
		return
	var f: PackedFloat32Array = bc["f"]
	var w: int = bc["w"]
	var cwn: int = bc["c_when"]
	var csr: int = bc["c_src"]
	var cy0: int = bc["c_y0"]
	var cbo: int = bc["c_bottom"]
	var cp0: int = bc["c_p0"]
	var cp1: int = bc["c_p1"]
	var on: PackedByteArray = bc["on"]
	var ss: PackedByteArray = bc["stair_src"]
	for i in nr:
		var o := i * w
		if cwn >= 0:
			var wk := int(f[o + cwn])
			if wk >= 0 and wk < on.size() and on[wk] == 0:
				continue
		if csr >= 0 and cp0 >= 0 and cp1 >= 0:
			var sk := int(f[o + csr])
			if sk >= 0 and sk < ss.size() and ss[sk] == 1:
				var x0 := minf(f[o + cp0], f[o + cp1])
				var x1 := maxf(f[o + cp0], f[o + cp1])
				var z0 := minf(f[o + cp0 + 1], f[o + cp1 + 1])
				var z1 := maxf(f[o + cp0 + 1], f[o + cp1 + 1])
				var y0 := _fv(f, o, cy0, 0.0)
				var sloped := cbo >= 0 and not is_nan(f[o + cbo])
				if sloped or not _mouth(x0, x1, z0, z1, y0 + MOUTH_SINK):
					_defer(T_BAR << 24 | i, Vector3((x0 + x1) * 0.5, y0, (z0 + z1) * 0.5))
					continue
		_barrier_row(i, s)


## Barrier row i as a closed box into soup sp: from plan point p0 to p1, w thick, from y0 to y1
## (sloped boxes: bottom and top at each end), bottom skipped (it is sunk into its floor).
func _barrier_row(i: int, sp: Soup) -> void:
	var f: PackedFloat32Array = bc["f"]
	var o: int = i * int(bc["w"])
	var cp0: int = bc["c_p0"]
	var cp1: int = bc["c_p1"]
	if cp0 < 0 or cp1 < 0 or is_nan(f[o + cp0]) or is_nan(f[o + cp1]):
		return
	var p0 := Vector2(f[o + cp0], f[o + cp0 + 1])
	var p1 := Vector2(f[o + cp1], f[o + cp1 + 1])
	var w := _fv(f, o, bc["c_w"], 0.0)
	if w <= 0.0 or p0.distance_to(p1) < EPS:
		return
	var y0 := _fv(f, o, bc["c_y0"], 0.0)
	var y1 := _fv(f, o, bc["c_y1"], y0)
	var b0 := y0
	var b1 := y0
	var t0 := y1
	var t1 := y1
	var cbo: int = bc["c_bottom"]
	var cto: int = bc["c_top"]
	if cbo >= 0 and not is_nan(f[o + cbo]):
		b0 = f[o + cbo]
		b1 = f[o + cbo + 1]
	if cto >= 0 and not is_nan(f[o + cto]):
		t0 = f[o + cto]
		t1 = f[o + cto + 1]
	var planted := false
	var ck: int = bc["c_kind"]
	if ck >= 0:
		var k := int(f[o + ck])
		var pl: PackedByteArray = bc["planter"]
		planted = k >= 0 and k < pl.size() and pl[k] == 1
	var u := Vector3(p1.x - p0.x, 0.0, p1.y - p0.y).normalized()
	var sd := Vector3(-u.z, 0.0, u.x)
	var hs := sd * (w * 0.5)
	var a0 := Vector3(p0.x, 0.0, p0.y)
	var a1 := Vector3(p1.x, 0.0, p1.y)
	var l0b := a0 + hs + Vector3(0, b0, 0)
	var l1b := a1 + hs + Vector3(0, b1, 0)
	var l0t := a0 + hs + Vector3(0, t0, 0)
	var l1t := a1 + hs + Vector3(0, t1, 0)
	var r0b := a0 - hs + Vector3(0, b0, 0)
	var r1b := a1 - hs + Vector3(0, b1, 0)
	var r0t := a0 - hs + Vector3(0, t0, 0)
	var r1t := a1 - hs + Vector3(0, t1, 0)
	var top := moss if planted else barrier_top
	sp.q(l0t, l1t, r1t, r0t, _up_n(l0t, l1t, r0t), top)
	sp.q(l0b, l1b, l1t, l0t, sd, barrier_side)
	sp.q(r0b, r1b, r1t, r0t, -sd, barrier_side)
	sp.q(l0b, r0b, r0t, l0t, -u, barrier_side)
	sp.q(l1b, r1b, r1t, l1t, u, barrier_side)
	# a box of a stair hall may reach past its floor's edge over a slot's mouth (the rail across a
	# band's head): it is closed underneath
	var cs: int = bc["c_src"]
	if cs >= 0:
		var sk := int(f[o + cs])
		var cl: PackedByteArray = bc["closed"]
		if sk >= 0 and sk < cl.size() and cl[sk] == 1:
			sp.q(l0b, l1b, r1b, r0b, -_up_n(l0b, l1b, r0b), soffit)

# ------------------------------------------------------------------------------------------
# 11: the stair halls and the palm wells (generic piece tables)

## The start part of every stair hall and well (landings flush with a ledge or street out on its
## tread, lintels, court bridges, the door frames); everything else of band_pieces and
## well_pieces goes to the later stair halls (_defer). Pieces of kind parapet and on_rock pieces
## are never built (barriers; the rock itself).
func _band_and_well_stairs() -> void:
	var keys := ["band_pieces", "well_pieces"]
	for ti in keys.size():
		var pc := _piece_cols(Plan.rows(keys[ti]))
		pcs[ti] = pc
		var nr: int = int(pc.get("n", 0))
		if nr == 0:
			continue
		var f: PackedFloat32Array = pc["f"]
		var w: int = pc["w"]
		var cr: int = pc["c_rect"]
		var ck: int = pc["c_kind"]
		var cor: int = pc["c_on_rock"]
		var k_par: int = pc["k_parapet"]
		var k_lan: int = pc["k_landing"]
		var k_lin: int = pc["k_lintel"]
		for i in nr:
			var o := i * w
			if is_nan(f[o + cr]):
				continue
			var kc := int(f[o + ck]) if ck >= 0 else -1
			if kc >= 0 and kc == k_par:
				continue
			if cor >= 0 and f[o + cor] == 1.0:
				continue
			var x0 := f[o + cr]
			var x1 := f[o + cr + 1]
			var z0 := f[o + cr + 2]
			var z1 := f[o + cr + 3]
			var y0 := _fv(f, o, pc["c_y0"], 0.0)
			var y1 := _fv(f, o, pc["c_y1"], y0)
			if (kc >= 0 and kc == k_lin) or (kc >= 0 and kc == k_lan and _mouth(x0, x1, z0, z1, y1)):
				_piece_row(pc, i, s, st, NAN)
				n_start_pieces += 1
			else:
				_defer((T_BAND if ti == 0 else T_WELL) << 24 | i, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5))
	for cb in Plan.items("court_bridges"):
		if cb is Dictionary:
			_piece_dict(cb, s, st, NAN)
			n_start_pieces += 1
	for li in Plan.items("lintels"):
		if li is Dictionary:
			_piece_dict(li, s, st, NAN)
			n_start_pieces += 1
	_door_frames()


## The columns of a piece table (band_pieces, well_pieces): {n, w, f, c_FIELD, k_KIND, legends}.
func _piece_cols(t: Dictionary) -> Dictionary:
	var pc := {"n": int(t.get("n", 0))}
	if int(pc["n"]) == 0 or Plan.col(t, "rect") < 0:
		pc["n"] = 0
		return pc
	pc["f"] = t["f"]
	pc["w"] = int(t["w"])
	for k in ["rect", "kind", "axis", "y_at_lo", "y_at_hi", "slab", "y0", "y1", "risers", "on_rock"]:
		pc["c_" + k] = Plan.col(t, k)
	for k in ["parapet", "landing", "lintel", "flight"]:
		pc["k_" + k] = Plan.code(t, "kind", k)
	var leg: Dictionary = t.get("legend", {})
	pc["lg_kind"] = leg.get("kind", PackedStringArray())
	pc["lg_axis"] = leg.get("axis", PackedStringArray())
	return pc


## Piece row i of a piece table into the slab soup sp and the steps soup sq.
func _piece_row(pc: Dictionary, i: int, sp: Soup, sq: Soup, fill: float) -> void:
	var f: PackedFloat32Array = pc["f"]
	var o: int = i * int(pc["w"])
	var cr: int = pc["c_rect"]
	var x0 := f[o + cr]
	if is_nan(x0):
		return
	var y0 := _fv(f, o, pc["c_y0"], 0.0)
	_piece(_code_text(f, o, pc["c_kind"], pc["lg_kind"]), x0, f[o + cr + 1], f[o + cr + 2], f[o + cr + 3],
		y0, _fv(f, o, pc["c_y1"], y0), _code_text(f, o, pc["c_axis"], pc["lg_axis"]),
		_fv(f, o, pc["c_y_at_lo"], NAN), _fv(f, o, pc["c_y_at_hi"], NAN), _fv(f, o, pc["c_slab"], slab_default),
		int(_fv(f, o, pc["c_risers"], 0.0)), sp, sq, fill)


## A piece given as a Dictionary (court bridges, lintels, the guild steps) into sp and sq.
func _piece_dict(p: Dictionary, sp: Soup, sq: Soup, fill: float) -> void:
	var r = p.get("rect", null)
	if not (r is Array and r.size() == 4) or p.get("on_rock", false) == true:
		return
	var y0 := _f(p.get("y0", null), _f(p.get("y", null), 0.0))
	_piece(String(p.get("kind", "")), float(r[0]), float(r[1]), float(r[2]), float(r[3]), y0, _f(p.get("y1", null), y0),
		String(p.get("axis", "")), _f(p.get("y_at_lo", null), NAN), _f(p.get("y_at_hi", null), NAN),
		_f(p.get("slab", null), slab_default), int(_f(p.get("risers", null), 0.0)), sp, sq, fill)


## One stair piece by kind: a flight is a closed slab under its stair line with a run of steps on
## it; a parapet is a barrier (skipped); anything else (landing, spine, lintel, a kind the data
## adds later) a closed box, landings with the street floor's tone on top. fill: when a number,
## a flight is solid down to that height (the guild steps on the forecourt) instead of a slab.
func _piece(kind: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, axis: String,
		ylo: float, yhi: float, slab_t: float, risers: int, sp: Soup, sq: Soup, fill: float) -> void:
	if kind == "parapet" or x1 <= x0 + EPS or z1 <= z0 + EPS:
		return
	if kind == "flight" and (axis == "x" or axis == "z") and not is_nan(ylo) and not is_nan(yhi):
		_flight_slab(sp, sq, axis == "x", x0, x1, z0, z1, ylo, yhi, slab_t, risers, fill)
		return
	if not is_nan(fill):
		y0 = minf(y0, fill)
	if y1 <= y0 + EPS:
		return
	_box_in(sp, x0, x1, y0, y1, z0, z1, RAMP, street_top if kind == "landing" else barrier_top, true)


## A flight: the closed slab between its stair line (ylo at the low coordinate of its axis, yhi
## at the high one) and slab_t under it (or down to fill), its top in the stair colour; and, into
## sq, a run of `risers` plain steps whose treads' inner corners lie on the stair line (the noses
## one rise above it, as the stairs kit lays its treads), each closed at both sides.
func _flight_slab(sp: Soup, sq: Soup, ax: bool, x0: float, x1: float, z0: float, z1: float, ylo: float, yhi: float,
		slab_t: float, risers: int, fill: float) -> void:
	var c0 := x0 if ax else z0
	var c1 := x1 if ax else z1
	var e0 := z0 if ax else x0
	var e1 := z1 if ax else x1
	var cdir := Vector3(1, 0, 0) if ax else Vector3(0, 0, 1)    # along the flight's axis
	var edir := Vector3(0, 0, 1) if ax else Vector3(1, 0, 0)    # across it
	var th := slab_t if slab_t > 0.0 else slab_default
	var blo := fill if not is_nan(fill) else ylo - th
	var bhi := fill if not is_nan(fill) else yhi - th
	var a := _ce(ax, c0, e0, ylo)
	var bq := _ce(ax, c1, e0, yhi)
	var cq := _ce(ax, c1, e1, yhi)
	var d := _ce(ax, c0, e1, ylo)
	sp.q(a, bq, cq, d, _up_n(a, bq, d), stair)
	var a2 := _ce(ax, c0, e0, blo)
	var b2 := _ce(ax, c1, e0, bhi)
	var c2 := _ce(ax, c1, e1, bhi)
	var d2 := _ce(ax, c0, e1, blo)
	if is_nan(fill):
		sp.q(a2, b2, c2, d2, -_up_n(a2, b2, d2), soffit)
	_q_tone_in(sp, a2, b2, bq, a, -edir)
	_q_tone_in(sp, d2, c2, cq, d, edir)
	if ylo > blo + EPS:
		_q_tone_in(sp, a2, d2, d, a, -cdir)
	if yhi > bhi + EPS:
		_q_tone_in(sp, b2, c2, cq, bq, cdir)
	if not steps_on or risers < 1:
		return
	# the steps, from the flight's foot (the lower end) up
	var cb := c0
	var yb := ylo
	var ct := c1
	var yt := yhi
	if ylo > yhi:
		cb = c1
		yb = yhi
		ct = c0
		yt = ylo
	var tr := (ct - cb) / float(risers)
	var h := (yt - yb) / float(risers)
	var dn := -cdir if ct > cb else cdir          # the risers face down the flight
	var fd := _face_of(dn)
	var fe0 := _face_of(-edir)
	var fe1 := _face_of(edir)
	for k in risers:
		var u0 := cb + tr * k
		var u1 := u0 + tr
		var ya := yb + h * k
		var yk := ya + h
		var ca := _tone(fd, ya)
		var ck := _tone(fd, yk)
		sq.q4(_ce(ax, u0, e0, ya), _ce(ax, u0, e1, ya), _ce(ax, u0, e1, yk), _ce(ax, u0, e0, yk), dn, ca, ca, ck, ck)
		sq.q(_ce(ax, u0, e0, yk), _ce(ax, u1, e0, yk), _ce(ax, u1, e1, yk), _ce(ax, u0, e1, yk), Vector3.UP, stair)
		sq.t(_ce(ax, u0, e0, ya), _ce(ax, u0, e0, yk), _ce(ax, u1, e0, yk), -edir, _tone(fe0, ya))
		sq.t(_ce(ax, u0, e1, ya), _ce(ax, u0, e1, yk), _ce(ax, u1, e1, yk), edir, _tone(fe1, ya))


## A point in a flight's frame: c along its axis (x when ax, else z), e across it, height y.
func _ce(ax: bool, c: float, e: float, y: float) -> Vector3:
	return Vector3(c, y, e) if ax else Vector3(e, y, c)


## The frames of the band head doors (band_stairs[].layout.door) and of the wells' exit doors
## (wells[].exit.door): two jambs and a head FRAME_W wide round the opening, standing FRAME_OUT
## out of the riser on the door's outer edge and SINK into it.
func _door_frames() -> void:
	for bs in Plan.items("band_stairs"):
		if not (bs is Dictionary and bs.get("layout", null) is Dictionary):
			continue
		var dr = bs["layout"].get("door", null)
		if dr is Dictionary and dr.get("rect", null) is Array and dr.get("y", null) is Array and dr["rect"].size() == 4 and dr["y"].size() == 2:
			var r: Array = dr["rect"]
			_door_frame(float(r[0]), float(r[1]), float(r[2]), float(r[3]), float(dr["y"][0]), float(dr["y"][1]), Plan.out_n(Plan.face_key(bs.get("face", "S"))))
	for wl in Plan.items("wells"):
		if not (wl is Dictionary and wl.get("exit", null) is Dictionary):
			continue
		var dd = wl["exit"].get("door", null)
		if dd is Dictionary and dd.get("x", null) is Array and dd.get("y", null) is Array and dd.get("z", null) != null:
			var z := float(dd["z"])
			_door_frame(float(dd["x"][0]), float(dd["x"][1]), z, z, float(dd["y"][0]), float(dd["y"][1]), Vector3(0, 0, 1))


## One door frame round the opening rect (its long side is the opening, its outer edge the riser
## along out), y0 .. y1.
func _door_frame(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, out: Vector3) -> void:
	if y1 <= y0 + EPS:
		return
	if x1 - x0 >= z1 - z0:
		var zo := z1 if out.z >= 0.0 else z0
		var zi := z0 if out.z >= 0.0 else z1
		var za := minf(zi, zo) - SINK if out.z >= 0.0 else zo - FRAME_OUT
		var zb := zo + FRAME_OUT if out.z >= 0.0 else maxf(zi, zo) + SINK
		_box(x0 - FRAME_W, x0, y0, y1 + FRAME_W, za, zb, RAMP, barrier_top, false)
		_box(x1, x1 + FRAME_W, y0, y1 + FRAME_W, za, zb, RAMP, barrier_top, false)
		_box(x0, x1, y1, y1 + FRAME_W, za, zb, RAMP, barrier_top, true)
	else:
		var xo := x1 if out.x >= 0.0 else x0
		var xi := x0 if out.x >= 0.0 else x1
		var xa := minf(xi, xo) - SINK if out.x >= 0.0 else xo - FRAME_OUT
		var xb := xo + FRAME_OUT if out.x >= 0.0 else maxf(xi, xo) + SINK
		_box(xa, xb, y0, y1 + FRAME_W, z0 - FRAME_W, z0, RAMP, barrier_top, false)
		_box(xa, xb, y0, y1 + FRAME_W, z1, z1 + FRAME_W, RAMP, barrier_top, false)
		_box(xa, xb, y1, y1 + FRAME_W, z0, z1, RAMP, barrier_top, true)


## True when a floor at height y over the plan rect is flush with a level (within MOUTH_Y) and
## lies wholly out on that level's tread on its face (its inner edge at or beyond the riser foot,
## levels.foot): what shows of a stair hall from outside, across its slot's mouth.
func _mouth(x0: float, x1: float, z0: float, z1: float, y: float) -> bool:
	if lv_y.is_empty():
		return false
	var k := lv_y.bsearch(y - MOUTH_Y)
	if k >= lv_y.size() or absf(lv_y[k] - y) > MOUTH_Y:
		return false
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var fc := 0
	var best := -INF
	for i in r_axis.size():
		var ra: Vector2 = r_axis[i]
		var rr := ra.x * cx + ra.y * cz
		if rr > best:
			best = rr
			fc = i
	var fr: PackedFloat32Array = foot_r[fc]
	if k >= fr.size() or is_nan(fr[k]):
		return false
	var rx: Vector2 = r_axis[fc]
	var rmin := minf(rx.x * x0, rx.x * x1) + minf(rx.y * z0, rx.y * z1)
	return rmin >= fr[k] - MOUTH_TOL

# ------------------------------------------------------------------------------------------
# the stair halls after the start (decision 4): groups, slices, meshes

## Hand item (table << 24 | row) to the later stair halls, in the group of the GROUP_CELL cube
## that holds its centre c.
func _defer(item: int, c: Vector3) -> void:
	var key := Vector3i(floori(c.x / GROUP_CELL), floori(c.y / GROUP_CELL), floori(c.z / GROUP_CELL))
	var gi: int = g_index.get(key, -1)
	if gi < 0:
		gi = g_centre.size()
		g_index[key] = gi
		g_centre.append((Vector3(key) + Vector3(0.5, 0.5, 0.5)) * GROUP_CELL)
		g_items.append([])
		g_done.append(0)
		late_left += 1
	g_items[gi].append(item)
	if (item >> 24) != T_BAR:
		n_late_pieces += 1


## One later item into the slab soup sp and the steps soup sq.
func _late_item(item: int, sp: Soup, sq: Soup) -> void:
	var tb := item >> 24
	var i := item & 0xFFFFFF
	if tb == T_BAR:
		_barrier_row(i, sp)
	elif tb == T_BAND or tb == T_WELL:
		_piece_row(pcs[tb], i, sp, sq, NAN)


## sync: every later item now, into the start's soups (one "surfaces", one "stair_steps").
func _late_all() -> void:
	for gi in g_items.size():
		for it in g_items[gi]:
			_late_item(int(it), s, st)
		g_done[gi] = 1
	late_left = 0


## slices: the node that runs one slice per frame, and the node the later meshes hang under.
func _late_start() -> void:
	late_s = Soup.new()
	late_st = Soup.new()
	late_node = Node3D.new()
	late_node.name = "stair_halls"
	b.root.add_child(late_node)
	late_mat = b.mats.get("surface")
	if OS.get_cmdline_user_args().has("--inside-check"):
		twin_mat = _twin_material()
	var sl := Slicer.new()
	sl.name = "stair_hall_slicer"
	sl.shell = self
	b.root.add_child(sl)


## One slice: the nearest unfinished groups' items until SLICE_BUILD_MS, flushing a soup that
## reached its chunk (and at every frame end in the first FAST_FRAMES slices). True when all are in.
func _slice_frame() -> bool:
	if not is_instance_valid(late_node):
		return true
	var t0 := Time.get_ticks_usec()
	late_frames += 1
	var order := _late_order()
	var oi := 0
	while true:
		if late_cur < 0:
			while oi < order.size() and g_done[int(order[oi].y)] == 1:
				oi += 1
			if oi >= order.size():
				break
			late_cur = int(order[oi].y)
			late_pos = 0
		var its: Array = g_items[late_cur]
		while late_pos < its.size() and float(Time.get_ticks_usec() - t0) / 1000.0 < SLICE_BUILD_MS:
			_late_item(int(its[late_pos]), late_s, late_st)
			late_pos += 1
		if late_pos >= its.size():
			g_done[late_cur] = 1
			late_left -= 1
			late_cur = -1
		if late_s.size() >= SLAB_CHUNK or late_st.size() >= STEP_CHUNK:
			_late_flush()
		if float(Time.get_ticks_usec() - t0) / 1000.0 >= SLICE_BUILD_MS:
			break
	var all_in := late_left <= 0
	if all_in or late_frames <= FAST_FRAMES:
		_late_flush()
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	late_max_ms = maxf(late_max_ms, ms)
	late_total_ms += ms
	if all_in:
		print("[gardens] shell: stair halls complete, %d pieces in %d frames (%d slab verts, %d step verts, %d meshes; slice max %.2f ms, flush max %.2f ms, all slices %.1f ms)" % [
			n_late_pieces, late_frames, late_verts, late_step_verts, late_meshes, late_max_ms, late_flush_max, late_total_ms])
	return all_in


## The unfinished groups nearest first: Vector2(distance, group) sorted (the camera in the
## region's frame; no camera: from the origin).
func _late_order() -> PackedVector2Array:
	var cam_p := Vector3.ZERO
	var vp := late_node.get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null:
		cam_p = b.root.global_transform.affine_inverse() * cam.global_position
	var order := PackedVector2Array()
	for gi in g_centre.size():
		if g_done[gi] == 0:
			order.append(Vector2(cam_p.distance_to(g_centre[gi]), float(gi)))
	order.sort()
	return order


## The filled later soups as meshes under "stair_halls": the slabs as "surfaces" (a collider and
## a camera wall, like the start's), the steps as "stair_steps".
func _late_flush() -> void:
	var t0 := Time.get_ticks_usec()
	if late_s.size() > 0:
		var holder := Node3D.new()
		holder.name = "part_%d" % late_meshes
		late_node.add_child(holder)
		var mi := MeshInstance3D.new()
		mi.name = "surfaces"
		mi.mesh = late_s.lean()
		mi.material_override = late_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		_twin(mi)
		late_verts += late_s.size()
		late_meshes += 1
		late_s.clear()
	if late_st.size() > 0:
		late_step_verts += late_st.size()
		_steps_mesh(late_st, late_node, "stair_steps_%d" % late_meshes)
		late_meshes += 1
		late_st.clear()
	late_flush_max = maxf(late_flush_max, float(Time.get_ticks_usec() - t0) / 1000.0)


## The steps of soup sq as a lean mesh named nm under parent: no collider (not "surfaces").
func _steps_mesh(sq: Soup, parent: Node, nm: String) -> void:
	if sq.size() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = sq.lean()
	mi.material_override = b.mats.get("surface")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if twin_mat == null and OS.get_cmdline_user_args().has("--inside-check"):
		twin_mat = _twin_material()
	_twin(mi)


## With --inside-check, a mesh made after the check's one pass gets its magenta back-face twin.
func _twin(mi: MeshInstance3D) -> void:
	if twin_mat == null or mi.mesh == null:
		return
	var tw := MeshInstance3D.new()
	tw.name = "inside_check"
	tw.mesh = mi.mesh
	tw.material_override = twin_mat
	tw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(tw)


## The magenta back-face material of tower/regions/env.gd _inside_check (copied).
func _twin_material() -> Material:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nvoid vertex() { POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z -= 2e-6 * POSITION.w; }\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat

# ------------------------------------------------------------------------------------------
# the painted sky mesh, the report

## The halls' painted skies as their own mesh "hall_sky" (surface material, unshaded colours,
## not copied as a collider and not twinned by the inside check), under the region's root.
func _sky_mesh() -> void:
	if sky.size() == 0:
		return
	var g = GeoBuffer.new()
	sky.into(g)
	var mi := MeshInstance3D.new()
	mi.name = "hall_sky"
	mi.mesh = g.to_mesh()
	mi.material_override = b.mats.get("surface")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(mi)


func _tally(kind: String) -> void:
	counts[kind] = s.size() - _mark
	_mark = s.size()
	var now := Time.get_ticks_usec()
	times[kind] = float(now - _tmark) / 1000.0
	_tmark = now


## One line: vertices by kind, the build time, and what the data's own count (game.counts)
## expects; a second with the time by part and the stair halls' state.
func _report(ms: float) -> void:
	var parts: Array = []
	var tparts: Array = []
	var total := 0
	for k in counts:
		parts.append("%s %d" % [k, counts[k]])
		total += int(counts[k])
	for k in times:
		tparts.append("%s %.1f" % [k, times[k]])
	var gc = Plan.table("game").get("counts", null) if game_state == "fresh" else null
	var sv = gc.get("shell_verts", null) if gc is Dictionary else null
	var want := ""
	if sv is Dictionary and not sv.is_empty():
		want = "; the data expects cells %s, exposed %s, soffits %s, barriers %s" % [
			_count(sv, "cells"), _count(sv, "exposed"), _count(sv, "soffits"),
			_count(sv, "barriers_railway" if rail_on and sv.has("barriers_railway") else "barriers")]
	print("[gardens] shell %s: %d verts (%s) built in %.1f ms; own tone %.2f (hall skies %.2f, the host's loop %.2f); game tables %s; railway %s%s" % [
		Plan.preset(), total, ", ".join(parts), ms, k_tone, k_sky, Plan.host_tone(), game_state, "on" if rail_on else "off", want])
	var nlate := 0
	for it in g_items:
		nlate += (it as Array).size()
	print("[gardens] shell %s: ms by part (%s); plan form %s; stair halls: mode %s, %d pieces at the start, %d later items in %d groups (%d of them pieces)%s" % [
		Plan.preset(), ", ".join(tparts), Plan.plan_form(), mode, n_start_pieces, nlate, g_items.size(), n_late_pieces,
		", building after the start" if late_left > 0 and mode == "slices" else ""])


## A count of the data as an integer text ("?" when absent).
func _count(d: Dictionary, key: String) -> String:
	var v = d.get(key, null)
	return str(int(v)) if v is float or v is int else "?"

# ------------------------------------------------------------------------------------------
# helpers

## A closed box x0..x1, y0..y1, z0..z1 into the start soup. side: a plain colour, or alpha 0 for
## the face tone ramp; top: the top's colour; bottom: draw the bottom (SOFFIT) too.
func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, side: Color, top: Color, bottom: bool) -> void:
	_box_in(s, x0, x1, y0, y1, z0, z1, side, top, bottom)


## _box into soup sp.
func _box_in(sp: Soup, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, side: Color, top: Color, bottom: bool) -> void:
	if x1 <= x0 + EPS or y1 <= y0 + EPS or z1 <= z0 + EPS:
		return
	sp.q(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP, top)
	if bottom:
		sp.q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN, soffit)
	var quads := [
		[Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(1, 0, 0)],
		[Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(-1, 0, 0)],
		[Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3(0, 0, 1)],
		[Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(0, 0, -1)],
	]
	for qd in quads:
		if side.a > 0.0:
			sp.q(qd[0], qd[1], qd[2], qd[3], qd[4], side)
		else:
			_q_tone_in(sp, qd[0], qd[1], qd[2], qd[3], qd[4])


## A wall in the tone ramp of the face its normal turns to.
func _q_tone(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3) -> void:
	_q_tone_in(s, p0, p1, p2, p3, nn)


func _q_tone_in(sp: Soup, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nn: Vector3) -> void:
	var f := _face_of(nn)
	sp.q4(p0, p1, p2, p3, nn, _tone(f, p0.y), _tone(f, p1.y), _tone(f, p2.y), _tone(f, p3.y))


## The face (0..3) whose outward normal is nearest to n's horizontal part.
func _face_of(n: Vector3) -> int:
	var best := 0
	var bd := -INF
	for i in face_dir.size():
		var d: float = n.dot(face_dir[i])
		if d > bd:
			bd = d
			best = i
	return best


func _tone(f: int, y: float) -> Color:
	var t := clampf((y - y_lo) / (y_hi - y_lo), 0.0, 1.0)
	return (tone_lo[f] as Color).lerp(tone_hi[f], t)


func _tone_n(n: Vector3, y: float) -> Color:
	return _tone(_face_of(n), y)


## A colour ramp [at the springing sf, at the crest sf + R] at height y.
func _ramp(cols: Array, sf: float, R: float, y: float) -> Color:
	return (cols[0] as Color).lerp(cols[1], clampf((y - sf) / maxf(R, EPS), 0.0, 1.0))


## A tread's colour: a street floor where level m is a street on some face and the rect reaches out
## to that street's outer edge, else a ledge (dark, as every face looking up). (A cell at a corner
## can reach further out on the next face, so the face is not taken from the rect's middle.)
func _tread4(x0: float, x1: float, z0: float, z1: float, m: int) -> Color:
	if m < 0 or m >= street_face.size() or int(street_face[m]) < 0:
		return ledge_top
	var ra: Vector2 = r_axis[int(street_face[m])]
	var out := maxf(ra.x * x0, ra.x * x1) + maxf(ra.y * z0, ra.y * z1)
	return street_top if out >= float(street_edge[m]) - STREET_TOL else ledge_top


## True when point p lies inside a hall: in its front_rect, between its floor and its crest, and
## under its arch.
func _in_hall(p: Vector3) -> bool:
	if p.y < hall_y.x - EPS or p.y > hall_y.y + EPS:
		return false
	for h in halls_in:
		if p.y < float(h[1]) - EPS or p.y > float(h[2]) + EPS:
			continue
		var fr: Array = h[0]
		if p.x < float(fr[0]) - EPS or p.x > float(fr[1]) + EPS or p.z < float(fr[2]) - EPS or p.z > float(fr[3]) + EPS:
			continue
		var dx := p.x - float(h[3])
		var dy := p.y - float(h[5])
		if dy <= 0.0 or dx * dx + dy * dy <= float(h[4]) * float(h[4]) + EPS:
			return true
	return false


## The springing line of a hall (gable.spring_y, else vault.spring_y); NAN if neither.
func _spring(h: Dictionary) -> float:
	var g = h.get("gable", {})
	if g is Dictionary and g.get("spring_y", null) != null:
		return float(g["spring_y"])
	var v = h.get("vault", {})
	if v is Dictionary and v.get("spring_y", null) != null:
		return float(v["spring_y"])
	return NAN


## The normal of the plane through a, b, c, turned to look up.
func _up_n(a: Vector3, bb: Vector3, c: Vector3) -> Vector3:
	var n := (bb - a).cross(c - a).normalized()
	if n == Vector3.ZERO:
		return Vector3.UP
	return n if n.y >= 0.0 else -n


func _on_mountain(r: Array) -> bool:
	return plinth_top.size() == 4 and _inside(r, plinth_top)


## True when plan rect r lies inside plan rect o.
func _inside(r: Array, o: Array) -> bool:
	return float(r[0]) >= float(o[0]) - EPS and float(r[1]) <= float(o[1]) + EPS and float(r[2]) >= float(o[2]) - EPS and float(r[3]) <= float(o[3]) + EPS


func _touches_tower(r: Array) -> bool:
	for tw in Plan.items("towers"):
		if tw is Dictionary and tw.get("rect", null) is Array and tw["rect"].size() == 4:
			var t: Array = tw["rect"]
			if float(r[0]) <= float(t[1]) + EPS and float(r[1]) >= float(t[0]) - EPS and float(r[2]) <= float(t[3]) + EPS and float(r[3]) >= float(t[2]) - EPS:
				return true
	return false


func _same_rect(a: Array, c: Array) -> bool:
	if a.size() != 4 or c.size() != 4:
		return false
	for i in 4:
		if absf(float(a[i]) - float(c[i])) > 0.01:
			return false
	return true


func _f(v, def: float) -> float:
	return def if v == null else float(v)


## Column c of the row at offset o of a row table's floats; def when the table has no such column
## (c < 0) or the row holds none there (NaN).
func _fv(f: PackedFloat32Array, o: int, c: int, def: float) -> float:
	if c < 0:
		return def
	var v := f[o + c]
	return def if is_nan(v) else v


## The text of a code column (c < 0 or an empty code: "").
func _code_text(f: PackedFloat32Array, o: int, c: int, lg: PackedStringArray) -> String:
	if c < 0:
		return ""
	var k := int(f[o + c])
	return lg[k] if k >= 0 and k < lg.size() else ""


func _v3(v) -> Vector3:
	if v is Array and v.size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO
