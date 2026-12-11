extends RefCounted
## THE PLAN of the open world (statics only). Other scripts preload this; do not instantiate.
##
## Axes: x east, d = depth NORTH, world z = -d, y up. The city is centred on the origin.
## Grid of COLS x ROWS lots of LOT m, side canyons SIDE m, one main canyon MAIN m running
## east-west between row index MAIN_AFTER_ROW - 1 and MAIN_AFTER_ROW (rows "3" and "4").
## Lot names: column letter A..H (west to east) + row number 1..6 (north to south).
## LAYERS (the vertical model): ONE tall stack of LAYER_COUNT walkable layers. layer_y(0) = 0;
## the gap above layer i is LAYER_STEPS[i] * tune.layer_gap (uneven on purpose). Below layer 0
## the towers run down tune.depth metres to the ground (ground_y()); a cloud deck (bank 0) far
## down hides where the city ends. Above the top layer the crowns rise into a thin veil (bank 1).
## Thirds of the stack are the zones: 0 lower, 1 middle, 2 top.
## Which lot carries which layers, its stair doors and lift shafts: gen/massing.gd.

const LookParams = preload("res://openworld/look_params.gd")

const LOT := 120.0
const SIDE := 30.0          # side canyon width
const MAIN := 90.0          # main canyon width, runs east-west
const COLS := 8             # A..H, west to east
const ROWS := 6             # 1..6, NORTH to south (row index 0 = row "1" = northmost)
const MAIN_AFTER_ROW := 3   # the main canyon lies between row index 2 and 3
const EYE := 1.7
const OUTER_RINGS := 3
const LAYER_COUNT := 8
const LAYER_STEPS := [1.0, 0.8, 1.25, 0.9, 1.2, 0.85, 1.1]   # gap above layer i, x tune.layer_gap
const SPAWN_LAYER := 3
## The spawn stands on a guaranteed bridge across the main canyon between C3 and C4 (it exists
## at SPAWN_LAYER and at the top layer): the centre of column C, the middle of the main canyon.
const SPAWN_X := -225.0
## Hand-built lots (openworld/lots/**, installed by gen/city_gen.gd): the generator leaves them
## empty (spec type "handbuilt": no solids, no layers; no decks, stairs, lifts, docks, labels,
## figures, and no bridge lands on them). The hand-built walkway sits on layer_y(SPAWN_LAYER).
## D3 and F3 (user decisions, 2026-12-01): whole buildings from their own scenes, installed by
## openworld/lots/buildings/ (list: openworld/lots/handbuilt.gd BUILDINGS), ground to mast, no
## walkways, decks or bridges on them yet. D3 = the casino tower (scene "tower"); F3 = the newspaper
## house THE COURIER (scene "press"), two lots east of it on the north side of the main canyon:
## F3's generated tower carried only three stair-door runs on its east face (L3-L5) that no
## bridge reached, so the spawn network loses nothing.
## F4 (user decision, 2026-12-01): the MERIDIAN department store with STATION WEST at its foot
## (scene "station"), across the main canyon from THE COURIER, its front turned north to face it;
## its bridge at L4 lands on the Courier's doorstep. F4's generated tower was capped at L4 and
## carried one deck there.
## E2 and E3 (user decisions, 2026-12-04): E2 = VALMONT (scene "valmont"), a fixed building now,
## front south; E3 = THE PLAZA (scene "plaza"): a public square at L2 (the level of STATION WEST)
## on a low podium, and on it an L-shaped flight garage whose roof at L4 is the flight deck shared
## by the casino (D3) and VALMONT (E2), with short necks to their entrances. E3's generated tower
## carried walkways at L2-L5 (stairs, doors, two docks, a shop) that no bridge reached.
## THE POLICE (user decision, 2026-12-09: "move the police station a bit further away since this is
## more high society", and earlier: still visible from the starting area): the police headquarters
## CENTRAL (scene "police", BUILDINGS "police") stands OUTSIDE the grid, in the outer city east of
## column H, on three lots of column POLICE_COL in rows 1-3 (index POLICE_ROW - 1 .. POLICE_ROW + 1):
## the tower in the middle lot, the depot's flanks north and south of it, front west onto the side
## canyon, the south flank's end on the main canyon line (which runs on east through the outer
## city). The outer city (gen/backdrop_outer.gd) leaves those three lots empty (police_lot()).
## POLICE_COL 9 = two columns east of H, about 660 m from the start on MERIDIAN's forecourt (F4);
## its head and POLICE letters stand against the sky over the east of the city. Change the column
## here and only here. (2026-12-04 to 2026-12-09 it stood on H1-H2-H3, about 400 m from the start,
## right behind the rich quarter; those lots are generated towers again, as before.)
const POLICE_COL := 9
const POLICE_ROW := 1
## THE HIGH-SOCIETY STREET (2026-12-09, a proposal: the owner has not signed it off yet): six
## single-building scenes on their lots (openworld/lots/handbuilt.gd BUILDINGS): C4 the hotel (front
## north) and C3 the opera (front south) facing each other across the main canyon on the spawn axis,
## G3 the exchange (front south, main canyon), F2 the auction house (front west), D2 the club (front
## east, onto the Kreuzung avenue), B2 the apartments (front south; B2 keeps its name "Mordhaus").
## With C3 and C4 both hand-built the spawn bridges are planned but not built (spawn_bridge_built()):
## the opera's footbridge THE PROMENADE (opera/regions/promenade.gd) takes the L4 one's place.
const HANDBUILT_LOTS := ["D4", "E4", "D3", "F3", "F4", "E2", "E3", "C4", "C3", "G3", "F2", "D2", "B2"]
## Hand-built lots the depth dressing still rolls as their generated towers for the main canyon's
## viaducts and free towers (gen/backdrop_depth.gd by_gen), so adding them re-rolls nothing there.
## C3, C4, G3 (2026-12-09, the street above): a viaduct that would land on one of them is rolled but
## not built, the free towers in front of their fronts are kept clear (TOWER_KEEP_CLEAR).
const DEPTH_AS_GENERATED := ["C3", "C4", "G3"]
## CANYON KEEP-CLEAR (user decision, 2026-12-01): plan rectangles (x, d, width, depth) in which no
## free canyon tower (gen/backdrop_depth.gd _free_towers) may stand: the main canyon under the F3 /
## F4 bridge, where one looks down through the bridge's opening at STATION WEST's concourse (scene
## "station", regions/concourse.gd). A tower that would stand there is still rolled (same random
## draws, same place in the list), only not built, so the rest of the seed-1 city is unchanged.
## 2026-12-09 (the street, a proposal): the whole main canyon between the opera (C3) and the hotel
## (C4), and its north half in front of the exchange (G3).
const TOWER_KEEP_CLEAR := [Rect2(190.0, -46.0, 70.0, 92.0), Rect2(-285.0, -46.0, 120.0, 92.0), Rect2(315.0, 0.0, 120.0, 46.0)]


## True when a free canyon tower's footprint [x0, x1, d0, d1] touches a TOWER_KEEP_CLEAR rectangle.
## The far skyline (gen/backdrop_far.gd) leaves these (x, d) rects empty: the
## Mail Yard west of the city (openworld/lots/handbuilt.gd YARD_AT) with its short link stubs, and
## the corridor of its rail viaduct / tube trunk A from there to the outer city's edge.
const FAR_KEEP_CLEAR := [Rect2(-4315.0, -380.0, 1715.0, 1280.0), Rect2(-2600.0, -120.0, 1200.0, 240.0)]
## THE GARDENS (scene "gardens", openworld/lots/handbuilt.gd BUILDINGS "gardens"): the stepped garden
## mountain off the grid north of the city. GARDENS_CENTRE = its axis (x, d); its foot at L2 is
## GARDENS_BASE m square (gardens/plan.gd BASE). That square plus one side canyon all round is
## GARDENS_RECT: the outer city leaves every lot that touches it empty (gen/backdrop_outer.gd).
const GARDENS_CENTRE := Vector2(150.0, 795.0)
const GARDENS_BASE := 570.0
const GARDENS_RECT := Rect2(GARDENS_CENTRE - Vector2.ONE * (GARDENS_BASE * 0.5 + SIDE), Vector2.ONE * (GARDENS_BASE + 2.0 * SIDE))
const GARDENS_AT := Vector3(GARDENS_CENTRE.x, 0.0, -GARDENS_CENTRE.y)   ## world z = -d


static func tower_keep_clear(f: Array) -> bool:
	var r := Rect2(float(f[0]), float(f[2]), float(f[1]) - float(f[0]), float(f[3]) - float(f[2]))
	for k: Rect2 in TOWER_KEEP_CLEAR:
		if k.intersects(r):
			return true
	return false
## Per-lot overrides of the upper setback rule (gen/massing.gd _upper_setback): "k" = the gap
## above layer k it sits in, "y" = an exact height, "w"/"e"/"s"/"n" = setback (m) of that face,
## "off" = no setback. Type and footprint below the setback stay as generated.
## The Kreuzung avenue (scene 1's place in D4 / E4 looks north up the D|E canyon from L4): every
## generated lot north of the place along the D|E canyon (D1, D2, E1-E3) steps back hard from it
## just above L4's deck (in the L4-L5 gap), so the avenue opens upward into a wide notch of haze,
## far crowns and red sky, like the painting's, seen from anywhere along it. (D3 is the hand-built
## casino tower now: its own stepped tiers, no setback entry.)
const SETBACKS := {
	"E3": {"k": 3, "w": 30.0, "e": 0.0, "s": 10.0, "n": 0.0},
	"D2": {"k": 3, "e": 58.0, "w": 0.0},
	"E2": {"k": 3, "w": 30.0, "e": 0.0},
	"D1": {"k": 3, "e": 58.0, "w": 0.0},
	"E1": {"k": 3, "w": 40.0, "e": 0.0},
}
## Per-lot cap on the walkable layers: the highest layer INDEX a lot may carry. The tower is cut
## off with a flat stepped roof in the gap above that layer (gen/massing.gd _cap_top).
## D1 / E1 stop at L6 (user decision, 2026-12-01): they stand at the far end of the Kreuzung
## avenue, and carrying L7-L8 made their walls rise into the sky notch seen from scene 1's place.
## The neighbours of the two hand-built buildings (user decision, 2026-12-01: lower the neighbours
## so the casino tower in D3 and THE COURIER in F3 stand clear; the two buildings, lot size and
## canyon widths unchanged): between and beside them E3 / G3, north of them C2-G2, across the main
## canyon F4. Left alone: C3 / C4 (the spawn bridge's lots always carry the spawn and the top
## layer), G4 ("Hangar" carries L8); E3 stops at L5 because "Kreuzung" carries L5 there.
## H3 stops at L5 (2026-12-09, with the police's move out of the grid, see POLICE_COL): its tower
## stood in the sightline from the start on MERIDIAN's forecourt to the police's watch head.
## B3 stops at L4 (a PROPOSAL of 2026-12-10, street-lots study, not signed off; the owner's 2026-12-01
## precedent "lower the neighbours"): its stepped tower (top about 843) stood right in front of THE
## MONTFORT's south front (B2, the apartments), across the 30 m cross street, so the front was only
## seen at a grazing angle. Cut in the L4-L5 gap (about 276, a plain crown to about 293), it is a low
## block in front of THE MONTFORT the way THE PLAZA (E3) is in front of VALMONT. B3 carries L1-L4 only,
## so its decks, stairs and bridges stay as generated; only the upper tower goes. The gain is for
## FLYING players only (main canyon at x -375, y 330-470: the whole tower, door to lit head); on foot
## the front is seen from B3's own L4 walkway on its north face (x -396..-364, d 150..156), which the
## cap does not touch. A cap at L5 ("B3": 4, crown about 383) was tried: same picture at y 470, but at
## y 330 it hides the lower half of THE MONTFORT, so L4.
const LAYER_CAPS := {"D1": 5, "E1": 5,
	"E3": 4, "G3": 3, "C2": 4, "D2": 4, "E2": 4, "F2": 4, "G2": 4, "F4": 3, "H3": 4, "B3": 3}
const SPAWN_D := 0.0
## START POSE (user decision, 2026-12-01: "make the start point be roughly near the first
## scene"): the game starts, and H returns, at scene 1's own camera inside the hand-built place
## in D4 / E4 (openworld/lots/handbuilt.gd DROP_X / DROP_D), START_EYE above the place's walkway
## on START_LAYER, looking north up the D|E canyon (START_YAW degrees right of north), in the
## default style lens. At the default tuning: --pose=0,249.2,137,0. The spawn bridge C3-C4
## (SPAWN_*) stays as generated geometry, it is just no longer the start.
const START_X := 0.0
const START_D := -137.0
const START_LAYER := SPAWN_LAYER
const START_EYE := 5.2          ## scene 1's camera height above its walkway (scripts/builder.gd CAM.y)
const START_YAW := 0.0
const SPAWN_BRIDGE_W := 6.0
## "layers": walkable layer indices 0..LAYER_COUNT-1. A hand-built lot only takes the NAME (HUD);
## its layers drive nothing there (no decks, docks, figures or labels on hand-built lots).
## Kasino: D3 is the casino tower (hand-built, user decision 2026-12-01); G1 keeps its generated
## district tower (L7 / L8 decks and docks) as it was.
const DISTRICTS := {
	"Kreuzung": {"lots": ["E3", "D4", "E4"], "layers": [2, 3, 4]},
	"Kasino": {"lots": ["D3", "G1"], "layers": [6, 7]},
	"Mordhaus": {"lots": ["B2"], "layers": [4]},
	"Maschinenhalle": {"lots": ["B5", "C5"], "layers": [0, 1]},
	"Hangar": {"lots": ["G4"], "layers": [1, 4, 7]},
	"Zeitung": {"lots": ["F3"], "layers": []},   # THE COURIER (hand-built): the name only (HUD)
	"Kaufhaus": {"lots": ["F4"], "layers": []},   # MERIDIAN and STATION WEST (hand-built): the name only (HUD)
}

const PITCH := LOT + SIDE                                    # 150
const X0 := -(COLS * LOT + (COLS - 1) * SIDE) * 0.5           # -585 (west edge)
const D_TOP := (ROWS * LOT + (ROWS - 2) * SIDE + MAIN) * 0.5  # 465 (north edge)
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## The police tower lot's centre (POLICE_COL, POLICE_ROW) in world coordinates (x, 0, z = -d), for
## openworld/lots/handbuilt.gd BUILDINGS (= lot_rect(POLICE_COL, POLICE_ROW)'s centre; row 2 lies
## north of the main canyon, so no MAIN offset).
const POLICE_AT := Vector3(X0 + POLICE_COL * PITCH + LOT * 0.5, 0.0, -(D_TOP - POLICE_ROW * PITCH - LOT * 0.5))

## layer_gap = base spacing of the walkable layers (m), depth = how far the towers run down
## below layer 0 to the ground, veil_up = how far above the top layer the upper veil sits,
## decor = 0 show / 1 hide / 2 highlight the decoration-only buildings.
## bank_* = the deep haze bank (bank(0)); the upper veil uses fixed fractions of it.
## Live tuning values. Command line: --ow-layer_gap=100, --ow-depth=600, --ow-seed=3, --ow-labels=0, ...
## Clouds (gen/clouds.gd), one translucent deck per haze bank, placed by bank(i): OFF by default
## for now (to be refined later; the haze banks do the job alone), --ow-clouds=1 turns them on, cloud_cover 0..1 (share of the deck that is cloud, the rest are gaps),
## cloud_height = how far the billows rise above the bank centre (m), cloud_scale = big lobe size
## (m), cloud_density = extinction per m inside the cloud (opacity), --ow-perf prints the GPU time.
## base_density and below_* (haze below the viewer: extra density, offset under the eye, ramp)
## default to openworld/look_params.gd FOG (the hand-built lots pre-compensate against those).
## OUTSKIRTS (gen/haze.gd set_outskirts, every frame from the camera, outskirts()): the open
## places outside the grid get clearer air. t = 0 inside the grid and up to out_near m outside its
## rectangle (exactly the city values), smoothstep to t = 1 at out_far m; at t = 1 the base density
## is x out_density, the below-the-viewer density x out_below and the fog cap out_max.
## --ow-out_density=1 --ow-out_below=1 --ow-out_max=0.7 = the city's fog everywhere (old look).
static var tune := {"layer_gap": 80.0, "depth": 450.0, "veil_up": 180.0, "decor": 0, "bank_density": 0.03, "bank_half": 200.0, "bank_soft": 190.0,
		"base_density": float(LookParams.FOG["density"]), "below_density": (LookParams.FOG["below"] as Vector4).x,
		"below_off": (LookParams.FOG["below"] as Vector4).y, "below_ramp": (LookParams.FOG["below"] as Vector4).z, "seed": 1, "labels": true, "dump": false,
		"clouds": false, "cloud_cover": 0.55, "cloud_height": 45.0, "cloud_scale": 260.0, "cloud_density": 0.02, "perf": false,
		"out_density": 0.4, "out_below": 0.2, "out_max": 0.6, "out_near": 250.0, "out_far": 1000.0}
static var _inited := false


## Once per process: apply --ow-<key>=<value> overrides from the command line.
static func init_once() -> void:
	if _inited:
		return
	_inited = true
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--ow-"):
			continue
		var kv := a.substr(5).split("=", true, 1)
		var k: String = kv[0]
		var v: String = kv[1] if kv.size() > 1 else "1"
		if not tune.has(k):
			push_warning("[plan] unknown tuning key --ow-%s" % k)
			continue
		match typeof(tune[k]):
			TYPE_BOOL:
				tune[k] = not (v.to_lower() in ["0", "false", "off", "no"])
			TYPE_INT:
				tune[k] = int(v)
			_:
				tune[k] = float(v)
	print("[plan] tune ", tune)


## (x, d) extent of the 8 x 6 grid: x -585..585, d -465..465.
static func city_rect() -> Rect2:
	var w := COLS * LOT + (COLS - 1) * SIDE
	var h := ROWS * LOT + (ROWS - 2) * SIDE + MAIN
	return Rect2(X0, -D_TOP, w, h)


## Outskirts factor of a world position (only x and z count): 0 inside the grid and up to
## tune.out_near m outside city_rect(), smoothstep to 1 at tune.out_far m outside it.
static func outskirts(p: Vector3) -> float:
	var r := city_rect()
	var d := -p.z
	var dx := maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0)
	var dd := maxf(maxf(r.position.y - d, d - r.end.y), 0.0)
	var out := Vector2(dx, dd).length()
	var n := float(tune["out_near"])
	var f := maxf(float(tune["out_far"]), n + 1.0)
	return smoothstep(n, f, out)


## position = (x_min, d_min), size = (LOT, LOT). Valid outside the grid too (same pitch;
## rows north of 0 and south of ROWS-1 continue without a second main canyon).
static func lot_rect(c: int, r: int) -> Rect2:
	var x_min := X0 + c * PITCH
	var d_max := D_TOP - r * PITCH
	if r >= MAIN_AFTER_ROW:
		d_max -= MAIN - SIDE
	return Rect2(x_min, d_max - LOT, LOT, LOT)


## "D3"; "" outside the grid.
static func lot_name(c: int, r: int) -> String:
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return ""
	return LETTERS[c] + str(r + 1)


## (c, r) of the grid lot containing the point, (-1, -1) in a canyon or outside the grid.
static func lot_at(x: float, d: float) -> Vector2i:
	var c := int(floor((x - X0) / PITCH))
	var r: int
	var split := D_TOP - MAIN_AFTER_ROW * PITCH + SIDE   # north edge of the main canyon (45)
	if d >= split - MAIN * 0.5:   # north half
		r = int(floor((D_TOP - d) / PITCH))
	else:
		r = MAIN_AFTER_ROW + int(floor((split - MAIN - d) / PITCH))
	if c < 0 or c >= COLS or r < 0 or r >= ROWS:
		return Vector2i(-1, -1)
	if lot_rect(c, r).has_point(Vector2(x, d)):
		return Vector2i(c, r)
	return Vector2i(-1, -1)


## Highest layer index the lot may carry (LAYER_COUNT - 1 unless LAYER_CAPS names it).
static func layer_cap(c: int, r: int) -> int:
	return clampi(int(LAYER_CAPS.get(lot_name(c, r), LAYER_COUNT - 1)), 0, LAYER_COUNT - 1)


## Lots taken at run time by a hand-built building that can be moved between lots in game
## (openworld/lots/handbuilt.gd, BUILDINGS entries with "lots"): the generator leaves them empty too.
static var extra_handbuilt: Array = []


## True for the three outer-city lots the police takes (POLICE_COL, rows POLICE_ROW - 1 ..
## POLICE_ROW + 1): gen/backdrop_outer.gd builds nothing there.
static func police_lot(c: int, r: int) -> bool:
	return c == POLICE_COL and absi(r - POLICE_ROW) <= 1


## True for the hand-built lots (HANDBUILT_LOTS, plus the run-time ones in extra_handbuilt).
static func is_handbuilt(c: int, r: int) -> bool:
	var n := lot_name(c, r)
	return HANDBUILT_LOTS.has(n) or extra_handbuilt.has(n)


## False when both lots of the spawn bridge (SPAWN_X's column, either side of the main canyon) are
## hand-built: the generator still plans it (same decisions everywhere else) but builds no mesh,
## pole or figure for it (gen/emit_decks.gd, actors/figures.gd).
static func spawn_bridge_built() -> bool:
	var c := int(floor((SPAWN_X - X0) / PITCH))
	return not (is_handbuilt(c, MAIN_AFTER_ROW - 1) and is_handbuilt(c, MAIN_AFTER_ROW))


## True for an outer-city lot that touches GARDENS_RECT (always false on the grid).
static func gardens_lot(c: int, r: int) -> bool:
	if c >= 0 and c < COLS and r >= 0 and r < ROWS:
		return false
	return lot_rect(c, r).intersects(GARDENS_RECT)


## District name of a grid lot, "" if none.
static func district_of(c: int, r: int) -> String:
	var n := lot_name(c, r)
	if n == "":
		return ""
	for k in DISTRICTS:
		if (DISTRICTS[k]["lots"] as Array).has(n):
			return k
	return ""


## Height of walkable layer i (0..LAYER_COUNT-1). Layer 0 is at y 0.
static func layer_y(i: int) -> float:
	var g := float(tune["layer_gap"])
	var y := 0.0
	for k in clampi(i, 0, LAYER_COUNT - 1):
		y += float(LAYER_STEPS[k]) * g
	return y


## Index of the layer nearest to height y.
static func layer_at(y: float) -> int:
	var best := 0
	var bd := INF
	for i in LAYER_COUNT:
		var dd := absf(layer_y(i) - y)
		if dd < bd:
			bd = dd
			best = i
	return best


## "L1" .. "L8" (1-based for people).
static func layer_label(i: int) -> String:
	return "L%d" % (clampi(i, 0, LAYER_COUNT - 1) + 1)


## Third of the stack a layer belongs to: 0 lower, 1 middle, 2 top.
static func zone_of(i: int) -> int:
	return clampi(int(floor(float(clampi(i, 0, LAYER_COUNT - 1)) * 3.0 / float(LAYER_COUNT))), 0, 2)


static func zone_name(z: int) -> String:
	return ["lower", "middle", "top"][clampi(z, 0, 2)]


static func top_y() -> float:
	return layer_y(LAYER_COUNT - 1)


## The ground, tune.depth below layer 0. Never meant to be seen from the layers.
static func ground_y() -> float:
	return -float(tune["depth"])


## Walkable layer indices of the lot's district, [] if none.
static func district_layers(c: int, r: int) -> Array:
	var k := district_of(c, r)
	if k == "":
		return []
	return (DISTRICTS[k]["layers"] as Array).duplicate()


## Cloud / haze bank i: (y_centre, half thickness, density per m, soft edge).
## 0 = the deep cloud deck two thirds of the way down to the ground: a thick bank with a long
##     soft ramp (bank_half / bank_soft / bank_density), so the towers fade gradually on the way
##     down and the ground under it is never seen. Its centre is also the cloud deck's centre.
## 1 = the thin veil veil_up above the top layer (fixed fractions of bank 0's values).
static func bank(i: int) -> Vector4:
	var half := float(tune["bank_half"])
	var dens := float(tune["bank_density"])
	var soft := minf(float(tune["bank_soft"]), half)
	if i <= 0:
		# keep the ground inside / below the bank whatever the depth
		var c := ground_y() * 0.67
		half = minf(half, absf(c) - 10.0)
		return Vector4(c, maxf(half, 10.0), dens, clampf(soft, 1.0, maxf(half, 10.0)))
	return Vector4(top_y() + float(tune["veil_up"]), 45.0, dens * 0.08, 35.0)


## Stable non-negative hash of tune.seed and the lot (also for lots outside the grid).
static func lot_seed(c: int, r: int) -> int:
	var h: int = int(tune["seed"]) * 0x9E3779B1 + c * 0x85EBCA6B + r * 0xC2B2AE35
	h = (h ^ (h >> 16)) * 0x7FEB352D
	h = (h ^ (h >> 15)) * 0x846CA68B
	h = h ^ (h >> 16)
	return h & 0x7FFFFFFF
