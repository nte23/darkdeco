extends RefCounted
## THE PLAN of scene "exchange": ONE building, the stock exchange BOURSE, from its lettered lid
## down to the ground, at the open world's true scale (one 120 m lot; meant for lot G3, front
## SOUTH onto the main canyon, THE COURIER (F3) to its west across a 30 m side canyon).
## Statics only; every other script of the scene preloads this file.
## Brief (proposal, not decided by the owner): screenshots/citypass/_data/street/exchange.md and
## the row bible BIBLE.md in the main checkout. Pass log and open points: exchange/NOTES.md.
##
## DESIGN
##   name ................... BOURSE, the city's stock and commodities exchange.
##                            "The city, priced by the minute."
##   lore ................... One trading floor of brokers under one great board, open past
##                            midnight for the overseas markets; THE COURIER next door prints its
##                            prices. The detective reads a crash on the board, follows a tube
##                            message through the cellars and asks the telegraph clerks who sold first.
##   silhouette ............. THE STRONGBOX WITH ITS LID. A full-lot cube (+-56.5 core, piers to 58)
##                            with four sheer 12 x 12 m CORNER PYLONS (fronts at +-60) from the
##                            ground to the flat parapet at L6 + 6 = 418, each split by ONE dark
##                            slot; on the flat top a LID: a pitched DEEP skirt rising from the
##                            parapet edge to a set-back lettered ATTIC (+-44 x, +-40 d, to 458).
##                            From 600 m: the broadest, lowest, flattest block on the canyon; THE
##                            COURIER's tall slab reads beside it. No spire, no dome, no statue.
##   signature features ..... 1 THE BOARD: a dark framed field 60 x 56 m in the front recess
##                              (L4 + 70 .. L4 + 126) with three dot-matrix lines of quotes, 4 m
##                              tall, 16 m apart (moving later: an actor from press/actors/ticker.gd);
##                              under 15 % of the dots lit. The only screen, on the front only.
##                            2 THE LID: BOURSE in 10 m lit capitals on all four attic faces.
##                            3 THE FOUR CORNER PYLONS, full height, each with one dark slot.
##                            4 THE DUCT BUNDLE on the north face: three 3.5 m ducts rising from the
##                              L1 tube works to the parapet, the north face's one composition.
##   human-scale places ..... THE RICH DOOR, L4, south (street) face: a 64 m wide, 12 m deep RECESS
##                              (L4 .. L6 - 12) between two full-height jamb piers; at its back a
##                              SQUARE-HEADED portal 26 x 40 (four stepped reveals later), BOURSE in
##                              9 m letters on the lintel above it, a lit glass column 10 x 14 m above
##                              the lintel running up into the board's frame, two 20 m lamp pylons
##                              at the recess edges. Square on purpose: the row's other doors are arches.
##                            THE LANDING, L4, south: the BROKERS' DOCK cantilevered from the recess
##                              floor 12 m into the main canyon (d -70 .. -58), 32 m wide, on two
##                              stepped brackets; a clear 18 x 10 m car bay; rails on its three open
##                              edges and along the recess floor's open edge, open to the recess.
##                            THE L2 DOOR, south: the TELEGRAPH AND TUBE OFFICE, a public counter in
##                              a 24 x 20 m framed opening (lit shopfront 16 x 8, TELEGRAMS 3 m,
##                              doorway, awning), a railed ledge 24 x 8 m on coved corbels.
##                            THE L1 SERVICE FACE, north (back): the TUBE AND TELEGRAPH WORKS, a
##                              hooded bay 40 x 14 m (relay louvre, cable-vault door), a bond-van
##                              deck 16 m wide reaching 8 m into the side canyon on truss brackets;
##                              the three ducts rise from the hood.
##   the lift ............... ONE dark slot 8 m wide, 4 m deep, on the WEST face (toward THE
##                              COURIER) at d = 0, from L1 to a lift head on the lid; stops L1, L2,
##                              L4, L6 and the ROOF WALK (430, 6 x 10 m between the lift head and the
##                              attic). A lit surround at each stop (later); the cab is the shared
##                              lift module (openworld/lift/).
##   the trunk .............. below L1 (the base course at L1 - 6 .. L1) a calm core +-55 with
##                              two buttress piers per face under the main piers, the pylons running
##                              on sheer: dark, plain, heavy, into the haze. Nothing small down there.
##   side faces ............. ONE composition each, calm stone between:
##                              west: the lift slot between two piers (+ one group of three window
##                                runs beside it, later); east: a tall recessed PANEL 20 x 260 m
##                                between two piers carrying BOURSE as a vertical column of 11 m
##                                letters; north: the duct bundle over the tube works between two piers.
##   what is lit ............ the board's dots, the lettered attic (four faces), the lintel letters,
##                              the portal and its glass column, the dock's kiosk and lamps, the
##                              telegraph office, the tube-works louvre and lamp, the east column,
##                              the lift cab; two or three tall window runs per side face with one lit
##                              group each. Pylons and the body: dark painted stone. Lit share about
##                              the casino's (mid_front 2.71 %, front_full 1.27 %).
##   rejected here .......... a clock (THE COURIER's), a ticker band round the top or body (the
##                              "lit band" rejection), a mast, a dome, a statue, a bull, any pointed
##                              finial, pylon heads standing up as teeth above the parapet.
##
## PARTS AND SEAMS (pass 1 is ONE file, regions/massing.gd, with one marked section per part;
## split later and list the files in scene.gd REGIONS):
##   block (regions/block.gd)  ground_y() .. parapet_y(): trunk, base course, core, pylons, piers,
##                             recess walls, side compositions, ducts, tube works, office, lift slot
##   front (regions/front.gd)  add-ons on the front: portal reveals, lintel letters, glass column,
##                             board frame and field, lamp pylons, dock, kiosk
##   lid   (regions/lid.gd)    parapet_y() .. attic_y1(): skirt, attic, letters, lift head, roof walk
##   nav   (regions/nav.gd)    walkable floors and their rails: dock, office ledge, works deck, roof walk
##   actor (actors/board.gd)   the three moving lines of THE BOARD
## Seams: parapet_y() (418, block | lid). Each part closes its own top and bottom.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0. The
## FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## HEIGHTS only through OpenPlan.layer_y (defaults: ground -450, L1 0, L2 80, L3 144, L4 244,
## L5 316, L6 412, L7 480, L8 568).

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "BOURSE"
const LOT := 120.0
const PROUD := 3.0             ## piers / pylons may stand this far proud of HALF_CORE (to 60)

## Shared face colours (no fog in the design scene: these are the colours on screen).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light (sign letters, the heart of a glow)
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const TEAL := Color("#3c5764")        ## the city's haze teal: the stone's light end
const BOARD_FIELD := Color("#0c1317") ## THE BOARD's dark dot field
const DOT_OFF := Color("#1b2328")     ## an unlit dot on the board

## Layers (indices into OpenPlan.layer_y).
const WORKS_LAYER := 0         ## L1: the tube works (north), the trunk's top, the lift's first stop
const OFFICE_LAYER := 1        ## L2: the telegraph office (south)
const ENTRY_LAYER := 3         ## L4: THE RICH DOOR and the brokers' dock (south)
const ROOF_LAYER := 5          ## L6: the parapet sits PARAPET_UP above it
const LIFT_STOPS := [0, 1, 3, 5]   ## + the roof walk (roof_walk_y())

## Plan (m, half widths from the axis).
const HALF_CORE := 56.5        ## the core walls (plain stone between the piers)
const HALF_PIER := 58.0        ## pier fronts (1.5 proud)
const HALF_PYLON := 60.0       ## corner pylon fronts (3.5 proud of the core, the lot edge)
const PYLON_W := 12.0          ## corner pylons: 12 x 12, from the ground to the parapet
const PYLON_SLOT_W := 2.0      ## one dark slot per pylon (on the south face of the two south
const PYLON_SLOT_D := 1.5      ##   pylons, the north face of the two north ones), full height
const JAMB_X0 := 32.0          ## the front's two jamb piers: x +-(32 .. 38), full height
const JAMB_W := 6.0
const SIDE_PIER_D0 := 10.0     ## east / west faces: two piers at d +-(10 .. 16), full height
const SIDE_PIER_W := 6.0
const NORTH_PIER_X0 := 24.0    ## north face: two piers at x +-(24 .. 30), full height
const NORTH_PIER_W := 6.0

## The top.
const PARAPET_UP := 6.0        ## parapet_y() = L6 + 6 = 418 (flat, the pylons end flush)
const LID_H := 12.0            ## the skirt rises 12 m from the parapet edge to the attic's foot
const ATTIC_HX := 44.0
const ATTIC_HD := 40.0
const ATTIC_H := 40.0          ## attic from the parapet to 458
const LID_LETTER := 10.0       ## BOURSE on the four attic faces

## THE RICH DOOR (front, south), measured from entry_y().
const RECESS_HW := 32.0        ## = JAMB_X0
const RECESS_BACK := 46.0      ## the recess back wall at d = -46 (12 behind the pier fronts)
const RECESS_TOP_BELOW := 12.0 ## the recess head at L6 - 12 = 400; above it the plain head band
const PORTAL_HW := 13.0        ## the square portal 26 x 40, 5 m deep into the back wall
const PORTAL_H := 40.0
const PORTAL_DEPTH := 5.0
const LINTEL_Y := 44.0         ## BOURSE 9 m on the lintel band (L4 + 44 .. + 53)
const LINTEL_LETTER := 9.0
const GLASS_HW := 5.0          ## the lit glass column above the lintel (L4 + 56 .. + 70)
const GLASS_Y0 := 56.0
const BOARD_HW := 30.0         ## THE BOARD: 60 x 56 at L4 + 70 .. + 126, frame 2 m, 1.5 proud
const BOARD_Y0 := 70.0
const BOARD_H := 56.0
const BOARD_FRAME := 2.0
const BOARD_LINE_H := 4.0      ## three dot lines 4 m tall, baselines 16 m apart
const BOARD_LINE_GAP := 16.0
const LAMP_PYLON_H := 20.0     ## two lamp pylons at the recess edges (later pass)

## THE LANDING: the brokers' dock at L4, cantilevered off the recess floor.
const DOCK_HW := 16.0
const DOCK_D := 70.0           ## its outer edge at d = -70 (10 m past the lot edge, 12 past the piers)
const DOCK_THICK := 3.0
const CAR_BAY := Vector2(18.0, 10.0)   ## the clear rectangle (x, d) for the flying car, on the axis
const BRACKET_X := 11.0        ## two stepped brackets under the dock at x +-11, 3 m wide
const BRACKET_W := 3.0
const KERB_H := 1.1            ## massing stand-in for the rails (nav pass replaces it)

## THE L2 DOOR: the telegraph and tube office, front, measured from office_y().
const OFFICE_HW := 12.0        ## framed opening 24 x 20, 3 m deep
const OFFICE_H := 20.0
const OFFICE_DEPTH := 3.0
const LEDGE_OUT := 8.0         ## the railed ledge 24 x 8 in front, on corbels

## THE L1 SERVICE FACE: the tube and telegraph works, north, measured from works_y().
const WORKS_HW := 20.0         ## hooded bay 40 x 14, 4.5 m deep (back wall at d = 52)
const WORKS_H := 14.0
const WORKS_BACK := 52.0
const HOOD_H := 4.0            ## the hood slab over the bay, out to d = 60
const WORKS_DECK_HW := 8.0     ## the bond-van deck: 16 wide, from the bay back to d = 66 (6 past the lot)
const WORKS_DECK_D := 66.0
const DUCT_R := 1.75           ## the three ducts (octagonal), from the hood to the parapet
const DUCT_X := [-9.0, 0.0, 9.0]
const DUCT_D := 58.2

## THE LIFT: one slot on the WEST face.
const LIFT_HW := 4.0           ## 8 m wide (along d), at d = 0
const LIFT_DEPTH := 4.0        ## back wall at x = -(HALF_CORE - 4)
const LIFT_HEAD_H := 20.0      ## the lift head on the lid: parapet .. + 20
const ROOF_WALK := Vector2(6.0, 10.0)   ## (x, d): between the lift head and the attic, at roof_walk_y()

## THE EAST PANEL: a recessed field between the east piers carrying the vertical BOURSE.
const PANEL_HD := 10.0         ## d +-10 (between the piers)
const PANEL_LETTER := 11.0
const PANEL_GAP := 3.0

## THE TRUNK: below the base course.
const BASE_COURSE_H := 6.0     ## L1 - 6 .. L1, at +-59
const BASE_COURSE_HALF := 59.0
const HALF_TRUNK := 55.0
const BUTTRESS_W := 8.0        ## two per face, under the main piers, fronts at 58.5
const BUTTRESS_OUT := 58.5


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func works_y() -> float:
	return OpenPlan.layer_y(WORKS_LAYER)


static func office_y() -> float:
	return OpenPlan.layer_y(OFFICE_LAYER)


static func entry_y() -> float:
	return OpenPlan.layer_y(ENTRY_LAYER)


## Seam block | lid: the flat parapet (418).
static func parapet_y() -> float:
	return OpenPlan.layer_y(ROOF_LAYER) + PARAPET_UP


## The skirt's top / the attic's foot line (430) and the roof walk's floor.
static func lid_y() -> float:
	return parapet_y() + LID_H


static func roof_walk_y() -> float:
	return lid_y()


static func attic_y1() -> float:
	return parapet_y() + ATTIC_H


## The trunk's top (the base course's foot).
static func trunk_y1() -> float:
	return works_y() - BASE_COURSE_H


static func recess_y1() -> float:
	return OpenPlan.layer_y(ROOF_LAYER) - RECESS_TOP_BELOW


static func board_y0() -> float:
	return entry_y() + BOARD_Y0


## Baseline (bottom dot row) of board line i = 0 (top) .. 2.
static func board_line_y(i: int) -> float:
	var mid := board_y0() + BOARD_H * 0.5
	return mid + BOARD_LINE_GAP * float(1 - i) - BOARD_LINE_H * 0.5


## The lift's floors, bottom to top.
static func lift_stop_ys() -> Array:
	var out: Array = []
	for i in LIFT_STOPS:
		out.append(OpenPlan.layer_y(i))
	out.append(roof_walk_y())
	return out


## Keep-outs: the part of the FRONT face the entrance owns (front.gd), (x_min, y_min, x_size, y_size).
static func entry_clear() -> Rect2:
	return Rect2(-RECESS_HW - JAMB_W, entry_y() - 30.0, 2.0 * (RECESS_HW + JAMB_W), recess_y1() - entry_y() + 30.0)


## The unlit stone's soft height gradient (tower/light.gd Light.stone): [y, extra brightness].
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [works_y(), 0.05], [parapet_y(), 0.85], [attic_y1(), 1.0]]


## Unlit stone at p with outward normal n for a base colour; faces looking up or down are DEEP.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


## The wall colour for a face: WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## Recess / reveal stone: the wall stone half way to DEEP.
static func recess_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return stone_col(wall_base(n), p, n).lerp(DEEP, 0.55)
