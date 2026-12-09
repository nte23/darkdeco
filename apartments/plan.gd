extends RefCounted
## THE PLAN of scene "apartments": THE MONTFORT, the city's dearest apartment house, the house of
## the murder flat 14B. One building at the open world's scale (lot B2, front SOUTH onto the
## B2|B3 cross street). Statics only; every other script of the scene preloads this file.
## Brief (a proposal to the owner, not his decision): screenshots/citypass/_data/street/apartments.md
## in the main checkout; the row: BIBLE.md beside it. Decisions and open points: apartments/NOTES.md.
##
## DESIGN
##   name / purpose ......... THE MONTFORT, apartment house ("MONTFORT" only at the door, nowhere
##                            else). Tagline: "Good address. Bad night."
##   lore ................... Forty two-floor flats, a doorman, a residents' garage, servants on the
##                            back stair. Flat 14B (the murder room, scene `interior`, the clock
##                            stopped at 11:50) is high on the front; its lamp still burns: the one
##                            window nobody switched off. "The lift the murderer took."
##   silhouette ............. THE ORIEL TOWER ON A MANSARD BLOCK. A broad base (+-56) to L4, a broad
##                            block L4..L5 under a dark two-pitch mansard, out of it a slim tower
##                            (70 wide, 60 above L6, 42 deep) whose whole front is FIVE canted
##                            ORIELS (giant vertical prisms, the strongest verticals of the row),
##                            ending FLAT in an open roof-garden PERGOLA: the oriels stop at the
##                            garden parapet (L8 + 3) and their heads rise as slim posts (4 wide)
##                            to a heavy lintel (L8 + 24..28), beams 2 x 2 on top (to 598) run back
##                            to a back lintel; red sky shows between the posts. Tank house to 600.
##                            The oriels start on the cornice at L5 + 4 (not L4 + 20 as briefed:
##                            the L4..L5 plinth is the door's storey); centres 0, +-11, +-22.
##                            The only slim tower of the six; the only oriel front; the only pergola.
##   signature features ..... 1. the five oriels (8 wide, 6 proud of the stone between them).
##                            2. THE ONE WINDOW: oriel 4 (x +11) at L7 + 12, one pane lit hot with
##                               its shade a quarter down; the rest of the oriel glass dark.
##                            3. the pergola crown with the garden's faint warm glow behind posts.
##                            4. the doorman's canopy at L4 with MONTFORT (8 m) on it, and the lit
##                               glass stair column in the centre oriel above the door (L5..L6).
##   human-scale places ..... THE RICH DOOR, L4 (244), front (south): a 30 x 66 square-headed hole in
##                              the block's plinth with three nested reveals, the door 6 x 14 at
##                              its back, the canopy 48 x 10 in front with MONTFORT on it, the lit
##                              glass stair column in the centre oriel straight above.
##                            THE DROP-OFF TERRACE, L4, front: the base's roof strip 112 x 14 in
##                              front of the block; the clear LANDING PAD 16 x 10 east of the
##                              canopy (pad_rect()); the rest filled later (planters, lamps, the
##                              doorman's box, a car). Rails on the open edges (later pass).
##                            TRADESMEN'S AND SERVANTS' DOOR, L2 (80), front: a 14 x 22 stepped hole
##                              in the base at x -30; a railed ledge 20 x 8 on corbels (8 m is the
##                              most a 30 m side canyon allows).
##                            RESIDENTS' GARAGE, L1 (0), WEST face: a mouth 40 x 16, 8 deep, under a
##                              hood slab; an apron 20 x 8 (side canyon limit) for the cars.
##                            THE ROOF GARDEN, L8 (568): inside the pergola, the tank house behind.
##   the lift ............... ONE shaft on the EAST: a deep LIFT COURT cut into the base, the block
##                            and the mansard (x 35..56, d -34..-6, open from L1 to the sky); on its
##                            back wall a proud SPINE (x 29..37, d -28..-12) runs from L1 to L8 + 8
##                            with the dark SLOT 8 wide x 4 deep (lift_slot()) for the lit cab.
##                            Stops: L1 (garage), L2 (servants), L4 (lobby), L7 + 12 (14B), L8
##                            (garden). The tallest lift of the row.
##   downstairs ............. L2 tradesmen's door (front), L1 garage (west), the lift; below L1 the
##                            TRUNK: core +-54, three stepped buttress piers a face, into the haze.
##   what is lit ............ the murder pane (hot), 3-4 dim panes in the oriels (later), the stair
##                            column, the door and its reveals, the canopy's underside and MONTFORT,
##                            the terrace lamps, the garden glow, the servants' door, the garage
##                            office and one bay, the lift cab. Everything else dark stone. Lit
##                            share well under the casino's: the story is told by one window.
##   faces .................. south: the oriels, the door, the terrace (the composition).
##                            east: the lift court and spine, top to bottom (one composition).
##                            west: the garage mouth below, the servants' stair stack up the tower.
##                            north: the tower's back with one full-height light-well slot.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0.
## The FRONT is the SOUTH face (toward -d, world +z). Installed front south: local = world.
## HEIGHTS only through OpenPlan.layer_y (defaults: ground -450, L1 0, L2 80, L3 144, L4 244,
## L5 316, L6 412, L7 480, L8 568). Solids inside +-60 m; named add-ons (canopy, ledge, apron)
## at most 8 m into the 30 m side canyons round B2.
##
## PARTS (pass 1 builds them all in regions/massing.gd, one marked section each; split later):
##   base   ground_y() .. layer_y(L4)   trunk + buttresses, base, garage mouth, L2 door, terrace,
##                                       the lower lift court and spine
##   block  layer_y(L4) .. mansard_top() the block, the rich door's hole and reveals, the cornice,
##                                       the two-pitch mansard (the block leaves the tower open)
##   tower  layer_y(L5) .. layer_y(L8)  tower A (+-35) to L6, tower B (+-30) to L8, the oriels,
##                                       the glass, the one window, the upper spine and slot
##   crown  layer_y(L8) .. top_y()      oriel posts, lintels, beams, garden, tank house
##   front  add-ons                     canopy, MONTFORT, terrace furniture, ledge, apron, rails
## Seams: L4 (base | block), L5 (block | tower), L8 (tower | crown). Each part closes its own top
## and bottom. Build time target under 3 s in the open world.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "MONTFORT"
const LOT := 120.0
const PROUD := 3.0

## Shared face colours (no fog in the design scene: the colours on screen).
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const EDGE := Color("#6f8b93")
const TEAL := Color("#3c5764")          ## the city's haze teal: the stone's light end
const GLASS_DARK := Color("#141d22")    ## the oriels' unlit glass
const SLATE := Color("#151f25")         ## the mansard's slate (darker than any wall)

## Layers (indices into OpenPlan.layer_y).
const L1 := 0
const L2 := 1
const L4 := 3
const L5 := 4
const L6 := 5
const L7 := 6
const L8 := 7

## ---- base and trunk
const HALF_BASE := 56.0        ## the base L1..L4, and the block
const HALF_A := HALF_BASE      ## (fly_cam.gd aims at this)
const HALF_TRUNK := 54.0       ## the trunk core ground..L1
const BUTTRESS_T := [-34.0, 0.0, 34.0]   ## along each face
const BUTTRESS_W := 9.0
const BUTTRESS_OUT := [5.0, 2.0]          ## proud of the trunk core: lower, upper step (upper flush with the base)
const BUTTRESS_STEP_Y := -230.0           ## the step, as an offset from layer_y(L1)
const BASE_PIER_T := [-14.0, 14.0]        ## front and back piers of the base (plus the corner pylons)
const BASE_PIER_W := 6.0
const BASE_PIER_OUT := 2.0
const SIDE_PIER_D_WEST := [-34.0, 34.0]  ## side piers L1..L5 (the garage mouth between them)
const SIDE_PIER_D_EAST := [30.0]         ## (the lift court is the east face's composition)
const PYLON_W := 9.0           ## corner pylons of the base and block
const PYLON_OUT := 2.0

## ---- the drop-off terrace and the landing pad (L4, front)
const TERRACE_D := 14.0        ## the base's front strip left open in front of the block
const PAD := Vector2(16.0, 10.0)          ## clear landing rectangle (x, d)
const PAD_X := 36.0            ## its centre x (east of the canopy)

## ---- the block (L4..L5) and the mansard
const CORNICE_H := 4.0
const CORNICE_OUT := 1.5
const MANSARD_LOW_H := 34.0    ## the steep lower pitch, from the cornice top
const MANSARD_LOW_IN := 9.0    ## < the court's south piece depth (9.5)
const MANSARD_UP_H := 12.0     ## the shallow upper pitch (only behind the tower)
const MANSARD_UP_IN := 14.0

## ---- the rich door (L4, front, in the block's plinth, on x 0)
const DOOR_FRAME := Vector2(30.0, 66.0)   ## the hole: width, height
const DOOR_HOLE_D := 9.0                  ## its depth
const DOOR_REVEALS := 3                   ## nested reveals stepping in
const DOOR_REVEAL_STEP := 2.0             ## each reveal: in by this on each side and on the head
const DOOR := Vector2(6.0, 14.0)          ## the door at the back
const CANOPY := Vector3(48.0, 10.0, 2.0)  ## width (x), out (d), thickness
const CANOPY_Y := 14.0                    ## underside above L4
const SIGN_H := 8.0                       ## MONTFORT letters on the canopy

## ---- the tower
const HALF_TOWER_A := 35.0     ## L5..L6
const HALF_TOWER_B := 30.0     ## L6..L8 (sides set back, front unbroken)
const TOWER_FRONT := -42.0     ## the front pier plane (= the block's front)
const TOWER_CORE := -40.0      ## the stone between the oriels, 2 m back
const TOWER_BACK := 0.0
const WELL_W := 8.0            ## the light-well slot on the back, full height
const WELL_D := 3.0

## ---- the oriels
const ORIEL_N := 5
const ORIEL_PITCH := 11.0      ## centres x 0, +-11, +-22
const ORIEL_W := 8.0
const ORIEL_OUT := 4.0         ## proud of TOWER_FRONT (6 proud of the core)
const ORIEL_FACE_W := 5.2      ## the canted front face
const ORIEL_Y0 := 4.0          ## the oriels start this far above layer_y(L5) (on the cornice)
const MURDER_ORIEL := 3        ## index 0..4 west to east: x +11
const MURDER_Y := 12.0         ## the one window's sill above layer_y(L7)
const MURDER_PANE := Vector2(4.0, 10.0)

## ---- the crown
const POST_H := 28.0           ## the oriel heads rise this far above L8
const POST_W := 4.0            ## the posts above L8: the oriel heads, slimmed to open the colonnade
const LINTEL_H := 4.0          ## the front and back lintels joining the post heads
const BEAM := 2.0              ## the beams running north-south on the lintels
const BACK_POST_D := 4.0       ## back posts at d -BACK_POST_D..0
const TANK := Vector3(16.0, 14.0, 32.0)   ## the tank house: width, depth, height (back half)
const PARAPET_H := 3.0

## ---- the lift (east)
const COURT_X0 := 35.0         ## the lift court: x COURT_X0..HALF_BASE, d COURT_D
const COURT_D := Vector2(-34.0, -6.0)
const SPINE_X := Vector2(29.0, 37.0)
const SPINE_D := Vector2(-28.0, -12.0)
const SLOT_W := 8.0            ## along d, centred on the spine
const SLOT_DEPTH := 4.0
const SPINE_HEAD := 8.0        ## the machine head above L8
const LIFT_STOPS := [0, 1, 3]  ## layers; plus murder_y() and layer_y(L8)

## ---- the L2 door (front) and the garage (west)
const L2_DOOR_X := -30.0
const L2_DOOR := Vector2(14.0, 22.0)
const L2_DOOR_D := 4.0
const L2_LEDGE := Vector2(20.0, 8.0)
const GARAGE := Vector2(40.0, 16.0)       ## mouth: width (d), height, centred on d 0, at L1
const GARAGE_D := 8.0
const GARAGE_HOOD := Vector2(4.0, 3.0)    ## hood slab: out, thickness
const APRON := Vector2(20.0, 8.0)         ## along d, out (x)


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func entry_y() -> float:
	return layer_y(L4)


static func cornice_top() -> float:
	return layer_y(L5) + CORNICE_H


static func mansard_low_top() -> float:
	return cornice_top() + MANSARD_LOW_H


static func mansard_top() -> float:
	return mansard_low_top() + MANSARD_UP_H


static func oriel_y0() -> float:
	return layer_y(L5) + ORIEL_Y0


static func post_top() -> float:
	return layer_y(L8) + POST_H


static func top_y() -> float:
	return maxf(post_top() + BEAM, layer_y(L8) + TANK.z)


static func murder_y() -> float:
	return layer_y(L7) + MURDER_Y


static func block_front() -> float:
	return -HALF_BASE + TERRACE_D


static func oriel_x(i: int) -> float:
	return (float(i) - float(ORIEL_N - 1) * 0.5) * ORIEL_PITCH


## The oriel's plan outline (x, d), counter-clockwise seen from above, at centre x.
static func oriel_outline(x: float) -> PackedVector2Array:
	var hw := ORIEL_W * 0.5
	var hf := ORIEL_FACE_W * 0.5
	var dc := TOWER_CORE
	var df := TOWER_FRONT - ORIEL_OUT
	var dk := df + 2.0                     # where the straight sides turn into the cant
	return PackedVector2Array([
		Vector2(x - hw, dc), Vector2(x - hw, dk), Vector2(x - hf, df),
		Vector2(x + hf, df), Vector2(x + hw, dk), Vector2(x + hw, dc)])


## The clear landing pad on the terrace: Rect2 in (x, d).
static func pad_rect() -> Rect2:
	return Rect2(PAD_X - PAD.x * 0.5, -HALF_BASE, PAD.x, PAD.y)


## The rich door's hole on the block front: Rect2 in (x, y).
static func door_rect() -> Rect2:
	return Rect2(-DOOR_FRAME.x * 0.5, entry_y(), DOOR_FRAME.x, DOOR_FRAME.y)


## The lift slot: [x0, x1, d0, d1, y0, y1] (open toward +x).
static func lift_slot() -> Array:
	var dc := (SPINE_D.x + SPINE_D.y) * 0.5
	return [SPINE_X.y - SLOT_DEPTH, SPINE_X.y, dc - SLOT_W * 0.5, dc + SLOT_W * 0.5, layer_y(L1), layer_y(L8)]


## The lift stops (y of each landing).
static func lift_stop_ys() -> Array:
	var out: Array = []
	for i in LIFT_STOPS:
		out.append(layer_y(i))
	out.append(murder_y())
	out.append(layer_y(L8))
	return out


## The unlit stone's height gradient: [y, extra brightness] stops (Light.stone).
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [layer_y(L1), 0.0], [layer_y(L4), 0.25], [layer_y(L6), 0.6], [top_y(), 0.95]]


## The unlit stone at p with outward normal n: the height gradient, a step toward the city's teal
## with height, a small lift on faces turned to the sky side. Faces looking up or down: DEEP.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	var k := clampf((p.y - layer_y(L1)) / (top_y() - layer_y(L1)), 0.0, 1.0)
	return Light.stone(base.lerp(TEAL, 0.08 + 0.22 * k), n, p.y, stone_lift(), 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
