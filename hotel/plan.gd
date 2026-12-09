extends RefCounted
## THE PLAN of scene "hotel": ONE building, HOTEL VESPER, the grand hotel of the high-society
## street, from its tank house down to the ground, at the open world's scale (one 120 m lot).
## Statics only; every other script of the scene preloads this file. The full brief (a proposal
## to the owner) is screenshots/citypass/_data/street/hotel.md in the main checkout; this block
## carries everything a later pass needs, hotel/NOTES.md the decisions and the pass list.
##
## DESIGN
##   name / purpose ......... HOTEL VESPER, "where the evening star keeps its rooms". The grand
##                            hotel of visiting money (shipping heirs, envoys, film people, the
##                            casino's whales, men who do not want to be found); open 24 hours.
##   lore (two lines) ....... The detective bribes the night porter for the register, tails a
##                            guest from the canopy, takes the service lift down and finds the
##                            bloody shirt in the laundry at the L1 dock. At the top, hanging in a
##                            square of open sky, the STARLIGHT ROOM, the supper club of the city.
##   lot / front ............ lot C4 (world centre x -225, d -105), installed with its front
##                            (local SOUTH) turned to world NORTH onto the main canyon, facing THE
##                            ORPHEON (C3). So local west = world EAST (toward D4, the start and
##                            MERIDIAN), local east = world WEST, local north = world south.
##   silhouette ............. THE BLADE WITH A HOLE OF SKY: a very broad, sheer, thin slab
##                            (108 x 40 m) whose front runs unbroken from the L4 door to the cap,
##                            on a deep block, with a tall hole of red sky (48 x 72 m) cut
##                            through it near the top, bridged by a lit glass room. From the
##                            canyon's axis a vast calm wall with a window of sky; from along
##                            the canyon a knife edge on a deep block. Top 668 (tank house 674):
##                            the tallest of the six, below the casino (~710), THE COURIER's mast
##                            (~738) and VALMONT (~790).
##   crown .................. a flat cap (652 .. 668) over the STARLIGHT ROOM, a glass pavilion that
##                            is also a bridge across the hole; one low tank house on the back
##                            half. NO statue, spire, mast, toothed setbacks, globe, horns.
##   signature features ..... 1 the SKY HOLE with closed reveals lit warm from the room's
##                            glowing soffit (a lamp hanging over red sky, not a missing piece);
##                            2 the STARLIGHT ROOM, glass on both long faces between six stone
##                            piers per face; 3 VESPER in 11 m capitals on the cap's front and as
##                            a 10 m vertical column on the blade's local-west end (world east,
##                            toward the start); 4 the front's FIVE CHANNELS (x 0, +-30, +-46)
##                            carrying all the window runs, the centre one rising from the door's
##                            glass column, so the axis reads door, column, channel, hole, room;
##                            5 the PORTE-COCHERE CANOPY over the landing.
##   human-scale places ..... THE RICH DOOR, L4, front: a round arch 36 x 72 m (L4 .. L5) in three
##                            nested reveals stepping 3 m, between two forward WINGS (to 340)
##                            that frame a DOOR COURT 48 x 12 m; a lit glass column (8 m) above the
##                            arch head runs into the centre channel; lamp pylons and a revolving
##                            door group come in pass 3.
##                            THE LANDING, L4, front: a deck 30 x 12 m cantilevered in front of the
##                            court (d -70 .. -58) on two stepped brackets, under the canopy
##                            (56 x 14 m at L4 + 16, biting into both wings); a clear 20 x 10 m bay;
##                            rails on its three open edges with an opening on the axis (THE
##                            PROMENADE from the opera may land there: owner decision).
##                            THE STAFF ENTRANCE, L2, front (world north), x +30: a door in a
##                            14 x 24 m surround on a railed 20 x 8 m ledge on corbels, EMPLOYEES
##                            in 3 m letters, a small lit time-office window.
##                            THE KITCHEN AND LAUNDRY DOCK, L1, local WEST face (world east): a
##                            steel deck 16 x 12 m on truss brackets inside a shallow arched bay
##                            30 x 70 m, two roller shutters, two STEAM VENT ducts 6 m square from
##                            L1 to L3 flanking the bay, hooded heads, a warm glow at the louvres.
##   the lift ............... ONE dark slot 8 m wide on the local WEST face at d LIFT_D, its back
##                            plane at x = -LIFT_BACK (constant, so the cab runs straight): 8 deep
##                            in the podium, 6 in the block, 4 in the blade. Runs L1 .. lift_top().
##                            Stops: L1 (dock), L2 (staff level), L4 (door court side door), 628
##                            (the Starlight Room). A lit door surround at each stop (pass 3 / 5).
##   downstairs ............. below L1 the TRUNK: core +-54, four buttress piers a face (8 wide,
##                            4 proud), a cove flaring under the L1 base course. Nothing small.
##   other faces ............ local east (world WEST): calm stone with ONE full-height channel
##                            (one window run, one lit group). Local north (world SOUTH, the
##                            back): the lean-to back roof (DEEP, standing seams later) and the
##                            blade's back with one group of three channels; podium pilasters.
##   what is lit ............ the Starlight Room and its soffit glow in the hole, VESPER (cap and
##                            column), the door arch (drums, glass column), the canopy soffit edge
##                            and deck lamps, the wings' two arcades (one composition of three
##                            tall arched openings per wing), the staff door, the dock (one
##                            shutter, lamps, vent glow), the lift cab. Windows only in the
##                            channels: front 2 lit groups, back 1, local east 1. Lit share about
##                            the casino's (mid_front 2.71 %, front_full 1.27 %).
##
## AXES: x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0. FRONT = SOUTH face (-d).
## HEIGHTS: OpenPlan.layer_y(i), i 0..7 = L1..L8 (ground -450, L1 0, L2 80, L3 144, L4 244,
## L5 316, L6 412, L7 480, L8 568). Solids inside +-60; named add-ons <= 12 m out.
##
## PARTS (pass 1 builds everything in regions/massing.gd with one marked section per part; pass 2
## splits it). Seams are flat planes; each part closes its own top and bottom.
##   podium (regions/podium.gd)  ground .. L4: trunk, podium, staff door + ledge, dock, vents,
##                               the lift slot's lower run
##   block  (regions/block.gd)   L4 .. L6: hotel block, wings, back roof, door arch, glass column
##   blade  (regions/blade.gd)   L6 .. room_y1(): blade, channels, hole reveals, lift slot,
##                               VESPER column (the blade leaves x +-HOLE_HALF open above
##                               hole_y0(); the top part owns the room across the hole)
##   top    (regions/top.gd)     hole_y1() .. tank_y1(): Starlight Room (inside the hole's x
##                               range only), cap, VESPER, tank house
##   front  (regions/front.gd)   add-ons: canopy, landing deck + brackets, pylons, court furniture
##   nav    (regions/nav.gd)     walkable floors and rails: deck, court, staff ledge, dock deck

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const PROUD := 3.0             ## how far piers / ribs may stand proud of a tier's half width
const NAME := "VESPER"

## Shared face colours (no fog in the design scene: the colours on screen). Same as tower / press.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, undersides, roofs, every face looking up / down
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light (sign letters, the heart of a glow)
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const TEAL := Color("#3c5764")        ## the city's haze teal: the stone's light end

## Layers (indices into OpenPlan.layer_y).
const DOCK_LAYER := 0          ## L1: the kitchen and laundry dock, local west
const STAFF_LAYER := 1         ## L2: the staff entrance, front
const VENT_TOP_LAYER := 2      ## L3: the steam vents' heads
const DOOR_LAYER := 3          ## L4: the rich door, the court, the landing; seam podium | block
const ARCH_TOP_LAYER := 4      ## L5: the arch's crown
const BLOCK_TOP_LAYER := 5     ## L6: seam block | blade
const HOLE_LAYER := 7          ## L8: the sky hole starts just above

## ---- the plan shape (half widths and d ranges, m) ----
const HALF_TRUNK := 54.0       ## ground .. L1, the core; buttresses reach HALF_PODIUM
const BUTTRESS_W := 8.0
const BUTTRESS_T := [-45.0, -15.0, 15.0, 45.0]   ## along every face, also the podium pilasters
const COVE_H := 20.0           ## the cove under the L1 base course flares from HALF_TRUNK to HALF_PODIUM
const HALF_PODIUM := 58.0      ## L1 .. L4, square
const BASE_COURSE := 6.0       ## the L1 base course, 1 m proud of the podium
const PILASTER_OUT := 1.5      ## podium pilasters (front, back, local east) in BUTTRESS_T
const HALF_BLOCK := 56.0       ## L4 .. L6, x
const BLOCK_D0 := -46.0        ## its front (flush with the blade's front: one sheer plane)
const BLOCK_D1 := 56.0
const WING_X0 := 24.0          ## the two forward wings x +-WING_X0 .. +-HALF_BLOCK ...
const WING_D0 := -58.0         ## ... d WING_D0 .. BLOCK_D0, L4 .. wing_y1()
const WING_TOP := 24.0         ## wing_y1() = L5 + WING_TOP = 340 at the outer edge
const WING_PITCH := 12.0       ## the lean-to roof falls this much toward the court
const HALF_BLADE := 54.0       ## L6 .. cap: the blade, d BLADE_D0 .. BLADE_D1
const BLADE_D0 := -46.0
const BLADE_D1 := -6.0
const BACK_ROOF_RISE := 36.0   ## the lean-to back roof: L6 at d BLOCK_D1 up to L6 + this at BLADE_D1

## ---- the hole, the room, the cap ----
const HOLE_HALF := 24.0        ## x +-24 through the blade's full depth (brief: 20; widened in pass 1)
const HOLE_Y0 := -12.0         ## hole_y0() = L8 - 12 = 556 (brief: L8 + 4; lowered in pass 1)
const HOLE_H := 72.0           ## hole_y1() = 628 (brief: 56): the hole must read at 600 m
const ROOM_H := 24.0           ## the Starlight Room 628 .. 652
const ROOM_GLASS_IN := 1.0     ## the room's glass stands this far behind the blade's faces
const ROOM_PIERS := 6          ## per long face
const ROOM_PIER_W := 1.6
const CAP_H := 16.0            ## 652 .. 668
const CAP_OUT := 1.0           ## the cap stands this far proud of the blade: a cornice line
const TANK_HALF_X := 12.0
const TANK_D0 := -22.0
const TANK_H := 6.0

## ---- the front's channels (all the window runs live in channels) ----
const CHANNEL_W := 5.0
const CHANNEL_DEEP := 3.0
const FRONT_CHANNELS := [0.0, -34.0, 34.0, -46.0, 46.0]   ## x; the centre one runs from L6 and stops
                                                          ## under the hole (centre_channel_y1())
const CHANNEL_Y0 := 10.0       ## channel_y0() = L6 + 10 (side channels)
const CHANNEL_TOP := 8.0       ## channel_y1() = L8 - 8
const BACK_CHANNELS := [-12.0, 0.0, 12.0]                 ## x, on the blade's back above the roof
const EAST_CHANNEL_D := -26.0  ## local east (world west): one channel, L4 + 10 .. lift_top()

## ---- the rich door (front, L4) ----
const ARCH_W := 36.0           ## outer reveal; ARCH height = L5 - L4 = 72
const ARCH_STEP := 3.0         ## each reveal 3 m deeper and 3 m narrower a side
const ARCH_REVEALS := 3
const GLASS_COL_W := 8.0       ## the lit glass column above the arch head, into the centre channel
const GLASS_COL_GAP := 3.0     ## starts this far above the arch crown

## ---- the landing and the canopy (front add-ons, L4) ----
const DECK_HALF := 15.0        ## x +-15 ...
const DECK_D0 := -70.0         ## ... d -70 .. WING_D0 (-58): 30 x 12 m
const DECK_T := 2.5
const BRACKET_X := 13.0        ## two stepped brackets under the deck at x +-13, 4 m wide
const CANOPY_HALF := 28.0      ## 56 x 14 m: bites 4 m into each wing
const CANOPY_D0 := -70.0
const CANOPY_D1 := -56.0
const CANOPY_Y := 16.0         ## underside above L4
const CANOPY_T := 2.5

## ---- downstairs ----
const STAFF_X := 30.0          ## the staff door's axis on the front
const STAFF_SURROUND := Vector2(14.0, 24.0)
const STAFF_LEDGE := Vector2(20.0, 8.0)     ## along x, out
const DOCK_D := 23.0           ## the dock bay's axis on the local west face
const DOCK_BAY := Vector2(30.0, 70.0)       ## arched, 3 m deep, from L1
const DOCK_DECK := Vector2(16.0, 12.0)      ## along d, out
const VENT_D := [2.0, 44.0]    ## the two steam vent ducts, 6 m square, proud of the west face
const VENT_W := 6.0

## ---- the lift ----
const LIFT_D := -18.0          ## slot axis on the local west face
const LIFT_W := 8.0
const LIFT_BACK := 50.0        ## the slot's back plane is x = -LIFT_BACK from L1 to the top

## ---- the VESPER column on the blade's local west end ----
const COLUMN_D := -34.0
const COLUMN_LETTER := 10.0
const COLUMN_GAP := 4.0
const CAP_LETTER := 11.0

## Kept for fly_cam.gd (the home camera stands HALF_A + 400 m in front).
const HALF_A := HALF_PODIUM


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## Seams and levels.
static func dock_y() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


static func staff_y() -> float:
	return OpenPlan.layer_y(STAFF_LAYER)


static func door_y() -> float:
	return OpenPlan.layer_y(DOOR_LAYER)


static func arch_top() -> float:
	return OpenPlan.layer_y(ARCH_TOP_LAYER)


static func block_y1() -> float:
	return OpenPlan.layer_y(BLOCK_TOP_LAYER)


static func wing_y1() -> float:
	return arch_top() + WING_TOP


static func hole_y0() -> float:
	return OpenPlan.layer_y(HOLE_LAYER) + HOLE_Y0


static func hole_y1() -> float:
	return hole_y0() + HOLE_H


static func room_y1() -> float:
	return hole_y1() + ROOM_H


static func cap_y1() -> float:
	return room_y1() + CAP_H


static func tank_y1() -> float:
	return cap_y1() + TANK_H


static func channel_y0() -> float:
	return block_y1() + CHANNEL_Y0


static func channel_y1() -> float:
	return OpenPlan.layer_y(HOLE_LAYER) - CHANNEL_TOP


## The centre channel (front) and the back's channels stop this far under the hole.
static func centre_channel_y1() -> float:
	return hole_y0() - 10.0


static func back_roof_y1() -> float:
	return block_y1() + BACK_ROOF_RISE


static func vent_y1() -> float:
	return OpenPlan.layer_y(VENT_TOP_LAYER)


## The lift: its stops (y) and the top of its slot.
static func lift_stops() -> Array:
	return [dock_y(), staff_y(), door_y(), hole_y1()]


static func lift_top() -> float:
	return hole_y1() + 12.0


## Reveal i (0 = outermost) of the door arch: [half width, crown y, depth behind the front].
static func arch_reveal(i: int) -> Array:
	return [ARCH_W * 0.5 - ARCH_STEP * i, arch_top() - ARCH_STEP * i, ARCH_STEP * (i + 1)]


## The glass column above the arch: [y0, y1].
static func glass_col() -> Array:
	return [arch_top() + GLASS_COL_GAP, block_y1()]


## The unlit stone's soft height gradient (Light.stone): [y, extra brightness] stops.
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [dock_y(), -0.05], [door_y(), 0.12], [block_y1(), 0.35], [cap_y1(), 0.75]]


## The unlit stone at p with outward normal n (DEEP on faces looking up or down).
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


## WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The painted light of the hole: the Starlight Room's soffit, a glowing rectangle facing down.
static func soffit_source() -> Dictionary:
	var dc := (BLADE_D0 + BLADE_D1) * 0.5
	return Light.area(Vector3(0.0, hole_y1() - 0.2, -dc), Vector3.DOWN,
		Vector3(HOLE_HALF, 0, 0), Vector3(0, 0, (BLADE_D1 - BLADE_D0) * 0.5), 1.1, 30.0)
