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
##                            (112 x 30 m, L6 .. cap) with a tall hole of red sky (48 x 72 m) cut
##                            through it near the top, bridged by a lit glass room. FROM THE FRONT
##                            a broad slab on a base: the deep BASE BLOCK (+-56, L4 .. 340) with
##                            the door court and arch, then a NECK (+-46, 340 .. L6) with a 10 m
##                            slit of sky on each side, the blade cantilevering 10 m out over it
##                            (a DEEP soffit line at L6). FROM ALONG THE CANYON A WEDGE: the
##                            blade's sheer front edge from L4 to the cap, and behind it ONE LONG
##                            SLOPE (the WEDGE ROOF) from the base block's back edge at 340 up to
##                            the blade's back face at L7 (480): a knife edge on a deep block.
##                            Top 668 (machine house 676): the tallest of the six, below the
##                            casino (~710), THE COURIER's mast (~738) and VALMONT (~790).
##   crown .................. a flat cap (652 .. 668) over the STARLIGHT ROOM, a glass pavilion that
##                            is also a bridge across the hole. The cap's roof (seen from the flying
##                            car) is filled with gear sized to the building (pass 2): a 2.2 m
##                            parapet, a pitched glass LANTERN over the room (44 x 14 x 6, dim warm),
##                            the MACHINE HOUSE on the back half (84 x 9 x 9) with a motor room on
##                            it (52 x 5 x 5, top 682), two louvred COOLING HOUSES at the front ends
##                            (16 x 14 x 9). NO statue, spire, mast, toothed setbacks, globe, horns.
##   signature features ..... 1 the SKY HOLE with closed reveals lit warm from the room's
##                            glowing soffit (a lamp hanging over red sky, not a missing piece);
##                            2 the STARLIGHT ROOM, five tall lights between six heavy mullions
##                            per long face under a lintel (one warm room, brighter low); 3 VESPER
##                            in 11 m capitals on the cap's front, the ONE large name (the column on
##                            the west end was removed in pass 2: the street's letters rule);
##                            4 the front's FIVE CHANNELS (x 0, +-35, +-44)
##                            carrying all the window runs, the centre one rising from the door's
##                            glass column, so the axis reads door, column, channel, hole, room;
##                            5 the PORTE-COCHERE CANOPY over the landing.
##   human-scale places ..... THE RICH DOOR, L4, front: a round arch 36 x 72 m (L4 .. L5) in three
##                            nested reveals stepping 3 m (each deeper layer painted darker), between
##                            two forward WINGS (flat-topped at 340, one level cornice with the base
##                            block) that frame a DOOR COURT 48 x 12 m (court_rect()); a lit glass
##                            column (8 m, a 6 m deep slot) above the arch head runs up the neck
##                            into the centre channel. Pass 3: at the back of the innermost reveal
##                            the DOOR GROUP (17 x 7.5 m frame: three lit revolving drums 3.2 m,
##                            dark bronze leaves, a hot transom), over it the LOBBY SLOT (6 m wide,
##                            lit, up to the arch head), the glass column lit, two lamp standards at
##                            the arch's jambs; the lobby's light painted on the floor out to the deck.
##                            THE LANDING, L4, front: a deck 30 x 12 m cantilevered in front of the
##                            court (d -70 .. -58) on two stepped brackets; the CANOPY (56 x 24 m at
##                            L4 + 16) runs from the deck's front edge back to the block front,
##                            over deck AND court, bearing 12 m on each wing's inner face; a clear
##                            20 x 10 m bay (landing_clear()); rails on the deck's three open edges
##                            with an opening on the axis (THE PROMENADE from the opera may land
##                            there: owner decision). Pass 3: the canopy's front stands on two LAMP
##                            PYLONS on the deck's outer corners (x +-12.2 .. +-15, d -72 .. -69.2,
##                            lanterns at L4 + 22 .. 25.4); the rails follow l4_rails().
##                            THE STAFF ENTRANCE, L2, front (world north), x +30: a door in a
##                            14 x 24 m surround on a railed 20 x 8 m ledge on ONE stepped corbel
##                            course the ledge's full width, EMPLOYEES in 3 m letters, a small lit
##                            time-office window (staff_clear()).
##                            THE KITCHEN AND LAUNDRY DOCK, L1, local WEST face (world east): a
##                            steel apron 45 x 12 m (d -28 .. 17) on stepped brackets, running from
##                            the lift slot to the end of a shallow arched bay 30 x 70 m (d -13 ..
##                            17), two roller shutters in the bay, two STEAM VENT ducts 6 m square
##                            from L1 to L3 (d -40 and 24) framing the composition, hooded heads, a
##                            warm glow at the louvres (dock_clear()).
##                            THE WEST GALLERY, L4, local west + front: a railed walk 6 m wide on a
##                            corbel course, from the lift's L4 stop along the west face and round
##                            the west wing's outer corner, joining the landing deck and the court
##                            (gallery_rects()).
##   the lift ............... ONE dark slot 8 m wide on the local WEST face at d LIFT_D (-22, the
##                            blade's back half). ONE face plane x = lift_face_x() (-56: the base
##                            block's and the blade's west faces) and ONE back plane x = -LIFT_BACK
##                            (-42): 14 deep, the cab runs straight. In the podium (face -58) the
##                            mouth is a 2 m deeper reveal with a sill floor at L1 and L2; across the
##                            neck slit (340 .. 412) the cab runs in the open between the base block
##                            and the blade (guide rails in pass 3). Runs L1 .. lift_top() (640).
##                            lift_spec() gives the openworld/lift/ SPEC fields (at, normal, slot,
##                            bottom, top, stops with stand points).
##                            Stops (lift_stops(), each with a floor lift_stop_rect(i) and a stand
##                            point lift_stand(i) for openworld/lift/):
##                              0 L1  the dock apron (the slot opens straight onto it)
##                              1 L2  the STAFF LANDING, 12 x 6 m on a corbel course at the slot
##                              2 L4  the WEST GALLERY (to the court and the landing deck)
##                              3 628 the SKY BALCONY, 12 x 6 m on the blade's west end at the
##                                    Starlight Room's floor, read as the room's terrace
##                            A lit door surround at each stop (pass 3 / 5).
##   keep-outs .............. landing_clear(), court_rect(), arch_clear(), staff_clear(),
##                            dock_clear() (ends at y 74 since pass 2), lift_face_clear(),
##                            lift_stop_rect(i), promenade_gap(), rail_keep() (the train's tube and
##                            low station, needed in every variant), rail_keep_high() (only if the
##                            high line is built): later passes put
##                            no window run, band, relief or furniture inside them (only what the
##                            place itself needs).
##   downstairs ............. below L1 the TRUNK: core +-54, four buttress piers a face (8 wide,
##                            4 proud), a cove flaring under the L1 base course. Nothing small.
##   other faces ............ local east (world WEST): calm stone with ONE channel in the base
##                            block and the blade (one window run, one lit group). Local north
##                            (world SOUTH, the back): the WEDGE ROOF (a steep slope, painted dark,
##                            standing seams later) and the blade's back with one group of three
##                            channels above it; podium pilasters.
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
## PARTS (split in pass 2; listed in scene.gd REGIONS; shared helpers in hotel/solids.gd). Seams
## are flat planes; each part closes its own top and bottom.
##   SEAMS: door_y() (L4, podium | block and front), block_y1() (L6, block | blade; the wedge roof
##   rises past it behind the blade to L7), hole_y1() inside x +-HOLE_HALF (blade | top: the room),
##   room_y1() everywhere else (blade | cap).
##   podium (regions/podium.gd)  ground .. L4: trunk, podium, staff door + ledge, dock apron,
##                               vents, the staff landing, the lift slot's lower run
##   block  (regions/block.gd)   L4 .. L6 (and the wedge roof to L7): base block with the wings
##                               (to base_y1()), door arch, glass column, the neck (base_y1() ..
##                               L6), the wedge roof, the west gallery
##   blade  (regions/blade.gd)   L6 .. room_y1(): blade (closed soffit over the neck), channels,
##                               hole reveals, lift slot, the end channel's tall lit strip, sky balcony (the blade
##                               leaves x +-HOLE_HALF open above hole_y0(); the top part owns the
##                               room across the hole)
##   top    (regions/top.gd)     hole_y1() .. tank_y1(): Starlight Room (inside the hole's x
##                               range only), cap, VESPER, the END CLOCKS on the cap's end faces,
##                               machine house
##   front  (regions/front.gd)   add-ons: landing deck + brackets (outer edge d -72 = world d -33,
##                               THE PROMENADE's opening promenade_gap()), canopy on the two LAMP
##                               PYLONS (deck's outer corners), stepped corbels (the west one pierced
##                               by the gallery's passage CORBEL_PASS; the hanger rods were removed after gate 3); the lit soffit
##                               edge; the L4 RAILS (l4_rails()); HOTEL VESPER 1.5 m on the fascia
##   door   (regions/door.gd)    pass 3: the door group on the innermost reveal's back plane
##                               (door_d() -37: frame, three lit drums, dark leaves, lit transom), the
##                               lobby slot up into the arch head, the glass column lit (block.gd's
##                               slot), two court lamps, the painted floor of deck / court / arch and
##                               the spill on reveals, wings and soffit (door_sources()), the lift's
##                               lit door surrounds at stops 2 (L4) and 3 (sky balcony, 628).
##                               Pass 5: THE PORTAL (two nested stepped frames in the court above
##                               the canopy, PORTAL_STEPS; the lit bronze rim round the arch), door
##                               leaves LEAF_H 4.2 m with push bars, one leaf open, drums 3.6 m,
##                               short-reach light (hot threshold, lamp pools, slate beyond ~10 m),
##                               figure shadows, the lore (TAXIS cab rank 0.5 m, a luggage cart), the
##                               sky balcony's rails (balcony_rails())
##   nav    (regions/nav.gd)     walk colliders at L4 (pass 3): l4_floors(), l4_rails() and the solids
##                               bounding the walk; the sky balcony (pass 5); L1 / L2 and the staff ledge: later
##   actors/entry_people.gd      four rig figures at the door and on the deck (pass 3)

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
const HALF_BLOCK := 56.0       ## the BASE BLOCK L4 .. base_y1(), x
const BLOCK_D0 := -46.0        ## its front (flush with the neck's and the blade's front: one sheer plane)
const BLOCK_D1 := 56.0
const WING_X0 := 24.0          ## the two forward wings x +-WING_X0 .. +-HALF_BLOCK ...
const WING_D0 := -58.0         ## ... d WING_D0 .. BLOCK_D0, L4 .. base_y1(), flat-topped (no pitch:
                               ## one level cornice with the base block; the judges read pitched
                               ## wing roofs as "flaps" / "horns")
const BASE_TOP := 24.0         ## base_y1() = L5 + BASE_TOP = 340: top of the base block and the wings
const HALF_NECK := 46.0        ## the NECK base_y1() .. L6 and the wedge: x +-46, a 10 m slit of sky
                               ## each side under the blade's 10 m cantilever
const HALF_BLADE := 56.0       ## L6 .. cap: the blade, d BLADE_D0 .. BLADE_D1; = HALF_BLOCK, so the
                               ## base block and the blade share the lift's face plane x -56
const BLADE_D0 := -46.0
const BLADE_D1 := -16.0        ## 30 m deep, so the 48 m hole shows through at 45 degrees
const WEDGE_TOP_LAYER := 6     ## the wedge roof: base_y1() at BLOCK_D1 up to L7 at BLADE_D1

## ---- the hole, the room, the cap ----
const HOLE_HALF := 24.0        ## x +-24 through the blade's full depth (brief: 20; widened in pass 1)
const HOLE_Y0 := -12.0         ## hole_y0() = L8 - 12 = 556 (brief: L8 + 4; lowered in pass 1)
const HOLE_H := 72.0           ## hole_y1() = 628 (brief: 56): the hole must read at 600 m
const ROOM_H := 24.0           ## the Starlight Room 628 .. 652
const ROOM_GLASS_IN := 1.0     ## the room's glass stands this far behind the blade's faces
const ROOM_PIERS := 6          ## per long face
const ROOM_PIER_W := 2.6     ## heavy mullions: the room reads as five tall lights, not a grid
const CAP_H := 16.0            ## 652 .. 668
const CAP_OUT := 1.0           ## the cap stands this far proud of the blade: a cornice line
const TANK_HALF_X := 30.0      ## the machine house on the cap's back half: 60 x 14 x 8, blunt
const TANK_D0 := -30.0
const TANK_H := 8.0

## ---- the front's channels (all the window runs live in channels) ----
const CHANNEL_W := 5.0
const CHANNEL_DEEP := 3.0
const FRONT_CHANNELS := [0.0, -35.0, 35.0, -44.0, 44.0]   ## x; the centre one runs from L6 and stops
                                                          ## under the hole (centre_channel_y1())
const CHANNEL_Y0 := 10.0       ## channel_y0() = L6 + 10 (side channels)
const CHANNEL_TOP := 8.0       ## channel_y1() = L8 - 8
const BACK_CHANNELS := [-12.0, 0.0, 12.0]                 ## x, on the blade's back above the roof
const EAST_CHANNEL_D := -31.0  ## local east (world west): one channel in the base block (L4 + 10 ..
                               ## base_y1()) and the blade (L6 .. lift_top())
const LAYER_DARK := 0.05       ## skin faces looking outward darken toward DEEP by this per metre of
                               ## depth behind the face (nested reveals step darker inward)

## ---- the rich door (front, L4) ----
const ARCH_W := 36.0           ## outer reveal; ARCH height = L5 - L4 = 72
const ARCH_STEP := 3.0         ## each reveal 3 m deeper and 3 m narrower a side
const ARCH_REVEALS := 3
const GLASS_COL_W := 8.0       ## the lit glass column above the arch head, into the centre channel
const GLASS_COL_GAP := 3.0     ## starts this far above the arch crown
const GLASS_COL_DEEP := 6.0    ## its slot depth (two reveal layers): it reads as a dark slot until lit

## ---- the landing and the canopy (front add-ons, L4) ----
const DECK_HALF := 15.0        ## x +-15 ...
const DECK_D0 := -72.0         ## ... d -72 .. WING_D0 (-58): 30 x 14 m; its outer edge is world d -33,
                               ## where THE PROMENADE from the opera meets it (promenade_gap())
const DECK_T := 2.5
const BRACKET_X := 13.0        ## two stepped brackets under the deck at x +-13, 4 m wide
const CANOPY_HALF := 28.0      ## 56 x 24 m: bears 4 m into each wing along the wing's full 12 m
const CANOPY_D0 := -72.0       ## 12 m beyond the lot edge (the add-on limit), over the whole deck
const CANOPY_D1 := BLOCK_D0    ## back to the block front: over the deck AND the door court
const CANOPY_Y := 16.0         ## underside above L4
const CANOPY_T := 2.5
const CANOPY_FASCIA := 2.5     ## an up-stand on the canopy's three open edges (its lit edge, pass 3)
const CORBEL_X0 := 24.5        ## the stepped corbels under the canopy's ends: |x| CORBEL_X0 .. CANOPY_HALF
const PROMENADE_HALF := 7.0    ## THE PROMENADE (opera's footbridge, 14 m) meets the deck's outer edge here

## ---- pass 3: the door group, the lamps, the rails, the small name (front, L4) ----
const DOOR_HALF := 8.5         ## the door frame at the back of the innermost reveal (d door_d()): x +-8.5
const DOOR_H := 7.5            ## its opening above L4: drums, side doors, the lit transom on top
const DOOR_FRAME := 1.4        ## the stone frame round it (jambs and head), proud of the back plane
const DRUM_R := 1.6            ## three revolving drums, 3.2 m across, 3.6 m tall (pass 5: human scale)
const DRUM_H := 3.6
const LEAF_H := 4.2            ## the door leaves in the outer bays (pass 5: was 5 m); push bar at PUSH_Y
const PUSH_Y := 1.05
const PORTAL_STEPS := [[21.5, 332.0, -55.0], [19.5, 324.0, -52.0]]   ## pass 5: THE PORTAL, two nested frames in the court above the canopy: [inner |x|, head underside (y at L4 = 244), front d]
const DRUM_X := [-4.8, 0.0, 4.8]
const LOBBY_HALF := 1.6        ## the narrow lobby slot over the fan-light (heavy bronze transoms, light low)
const FAN_R := 7.0             ## the FAN-LIGHT: a half disc of lit glass with bronze rays on the door head
const FAN_RAYS := 11
const DOOR_STEP := 1.3         ## the door frame's outer step (jambs and head), round door and fan
const PYLON_X := [12.2, 15.0]  ## the deck's two LAMP PYLONS at its outer corners: |x| range ...
const PYLON_D := 2.8           ## ... d DECK_D0 .. DECK_D0 + PYLON_D; they carry the canopy's front
const PYLON_TOP := 27.0        ## top of the pylon's lantern above L4 (the canopy's top is at 21)
const COURT_LAMPS := [Vector2(-20.5, -49.0), Vector2(20.5, -49.0)]   ## lamp standards (x, d) at the arch's jambs
const COURT_LAMP_H := 7.0
const RAIL_H := 1.1            ## all walk rails at L4 (drawn in front.gd, blocked in nav.gd)
const RAIL_IN := 0.3           ## rail line inside the walkable edge
const SMALL_NAME := "HOTEL VESPER"
const SMALL_NAME_H := 1.5      ## letters on the canopy's front fascia (the street's rule: <= 1.6 m)
const CORBEL_PASS := [-63.4, 6.0]   ## the west canopy corbel's passage for the gallery: d from .. -58, height

## ---- downstairs ----
const STAFF_X := 30.0         ## the staff door's axis on the front
const STAFF_SURROUND := Vector2(14.0, 24.0)
const STAFF_LEDGE := Vector2(20.0, 8.0)     ## along x, out
const DOCK_D := 2.0            ## the dock bay's axis on the local west face (bay d -13 .. 17)
const DOCK_BAY := Vector2(30.0, 70.0)       ## arched, 3 m deep, from L1
const DOCK_APRON_D0 := -28.0   ## the dock apron runs d -28 .. 17 (from the lift slot to the bay's end) ...
const DOCK_APRON_D1 := 17.0
const DOCK_APRON_OUT := 12.0   ## ... and 12 m out from the podium face, at L1
const VENT_D := [-40.0, 24.0]  ## the two steam vent ducts, 6 m square, proud of the west face
const VENT_W := 6.0
const TUBE_Y0 := 78.0          ## the low line's tube through the podium (rail_keep())
const TUBE_Y1 := 92.0

## ---- the lift ----
const LIFT_D := -22.0          ## slot axis on the local west face (in the blade's back half)
const LIFT_W := 8.0
const LIFT_BACK := 42.0        ## the slot's back plane is x = -LIFT_BACK from L1 to the top
const LANDING_W := 12.0        ## the staff landing (L2) and the sky balcony: 12 along d ...
const LANDING_OUT := 6.0       ## ... 6 m out from their face
const GALLERY_OUT := 6.0       ## the west gallery at L4: 6 m out from the podium face (x -64 .. -58)
const GALLERY_D1 := -16.0      ## its west leg runs d WING_D0 - GALLERY_OUT .. GALLERY_D1
const GALLERY_X1 := -15.0      ## its front leg runs x -64 .. -15 (meets the landing deck)
const SLAB_T := 2.0            ## floor slab thickness of landings, gallery and balcony

## ---- the head ----
const CAP_LETTER := 11.0       ## VESPER on the cap's front: the one large name
const END_CH_D := -35.0        ## the local-west end's channel (blade); the END CLOCK sits over it
const DIAL_R := 6.2            ## the END CLOCKS on the cap's two end faces (no letters): dial radius
const END_LIT_Y0 := 6          ## the end channel's one tall lit strip: from L7 (layer index) ...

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


## Top of the base block and the wings (340): one level cornice; the neck rises from here.
static func base_y1() -> float:
	return arch_top() + BASE_TOP


static func wing_y1() -> float:
	return base_y1()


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


## The wedge roof's top edge against the blade's back face (L7 = 480); it falls to base_y1() at
## BLOCK_D1. Its profile in (d, y): [BLOCK_D1, base_y1()], [BLADE_D1, base_y1()], [BLADE_D1, this].
static func back_roof_y1() -> float:
	return OpenPlan.layer_y(WEDGE_TOP_LAYER)


## The wedge roof's height at depth d (BLADE_D1 .. BLOCK_D1).
static func wedge_y(d: float) -> float:
	var k := clampf((BLOCK_D1 - d) / (BLOCK_D1 - BLADE_D1), 0.0, 1.0)
	return lerpf(base_y1(), back_roof_y1(), k)


## THE PROMENADE's landing on the deck's outer edge (plan, at door_y()): x +-7 at d DECK_D0 =
## world x -232 .. -218 at world d -33. The deck's rails (pass 5) end in posts at x +-7.
static func promenade_gap() -> Rect2:
	return Rect2(-PROMENADE_HALF, DECK_D0, 2.0 * PROMENADE_HALF, 0.0)


static func vent_y1() -> float:
	return OpenPlan.layer_y(VENT_TOP_LAYER)


## The lift: its stops (y) and the top of its slot.
static func lift_stops() -> Array:
	return [dock_y(), staff_y(), door_y(), hole_y1()]


static func lift_top() -> float:
	return hole_y1() + 12.0


## The slot's face plane (x): the base block's and the blade's west faces.
static func lift_face_x() -> float:
	return -HALF_BLOCK


## The slot's d range on the local west face.
static func lift_span() -> Vector2:
	return Vector2(LIFT_D - LIFT_W * 0.5, LIFT_D + LIFT_W * 0.5)


## The floor in front of stop i, in plan (x, d): Rect2(x0, d0, width along x, depth along d).
## Its walking surface is at lift_stops()[i]. 0 the dock apron, 1 the staff landing, 2 the west
## gallery's west leg, 3 the sky balcony.
static func lift_stop_rect(i: int) -> Rect2:
	match i:
		0: return Rect2(-HALF_PODIUM - DOCK_APRON_OUT, DOCK_APRON_D0, DOCK_APRON_OUT, DOCK_APRON_D1 - DOCK_APRON_D0)
		1: return Rect2(-HALF_PODIUM - LANDING_OUT, LIFT_D - LANDING_W * 0.5, LANDING_OUT, LANDING_W)
		2: return gallery_rects()[0]
		_: return Rect2(-HALF_BLADE - LANDING_OUT, BLADE_D1 - LANDING_W, LANDING_OUT, LANDING_W)


## The sill floor in the podium's 2 m deeper mouth at stops 0..2 (plan rect, x -58 .. -56).
static func lift_sill_rect() -> Rect2:
	var s := lift_span()
	return Rect2(-HALF_PODIUM, s.x, HALF_PODIUM - HALF_BLOCK, s.y - s.x)


## Where a rider stands after stepping out at stop i: (x, y, d), 3 m in front of the face plane.
static func lift_stand(i: int) -> Vector3:
	return Vector3(lift_face_x() - 3.0, float(lift_stops()[i]), LIFT_D)


## The openworld/lift/ SPEC fields this building fixes (building-local x, y, z; z = -d). The
## install step adds id, cab, speed, camera, look.
static func lift_spec() -> Dictionary:
	var names := ["dock", "staff", "gallery", "starlight"]
	var st: Array = []
	for i in 4:
		var p := lift_stand(i)
		st.append({"y": p.y, "name": names[i], "stand": Vector3(p.x, p.y, -p.z)})
	return {"at": Vector3(lift_face_x(), 0.0, -LIFT_D), "normal": Vector3(-1, 0, 0),
		"slot": Vector2(LIFT_W, HALF_BLOCK - LIFT_BACK), "bottom": dock_y(), "top": lift_top(),
		"face_top": lift_top() + 4.0, "stops": st}


## The west gallery at L4 in plan (x, d): [west leg, front leg]. The front leg joins the landing
## deck at x GALLERY_X1 and runs past the door court's west edge (x -24 .. -15 at d WING_D0).
static func gallery_rects() -> Array:
	var x0 := -HALF_PODIUM - GALLERY_OUT
	var d0 := WING_D0 - GALLERY_OUT
	return [Rect2(x0, d0, GALLERY_OUT, GALLERY_D1 - d0), Rect2(x0, d0, GALLERY_X1 - x0, GALLERY_OUT)]


# ---- KEEP-OUTS: later passes put no window run, band, relief or furniture inside these (only
# what the place itself needs). Plan rects are Rect2(x0, d0, w along x, h along d); face rects are
# Rect2(t0, y0, w along t, h along y) with t = x on the front / back and t = d on the side faces.

## The landing deck's clear bay (plan, at door_y()): 20 x 10 m on the axis, open to the canyon
## through the axis rail opening (x +-4 at d DECK_D0).
static func landing_clear() -> Rect2:
	return Rect2(-10.0, DECK_D0 + 1.0, 20.0, 10.0)


## The door court (plan, at door_y()): 48 x 12 m between the wings, under the canopy.
static func court_rect() -> Rect2:
	return Rect2(-WING_X0, WING_D0, 2.0 * WING_X0, BLOCK_D0 - WING_D0)


## The door arch and its glass column (front face, t = x): the 36 x 72 arch plus 2 m round it,
## and the 8 m column from the arch crown to L6.
static func arch_clear() -> Array:
	return [Rect2(-ARCH_W * 0.5 - 2.0, door_y(), ARCH_W + 4.0, arch_top() - door_y() + 2.0),
		Rect2(-GLASS_COL_W * 0.5 - 2.0, arch_top(), GLASS_COL_W + 4.0, block_y1() - arch_top())]


## The staff entrance (front face, t = x): the 14 x 24 surround plus 3 m, from the corbel foot.
static func staff_clear() -> Rect2:
	return Rect2(STAFF_X - STAFF_SURROUND.x * 0.5 - 3.0, staff_y() - 12.0, STAFF_SURROUND.x + 6.0, STAFF_SURROUND.y + 15.0)


## The dock composition (west face, t = d): bay, apron and both vents, L1 - 14 .. TUBE_Y0 - 4
## (split in pass 2: above it the train's tube portal, rail_keep(), then the vents' heads).
static func dock_clear() -> Rect2:
	var d0: float = float(VENT_D[0]) - VENT_W * 0.5 - 2.0
	var d1: float = float(VENT_D[1]) + VENT_W * 0.5 + 2.0
	return Rect2(d0, dock_y() - 14.0, d1 - d0, TUBE_Y0 - 4.0 - dock_y() + 14.0)


## The train's volumes (screenshots/citypass/_data/rail/RESERVATIONS.md, a proposal; plan rects
## Rect2(x0, d0, w, h) with [y0, y1]). NEEDED IN EVERY VARIANT: the low line's tube right through
## the podium (x +-58, d -7 .. 7, y 78 .. 92, a portal ring local d -10 .. 10, y 75 .. 95 on both
## side faces) and the low station hall (x +-36, d -14 .. 14, y 78 .. 108). Nothing that cannot
## move may stand there (the vents at d -40 / 24 and the dock bay (to y 70) are clear).
static func rail_keep() -> Array:
	return [[Rect2(-HALF_PODIUM - 2.0, -10.0, 2.0 * HALF_PODIUM + 4.0, 20.0), TUBE_Y0 - 3.0, TUBE_Y1 + 3.0],
		[Rect2(-36.0, -14.0, 72.0, 28.0), TUBE_Y0, staff_y() + 28.0]]


## ONLY IF THE HIGH LINE IS BUILT: its terminus hall in the base block (x -56 .. 10, d 1 .. 15,
## y 262 .. 275), its portal in the local-west face (d 5 .. 11, y 262 .. 270), and a lift stop at
## 263.5 with a gallery outside that face (x -62 .. -56, d -28 .. 1). Pass 2 keeps that face plain
## (nothing proud) in d -28 .. 15, y 258 .. 278; the hall is inside the closed block.
static func rail_keep_high() -> Array:
	var y := door_y()
	return [[Rect2(-HALF_BLOCK, 1.0, 66.0, 14.0), y + 18.0, y + 31.0], [Rect2(-HALF_BLOCK - 6.0, -28.0, 6.0, 43.0), y + 14.0, y + 34.0]]


## The lift's face strip (west face, t = d): the slot plus 4 m a side, L1 .. lift_top() + 4.
static func lift_face_clear() -> Rect2:
	var s := lift_span()
	return Rect2(s.x - 4.0, dock_y(), s.y - s.x + 8.0, lift_top() + 4.0 - dock_y())


## ---- the walk at L4 (pass 3): floors and rails, ONE source for what is drawn (front.gd) and
## what blocks (nav.gd). Plan (x, d); walking surface door_y().

## The back plane of the innermost arch reveal: the door stands on it.
static func door_d() -> float:
	return BLOCK_D0 + ARCH_STEP * ARCH_REVEALS


## The walkable floors at L4: [deck, court, arch floor (to the door), gallery front leg, gallery
## west leg incl. the podium ledge up to the base block's face (x -56)].
static func l4_floors() -> Array:
	var gr: Array = gallery_rects()
	var gw: Rect2 = gr[0]
	return [Rect2(-DECK_HALF, DECK_D0, 2.0 * DECK_HALF, WING_D0 - DECK_D0), court_rect(),
		Rect2(-ARCH_W * 0.5, BLOCK_D0, ARCH_W, door_d() - BLOCK_D0), gr[1],
		Rect2(gw.position.x, gw.position.y, -HALF_BLOCK - gw.position.x, gw.size.y)]


## The rails at L4: [[a, b], ...] plan points (x, d) of the rail line, RAIL_IN inside the walkable
## edge. Derived from the walkable boundary: the deck's outer edge (open on the axis for THE
## PROMENADE, posts at x +-PROMENADE_HALF; ending in the lamp pylons), its east side turning along
## the court's front edge to the east wing's corner, its west side turning along the gallery's
## front leg (broken by the west canopy corbel, the gallery passes through it) and its west leg to
## the gallery's end, closed across to the base block's face. Open where routes meet: deck | court,
## deck | gallery, the court's west mouth to the gallery, the lift's door.
static func l4_rails() -> Array:
	var r := RAIL_IN
	var d0 := DECK_D0 + r
	var pd := DECK_D0 + PYLON_D
	var px := float(PYLON_X[0])
	var hx := DECK_HALF - r
	var gr: Array = gallery_rects()
	var gw: Rect2 = gr[0]
	var go := gw.position.x + r                 # the gallery's outer rail line (x)
	var gd := gw.position.y + r                 # the front leg's outer rail line (d)
	var ge := gw.end.y - r                      # the gallery's end (d)
	return [
		[Vector2(-px, d0), Vector2(-PROMENADE_HALF, d0)],
		[Vector2(PROMENADE_HALF, d0), Vector2(px, d0)],
		[Vector2(hx, pd), Vector2(hx, WING_D0 + r)],
		[Vector2(hx, WING_D0 + r), Vector2(WING_X0, WING_D0 + r)],
		[Vector2(-hx, pd), Vector2(-hx, gd)],
		[Vector2(-hx, gd), Vector2(-CORBEL_X0, gd)],
		[Vector2(-CANOPY_HALF, gd), Vector2(go, gd)],
		[Vector2(go, gd), Vector2(go, ge)],
		[Vector2(go, ge), Vector2(-HALF_BLOCK, ge)],
	]


## The posts where a rail ends free (not in a wall): the promenade opening.
static func l4_rail_posts() -> Array:
	var d0 := DECK_D0 + RAIL_IN
	return [Vector2(-PROMENADE_HALF, d0), Vector2(PROMENADE_HALF, d0)]


## Pass 5: the SKY BALCONY's rails (lift stop 3, lift_stop_rect(3), at hole_y1()): derived from its
## walkable boundary, RAIL_IN inside: from the lift surround's front jamb along the front end (d0),
## round the outer edge (x0) and back along the back end (d1) to the back jamb. Open only at the
## wall (the lift's door is in the face). [[a, b], ...] plan points (x, d).
static func balcony_rails() -> Array:
	var r := lift_stop_rect(3)
	var ri := RAIL_IN
	var ls := lift_span()
	var fx := lift_face_x() - LIFT_JAMB_OUT
	var x0 := r.position.x + ri
	var da := r.position.y + ri
	var db := r.end.y - ri
	# the rails run into the jambs where the jambs stand inside the balcony's ends, else to the face
	var xa := fx if ls.x - LIFT_JAMB_GAP - LIFT_JAMB < da else lift_face_x()
	var xb := fx if ls.y + LIFT_JAMB_GAP + LIFT_JAMB > db else lift_face_x()
	return [[Vector2(xa, da), Vector2(x0, da)], [Vector2(x0, da), Vector2(x0, db)], [Vector2(x0, db), Vector2(xb, db)]]


## The lift's lit door surround at its L4 stop (local west face x -56): jambs d [s.x - 3.2, s.x - 1.2]
## and [s.y + 1.2, s.y + 3.2], 0.8 m proud, up to door_y() + LIFT_SURROUND_H; the slot stays open above (the cab
## runs on up). Kept under rail_keep_high()'s 258.
const LIFT_SURROUND_H := 9.0
const LIFT_JAMB := 2.0
const LIFT_JAMB_OUT := 0.8
const LIFT_JAMB_GAP := 1.2     ## face left plain between slot and jamb: the lift module's call lamp
                               ## sits there (openworld/lift/lift.gd: 0.55 m beyond the slot's edge)


## Reveal i (0 = outermost) of the door arch: [half width, crown y, depth behind the front].
static func arch_reveal(i: int) -> Array:
	return [ARCH_W * 0.5 - ARCH_STEP * i, arch_top() - ARCH_STEP * i, ARCH_STEP * (i + 1)]


## The glass column above the arch: [y0, y1].
static func glass_col() -> Array:
	return [arch_top() + GLASS_COL_GAP, block_y1()]


## The unlit stone's soft height gradient (Light.stone): [y, extra brightness] stops.
static func stone_lift() -> Array:
	# fix round 1 (pass-5 gate, STONE): a steeper ramp so it survives the fog: darker low, lighter high
	return [[ground_y(), -0.4], [dock_y(), -0.12], [door_y(), 0.02], [block_y1(), 0.5], [cap_y1(), 1.3]]
const SKY_K := 0.30


## The unlit stone at p with outward normal n (DEEP on faces looking up or down).
## Pass 5 (STONE): the sky-side lift is stronger (SKY_K 0.30, was 0.22), so planes that face
## different ways step in value. It stays in the building's own frame (front = the lit side, as the
## casino's), not turned with the install: turned, the canyon front would lose its lift and read as
## the dark wall the row judge named.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0, SKY_K)


## WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The painted light of the hole: the Starlight Room's soffit, a glowing rectangle facing down.
static func soffit_source() -> Dictionary:
	var dc := (BLADE_D0 + BLADE_D1) * 0.5
	return Light.area(Vector3(0.0, hole_y1() - 0.2, -dc), Vector3.DOWN,
		Vector3(HOLE_HALF, 0, 0), Vector3(0, 0, (BLADE_D1 - BLADE_D0) * 0.5), 1.1, 12.0)   # fix round 1: reach 30 -> 12 (the reveals read as a glowing panel from the far slant)
