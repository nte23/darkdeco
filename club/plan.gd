extends RefCounted
## THE PLAN of scene "club": THE QUORUM, the members' club of the high-society street (open-world
## lot D2, front turned EAST onto the Kreuzung avenue, facing VALMONT's west flank). A hero building
## in the family of the casino tower (tower/) and THE COURIER (press/).
## Statics only; every other script of the scene preloads this file. Brief:
## C:/code/darkdeco/screenshots/citypass/_data/street/club.md (the street's row: BIBLE.md there).
## Decisions, open points and the later passes' work list: club/NOTES.md.
##
## DESIGN
##   name / purpose ......... THE QUORUM, a members' club. No name on the building, only a bronze
##                            Q medallion (10 m) in the gate arch's keystone. "Members only.
##                            Minutes never kept."
##   lore (two lines) ....... The men who own the city (mayor, commissioner, judges, the casino's,
##                            VALMONT's and the newspaper's owners) dine here in private rooms; cars
##                            drive in through the gate so nobody sees who arrives. After midnight
##                            the cellar is a speakeasy behind a tobacconist's shop, the detective's
##                            way in (speakeasy -> service lift -> the loggia: who dined with whom).
##   silhouette ............. THE MONOLITH UNDER ONE CORNICE: one sheer, almost blind square block
##                            (+-52) with NO setback, from L1 to 380, capped by one massive
##                            overhanging cornice slab (to +-60, 380 .. 396) on a continuous two-
##                            step bed (no separate corbels: NOTES.md decision 2). The only building of the street that does not step. Below
##                            L1 a broader trunk (+-56) with two buttresses a face into the haze.
##   signature features ..... 1. the monolith itself: blind stone, a strong height ramp, lighter
##                               edge strips on the corners; two faces without openings above L2.
##                            2. the cornice: one giant shadow band 8 m out.
##                            3. THE LOGGIA under it: five tall narrow lit openings on the front,
##                               three round the corner on the local-west face, a free square pier
##                               at the corner; lit warm from inside: the "lantern" of the crown.
##                            4. the GATE ARCH (40 x 76, three reveals) with its drive-in court
##                               glowing at the back; the Q medallion in the keystone (later pass).
##   human-scale places ..... a. THE GATE, L4 (rich door, layer_y(3)), front (local SOUTH = world
##                               EAST): the arch, two pylons flanking it, an 8 m apron slab with
##                               rails on its side edges, the court behind (28 wide x 24 deep,
##                               coffered soffit at L4 + 60), the members' door 6 x 12 at its back
##                               under a lit glass column 6 x 30.
##                            b. THE LANDING = the court floor: a clear 16 x 10 bay (court_bay()),
##                               roofed, walled on three sides; the open edge is the arch.
##                            c. THE TOBACCONIST + speakeasy door, L2, front, west of the gate: a
##                               shop recess 12 x 10 on a railed ledge 20 x 8 on coved corbels.
##                            d. THE COAL AND CELLAR DOCK, L1, back (local NORTH = world WEST): a
##                               hooded bay 20 x 12, a deck 24 x 8 on truss brackets; the kitchen
##                               flue rises above it as one broad channel to a blunt head under the
##                               cornice (the back's one composition).
##                            e. THE LOGGIA floor at loggia_floor_y() (members at the balustrade).
##   what is lit ............ the loggia (both faces), the court (door, glass column, its walls and
##                            soffit), later: the grille, the medallion's uplight, two torcheres on
##                            the apron, the tobacconist and the speakeasy lamp, the dock lamp, the
##                            skylight (dim), the lift cab, ONE pair of window runs (east face).
##                            The least lit hero of the row on purpose, well under the casino.
##   downstairs ............. L2: tobacconist + unmarked speakeasy door (front). L1: coal and
##                            cellar dock (back). Trunk: plain, two buttresses a face.
##   the lift ............... ONE dark slot 8 x 4 on the local-EAST face (world NORTH), lift_slot(),
##                            stops L1 (dock), L2 (speakeasy), L4 (court service door), the loggia.
##   parts and seams ........ see PARTS below.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The building's axis is
## x = 0, d = 0. The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## Installed with front EAST: local south = world EAST, local west = world SOUTH (toward the
## casino and the Kreuzung place), local north = world WEST, local east = world NORTH.
##
## HEIGHTS come from the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for L1..L8),
## never as plain numbers. Defaults: ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412.
## Top: cornice_y1() = L5 + 80 = 396 (below VALMONT's grand terrace at L6).
##
## SIZE: lot 120 m; solids inside +-60. Add-ons into the canyons (all faces are on 30 m side
## canyons here): at most 8 m: the apron (front), the L2 ledge (front), the dock deck (back).
##
## PARTS (one region file and one owner each; flat seams; each closes its own top and bottom):
##   foot   ground_y() .. foot_y1() (= L1)     trunk + buttresses               regions/massing.gd FOOT
##   block  L1 .. loggia_y0() (332)            the sheer block, the gate arch and court, pylons,
##                                             the L2 shop, the dock and flue, the lift slot       BLOCK
##   top    loggia_y0() .. cornice_y1()         the loggia, the beam, corbels, cornice, inward roof,
##                                             skylight                                            TOP
##   front  add-ons (later pass): grille leaves, apron rails, torcheres, medallion, shop front.
##   Until the split, all of them are sections of regions/massing.gd (helpers in club/solid.gd).

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const PROUD := 3.0             ## how far piers / ribs may stand proud of a tier's half width

## Shared face colours (no fog in the design scene: these are the colours on screen).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const TEAL := Color("#3c5764")        ## the city's haze teal: the stone's light end

## Layers (indices into OpenPlan.layer_y).
const DOCK_LAYER := 0          ## L1: the coal dock, the foot | block seam
const SHOP_LAYER := 1          ## L2: the tobacconist + speakeasy door
const GATE_LAYER := 3          ## L4: THE RICH DOOR, the court, the landing
const TOP_LAYER := 4           ## L5: the cornice is measured from here

## Half widths (m).
const HALF_FOOT := 56.0        ## the trunk ground .. L1
const BUTTRESS_W := 10.0       ## two a face, centred at +-BUTTRESS_T
const BUTTRESS_T := 28.0
const BUTTRESS_OUT := 4.0      ## proud of the trunk (to +-60)
const HALF_A := 52.0           ## THE BLOCK (fly_cam.gd and views.py aim with it)
const CORNER_W := 12.0         ## the corner pylons of the block (= the loggia's free corner pier): the monolith's verticals ...
const CORNER_OUT := 3.0        ## ... stand this far proud of it
const BASE_H := 10.0           ## the block's base course at L1, BASE_OUT proud
const BASE_OUT := 1.5
const HALF_CORNICE := 60.0     ## the cornice slab: 8 m overhang

## Heights above / below the top layer (L5).
const CORNICE_ABOVE := 80.0    ## cornice top = L5 + 80 = 396
const CORNICE_H := 16.0        ## cornice slab 380 .. 396 (brief: 12; 16 so the cap reads at 600 m)
const LOGGIA_H := 48.0         ## the loggia part: 332 .. 380 (sill, openings, beam)
const LOGGIA_SILL := 6.0       ## 332 .. 338: the balustrade course; the loggia floor is at 338
const LOGGIA_BEAM := 10.0      ## 370 .. 380: the heavy beam under the cornice (in the cornice's painted shadow)
const LOGGIA_DEPTH := 10.0     ## the gallery, measured from the block face
const LOGGIA_OPEN_W := 6.0     ## opening width (brief: 4; 6 so it reads at 600 m)
const LOGGIA_PIER_W := 5.0
const LOGGIA_PIER_D := 2.5     ## the piers' depth from the face (shallow: the glow shows from 45 deg)
const LOGGIA_FRONT_N := 5      ## openings on the front (from the local-west corner eastward)
const LOGGIA_WEST_N := 3       ## openings on the local-west face (from the south corner north)
const CORBEL_W := 6.0          ## UNUSED since pass 1 (teeth read as a castle; NOTES.md 2) ...
const CORBEL_T := [-36.0, -18.0, 0.0, 18.0, 36.0]
const CORBEL_H := 10.0         ## ... two steps, the beam's height
const ROOF_DROP := 10.0        ## the four roof planes fall inward from the cornice top ...
const HALF_SKYLIGHT := 15.0    ## ... to the lead skylight 30 x 30

## THE GATE (front, L4): a round arch in three reveals, the court behind.
const ARCH_W := 40.0           ## outer opening; the reveals step in REVEAL_STEP a side ...
const ARCH_H := 76.0           ## ... crown above the door layer; spring = crown - ARCH_W / 2
const REVEAL_STEP := 3.0       ## each reveal 3 m narrower a side and 3 m deeper
const REVEALS := 3
const COURT_W := 28.0          ## = ARCH_W - 2 x (REVEALS - 1) x REVEAL_STEP
const COURT_D := 24.0          ## behind the last reveal
const COURT_H := 60.0          ## the coffered soffit at L4 + 60
const BAY := Vector2(16.0, 10.0)   ## the clear landing bay on the court floor (x, d)
const DOOR := Vector2(6.0, 12.0)   ## the members' door at the court's back wall ...
const COLUMN := Vector2(6.0, 30.0) ## ... and the lit glass column above it
const PYLON_W := 8.0           ## two pylons flanking the arch, L2 .. loggia_y0()
const PYLON_GAP := 2.0         ## between the arch's outer edge and the pylon
const PYLON_OUT := 1.5
const APRON_W := 44.0          ## the doorstep slab in front of the arch, L4
const APRON_OUT := 8.0
const APRON_T := 3.0           ## its thickness; two stepped brackets under it

## THE TOBACCONIST (front, L2), west of the gate.
const SHOP_X := Vector2(-48.0, -36.0)  ## the shop recess (x range); the speakeasy door east of it
const SHOP_H := 10.0
const SHOP_DEPTH := 3.0
const LEDGE_X := Vector2(-50.0, -30.0) ## the railed ledge 20 x 8 at L2
const LEDGE_OUT := 8.0

## THE COAL AND CELLAR DOCK (back, L1) and the flue.
const DOCK_BAY_W := 20.0
const DOCK_BAY_H := 12.0
const DOCK_BAY_DEPTH := 6.0
const HOOD_OUT := 4.0
const DOCK_DECK_W := 24.0
const DOCK_DECK_OUT := 8.0
const FLUE_W := 12.0
const FLUE_OUT := 3.0
const FLUE_HEAD_W := 16.0
const FLUE_HEAD_OUT := 5.0
const FLUE_HEAD_H := 16.0      ## the blunt head under the loggia part's seam

## THE LIFT: one slot on the local-east face (+x), d range LIFT_D, LIFT_DEPTH deep.
const LIFT_D := Vector2(-24.0, -16.0)
const LIFT_DEPTH := 4.0


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## Seam foot | block (L1).
static func foot_y1() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


static func dock_y() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


static func shop_y() -> float:
	return OpenPlan.layer_y(SHOP_LAYER)


## THE RICH DOOR's layer (L4).
static func gate_y() -> float:
	return OpenPlan.layer_y(GATE_LAYER)


static func cornice_y1() -> float:
	return OpenPlan.layer_y(TOP_LAYER) + CORNICE_ABOVE


static func cornice_y0() -> float:
	return cornice_y1() - CORNICE_H


## Seam block | top: the loggia part starts here.
static func loggia_y0() -> float:
	return cornice_y0() - LOGGIA_H


static func loggia_floor_y() -> float:
	return loggia_y0() + LOGGIA_SILL


static func loggia_open_y1() -> float:
	return cornice_y0() - LOGGIA_BEAM


static func arch_crown_y() -> float:
	return gate_y() + ARCH_H


static func arch_spring_y() -> float:
	return arch_crown_y() - ARCH_W * 0.5


static func court_top_y() -> float:
	return gate_y() + COURT_H


## Reveal k (0 = outer): [half width, d front, d back].
static func reveal(k: int) -> Array:
	var hw := ARCH_W * 0.5 - REVEAL_STEP * k
	var d0 := -HALF_A + REVEAL_STEP * k
	return [hw, d0, d0 + REVEAL_STEP]


## The court: x range, d range.
static func court_d0() -> float:
	return -HALF_A + REVEAL_STEP * REVEALS


static func court_d1() -> float:
	return court_d0() + COURT_D


## The clear landing bay on the court floor: Rect2 in (x, d).
static func court_bay() -> Rect2:
	var c := court_d0() + COURT_D * 0.5
	return Rect2(-BAY.x * 0.5, c - BAY.y * 0.5, BAY.x, BAY.y)


## The loggia openings: [[t0, t1], ...] along the face's own t; front: x from the west corner
## eastward; west face: d from the south corner northward. The first pier is the free corner pier.
static func loggia_openings(n: int) -> Array:
	var out := []
	var t := -HALF_A + CORNER_W
	for i in n:
		out.append([t, t + LOGGIA_OPEN_W])
		t += LOGGIA_OPEN_W + LOGGIA_PIER_W
	return out


## The unlit stone's height ramp (Light.stone stops [y, extra brightness]): the strongest ramp of
## the row (the monolith's only ornament), dark into the haze, light under the cornice.
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [foot_y1(), -0.05], [gate_y(), 0.25], [cornice_y0(), 0.85], [cornice_y1(), 0.95]]


## The unlit stone at point p with outward normal n, for a base colour (WALL / WALL_X / PIER).
## Faces looking up or down are DEEP.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	var c := Light.stone(base, n, p.y, stone_lift(), 1.0)
	return c.lerp(TEAL, Light._ramp(teal_mix(), p.y))


## How far the stone leans toward the haze teal with height (as THE COURIER's body): almost none
## in the haze, a clear slate-teal under the cornice, so the blind block reads as lit stone.
static func teal_mix() -> Array:
	return [[ground_y(), 0.0], [foot_y1(), 0.1], [cornice_y0(), 0.5], [cornice_y1(), 0.55]]


## The wall colour for a face: WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
