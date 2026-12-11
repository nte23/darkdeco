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
##   silhouette ............. THE STRONGBOX ON FOUR POSTS, UNDER ITS LID. Four sheer 12 x 12 m
##                            CORNER PYLONS (fronts at +-60, lighter stone toward the haze teal)
##                            from the ground to L6 (412) hold a DARKER BOX (walls at +-54) that is
##                            parted from each pylon by a full-height dark REVEAL 3.5 m wide and
##                            4 m deep (back plane +-50). The pylons and the box end flush at L6.
##                            Above, THE LID, read from 600 m as one heavy attic (pass 5 fix round):
##                            a thin dark SHADOW JOINT (412 .. 415, the box stepped in to +-50), a
##                            heavy RIM course (415 .. 432, +-58), a short DEEP CHAMFER (432 .. 438),
##                            and the lettered ATTIC block (+-52 x, +-50 d, to L7 = 480) with a low
##                            3 m PARAPET; the low hipped roof and its ridge vent sit behind it: two
##                            stacked blocks, no hat. No spire, no dome, no statue, no oversailing
##                            cornice (THE QUORUM's), no teeth.
##   signature features ..... 1 THE BOARD: a dark field 60 x 56 m in a lighter 3 m frame, in the
##                              front recess (L4 + 70 .. L4 + 126) with three dot-matrix lines of
##                              QUOTES (never the name), 4 m tall, 16 m apart, moving at three speeds
##                              inside a window 3 m inside the frame (pass 5: actors/board.gd). The
##                              only screen.
##                            2 THE LID: BOURSE in 10 m lit capitals on the attic's SOUTH (front) face
##                              only (the street's letters rule, pass 5: the west BOURSE went; the
##                              west face carries a calm framed panel like the east one), a low hipped
##                              roof with standing seams and one ridge vent on the attic.
##                            3 THE FOUR CORNER PYLONS, full height, each parted from the box by
##                              its dark reveals (the brief's "one dark slot" per pylon became the
##                              reveals: fewer, stronger verticals).
##                            4 THE DUCT BUNDLE on the north face: three 3.5 m ducts rising from the
##                              L1 tube works to the head band, the north face's one composition.
##   human-scale places ..... THE RICH DOOR, L4, south (street) face (pass 3, regions/door.gd): a 64 m
##                              wide RECESS (back wall at d -44, 10 m behind the walls; L4 .. L6 - 12)
##                              between two broad full-height JAMB PIERS (x +-(32 .. 44.5)); at its
##                              back a SQUARE-HEADED portal, opening 22 x 42 (doors at d -40), framed by
##                              FOUR STEPPED REVEALS (2 m wide, each 1 m prouder than the next inner
##                              one: outer step x +-19, head L4 + 50, front d -48). THE STONE PORTAL
##                              (pass 5): THREE BRONZE DOOR BAYS 6 x 10, each with two LEAVES 2.4 x 4.4
##                              (push bar at 1.05 m) under a bronze TRANSOM and a lit GRILLE (a bronze
##                              fan over the open middle bay, upright bars over the shut, lit-through
##                              side bays); a heavy STONE LINTEL across the opening at L4 + 12 .. + 18
##                              with the small BOURSE (1.5 m) on a bronze plate (the small name, once;
##                              no flat lettered canopy, no lantern posts); two BRONZE TORCH BRACKETS
##                              on the outer step's fronts (x +-18); a closing-prices SLATE and a
##                              DOORMAN at the open bay; two WALL GRAZER troughs at the back wall's foot;
##                              THE GLASS COLUMN x +-5 from the lintel's top up through the portal into
##                              THE BOARD's frame (L4 + 18 .. + 70, glass at d -45); a dark bronze
##                              screen with two fins each side in the portal over the lintel (the two
##                              20 m lamp pylons went in the pass-5 fix round); ONE TALL LIT SLOT on
##                              each jamb's inner face (L4 + 23 .. + 66, framed). Square on purpose: the
##                              row's other doors are arches.
##                            THE BROKERS' APRON, L4, south: a walk 89 x 8 m along the front at L4
##                              (x +-44.5, d -62 .. -54), joining the recess floor, the dock and the
##                              lift's L4 stop at the east jamb. Rails on its open edge (nav pass).
##                            THE LANDING, L4, south: the BROKERS' DOCK off the apron's middle into
##                              the main canyon (to d -70), 32 m wide, 5 m deck edge, on ONE heavy
##                              corbel on the axis (x +-10: a 9 m vertical nose, then a slope 34 m
##                              down to the wall); a clear 18 x 10 m car bay on the axis (x +-9,
##                              d -70 .. -60); two 14 m lamp standards on the dock's outer corners;
##                              the lit QUOTATION KIOSK (pass 5) west of the car bay;
##                              RAILS on the landing's whole open edge (landing_edge(), rail_line():
##                              one run from the west jamb's face round the dock to the east jamb's
##                              face, kerb + bronze bars + posts; open to the recess); walk colliders
##                              in regions/nav.gd. Figures: actors/door_people.gd (five).
##                            THE L2 DOOR, south: the TELEGRAPH AND TUBE OFFICE, a public counter in
##                              a 24 x 20 m framed opening (lit shopfront 16 x 8, TELEGRAMS 3 m,
##                              doorway, awning) on a railed LEDGE (x -12 .. 44.5, 8 m out) that
##                              also serves the lift's L2 stop; two broad stepped corbels.
##                            THE L1 SERVICE FACE, north (back): the TUBE AND TELEGRAPH WORKS, a
##                              hooded bay 40 x 14 m (relay louvre, cable-vault door), a bond-van
##                              deck 16 m wide reaching 6 m past the lot into the side canyon on one
##                              stepped keel; the three ducts rise from the hood.
##   the lift ............... ONE dark slot 8 m wide, 4 m deep, cut into the EAST JAMB PIER of the
##                              front (centre x 38.25, face d -55.5), from L2 - 4 to the recess head
##                              (400). Stops: L2 (the office ledge) and L4 (the apron; its lit
##                              surround on the jamb face is door.gd's, pass 3). No roof stop,
##                              no lift head on the lid. lift_spec() returns the shared module's SPEC
##                              (openworld/lift/lift.gd); the lift pass only wires it up.
##   the trunk .............. below L1 (the base course at L1 - 6 .. L1, +-59) a calm core +-52
##                              with two buttress piers per face under the main piers, the pylons
##                              running on sheer: dark, plain, heavy, into the haze.
##   side faces ............. ONE composition each, calm stone between:
##                              west (toward THE COURIER and the start): THE TRADING-FLOOR
##                                WINDOWS, one 4 m deep channel d +-9 between the west piers, L3 ..
##                                the head band, three 4 m glass runs parted by two 3 m fins and a
##                                spandrel at L5; one lit group high (west_windows_rect());
##                              east: THE STEPPED NICHE, the panel d +-10 sunk 2 m, a second step
##                                d +-5 sunk 2.5 m more, ONE tall slit of glass in its back with
##                                one lit stretch high up to the head band (east_panel_rect()); pass 5: two
##                                narrower lit strips either side of the niche (one loose group); no
##                                letters; on the attic's east face a framed panel with TWO TALL
##                                LIT SLITS (the warm mark seen from the east, lid.gd);
##                              north: the duct bundle over the tube works, collars every 40 m,
##                                ending in a collector box under the head band (north_bundle_rect());
##                                on the attic's north face a framed dark panel (unlit).
##   what is lit ............ the board's dots, the lettered attic (south and west), the portal and
##                              its glass column, the dock's kiosk and lamps, the telegraph office,
##                              the tube-works louvre and lamp, the lift cab; one lit group in the
##                              west windows, the east slit's two stretches. Pylons and the
##                              body: dark painted stone. Lit share about the casino's (mid_front
##                              2.71 %, front_full 1.27 %).
##   rejected here .......... a clock (THE COURIER's), a ticker band round the top or body (the
##                              "lit band" rejection), a mast, a dome, a statue, a bull, any pointed
##                              finial, pylon heads standing up as teeth, an oversailing cornice
##                              (THE QUORUM's), a free-standing lift head or any box on the skirt.
##
## PARTS AND SEAMS (pass 2 split the massing; scene.gd REGIONS = env, block, front, door, landing,
## nav, lid; shared
## helpers in exchange/solid.gd, which every part extends):
##   block (regions/block.gd)  ground_y() .. block_y1(): trunk, base course, core, reveals, pylons,
##                             piers, head band, the west channel, the east niche, the north works,
##                             hood, deck, keel and duct bundle. Everything but the front's carved
##                             pieces (x +-44.5, d < -FRONT_BACK).
##   front (regions/front.gd)  works_y() .. block_y1() on the south face between the jambs' outer
##                             edges: office opening and ledge, recess head, the back wall from the
##                             board's foot up, jambs + lift slot, THE BOARD; the apron and the
##                             brokers' dock on its one corbel (nose + slope).
##   door  (regions/door.gd)   pass 3: entry_y() .. board_y0() inside the recess: the back wall below
##                             the board, the four portal steps, the doors, the bronze screen, the
##                             glass column, the canopy + small BOURSE, the two lamp pylons, the lift's
##                             L4 surround, and the painted light of all of it (area sources: Light
##                             model A; solids lit per vertex, flat faces + floors by wash grids).
##   landing (regions/landing.gd) pass 3: on the L4 apron + dock: the rails on rail_line(), the two
##                             dock lamp standards (lit by door.gd's sources).
##   nav   (regions/nav.gd)    pass 3: walk colliders at L4 (floors: apron, dock, recess, portal;
##                             blockers: rails, jambs, recess walls, steps, doors, leaves, posts,
##                             lamps). Later: the office ledge (L2) and the works deck (L1).
##   lid   (regions/lid.gd)    block_y1() .. the ridge vent (480 + 12 + 8.2): joint, rim, skirt +
##                             seams, attic + letters + their painted falloff, hipped roof + seams,
##                             ridge vent.
##   actor (actors/door_people.gd) pass 3: four figures at the door and on the dock (FIGURES in door.gd)
##   actor (actors/board.gd)   pass 5: the three moving lines of THE BOARD (front.gd draws the unlit dots)
##   actor (actors/lift.gd)    later: the lift (extends openworld/lift/lift.gd) with lift_spec()
## Seams: block_y1() (412, block | lid); board_y0() (L4 + 70, door | front on the recess's back wall).
## Each part closes its own top and bottom.
## Face keep-outs (x or d range, y range) for every later pass: entry_clear(), lift_clear(),
## office_clear(), west_windows_rect(), east_panel_rect(), north_bundle_rect(). Nothing else may be
## placed inside them except the part that owns them.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0. The
## FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## HEIGHTS only through OpenPlan.layer_y (defaults: ground -450, L1 0, L2 80, L3 144, L4 244,
## L5 316, L6 412, L7 480, L8 568).

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "BOURSE"
const LOT := 120.0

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
const WORKS_LAYER := 0         ## L1: the tube works (north), the trunk's top
const OFFICE_LAYER := 1        ## L2: the telegraph office (south), the lift's first stop
const ENTRY_LAYER := 3         ## L4: THE RICH DOOR, the apron and the dock (south)
const ROOF_LAYER := 5          ## L6: the box and the pylons end here (block_y1)
const ATTIC_LAYER := 6         ## L7: the attic's top
const LIFT_STOPS := [1, 3]     ## L2 (office ledge), L4 (apron)

## Plan (m, half widths from the axis).
const HALF_CORE := 54.0        ## the box's walls (plain stone between the piers)
const HALF_PIER := 55.5        ## pier and jamb fronts (1.5 proud of the walls)
const HALF_PYLON := 60.0       ## corner pylon fronts (6 proud of the walls, the lot edge)
const PYLON_W := 12.0          ## corner pylons: 12 x 12, from the ground to block_y1()
const REVEAL_W := 3.5          ## the dark reveal beside each pylon, on both faces it meets ...
const HALF_REVEAL := 50.0      ## ... its back plane (4 m behind the walls), full height
const JAMB_X0 := 32.0          ## the front's two jamb piers: x +-(32 .. 44.5), full height
const JAMB_X1 := 44.5          ##   (= HALF_PYLON - PYLON_W - REVEAL_W: they meet the reveal)
const SIDE_PIER_D0 := 10.0     ## east / west faces: two piers at d +-(10 .. 16), full height
const SIDE_PIER_W := 6.0
const NORTH_PIER_X0 := 24.0    ## north face: two piers at x +-(24 .. 30), full height
const NORTH_PIER_W := 6.0
const HEAD_H := 12.0           ## the plain head band under block_y1 on the faces, pier plane
const FRONT_BACK := 40.0       ## the carved front pieces reach back to d = -40 inside the core

## THE LID (block_y1 .. attic_y1).
const JOINT_H := 3.0           ## the shadow joint: the box stepped in to HALF_REVEAL (pass 5: 8 -> 3 m, it read as a hat's shadow) ...
const RIM_H := 17.0            ## ... the heavy rim course at HALF_RIM (pass 5: 12 -> 17 m, the lid sits as a heavy attic) ...
const HALF_RIM := 58.0
const SKIRT_H := 6.0           ## ... a short DEEP CHAMFER from the rim up to the attic (pass 5 fix round: 20 -> 6 m,
                               ##   the sloped skirt read as a hat's eaves; now rim and attic are two stacked blocks) ...
const ATTIC_HX := 52.0         ## ... and the attic block to layer_y(ATTIC_LAYER) (fix round: 48 x 42 -> 52 x 50,
const ATTIC_HD := 50.0         ##   taller by the skirt's 14 m: a heavy attic standing on the rim, not a pavilion)
const PARAPET_H := 3.0         ## the attic's low parapet; the low hipped roof and the ridge vent sit behind it
const LID_LETTER := 10.0       ## BOURSE on the attic's SOUTH face only (owner: <= 10 m; pass 5: the west one went)

## THE RICH DOOR (front, south), measured from entry_y().
const RECESS_HW := 32.0        ## = JAMB_X0
const RECESS_BACK := 44.0      ## the recess back wall at d = -44 (10 behind the walls)
const RECESS_TOP_BELOW := 12.0 ## the recess head at L6 - 12 = 400; above it the head band
const PORTAL_HW := 11.0        ## pass 3: the portal's inner opening 22 x 42, 4 m deep (doors at d -40)
const PORTAL_H := 42.0
const PORTAL_DEPTH := 4.0
const STEP_N := 4              ## ... framed by four stepped reveals, each 2 m wide in the face and
const STEP_W := 2.0            ##   1 m prouder than the next inner one: the outer step x +-19,
const STEP_PROUD := 1.0        ##   head L4 + 50, front at d -48 (4 m proud of the back wall)
const DOOR_W := 6.0            ## three bronze door BAYS 6 x 10 in the portal (the middle one open, lit) ...
const DOOR_H := 10.0           ##   ... each: two LEAVES 2.4 x 4.4 (human scale, as the casino's 4.6 m),
const LEAF_W := 2.4            ##   a push bar at 1.05 m, a bronze TRANSOM 4.4 .. 5.1 and over it a lit
const LEAF_H := 4.4            ##   GRILLE (fan light behind bronze bars) up to the bay's head at 10 m
const PUSH_BAR_Y := 1.05
const DOOR_XS := [-7.0, 0.0, 7.0]
const TRANSOM_H := 0.7
## pass 5: THE STONE PORTAL replaces the flat lettered canopy: a heavy stone LINTEL across the portal
## opening over the bays (x +-11, L4 + 12 .. + 18, from the doors out to d -46.5, 1.5 m proud of the
## inner step), the small BOURSE on a bronze plate on its face; BRONZE TORCH BRACKETS on the outer
## step's fronts (x +-18, d -48) instead of two lantern posts.
const LINTEL_Y0 := 12.0
const LINTEL_Y1 := 18.0
const LINTEL_D := 46.5
const DOOR_LETTER := 1.5       ## the small BOURSE on the lintel's bronze plate (owner: <= 1.6 m)
const TORCH_X := 18.0
const TORCH_Y := 6.0           ## the torch bowl's foot above L4
const GLASS_HW := 5.0          ## the lit glass column: x +-5, from the canopy top up into the board's
const GLASS_Y0 := 18.0         ##   frame (L4 + 18 .. + 70, from the lintel's top), glass at d -45 (flush with the inner
const GLASS_D := 45.0          ##   step, 1 m proud of the back wall above the steps)
const LAMP_X := 29.0           ## UNUSED since the pass-5 fix round (the lamp pylons went; housekeeping pass 6)
const LAMP_D := 57.0
const LAMP_BASE := 3.0
const STANDARD_X := 14.0       ## two 14 m lamp standards on the dock's outer corners
const STANDARD_D := 68.0
const STANDARD_H := 14.0
const KIOSK_X := -12.5          ## pass 5: the QUOTATION KIOSK on the dock, west of the car bay: centre x, d,
const KIOSK_D := 64.1           ##   3 x 3 m, a stone base 1 m, a lit glass booth to 2.7 m, a bronze roof
const KIOSK_HALF := 1.5
const RAIL_H := 1.1            ## the landing's rails (regions/landing.gd draws, nav.gd blocks)
const RAIL_IN := 0.3
const BOARD_HW := 30.0         ## THE BOARD: 60 x 56 at L4 + 70 .. + 126, frame 3 m, 2 proud
const BOARD_Y0 := 70.0
const BOARD_H := 56.0
const BOARD_FRAME := 3.0
const BOARD_LINE_H := 4.0      ## three dot lines 4 m tall, baselines 16 m apart
const BOARD_LINE_GAP := 16.0
const LAMP_PYLON_H := 20.0     ## the two lamp pylons at the recess mouth (pass 3, door.gd)

## THE APRON and THE LANDING at L4.
const APRON_HW := 44.5         ## the apron x +-44.5 (jamb to jamb outer edge) ...
const APRON_D := 62.0          ## ... from the wall out to d = -62 (2 past the lot)
const APRON_THICK := 3.0
const DOCK_HW := 16.0          ## the dock x +-16 ...
const DOCK_D := 70.0           ## ... out to d = -70 (10 past the lot)
const DOCK_THICK := 5.0        ## its deck edge
const CAR_BAY := Vector2(18.0, 10.0)   ## the clear rectangle (x, d) for the flying car, on the axis,
                                       ## d -70 .. -60
const CORBEL_X0 := 5.0         ## two broad stepped corbels under the dock at x +-(5 .. 13)
const CORBEL_W := 8.0
const CORBEL_STEPS := [[9.0, 15.0], [9.0, 10.0], [10.0, 5.0]]   ## [height, reach past the wall] top down
const KERB_H := 1.1            ## massing stand-in for the rails (nav pass replaces it)

## THE L2 DOOR: the telegraph and tube office, front, measured from office_y().
const OFFICE_HW := 12.0        ## framed opening 24 x 20, 3 m deep
const OFFICE_H := 20.0
const OFFICE_DEPTH := 3.0
const LEDGE_X0 := -12.0        ## the railed ledge x -12 .. 44.5 (office + lift stop), 8 m out
const LEDGE_X1 := 44.5
const LEDGE_OUT := 8.0
const LEDGE_THICK := 2.5

## THE L1 SERVICE FACE: the tube and telegraph works, north, measured from works_y().
const WORKS_HW := 20.0         ## hooded bay 40 x 14, 4 m deep (back wall at d = 50)
const WORKS_H := 14.0
const WORKS_BACK := 50.0
const HOOD_H := 4.0            ## the hood slab over the bay, out to d = 58
const HOOD_D := 58.0
const WORKS_DECK_HW := 8.0     ## the bond-van deck: 16 wide, from the bay back to d = 66 (6 past the lot)
const WORKS_DECK_D := 66.0
const WORKS_DECK_THICK := 3.0
const KEEL_HW := 3.0           ## one stepped keel under the deck, on the axis
const DUCT_R := 1.75           ## the three ducts (octagonal), from the hood to the head band
const DUCT_X := [-9.0, 0.0, 9.0]
const DUCT_D := 55.9

## THE LIFT: one slot in the front's EAST jamb pier.
const LIFT_X := 38.25          ## slot centre (x)
const LIFT_HW := 4.0           ## 8 m wide
const LIFT_DEPTH := 4.0        ## back wall at d = -(HALF_PIER - 4)
const LIFT_PIT := 4.0          ## the slot's foot: office_y() - 4

## THE EAST PANEL: a recessed field between the east piers carrying the vertical BOURSE.
const PANEL_HD := 10.0         ## d +-10 (between the piers)
const PANEL_SILL := 12.0       ## its sill band under layer_y(2)
const PANEL_LETTER := 11.0
const PANEL_GAP := 3.0
const PANEL_LETTER_RAISE := 40.0   ## the letter column's centre above the panel's centre

## THE WEST WINDOWS (pass 2): one group of three runs between the west piers.
const WEST_WIN_HD := 9.0       ## d +-9
const WEST_WIN_LAYERS := [2, 5]    ## from L3 up to L6 - HEAD_H

## THE TRUNK: below the base course.
const BASE_COURSE_H := 6.0     ## L1 - 6 .. L1, at +-59
const BASE_COURSE_HALF := 59.0
const HALF_TRUNK := 52.0
const BUTTRESS_W := 8.0        ## two per face, under the main piers, fronts at 57
const BUTTRESS_OUT := 57.0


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


## Seam block | lid: the box's and the pylons' flush top (L6 = 412).
static func block_y1() -> float:
	return OpenPlan.layer_y(ROOF_LAYER)


## The lid: joint 412 .. 420, rim 420 .. 432, skirt 432 .. 452, attic to 480.
static func rim_y0() -> float:
	return block_y1() + JOINT_H


static func rim_y1() -> float:
	return rim_y0() + RIM_H


static func skirt_y1() -> float:
	return rim_y1() + SKIRT_H


static func attic_y1() -> float:
	return OpenPlan.layer_y(ATTIC_LAYER)


## The trunk's top (the base course's foot).
static func trunk_y1() -> float:
	return works_y() - BASE_COURSE_H


static func recess_y1() -> float:
	return block_y1() - RECESS_TOP_BELOW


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
	return out


static func lift_y0() -> float:
	return office_y() - LIFT_PIT


static func lift_y1() -> float:
	return recess_y1()


## The SPEC for openworld/lift/lift.gd (node-local x, y, z; z = -d). Stops stand on the office
## ledge (L2) and the apron (L4), 3 m in front of the jamb face, looking south into the canyon.
static func lift_spec() -> Dictionary:
	var face_z := HALF_PIER
	var stops: Array = []
	var names := ["TELEGRAPH OFFICE", "BROKERS' APRON"]
	for k in LIFT_STOPS.size():
		var y := OpenPlan.layer_y(LIFT_STOPS[k])
		stops.append({"y": y, "name": names[k], "stand": Vector3(LIFT_X, y, face_z + 3.0),
			"look": Vector3(0, 0, 1), "zone": 2.0})
	return {
		"id": "bourse",
		"at": Vector3(LIFT_X, 0.0, face_z),
		"normal": Vector3(0, 0, 1),
		"slot": Vector2(LIFT_HW * 2.0, LIFT_DEPTH),
		"bottom": lift_y0(),
		"top": lift_y1(),
		"face_top": block_y1(),
		"cab": Vector3(6.0, 4.0, 3.2),
		"speed": 6.0, "ramp": 2.0, "home": 1,
		"stops": stops,
		"camera": {"out": 26.0, "side": -10.0, "rise": 3.0, "lag": 0.25},
	}


## Keep-outs: (x_min, y_min, x_size, y_size) on the FRONT face, or (d_min, y_min, d_size, y_size)
## on a side face. The part named owns the rectangle; nothing else goes there.
## front.gd + door.gd: the recess, the jambs' inner faces, the board, the dock's corbel. Inside it the
## car bay (x +-9, d -70 .. -60) stays clear of furniture, and nothing may stand on the door's axis
## between the dock and the doors (x +-11).
static func entry_clear() -> Rect2:
	return Rect2(-RECESS_HW, entry_y() - 30.0, 2.0 * RECESS_HW, recess_y1() - entry_y() + 30.0)


## Portal step k (0 = outer .. STEP_N - 1 = inner): [inner half width, outer half width, inner
## head, outer head (above entry_y), front plane d]. The inner step's inner edge is the opening.
static func portal_step(k: int) -> Array:
	var wo := PORTAL_HW + STEP_W * float(STEP_N - k)
	var ho := PORTAL_H + STEP_W * float(STEP_N - k)
	return [wo - STEP_W, wo, ho - STEP_W, ho, -RECESS_BACK - STEP_PROUD * float(STEP_N - k)]


## The landing's open edge at entry_y() (x, d), west to east: the apron's west end from the jamb
## face, its south edge to the dock, round the dock, back along the apron to its east end. The rails
## run on this line (RAIL_IN inside it); the dock and the apron meet the recess openly.
static func landing_edge() -> Array:
	var ahw := APRON_HW
	var dhw := DOCK_HW
	return [Vector2(-ahw, -HALF_PIER), Vector2(-ahw, -APRON_D), Vector2(-dhw, -APRON_D), Vector2(-dhw, -DOCK_D),
		Vector2(dhw, -DOCK_D), Vector2(dhw, -APRON_D), Vector2(ahw, -APRON_D), Vector2(ahw, -HALF_PIER)]


## The landing's edge pulled RAIL_IN inward (the rails' centre line).
static func rail_line() -> Array:
	var e := landing_edge()
	var out: Array = []
	for p: Vector2 in e:
		var sx := -signf(p.x) * RAIL_IN
		var sd := RAIL_IN if p.y < -HALF_PIER - 0.1 else 0.0
		out.append(Vector2(p.x + sx, p.y + sd))
	return out


## the lift (front, east jamb): the slot and 2 m round it.
static func lift_clear() -> Rect2:
	return Rect2(LIFT_X - LIFT_HW - 2.0, lift_y0(), 2.0 * LIFT_HW + 4.0, lift_y1() - lift_y0() + 2.0)


## the telegraph office (front, L2): the opening, its sign band and the ledge's corbels.
static func office_clear() -> Rect2:
	return Rect2(-OFFICE_HW - 2.0, office_y() - 24.0, 2.0 * OFFICE_HW + 4.0, OFFICE_H + 30.0)


## the west face's one group of three window runs (pass 2), d range on the west face.
static func west_windows_rect() -> Rect2:
	var y0 := OpenPlan.layer_y(WEST_WIN_LAYERS[0])
	var y1 := OpenPlan.layer_y(WEST_WIN_LAYERS[1]) - HEAD_H
	return Rect2(-WEST_WIN_HD, y0, 2.0 * WEST_WIN_HD, y1 - y0)


## the east panel (east face): its sill under L3 .. the head band, d +-10.
static func east_panel_rect() -> Rect2:
	var y0 := OpenPlan.layer_y(2) - PANEL_SILL
	return Rect2(-PANEL_HD, y0, 2.0 * PANEL_HD, block_y1() - HEAD_H - y0)


## the north duct bundle with the works bay and hood (x range on the north face).
static func north_bundle_rect() -> Rect2:
	var y0 := works_y()
	return Rect2(-WORKS_HW - 2.0, y0, 2.0 * (WORKS_HW + 2.0), block_y1() - HEAD_H - y0)


## The unlit stone's soft height gradient (tower/light.gd Light.stone): [y, extra brightness].
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [works_y(), 0.05], [block_y1(), 0.85], [attic_y1(), 1.0]]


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
