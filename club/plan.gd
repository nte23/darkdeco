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
##                            Q medallion (10 m) over the gate's inner arch. "Members only.
##                            Minutes never kept."
##   lore (two lines) ....... The men who own the city (mayor, commissioner, judges, the casino's,
##                            VALMONT's and the newspaper's owners) dine here in private rooms; cars
##                            drive in through the gate so nobody sees who arrives. After midnight
##                            the cellar is a speakeasy behind a tobacconist's shop, the detective's
##                            way in (speakeasy -> service lift -> the loggia: who dined with whom).
##   silhouette ............. A FLORENTINE PALAZZO BLOCK UNDER ONE GIANT CORNICE: one broad, sheer,
##                            almost blind square block (+-50, FLUSH corners: no corner pylons, no
##                            reveal joints; that is BOURSE's vocabulary), from L1 to 380, capped by a
##                            massive cornicione (to +-60: 10 m overhang, 380 .. 396) on a two-step
##                            bed; just under it the LOGGIA as one continuous dark-and-gold belt on
##                            both street faces. One strong horizontal at L5 (the band course over
##                            the gate). Below L1 a heavier trunk (+-56) on a plinth (+-58) with two
##                            broad stepped buttresses a face into the haze. Top 396, wide and low
##                            against BOURSE (480, slender, stepped lid): the street's squat cube.
##   signature features ..... 1. the monolith: blind stone, the strongest height ramp of the row, a
##                               clear face step (E/W faces lighter), thin edge strips on the corners.
##                            2. the cornice: one giant shadow band 10 m out, 16 m tall, its soffit
##                               and the 24 m painted shadow under it the darkest stone.
##                            3. THE LOGGIA: five broad openings (11 m, palazzo rooms, not belfry
##                               slots) on 5.25 m piers from corner pier to corner pier (+-38), on
##                               BOTH the front and the local-west face, symmetric about the gate,
##                               the free square corner pier between them; a balcony course at the
##                               floor; lit warm from inside: the crown's "lantern".
##                            4. THE GATE: a deco portal, two SQUARE-headed reveals (40 x 72 to the
##                               L5 band, 34 x 66) and ONE round inner arch (28 wide, crown L4 + 60)
##                               with the drive-in court glowing behind; two pylons flanking it from
##                               L3 up through the band to the loggia sill.
##   human-scale places ..... a. THE GATE, L4 (rich door, gate_y()), front (local SOUTH = world EAST):
##                               the portal, the pylons, an 8 m apron slab 44 wide (kerbs on its side
##                               edges), the court behind (28 wide x 24 deep, soffit at L4 + 60), the
##                               members' door 6 x 12 at its back under a lit glass column 6 x 30.
##                            b. THE LANDING = the court floor: a clear 16 x 10 bay (court_bay()),
##                               roofed, walled on three sides; the open edge is the inner arch.
##                               Fallback: the apron (44 x 8). Speeder approach untested.
##                            c. THE TOBACCONIST + speakeasy door, L2, front, west of the gate: a
##                               shop recess 12 x 10 (SHOP_X) and the door beside it (SPEAKEASY_X) on
##                               a railed ledge 20 x 8 (LEDGE_X) on stepped corbels.
##                            d. THE COAL AND CELLAR DOCK, L1, back (local NORTH = world WEST): a
##                               hooded bay 20 x 12, a deck 24 x 8 on brackets; the kitchen flue
##                               rises above it as one broad channel to a blunt head under the
##                               cornice (the back's one composition). The trunk's top forms a
##                               4.5 m ledge round the block at L1 (the way from the dock to the lift).
##                            e. THE LOGGIA floor at loggia_floor_y() (members at the balustrade).
##                            f. THE LIFT landings (east face): ledges 12 x 4 at L2, L4, the loggia.
##   what is lit ............ the loggia (both faces), the court (door, glass column, its walls and
##                            soffit), the tobacconist; the roof lantern (from above only, dim);
##                            later: the grille, the medallion's uplight, two torcheres on the apron,
##                            the speakeasy lamp, the dock lamp, the lift cab, ONE pair of window
##                            runs (east face). The least lit hero of the row, under the casino.
##   downstairs ............. L2: tobacconist + unmarked speakeasy door (front). L1: coal and
##                            cellar dock (back). Trunk: plain, plinth, two buttresses a face.
##   the lift ............... ONE dark slot 8 x 4 on the local-EAST face (world NORTH), lift_slot(),
##                            lift_spec(); stops LIFT_STOPS: L1 (trunk ledge, from the dock round
##                            the north-east corner), L2 (landing; inside: the speakeasy), L4
##                            (landing; inside: a staff corridor west along d -20 to the court's
##                            east wall, a service door at x +14: NAV NOTE ONLY, never a solid),
##                            the loggia floor (landing; inside: the gallery's east end).
##   keep-outs .............. keepouts() (local AABBs x, y, d; the owner part named): the arch
##                            approach, the court bay, the apron's open front edge, the dock deck and
##                            van bay, the L2 ledge's walk strip, the lift slot and its stands.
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
## canyons here): at most 8 m: the apron (front), the L2 ledge (front), the dock deck (back);
## the lift landings 4 m (east).
##
## PARTS (one region file and one owner each; flat seams; each closes its own top and bottom).
## Every part extends club/stone.gd (materials, all painted sources, the stone colour, the cornice
## shadow, the recess darkening, _edges / _fbox / _flue) and builds with club/solid.gd.
##   foot   ground_y() .. foot_y1() (= L1)    regions/foot.gd: trunk +-56 on a heavy two-step base
##                                            (+-60 to ground + 60, +-58 to ground + 170), stepped
##                                            buttresses, cap course +-58 (L1 - 8 .. L1), dock deck
##   block  foot_y1() .. loggia_y0() (332)     regions/block.gd: the sheer block, two base courses,
##                                            the L5 band; ONE composition per face: front = gate
##                                            portal + court + stepped pylons (8 m pier + 4 m blade)
##                                            + apron, L2 shop / speakeasy / ledge; local west =
##                                            THE BLIND PORTAL (3 square-headed steps, 40 m wide,
##                                            L3 .. L5, unlit); local east = lift slot + THE LIBRARY
##                                            (frame 18 x 50 m, two glass runs, one dim lit stretch);
##                                            back = dock bay + the fluted flue (three flutes)
##   top    loggia_y0() .. cornice_y1() (396)  regions/top.gd: the loggia (deep, dark, glow LOW on
##          + the roof gear (to 414)          the back wall behind lit openings only: 5 front, 3
##                                            west; one dark column per opening), balcony course,
##                                            beam, two-step bed, drip course, cornice slab with a
##                                            light lip, flue head, lift head; the inward roof, the
##                                            raised lantern (8 m), THE CHIMNEY STACK (22 x 12, top
##                                            cornice + 18 = 414, at the back)
##   gate   add-ons at L4 (pass 3)            regions/gate.gd: the members' door on the court's back
##                                            wall (dark bronze leaves 6 x 6.2, lit transom and
##                                            sidelights, a stepped frame to L4 + 46.5 with a three-step
##                                            head, the glass column 6 x 30, a canopy on two tie rods,
##                                            two door lamps), two grille leaves folded against the
##                                            court's side walls (glow behind the bars), the lobby's
##                                            light painted across the court and the apron, the apron's
##                                            rails (side edges from the pylons' faces, front edge to
##                                            the marker lamps at |x| 14, a kerb between: the car's way
##                                            in), two torcheres 14 m, the reveals' edge strips, the Q
##                                            medallion on the band (the ONLY letter: Q 5.6 m), the lift
##                                            door's surround at L4 and the L4 lift landing's rails
##   nav    colliders (pass 3)                regions/nav.gd: L4 floors (apron, reveals, court) and
##                                            blockers on the same lines as gate.gd's rails, kerb,
##                                            lamps, jambs, court walls, door; the L4 lift landing
##   actors actors/gate_people.gd             four rig figures (Plan.FIGURES): doorman, member, chauffeur,
##                                            a man on the apron
## PASS 5 (the public face): painted light ends near its source (stone.gd _k, TCUT 1.2 .. 2.3
## reaches), slate walked floors, a push bar at 1.05 m, LORE at the door (CAR: a member's car with
## its chauffeur in the court; CARD_PLATE: the bronze card slot), a steeper stone ramp, FACE_STEP
## 1.3, darker recesses, wider edge strips, apron coves; build time ~1.06 s (Solid scan + memo).
## Paint: every new source lives in stone.gd _sources() (lit through stone.gd _lit, which skips the
## sources out of reach). block.gd and top.gd emit their cell solids as slabs along d
## (Solid.clipped_d) for build time.
## KEEP-OUTS of pass 3 (besides keepouts()): arch_approach ends at the inner arch; court_lane
## (bay width, arch to the bay's back) stays clear for the car; the court's side strips hold the
## grilles, its last 7 m the door's furniture; the apron's front edge between the marker lamps
## holds only the kerb.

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
const FACE_STEP := 1.3               ## east / west faces this much lighter, after the teal lerp (pass 5: 1.16 -> 1.3)

## Layers (indices into OpenPlan.layer_y).
const DOCK_LAYER := 0          ## L1: the coal dock, the foot | block seam
const SHOP_LAYER := 1          ## L2: the tobacconist + speakeasy door
const GATE_LAYER := 3          ## L4: THE RICH DOOR, the court, the landing
const TOP_LAYER := 4           ## L5: the cornice is measured from here

## Half widths (m).
const HALF_FOOT := 56.0        ## the trunk ground .. L1 (its top is a 4.5 m ledge round the block)
const HALF_PLINTH := 58.0      ## the plinth at the trunk's foot ...
const PLINTH_H := 170.0        ## ... ground .. ground + 170 (pass 2: heavier)
const HALF_FOOT_BASE := 60.0   ## the lowest base step, to the lot line ...
const FOOT_BASE_H := 60.0      ## ... ground .. ground + 60
const HALF_FOOT_CAP := 58.0    ## the trunk's cap course under the ledge at L1 ...
const FOOT_CAP_H := 8.0        ## ... L1 - 8 .. L1
const BUTTRESS_W := 14.0       ## two a face, centred at +-BUTTRESS_T
const BUTTRESS_T := 28.0
const BUTTRESS_OUT := 4.0      ## proud of the trunk (to +-60) up to the first step ...
const BUTTRESS_STEP_F := 0.667 ## ... (fraction of ground .. L1), then half as proud ...
const BUTTRESS_END_F := 0.911  ## ... dying into the trunk here
const HALF_A := 50.0           ## THE BLOCK (fly_cam.gd and views.py aim with it); corners FLUSH
const CORNER_W := 12.0         ## the loggia's free corner pier (and the plain stone at each corner)
const BASE_H := 10.0           ## the block's base course at L1, BASE_OUT proud
const BASE_OUT := 1.5
const BASE2_H := 6.0           ## the base's second, lighter course over it
const BASE2_OUT := 0.8
const BAND_H := 6.0            ## THE BAND COURSE at L5 (the gate's lintel line), round all four faces
const BAND_OUT := 1.5
const HALF_CORNICE := 60.0     ## the cornice slab: 10 m overhang
const BED_OUT := Vector2(3.0, 6.0)   ## the two steps of the bed under the cornice, out from the block

## Heights above / below the top layer (L5).
const CORNICE_ABOVE := 80.0    ## cornice top = L5 + 80 = 396
const CORNICE_H := 16.0        ## cornice slab 380 .. 396 (brief: 12; 16 so the cap reads at 600 m)
const LOGGIA_H := 48.0         ## the loggia part: 332 .. 380 (sill, openings, beam)
const LOGGIA_SILL := 6.0       ## 332 .. 338: the balustrade course; the loggia floor is at 338
const LOGGIA_BEAM := 10.0      ## 370 .. 380: the heavy beam under the cornice (in the cornice's painted shadow)
const LOGGIA_DEPTH := 10.0     ## the gallery, measured from the block face
const LOGGIA_OPEN_W := 11.0    ## opening width (brief: 4; 11 so it reads as a gallery of rooms)
const LOGGIA_PIER_D := 2.5     ## the piers' depth from the face (shallow: the glow shows from 45 deg)
const LOGGIA_FRONT_N := 5      ## openings on the front, corner pier to corner pier
const LOGGIA_WEST_N := 5       ## openings on the local-west face, the same span
const LOGGIA_WEST_LIT := 3     ## of which only the three nearest the corner glow (the brief's three)
const LOGGIA_GLOW_H := 11.0    ## the back wall glows warm over this height above the floor (a soft rise, gone by 2 x) ...
const GLOW_DARK := Color("#2d2a24")  ## ... and falls to this dark warm brown by 1.9 x it
const LOGGIA_COL_W := 1.8      ## one dark square column in each opening ...
const LOGGIA_COL_BACK := 2.2   ## ... this far back from the face
const LIP_H := 1.4             ## the cornice's light top lip
const DRIP_H := 2.5            ## a recessed drip course under the cornice slab ...
const DRIP_IN := 1.5           ## ... this far in from the slab's edge
const BALCONY_OUT := 1.5       ## the balcony course at the loggia floor, proud ...
const BALCONY_H := 2.0         ## ... and tall
const ROOF_DROP := 12.0        ## the four roof planes fall inward from the cornice top ... (pass 5 fix round: 10 -> 12)
const HALF_LANTERN := 15.0     ## ... to the glass lantern 30 x 30 ...
const LANTERN_H := 8.0         ## ... a raised glass box on a 1.5 m curb, a lidded top (seen from above)
const LANTERN_MULLION := 5.0   ## its mullion spacing

## THE GATE (front, L4): two square-headed reveals and one round inner arch; the court behind.
const ARCH_W := 40.0           ## outer opening; the reveals step in REVEAL_STEP a side and back
const REVEAL_STEP := 3.0
const REVEALS := 3             ## reveal 0 and 1 square-headed, reveal 2 the round inner arch
const REVEAL_DROP := 6.0       ## reveal 1's head this far under reveal 0's (= the L5 band)
const COURT_W := 28.0          ## = ARCH_W - 2 x (REVEALS - 1) x REVEAL_STEP = the inner arch's span
const COURT_D := 24.0          ## behind the inner arch
const COURT_H := 60.0          ## the court soffit at L4 + 60 = the inner arch's crown
const BAY := Vector2(16.0, 10.0)   ## the clear landing bay on the court floor (x, d)
const DOOR := Vector2(6.0, 9.5)    ## the members' door at the court's back wall (pass 3: 12 -> 9.5, human scale) ...
const COLUMN := Vector2(6.0, 30.0) ## ... and the lit glass column above it ...
const COLUMN_GAP := 4.0        ## ... over a stone lintel this tall (door and column are two things)
const PYLON_W := 8.0           ## two pylons flanking the portal, L3 .. loggia_y0()
const PYLON_GAP := 2.0         ## between the portal's outer edge and the pylon
const PYLON_OUT := 2.5         ## proud of the block (1 m proud of the L5 band)
const PYLON_LAYER := 2         ## L3: the pylons start here (clear of the L2 shop)
const PYLON_BLADE_W := 4.0     ## the pylon's middle blade, standing further out ...
const PYLON_BLADE_OUT := 1.5   ## ... up to the band course's top
const APRON_W := 44.0          ## the doorstep slab in front of the portal, L4
const APRON_OUT := 8.0
const APRON_T := 3.0           ## its thickness; two stepped brackets under it
const BRACKET_A := 9.0         ## every stepped bracket under a slab: the upper step this tall ...
const BRACKET_B := 18.0        ## ... the lower step ending this far under the slab's underside

## PASS 3: THE RICH DOOR (regions/gate.gd), the landing's rails (gate.gd + regions/nav.gd), the
## medallion, the lift's door at L4. Local x along the face, d out (negative = in front of the court's back wall).
const LEAF_H := 4.2            ## the members' door: two dark bronze leaves 6 x 4.2 (gate fix round: 6.2 -> 4.2, human scale) ...
const TRANSOM := Vector2(4.5, 9.5)  ## ... under a bronze FAN transom (y over gate_y(); rays over dim glass) ...
const SIDELIGHT := Vector2(3.3, 4.3) ## ... and two narrow lit sidelights (|x| range), up to LEAF_H (dark bronze above)
const DOOR_FRAME := Vector4(4.3, 5.0, 7.0, 46.5)  ## the stepped frame: inner step |x| 4.3..5 (0.8 proud), outer pilaster 5..7 (1.6 proud), to y + 46.5
const FRAME_OUT := Vector2(0.8, 1.6)
const CANOPY := Vector3(6.5, 5.0, 10.7)   ## the members' canopy: half width, depth out, underside y over gate_y()
const CANOPY_T := 0.8
const DOOR_LAMP := Vector3(9.5, 2.5, 5.2)  ## the pair of door lamps: |x|, out from the back wall, lantern foot y
const TORCH := Vector3(19.4, 2.0, 11.6)    ## the two torcheres: |x|, in from the apron's front edge, lantern foot y
const MARKER_X := 14.0         ## the two marker lamps (bollards) on the apron's front edge, at |x| ...
const KERB_H := 0.35           ## ... the low kerb between them: the car's way in
const RAIL_H := 1.1            ## every rail (apron, lift landing): top
const RAIL_IN := 0.15          ## the rails' line, this far inside the walkable edge
const GRILLE := Vector4(1.0, 12.0, 24.0, 0.35)  ## the folded grille leaves on the court's side walls: d from court_d0() + x .. + y, height z, off the wall w
const MEDALLION_R := 5.2       ## the bronze Q medallion on the band course over the gate (10.4 m) ...
const MEDALLION_T := 1.5       ## ... standing this proud of the band
const Q_H := 5.6               ## the Q's letter height (the building's only letter; no name anywhere)
const LIFT_FRAME := Vector3(2.0, 0.8, 9.2)  ## the lift door's surround at L4: jamb width, proud, height
## The figures at the door and on the landing (actors/gate_people.gd): [x, d, yaw] (yaw 0 = facing
## out of the front, world +z in the design frame), all at gate_y().
## pass 5 fix round: the doorman stands IN the open right leaf's doorway (the lobby's light behind him).
const FIGURES := [[1.6, -16.1, 0.0], [0.9, -22.6, PI], [8.3, -24.4, -0.45], [-9.0, -54.6, 0.5]]
## pass 5 fix round: the right leaf (x 0 .. DOOR.x / 2) stands AJAR, swung this far into the lobby, and
## the doorway behind it is a shallow lit pocket (the lobby) this deep: the leaves' 4.2 m read against
## the doorman standing in it. The walker still stops at the door plane (nav.gd: members only).
const LEAF_AJAR := 1.2         ## rad (about 69 degrees: the lobby shows past it)
const LOBBY_D := 3.0
## pass 5, LORE at the door: a member's car parked in the court beside the landing lane (plaza/car.gd,
## the game's one car; nose to the door; its chauffeur waits by it) [x, d, yaw rad] ...
const CAR := Vector3(11.0, -24.5, 0.0)
## ... and the members' CARD SLOT: a small bronze plate on the door frame's right inner step with a
## lit slit (members only: the detective needs a member's card), centre [x, y over gate_y()].
const CARD_PLATE := Vector2(4.65, 1.25)

## THE TOBACCONIST (front, L2), west of the gate, clear of the pylons (which start at L3).
const SHOP_X := Vector2(-38.0, -26.0)  ## the shop recess (x range)
const SPEAKEASY_X := Vector2(-24.0, -21.0)  ## the unmarked speakeasy door, east of the shop
const SHOP_H := 10.0
const SHOP_DEPTH := 3.0
const LEDGE_X := Vector2(-40.0, -20.0) ## the railed ledge 20 x 8 at L2
const LEDGE_OUT := 8.0
const LEDGE_T := 3.0

## THE COAL AND CELLAR DOCK (back, L1) and the flue.
const DOCK_BAY_W := 20.0
const DOCK_BAY_H := 12.0
const DOCK_BAY_DEPTH := 6.0
const HOOD_OUT := 4.0
const DOCK_DECK_W := 24.0
const DOCK_DECK_OUT := 8.0
const DOCK_DECK_T := 2.0
const FLUE_W := 12.0
const FLUE_OUT := 3.0
const FLUE_HEAD_W := 16.0
const FLUE_HEAD_OUT := 5.0
const FLUE_HEAD_H := 16.0      ## the blunt head under the cornice
const FLUE_GROOVE := 1.0       ## two grooves part the flue into three broad flutes ...
const FLUE_GROOVE_D := 1.4     ## ... this deep

## THE CHIMNEY STACK on the roof (the flue carried through it, back = north).
const STACK_W := 22.0
const STACK_D := Vector2(30.0, 42.0)
const STACK_H := 18.0         ## over the cornice top (414: still under VALMONT's L6 + a few m; at the back)

## THE BLIND PORTAL on the local-west face (world south): the gate's sealed echo.
const NICHE_W := 40.0
const NICHE_STEPS := 3
const NICHE_STEP := 5.0       ## the second step this much narrower a side ...
const NICHE_DEPTH := 3.0      ## ... and this much deeper (gate fix round: 1.5 -> 3, so the steps read at 400 m)
const NICHE_DROP := 8.0       ## ... and its head / foot this much inside the first's

## THE LIBRARY on the local-east face (world north): one frame, two glass runs, one dim stretch.
const LIB_D := Vector2(12.0, 30.0)   ## the frame (d range)
const LIB_DEPTH := 1.5
const LIB_Y := Vector2(14.0, 8.0)    ## from gate_y() + 14 to band_y0() - 8
const LIB_RUN_W := 5.0
const LIB_TRANSOM := 7.0
const LIB_LIT_H := 20.0
const GLASS_DARK := Color("#141d22")

## THE LIFT: one slot on the local-east face (+x), d range LIFT_D, LIFT_DEPTH deep; landings.
const LIFT_D := Vector2(-24.0, -16.0)
const LIFT_DEPTH := 4.0
const LIFT_STOPS := [0, 1, 3]  ## layer indices (L1, L2, L4); the loggia floor is the last stop
const LIFT_LANDING := Vector2(12.0, 4.0)   ## (d length, x out) of the landings at L2, L4, loggia
const LIFT_LANDING_T := 2.0
const LIFT_HEAD := 8.0         ## the slot runs this far over the top stop (the cab stands in it)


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


## THE BAND COURSE at L5: the outer reveal's head.
static func band_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func band_y1() -> float:
	return band_y0() + BAND_H


static func pylon_y0() -> float:
	return OpenPlan.layer_y(PYLON_LAYER)


## Head of square reveal k (0, 1); the inner round arch's crown is court_top_y().
static func reveal_head_y(k: int) -> float:
	return band_y0() - REVEAL_DROP * k


## The inner round arch: crown = the court soffit, spring = crown - half span.
static func arch_crown_y() -> float:
	return court_top_y()


static func arch_spring_y() -> float:
	return arch_crown_y() - COURT_W * 0.5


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
## eastward; west face: d from the south corner northward. n openings of LOGGIA_OPEN_W spread
## evenly over t0 .. t1 (default: corner pier to corner pier, +-38), so the row is symmetric
## about the gate's axis; the piers between come out (span - n * w) / (n - 1) = 5.25 m.
static func loggia_openings(n: int, t0: float = -HALF_A + CORNER_W, t1: float = HALF_A - CORNER_W) -> Array:
	var out := []
	var pier := (t1 - t0 - n * LOGGIA_OPEN_W) / maxf(n - 1, 1)
	var t := t0
	for i in n:
		out.append([t, t + LOGGIA_OPEN_W])
		t += LOGGIA_OPEN_W + pier
	return out


## THE LIFT. The slot in local (x, y, d): x from the face inward LIFT_DEPTH, d LIFT_D, L1 .. loggia floor.
static func lift_slot() -> AABB:
	return AABB(Vector3(HALF_A - LIFT_DEPTH, foot_y1(), LIFT_D.x),
		Vector3(LIFT_DEPTH, lift_top_y() - foot_y1(), LIFT_D.y - LIFT_D.x))


## The slot's head: the cab's height over the top stop.
static func lift_top_y() -> float:
	return loggia_floor_y() + LIFT_HEAD


## The stop heights: LIFT_STOPS layers, then the loggia floor.
static func lift_stop_ys() -> Array:
	var out := []
	for i in LIFT_STOPS:
		out.append(OpenPlan.layer_y(i))
	out.append(loggia_floor_y())
	return out


## The SPEC for openworld/lift/lift.gd (node-local x, y, z; z = -d), in the shape of
## exchange/plan.gd lift_spec(). Stands 3 m out from the east face, on the trunk ledge (L1) or on
## the landings (L2, L4, loggia), looking east into the side canyon.
static func lift_spec() -> Dictionary:
	var dc := (LIFT_D.x + LIFT_D.y) * 0.5
	var names := ["COAL DOCK", "TOBACCONIST", "THE COURT", "THE LOGGIA"]
	var ys := lift_stop_ys()
	var stops: Array = []
	for k in ys.size():
		stops.append({"y": ys[k], "name": names[k], "stand": Vector3(HALF_A + 3.0, ys[k], -dc),
			"look": Vector3(1, 0, 0), "zone": 2.0})
	return {
		"id": "quorum",
		"at": Vector3(HALF_A, 0.0, -dc),
		"normal": Vector3(1, 0, 0),
		"slot": Vector2(LIFT_D.y - LIFT_D.x, LIFT_DEPTH),
		"bottom": foot_y1(),
		"top": lift_top_y(),
		"face_top": loggia_y0(),
		"cab": Vector3(6.0, 4.0, 3.2),
		"speed": 6.0, "ramp": 2.0, "home": 0,
		"stops": stops,
		"camera": {"out": 26.0, "side": 10.0, "rise": 3.0, "lag": 0.25},
	}


## The lift landings (L2, L4, the loggia floor) in local (x, y, d): slabs on the east face.
static func lift_landings() -> Array:
	var out := []
	var dc := (LIFT_D.x + LIFT_D.y) * 0.5
	var ys := lift_stop_ys()
	for k in range(1, ys.size()):
		out.append(AABB(Vector3(HALF_A, ys[k] - LIFT_LANDING_T, dc - LIFT_LANDING.x * 0.5),
			Vector3(LIFT_LANDING.y, LIFT_LANDING_T, LIFT_LANDING.x)))
	return out


## KEEP-OUTS: local AABBs (x, y, d) nothing solid may enter except the owner part named.
##   arch_approach (front.gd: nothing; grille leaves fold within 1.5 m of the reveals, outside it)
##   court_bay     (nav: the car's clear bay, 8 m tall)
##   apron_edge    (front.gd: only the kerb and two low marker lamps; the car's way in)
##   dock          (lower pass: the deck's walk + the van bay in front of the hooded door)
##   ledge_walk    (lower pass: the L2 ledge's walk strip; rails only on its outer edge)
##   lift          (the lift module: the slot and a 3 m stand zone at each stop)
static func keepouts() -> Dictionary:
	var g := gate_y()
	var ri := ARCH_W * 0.5 - 1.5
	var cb := court_bay()
	var ao := -HALF_A - APRON_OUT
	var dk := DOCK_DECK_W * 0.5
	var sl := lift_slot()
	var dc := (LIFT_D.x + LIFT_D.y) * 0.5
	var ys := lift_stop_ys()
	var lift := [sl]
	for y in ys:
		lift.append(AABB(Vector3(HALF_A, y, dc - 3.0), Vector3(3.0, 3.0, 6.0)))
	# pass 3: the approach ends at the inner arch; the court's side strips hold the folded grilles,
	# its back 7 m the door's furniture (canopy, lamps, the doorman), the bay stays clear
	return {
		"arch_approach": AABB(Vector3(-ri, g, ao - 12.0), Vector3(ri * 2.0, reveal_head_y(1) - g, court_d0() - ao + 12.0)),
		"court_lane": AABB(Vector3(-cb.size.x * 0.5, g, court_d0()), Vector3(cb.size.x, 12.0, cb.position.y + cb.size.y - court_d0())),
		"court_bay": AABB(Vector3(cb.position.x, g, cb.position.y), Vector3(cb.size.x, 8.0, cb.size.y)),
		"apron_edge": AABB(Vector3(-APRON_W * 0.5, g, ao), Vector3(APRON_W, 4.0, 1.5)),
		"dock": AABB(Vector3(-dk, dock_y(), HALF_A - DOCK_BAY_DEPTH), Vector3(dk * 2.0, DOCK_BAY_H, DOCK_BAY_DEPTH + DOCK_DECK_OUT)),
		"ledge_walk": AABB(Vector3(LEDGE_X.x, shop_y(), -HALF_A - LEDGE_OUT + 1.0), Vector3(LEDGE_X.y - LEDGE_X.x, 3.0, LEDGE_OUT - 1.0)),
		"lift": lift,
	}


## The unlit stone's height ramp (Light.stone stops [y, extra brightness]): the strongest ramp of
## the row (the monolith's only ornament), dark into the haze, light under the cornice.
static func stone_lift() -> Array:
	# gate fix round: the upper ramp halved (it read as the palest block in the city's fog at 600 m)
	# pass 5: a steeper ramp over the seen part (L4 .. the loggia: darker low, fog-lighter high) at
	# about the same mean, so the dark house still has the row's clearest gradient
	# pass 5 fix round: the upper end pulled back (L5 0 -> -0.06, cornice_y0 0.24 -> 0.03, top 0.3 -> 0.08): at 375 m
	# the block's top sampled LIGHTER than the casino and VALMONT; the dark one of the row again
	# fix round 2: L5 -0.06 -> -0.1, cornice_y0 0.03 -> -0.03, top 0.08 -> 0.02: the world-south face (the
	# FACE_STEP plane) sampled 2-4 levels above the casino at the far pose
	return [[ground_y(), -0.4], [foot_y1(), -0.3], [gate_y(), -0.22], [band_y0(), -0.1], [cornice_y0(), -0.03], [cornice_y1(), 0.02]]


## The unlit stone at point p with outward normal n, for a base colour (WALL / WALL_X / PIER).
## Faces looking up or down are DEEP.
## Faces looking up or down blend to DEEP smoothly (curved soffits have no hard break); faces
## looking east / west get FACE_STEP after the teal lerp, so the step between the faces survives it.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	var up := absf(n.y)
	if up > 0.8:
		return DEEP
	var c := Light.stone(base, n, p.y, stone_lift(), 1.0)
	c = c.lerp(TEAL, Light._ramp(teal_mix(), p.y))
	if absf(n.x) > absf(n.z):
		c = Color(c.r * FACE_STEP, c.g * FACE_STEP, c.b * FACE_STEP)
	return c.lerp(DEEP, smoothstep(0.3, 0.8, up))


## How far the stone leans toward the haze teal with height (as THE COURIER's body): almost none
## in the haze, a clear slate-teal under the cornice, so the blind block reads as lit stone.
static func teal_mix() -> Array:
	# gate fix round: 0.3 / 0.36 -> 0.1 / 0.12 (THE QUORUM is the dark one of the row)
	return [[ground_y(), 0.0], [foot_y1(), 0.02], [cornice_y0(), 0.07], [cornice_y1(), 0.09]]


## The wall colour for a face: WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## PASS 2 helpers.
## The lit glass column's foot (over the members' door and a stone lintel).
static func column_y0() -> float:
	return gate_y() + DOOR.y + COLUMN_GAP


static func library_y0() -> float:
	return gate_y() + LIB_Y.x


static func library_y1() -> float:
	return band_y0() - LIB_Y.y


## The two glass runs (d ranges) in the library frame.
static func library_runs() -> Array:
	var m := (LIB_D.x + LIB_D.y) * 0.5
	var g := (LIB_D.y - LIB_D.x - 2.0 * LIB_RUN_W) / 3.0
	return [Vector2(LIB_D.x + g, LIB_D.x + g + LIB_RUN_W), Vector2(m + g * 0.5, m + g * 0.5 + LIB_RUN_W)]


## The one dimly lit stretch: Rect2(d0, y0, w, h) on the second run.
static func library_lit() -> Rect2:
	var r: Vector2 = library_runs()[1]
	return Rect2(r.x, library_y0() + 7.0, r.y - r.x, LIB_LIT_H)


## The flue's two grooves (x).
static func flue_grooves() -> Array:
	return [-FLUE_W / 6.0, FLUE_W / 6.0]


## The loggia's lit openings: [["front" | "west", t0, t1, strength], ...] (t along the face,
## widened 1.5 m). Gate fix round: NOT equal (ten equal patches read as a row of lit dots): the
## front's middle opening full, its neighbours 0.6, the ends 0.25; on the west face the corner
## opening 0.6, then 0.3, then 0.15: one warm depth round the corner, fading away.
const LOGGIA_FRONT_K := [0.5, 0.9, 1.0, 0.9, 0.5]   ## pass 5: ends 0.25 -> 0.4, 0.6 -> 0.7; fix round: 0.5 / 0.9 (warm in three openings from 375 m)
const LOGGIA_WEST_K := [1.0, 0.65, 0.3]           ## pass 5: a little more warm depth round the corner; fix round: 1.0 / 0.65 / 0.3


static func loggia_lit_spans() -> Array:
	var out := []
	var fo := loggia_openings(LOGGIA_FRONT_N)
	for i in fo.size():
		out.append(["front", float(fo[i][0]) - 1.5, float(fo[i][1]) + 1.5, float(LOGGIA_FRONT_K[i % LOGGIA_FRONT_K.size()])])
	var wo := loggia_openings(LOGGIA_WEST_N)
	for i in mini(LOGGIA_WEST_LIT, wo.size()):
		out.append(["west", float(wo[i][0]) - 1.5, float(wo[i][1]) + 1.5, float(LOGGIA_WEST_K[i])])
	return out
