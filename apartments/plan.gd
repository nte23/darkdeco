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
##   silhouette ............. THE SLIM ORIEL TOWER RISING SHEER OUT OF A BROAD BLOCK WITH A DARK
##                            ATTIC (pass 2: the pass-1 mansard shoulders read as a pyramid hip
##                            and are gone). A broad base (+-56) to L4, a broad block L4..L5 (the
##                            door's storey) ending in ONE LEVEL CORNICE at cornice_top() 320, on it
##                            a near-vertical dark slate ATTIC (ATTIC_H 26 m, faces 80 deg, ending
##                            level at attic_top() 346 on the front, its ends vertical) whose roof
##                            is LEVEL (gate 3) and filled: four glazed monitor ridges, a plant
##                            house, two water tanks, two big blunt CHIMNEY STACKS at its back
##                            corners. Out of it a SLIM TOWER 48 wide (+-24), 42 deep, L5..L8,
##                            sheer on every side, whose whole front is FIVE canted ORIELS (7 wide
##                            on a 9.5 pitch, x 0, +-9.5, +-19; 1.5 m corner piers), the strongest
##                            verticals of the row (the stone between them painted near DEEP).
##                            Front read at 600 m: 112 wide block with a level dark attic band :
##                            48 wide sheer tower. No slope shows from the front or the sides.
##                            THE CROWN, a blunt OPEN BELVEDERE: oriels 0, 2, 4 run on above the
##                            garden parapet as three full-width posts (7 m) to a continuous flat
##                            LID slab (6 thick, 2 m overhang all round, top_y() 597); the open
##                            band between them (20 m tall, two 12 m bays) shows the roof
##                            garden's warm glow on the lid's soffit: a lantern head, lit to the
##                            front only (the back is a closed wall, the sides are closed behind
##                            a 10 m open front bay). Oriels 1 and 3 end at the parapet. On the
##                            lid: the TANK HOUSE rising through it (TANK_UP above the lid) at the
##                            back and a low glazed ROOF LANTERN (dim, the garden's glow) in front
##                            of it, so the lid is not a bare flat roof from the flying car.
##                            The only slim tower of the six; the only oriel front; the only
##                            belvedere.
##   signature features ..... 1. the five oriels (7 wide, 6 proud of the stone between them).
##                            2. THE ONE WINDOW: oriel 3 (x +9.5) at L7 + 12, one pane lit hot with
##                               its shade a quarter down; the rest of the oriel glass dark.
##                            3. the level dark attic band (the step in the silhouette).
##                            4. the lantern belvedere: the warm soffit seen between three posts.
##                            5. the doorman's canopy at L4 with THE MONTFORT (1.6 m, its edge), the
##                               stair column in the centre oriel above the door (L5..L6), a low warm
##                               depth only (pass 5: dimmed, it must never rival 14B).
##   pass 5 (the public face) THE APARTMENT HOUSE's door, not BOURSE's or ESTREL's: the long canopy to the
##                            kerb with the small name stays; the two lantern POSTS are gone: two bronze
##                            WALL LANTERNS on the portal's jambs (LAMPS, LAMP_H) and a soft light under
##                            the soffit (Parts.src_canopy, the lit coffers); the DOORMAN stands at the
##                            door by his LECTERN (the callers' book); a POLICE trestle by the way to the
##                            lift (BARRIER). Door leaves DOOR_LEAF_H 4.2 m, push bars at 1.0-1.12 m.
##                            The lobby light (Parts.src_door) reaches ~5 m (was 13): hot at the
##                            threshold, slate beyond. Every lit thing but 14B is dim (stair column,
##                            oriel panes, wing panes, glass column over the door).
##   human-scale places ..... THE RICH DOOR, L4 (244), front (south): a 30 x 66 square-headed hole in
##                              the block's plinth with three nested reveals, the door 6 x 14 at
##                              its back, the canopy 48 x 10 in front with MONTFORT on it, the lit
##                              glass stair column in the centre oriel straight above.
##                            THE DROP-OFF TERRACE, L4, front: the base's roof strip 112 x 14 in
##                              front of the block (d -56..-42); the clear LANDING PAD 16 x 10 east
##                              of the canopy (pad_rect(): x 28..44, d -56..-46); the rest filled
##                              later (planters, lamps, the doorman's box, a car). Rails on the
##                              open edges (later pass). KEEP-OUTS: pad_rect() stays clear; a
##                              clear route 6 m wide from door_rect() (x +-15) east along d -50..-44
##                              to the pad; canopy columns (pass 3) only at |x| <= 24 and
##                              d -52..-42, outside the pad.
##                            TRADESMEN'S AND SERVANTS' DOOR, L2 (80), front: a 14 x 22 stepped hole
##                              in the base at x -30; a railed ledge 20 x 8 on corbels (8 m is the
##                              most a 30 m side canyon allows).
##                            RESIDENTS' GARAGE, L1 (0), WEST face: a mouth 40 x 16, 8 deep, under a
##                              hood slab; an apron 20 x 8 (side canyon limit) for the cars.
##                            THE ROOF GARDEN, L8 (568): under the belvedere's lid, the tank house
##                              (16 x 14) against the closed back wall.
##   the lift ............... ONE shaft on the EAST: a deep LIFT COURT cut into the base, the block
##                            and the attic's east side (x 30..56, d -34..-6, open from L1 to
##                            the sky: a visible notch in the shoulder from the east); on its back
##                            wall a proud SPINE (x 24..32, against the tower's east wall,
##                            d -28..-12) runs from L1 to L8 + SPINE_HEAD (the machine head stands
##                            beside the belvedere) with the dark SLOT 8 wide x 4 deep (x 28..32,
##                            d -24..-16; lift_slot()) open EAST, cut clean through every solid.
##                            Stops: L1 (garage; the court floor), L2 (servants), L4 (lobby),
##                            L7 + 12 (14B), L8 (garden). Each stop above L1 has a LANDING GALLERY
##                            (gallery_rects()): a slab 8 x 18 in front of the slot (x 32..40,
##                            d -34..-16) and an arm along the court's south wall west to a door:
##                            in the court's back wall (x 30) at L2 and L4, in the tower's east
##                            wall (x 24) at L7 + 12, through a gate in the garden parapet at L8.
##                            The standing spots: lift_spec() (format of openworld/lift/lift.gd).
##                            The tallest lift of the row.
##   downstairs ............. L2 tradesmen's door (front), L1 garage (west), the lift; below L1 the
##                            TRUNK: core +-54, three stepped buttress piers a face, into the haze.
##   what is lit ............ the murder pane (hot), 3-4 dim panes in the oriels (later), the stair
##                            column, the door and its reveals, the canopy's underside and MONTFORT,
##                            the terrace lamps, the belvedere's soffit (the garden glow), the
##                            servants' door, the garage office and one bay, the lift cab and its
##                            stop surrounds. Everything else dark stone. Lit share well under the
##                            casino's: the story is told by one window.
##   faces .................. south: the oriels, the door, the terrace (the composition).
##                            east: the lift court notch, the spine, the galleries and the EAST
##                            ORIEL beside the spine, lit at 14B's floor (one composition).
##                            west: the garage mouth below, the canted BAY on the block, the
##                            servants' stair stack up the tower.
##                            north: the attic's back, the chimney stacks, the tower's back with the
##                            light-well slot and one pair of window runs (one stretch lit).
##   lot .................... B2 (world centre x -375, d 255; front SOUTH, local = world offset).
##                            Installed. Boxed in: B3 in front is an 843 m generated tower, so the
##                            front is seen only grazing from the cross street; the city views are
##                            in screenshots/citypass/_data/street/VIEWS_apartments.md.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0.
## The FRONT is the SOUTH face (toward -d, world +z). Installed front south: local = world.
## HEIGHTS only through OpenPlan.layer_y (defaults: ground -450, L1 0, L2 80, L3 144, L4 244,
## L5 316, L6 412, L7 480, L8 568). Solids inside +-60 m; named add-ons (canopy, ledge, apron)
## at most 8 m into the 30 m side canyons round B2.
##
## PARTS (pass 2: one region file each, listed in scene.gd REGIONS; shared helpers and colours in
## apartments/parts.gd, every number here):
##   base   ground_y() .. layer_y(L4)   regions/base.gd: trunk + buttresses, base, corner pylons,
##                                       garage mouth, L2 door, terrace floor and fascia, the lower
##                                       lift court and its floor
##   block  layer_y(L4) .. attic_top()  regions/block.gd: the block with the rich door's hole and
##                                       reveals, the front wings' reveals, the west bay, the cornice
##                                       (level), the ATTIC round the tower's foot and its roof
##                                       (roof_y()), the two chimney stacks
##   tower  layer_y(L5) .. layer_y(L8)  regions/tower.gd: the tower (+-24), the oriels to L8, their
##                                       glass, slits and transoms, the stair column, the one window,
##                                       the dim panes, the west stair stack, the east runs flanking
##                                       the spine, the back's light well and runs
##   crown  layer_y(L8) .. top_y() + TANK_UP  regions/crown.gd: parapet, the oriel heads (posts and
##                                       stubs), side and back walls, the lid and its lit soffit, the
##                                       tank house through the lid, the roof lantern
##   spine  layer_y(L1) .. L8 + SPINE_HEAD  regions/spine.gd: the lift spine and its slot, the court's
##                                       shadow sheets, the landing galleries (crosses every seam: a
##                                       named add-on of the lift; pass 4 adds the stops' surrounds)
##   front  add-ons                     regions/front.gd: canopy, THE MONTFORT (small, on the canopy
##                                       edge), later terrace furniture, ledge, apron, rails
##   front  (pass 3)                    also: the door at the hole's back (bronze leaves, surround,
##                                       transom, side lights, the two glass strips GLASS_COL over it),
##                                       the canopy's four columns, the lamp pair, the pad's marks, the
##                                       doorman's box, the car, the planters, the terrace PARAPET
##                                       (terrace_parapets()), the L4 gallery's RAIL (gallery_rails())
##   nav    (pass 3: L4; pass 4: rest)  regions/nav.gd: walk floors and blockers from the SAME Plan
##                                       numbers as the drawn rails: done at L4 (terrace, hole,
##                                       passage, L4 gallery); pass 4 adds the L2 ledge, the garage
##                                       apron and mouth, the court floor, the other galleries, the
##                                       roof garden.
## PASS 3: THE LIFT PASSAGE (PASS, x 33..39, d -42..-34, PASS_H 9 high) is cut through the east
## wing's foot (block.gd _cut_box) from the terrace, just north of the pad, to the L4 lift gallery;
## the court's shadow sheet opens there (spine.gd). The lift door's lit SURROUND at L4 (spine.gd
## _surround(): bronze jambs and head 0.6 proud of the spine's face round the slot's mouth, lit
## edges, a dial plate, spill on the gallery): pass 4 calls it at every stop. Nothing enters the
## slot (openworld/lift/lift.gd draws the gates and cab there).
## Seams: L4 (base | block), L5 (block | tower: the tower's foot stands inside the block and its
## attic up to attic_top()), L8 (tower | crown). Each part closes its own top and bottom.
## KEEP-OUTS: door_rect() (x +-15, L4..L4+66) on the block front is the door's; the block
## front's wing reveals stay outside x +-20. pad_rect() stays clear (only its painted line and four
## flush corner lamps). The route band d -50..-44 from the door east to the pad, and PASS, stay
## clear. Build time target under 3 s.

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
const ATTIC_H := 26.0          ## the dark slate attic on the cornice (faces 80 deg; level on the front)
const ATTIC_IN := 4.5          ## its front and back lean in this far over ATTIC_H (atan(26 / 4.5) = 80 deg)
const ATTIC_IN_SIDE := 0.0     ## its east and west ends are VERTICAL (gate 3): no shoulder slope in the front silhouette
const ATTIC_FRONT := -40.0     ## its front at the foot (= TOWER_CORE: 2 m behind the block front)
const ROOF_FALL := 0.0         ## the attic's roof is LEVEL (gate 3; was 14 m to the north), filled with monitors and stacks
const CHIMNEY := Vector3(14.0, 10.0, 24.0)   ## the two chimney stacks: width (x), depth (d), above attic_top()
const CHIMNEY_X := 38.0        ## their centres x +-38 ...
const CHIMNEY_D := 38.0        ## ... at d 38 (the back corners; hidden from the street by the attic)
const TANK_UP := 10.0          ## the tank house rises this far above the lid
const LANTERN := Vector3(24.0, 12.0, 4.0)   ## the roof lantern on the lid: x, d, height

## ---- the rich door (L4, front, in the block's plinth, on x 0)
const DOOR_FRAME := Vector2(30.0, 66.0)   ## the hole: width, height
const DOOR_HOLE_D := 9.0                  ## its depth
const DOOR_REVEALS := 3                   ## nested reveals stepping in
const DOOR_REVEAL_STEP := 2.0             ## each reveal: in by this on each side and on the head
const DOOR := Vector2(6.0, 14.0)          ## the door's PORTAL at the back (the bronze leaves are DOOR_LEAF_H, the fan above)
const DOOR_LEAF_H := 4.2                  ## the bronze leaves' height (human scale; gate 3: were 13.5)
const CANOPY := Vector3(48.0, 10.0, 2.0)  ## width (x), out (d), thickness
const CANOPY_Y := 14.0                    ## underside above L4
const SIGN_H := 1.6                       ## THE MONTFORT, small, on the canopy's front edge (rule: <= 2 m)
const SIGN_TEXT := "THE MONTFORT"

## ---- the tower
const HALF_TOWER := 24.0       ## L5..L8, one width (48 m against the block's 112)
const TOWER_FRONT := -42.0     ## the front pier plane (= the block's front)
const TOWER_CORE := -40.0      ## the stone between the oriels, 2 m back
const TOWER_BACK := 0.0
const WELL_W := 8.0            ## the light-well slot on the back, full height
const WELL_D := 3.0

## ---- the oriels
const ORIEL_N := 5
const ORIEL_PITCH := 9.5       ## centres x 0, +-9.5, +-19 (outer edge 22.5: 1.5 m corner piers)
const ORIEL_W := 7.0
const ORIEL_OUT := 6.0         ## proud of TOWER_FRONT (8 proud of the core; gate 3: deeper so the five read in fog)
const ORIEL_FACE_W := 4.6      ## the canted front face
const ORIEL_Y0 := 4.0          ## the oriels start this far above layer_y(L5) (on the cornice)
const MURDER_ORIEL := 3        ## index 0..4 west to east: x +9.5
const MURDER_Y := 12.0         ## the one window's sill above layer_y(L7)
const MURDER_PANE := Vector2(3.4, 10.0)

## ---- the crown: the open belvedere
const PARAPET_H := 3.0
const POST_ORIELS := [0, 2, 4] ## these oriels run on above the parapet as the belvedere's posts
const OPEN_H := 20.0           ## the open band between the parapet and the lid
const LID_H := 6.0             ## the flat lid slab
const LID_OVER := 4.5          ## its overhang all round (beyond the oriel fronts on the south; gate 3: was 2)
const SIDE_OPEN_D := 10.0      ## the open front bay of each side wall, from the core plane back
const WALL_T := 2.0            ## the belvedere's side and back walls
const TANK := Vector2(16.0, 14.0)   ## the tank house: width, depth (against the back wall, up to the lid)

## ---- the lift (east)
const COURT_X0 := 30.0         ## the lift court: x COURT_X0..HALF_BASE, d COURT_D
const COURT_D := Vector2(-34.0, -6.0)
const SPINE_X := Vector2(24.0, 32.0)      ## against the tower's east wall (HALF_TOWER)
const SPINE_D := Vector2(-28.0, -12.0)
const SLOT_W := 8.0            ## along d, centred on the spine
const SLOT_DEPTH := 4.0        ## x 28..32: cut through the base, block, cornice and attic
const SPINE_HEAD := 14.0       ## the slot's head above L8 + 4 (slot_top())
const HEAD_UP := 7.0           ## the machine head rises this much more (it carries the lift's DIAL on its east face)
const DIAL_R := 3.6            ## the floor dial's radius
const LIFT_STOPS := [0, 1, 3]  ## layers; plus murder_y() and layer_y(L8)
const GALLERY_OUT := 8.0       ## a landing gallery: from the spine's face this far east,
const GALLERY_ARM := 6.0       ## its arm along the court's south wall (d COURT_D.x .. + this)
const GALLERY_T := 1.2         ## slab thickness
const LIFT_CAB := Vector3(6.0, 5.0, 3.5)

## ---- the L2 door (front) and the garage (west)
const L2_DOOR_X := -30.0
const L2_DOOR := Vector2(14.0, 22.0)
const L2_DOOR_D := 4.0
const L2_REVEAL := 3.0                    ## the inner step of the L2 door (each side and the head)
const GARAGE_STRIP_X := -40.0             ## the west strip of the base (with the garage mouth) ends here
const L2_LEDGE := Vector2(20.0, 8.0)
const GARAGE := Vector2(40.0, 16.0)       ## mouth: width (d), height, centred on d 0, at L1
const GARAGE_D := 8.0
const GARAGE_HOOD := Vector2(4.0, 3.0)    ## hood slab: out, thickness
const APRON := Vector2(20.0, 8.0)         ## along d, out (x)

## ---- pass 3: THE DOOR'S PLACE at L4 (front.gd draws it, nav.gd walks it: one set of numbers)
const PASS := Rect2(33.0, -42.0, 6.0, 8.0)   ## the LIFT PASSAGE through the east wing (x 33..39, d -42..-34):
                                              ## from the terrace, north of the pad, to the L4 lift gallery
const PASS_H := 9.0                           ## its height above L4 (under the east wing reveal's foot, L4 + 10)
const PARAPET := Vector2(0.8, 1.2)            ## the terrace's stone parapet: thickness, height (cap included)
const RAIL_H := 1.15                          ## the gallery's bronze rail
const RAIL_T := 0.22
const CANOPY_COLS := [-23.2, -9.0, 9.0, 23.2] ## x of the canopy's four thin bronze columns ...
const CANOPY_COL_D := -51.2                   ## ... their centre d (the canopy's outer edge is d -52)
const CANOPY_COL_W := 0.7
const LAMPS := [Vector2(-16.6, -42.75), Vector2(16.6, -42.75)]  ## pass 5: two bronze WALL LANTERNS on the portal's jambs (the block front just outside the hole's mouth, x, d of the lantern's middle); the lantern posts are gone
const LAMP_H := 4.4                           ## the lantern's middle above L4 (lantern 0.9 x 1.5 on a bracket)
const PLANTERS := [Vector2(-50.5, -51.0), Vector2(51.0, -51.0)]  ## the two square planters (centres x, d)
const PLANTER := Vector3(6.0, 6.0, 1.6)       ## width, depth, height
const TREE := Vector3(5.2, 5.2, 3.6)          ## the blunt clipped square mass standing on it (no trunk)
const KIOSK := Vector2(-20.0, -45.6)          ## the doorman's box (centre x, d) ...
const KIOSK_S := Vector3(2.6, 2.6, 3.4)       ## ... its size
## pass 5, LORE at the door: the doorman's LECTERN with the callers' book (callers are announced:
## the doorman knows who went up that night), and a POLICE trestle beside the way to the lift (the
## lift the murderer took; the police are in the house tonight). Letters at most 0.4 m.
const LECTERN := Vector2(-7.4, -36.2)         ## x, d (in the hole, west of the door, by the doorman)
const BARRIER := Vector2(27.6, -43.1)         ## x, d (against the block front, west of the lift passage; pass-5 gate fix: 30 -> 27.6, clear of the east canopy column's line from the cross street)
const CAR := Vector3(-36.0, -50.0, 74.0)      ## the parked car: x, d, yaw deg (nose from north toward east; crooked)
const DOOR_BACK_FRAME := Vector2(1.2, 1.2)    ## the door's bronze surround: jamb width, head height
const GLASS_COL := Vector3(2.4, 22.0, 56.0)   ## the stair hall's glass over the door: TWO tall strips this wide, y0, y1 above L4 ...
const GLASS_COL_X := 2.8                      ## ... their centres at x +-this
const SURROUND := Vector3(1.2, 7.6, 1.6)      ## the lift door's lit surround: jamb width, its opening height, head


## The walkable terrace inside its parapet (x, d): the base's front strip (the parapet stands just
## outside it, on the fascia's lip and over the base's side faces).
static func terrace_rect() -> Rect2:
	var e := HALF_BASE
	return Rect2(-e, -e, 2.0 * e, block_front() + e)


## The terrace's parapet runs [x0, x1, d0, d1]: the south edge and both ends, joined at the corners;
## each end runs on to the block's corner pylon (d block_front() - PYLON_OUT). No opening: the pad is
## reached from the air, the door, the passage and the hole from the terrace's north side.
static func terrace_parapets() -> Array:
	var i := HALF_BASE
	var o := i + PARAPET.x
	var dn := block_front() - PYLON_OUT
	return [[-o, o, -o, -i], [-o, -i, -i, dn], [i, o, -i, dn]]


## The landing gallery of the stop at y (one of gallery_rects()); {} if none.
static func gallery_at(y: float) -> Dictionary:
	for g in gallery_rects():
		if absf(float(g["y"]) - y) < 0.5:
			return g
	return {}


## A lift gallery's open edges (gallery_at(y)["rects"][0], x 32..40, d -34..-16):
## east (over the court) and north, joined at their corner; the south end meets the court's south
## wall (beside the passage), the north rail's west end the spine's face. [x0, x1, d0, d1].
static func gallery_rails(g: Dictionary) -> Array:
	var r: Rect2 = g["rects"][0]
	var t := RAIL_T
	return [[r.end.x - t, r.end.x, r.position.y, r.end.y], [r.position.x, r.end.x, r.end.y - t, r.end.y]]


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func entry_y() -> float:
	return layer_y(L4)


static func cornice_top() -> float:
	return layer_y(L5) + CORNICE_H


static func attic_top() -> float:
	return cornice_top() + ATTIC_H


## The attic's roof plane: its height at d (level along x; falls ROOF_FALL toward the north).
static func roof_y(d: float) -> float:
	var df := ATTIC_FRONT + ATTIC_IN
	var db := HALF_BASE - ATTIC_IN
	return attic_top() - ROOF_FALL * clampf((d - df) / (db - df), 0.0, 1.0)


static func oriel_y0() -> float:
	return layer_y(L5) + ORIEL_Y0


static func lid_y0() -> float:
	return layer_y(L8) + PARAPET_H + OPEN_H


static func top_y() -> float:
	return lid_y0() + LID_H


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
	return [SPINE_X.y - SLOT_DEPTH, SPINE_X.y, dc - SLOT_W * 0.5, dc + SLOT_W * 0.5, layer_y(L1), slot_top()]


## The slot's head: above the garden stop, under the spine's machine head.
static func slot_top() -> float:
	return layer_y(L8) + SPINE_HEAD - 4.0


## The lift stops (y of each landing).
static func lift_stop_ys() -> Array:
	var out: Array = []
	for i in LIFT_STOPS:
		out.append(layer_y(i))
	out.append(murder_y())
	out.append(layer_y(L8))
	return out


## The landing galleries in front of the slot (every stop above L1; L1 stands on the court floor):
## [{"y": floor, "rects": [Rect2 (x, d) ...], "door": Rect2 (x, d) of the doorway it leads to}].
static func gallery_rects() -> Array:
	var out: Array = []
	var ys := lift_stop_ys()
	for k in range(1, ys.size()):
		var y: float = ys[k]
		var west := COURT_X0 if y < attic_top() else HALF_TOWER
		var front := Rect2(SPINE_X.y, COURT_D.x, GALLERY_OUT, SPINE_D.y - 4.0 - COURT_D.x)
		var arm := Rect2(west, COURT_D.x, SPINE_X.y - west, GALLERY_ARM)
		var door := Rect2(west - 1.0, COURT_D.x + 1.0, 1.0, 4.0)
		out.append({"y": y, "rects": [front, arm], "door": door})
	return out


## The lift's spec for openworld/lift/lift.gd (building-local node coordinates, z = -d).
static func lift_spec() -> Dictionary:
	var s := lift_slot()
	var dc: float = (s[2] + s[3]) * 0.5
	var names := ["garage", "servants", "lobby", "14B", "garden"]
	var stops: Array = []
	var ys := lift_stop_ys()
	for k in ys.size():
		stops.append({"y": ys[k], "name": names[k],
			"stand": Vector3(SPINE_X.y + 3.0, ys[k], -dc), "look": Vector3(0, 0, 1)})
	return {"id": "montfort", "at": Vector3(SPINE_X.y, 0.0, -dc), "normal": Vector3(1, 0, 0),
		"slot": Vector2(SLOT_W, SLOT_DEPTH), "bottom": layer_y(L1), "top": slot_top(),
		"cab": LIFT_CAB, "speed": 8.0, "ramp": 2.0, "home": 2, "stops": stops,
		"camera": {"out": 40.0, "side": 10.0, "rise": 4.0, "lag": 0.3}}


## The unlit stone's height gradient: [y, extra brightness] stops (Light.stone).
## Pass-5 gate fix: a steeper ramp over the tower (L5 .. L8) so the foot reads darker and the head
## fog-lighter in the city (the city's fog had flattened the old ramp: top = bottom in the frames).
## Fix round 2: the block's storey (L4 .. L5) ramps too (darker by the canopy, lighter to the cornice;
## it was one flat value), the tower's foot a step darker and its head a step lighter.
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [layer_y(L1), -0.15], [layer_y(L4), -0.1], [layer_y(L4) + 0.5, -0.34],
		[layer_y(L5), -0.08], [layer_y(L6), 0.1], [layer_y(L7), 0.5], [layer_y(L8), 1.0], [top_y(), 1.25]]


## How far a face turned away from the street (south) steps toward DEEP: east (the sky side of the
## canyon) a little, west more, north most. Pass-5 gate fix: the value step between planes that face
## different ways (the casino's and THE COURIER's faces step clearly; ours were one slate).
const TURN_DARK := {"east": 0.16, "west": 0.24, "north": 0.3}


## The unlit stone at p with outward normal n: the height gradient, a step toward the city's teal
## with height, a small lift on faces turned to the sky side, a step darker on faces turned away
## from the front. Faces looking up or down: DEEP.
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	var k := clampf((p.y - layer_y(L1)) / (top_y() - layer_y(L1)), 0.0, 1.0)
	var c := Light.stone(base.lerp(TEAL, 0.05 + 0.10 * k), n, p.y, stone_lift(), 1.0)
	var t := 0.0
	if n.z < -0.5:
		t = TURN_DARK["north"]
	elif n.x > 0.5:
		t = TURN_DARK["east"]
	elif n.x < -0.5:
		t = TURN_DARK["west"]
	return c.lerp(DEEP, t) if t > 0.0 else c


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
