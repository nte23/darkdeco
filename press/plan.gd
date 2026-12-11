extends RefCounted
## THE PLAN of scene "press": ONE building, the newspaper house "THE COURIER", from its radio
## mast down to the ground, at the open world's scale (it would fill one 120 m lot of
## openworld/plan.gd). Statics only; other scripts preload this.
## There is no reference picture for this building: the design is written in the region briefs.
## Its family look comes from the casino tower (tower/, same city, same artist) and the pictures
## in tower/reference/ and reference/concept.jpg. Where the casino is a bundle of organ-pipe
## piers, this is a working building: a broad stepped slab, lit through the night by its
## lit windows, its signs, its ticker and its clock.
##
## Axes as in the open world: x east, d = depth NORTH, world z = -d, y up. The building's axis
## is x = 0, d = 0. The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## Heights come from the open world's layer stack (OpenPlan.layer_y).
##
## Four parts, one region file and one owner each. A part's solids stay inside its tiers' half
## width + PROUD; only the named add-ons (doorstep, marquee, blade signs, dock, roof sign) reach
## further. Each part closes its own top and bottom, so the seams are flat planes.
##   hall  (press/regions/hall.gd):  ground_y() .. body_y0()   root + the printing hall + loading dock
##   body  (press/regions/body.gd):  body_y0() .. top_y0()     the office slab: piers, fluted bays, window runs
##   front (press/regions/front.gd): add-ons on the body: entrance + marquee, ticker band, blade signs
##   top   (press/regions/top.gd):   top_y0() .. mast_y()      setback block, roof sign, clock drum, cap, mast

const OpenPlan = preload("res://openworld/plan.gd")

const LOT := 120.0
const PROUD := 3.0
const NAME := "THE COURIER"    ## the roof sign and the marquee
const NAME_SHORT := "COURIER"  ## the vertical blade signs

## Shared face colours (the scene has no fog, so these are the colours on screen). The same
## values as tower/plan.gd, so the two buildings belong to one city.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows
const LIT_HOT := Color("#f6c27a")     ## the brightest light (clock dial, sign letters, the heart of a glow)

## Layers (indices into OpenPlan.layer_y).
const HALL_TOP_LAYER := 2      ## L3: seam hall | body
const DOCK_LAYER := 0          ## L1: the loading dock floor, on the EAST face
const ENTRY_LAYER := 3         ## L4: the public entrance, on the front
const TICKER_LAYER := 4        ## L5: the news ticker band wraps the body just above this layer
const TOP_LAYER := 6           ## L7: seam body | top (the body's roof)

## Half widths (m) of the square tiers, bottom to top. Starting values: tune from the pictures.
const HALF_ROOT := 56.0        ## ground .. L1 (the root wall; buttresses and corner pylons stand proud of it)
const HALF_HALL := 58.0        ## L1 .. L3: the printing hall
const HALF_BODY_A := 48.0      ## L3 .. L5
const HALF_BODY_B := 42.0      ## L5 .. L7
const HALF_TOP := 30.0         ## the setback block on the body's roof
const HALF_DRUM := 19.0        ## the clock drum

## The printing hall (hall.gd): tall lit windows with the presses as silhouettes behind them.
const HALL_WIN_H := 84.0       ## height of the hall's great windows, standing on L1 + 12
const DOCK_W := 40.0           ## loading dock along the east face (d), centred on d = 0
const DOCK_OUT := 10.0

## The entrance (front.gd), measured from layer_y(ENTRY_LAYER) on the front face.
const DOORSTEP_W := 30.0       ## the ledge in front of the doors (along x), centred on x = 0
const DOORSTEP_OUT := 8.0
const MARQUEE_W := 34.0        ## the canopy with the name in lit letters
const MARQUEE_Y := 7.0         ## its underside above the doorstep
const MARQUEE_OUT := 9.0
const ENTRY_CLEAR_H := 26.0    ## the body keeps the front plain this high above the entry layer

## The ticker (front.gd): a band of lit dots carrying a headline round all four faces.
const TICKER_Y := 6.0          ## its lower edge above layer_y(TICKER_LAYER)
const TICKER_H := 5.0
const TICKER_OUT := 1.2

## The blade signs (front.gd): vertical lit letters on the south-west and north-east corners.
const BLADE_Y0 := 12.0         ## lower end above layer_y(TICKER_LAYER) (front: was 18)
const BLADE_LETTER := 8.0      ## letter height; seven letters stacked with gaps (front: was 9)
const BLADE_OUT := 10.5        ## (front: was 6; the letters need the width, and it must read from 600 m)

## The top (top.gd), heights above top_y0().
const TOP_BLOCK_H := 70.0      ## the setback block
const ROOF_SIGN_LETTER := 12.0 ## "THE COURIER" as open letters on a frame, on the body's roof edge (front)
const DRUM_H := 52.0           ## the clock drum on the setback block
const CLOCK_D := 30.0          ## dial diameter, one dial on each face
const CAP_H := 26.0            ## the stepped cap
const MAST_H := 110.0          ## the radio mast


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## Seam hall | body.
static func body_y0() -> float:
	return OpenPlan.layer_y(HALL_TOP_LAYER)


## Seam body | top.
static func top_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func dock_y() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


static func entry_y() -> float:
	return OpenPlan.layer_y(ENTRY_LAYER)


static func ticker_y0() -> float:
	return OpenPlan.layer_y(TICKER_LAYER) + TICKER_Y


static func drum_y0() -> float:
	return top_y0() + TOP_BLOCK_H


static func cap_y0() -> float:
	return drum_y0() + DRUM_H


static func mast_y() -> float:
	return cap_y0() + CAP_H + MAST_H


## The body's tiers as [y0, y1, half width], bottom to top.
static func body_tiers() -> Array:
	return [
		[body_y0(), layer_y(TICKER_LAYER), HALF_BODY_A],
		[layer_y(TICKER_LAYER), top_y0(), HALF_BODY_B],
	]


## The part of the FRONT face the entrance owns (front.gd): (x_min, y_min, x_size, y_size).
## body.gd keeps the wall flat and unlit there.
static func entry_clear() -> Rect2:
	return Rect2(-MARQUEE_W * 0.5 - 3.0, entry_y() - 6.0, MARQUEE_W + 6.0, ENTRY_CLEAR_H + 6.0)


## THE FOOT (press/regions/foot_shared.gd, the foot kit foot/foot.gd). Plan rects are [x0, x1, d0, d1]
## in this building's frame (world x = 225 + x, world d = 105 + d); the front (south) face is d < 0.
const FOOT_WIN_LIGHT := 0.6        ## the hall's great windows as light on the walk (toned: the wall stays in the palette)
const FOOT_CALM_X := 36.0          ## THE BRIDGE's opening (world x 190..260): no lit thing of the foot within |x| < this on the south walk
const FOOT_LIFT_T := 42.0          ## the lift on the south face at t 42 (x -42, world x 183): walk (L2) -> gallery at L4
## the gallery at L4 from the lift's ledge to the doorstep's west side: along the body (as deep as the
## doorstep) and a passage beside the lift housing down to its ledge
const FOOT_GALLERY_OUT := 5.0     ## the gallery's depth out of the body's face (the doorstep's west rail opens this far)
const FOOT_GALLERY := [[-36.5, -15.0, -53.0, -48.0], [-36.5, -31.5, -60.2, -53.0]]
const FOOT_DOORSTEP_JOIN := [-15.0, -14.0, -53.0, -48.0]   ## where the gallery meets the doorstep (no rail)
const FOOT_GALLERY_BACK := [-36.5, -15.0, -48.0, -46.5]    ## the body behind the gallery (no rail, blocked)
## THE GALLERY's stepped brackets (under its floor, against the body: plan rects + the wall edge) and
## its lamp (x, d) by the outer rail
const FOOT_GALLERY_BRACKETS := [[-35.6, -34.4, -53.0, -48.0, "d1"], [-29.6, -28.4, -53.0, -48.0, "d1"],
	[-22.6, -21.4, -53.0, -48.0, "d1"], [-17.6, -16.4, -53.0, -48.0, "d1"]]
const FOOT_GALLERY_LAMP := [-25.0, -52.55]
## THE GREAT ARCH of the south face (below L1, the east end): centre t, clear width, the mass beside
## the mouth; its block runs t -60.5 .. -27.5, its top at L1 - 13 (under the great windows' keep-out)
const FOOT_ARCH_T := -44.0
const FOOT_ARCH_W := 30.0
const FOOT_ARCH_FRAME := 1.5
## THE WEST FACE's giant form: a tall mouth under the walk at the footbridge's landing, from the SW
## corner to the first great window's bay (t -60.2 .. -32.6)
const FOOT_WEST_ARCH_T := -46.4
const FOOT_WEST_ARCH_W := 24.6
