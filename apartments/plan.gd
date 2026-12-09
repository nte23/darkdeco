extends RefCounted
## THE PLAN of scene "apartments": ONE EMPTY BUILDING, the starting point for a new building in the
## style of the casino tower (tower/) and the newspaper house THE COURIER (press/).
## This is the file the next agent edits FIRST: copy the folder (docs/BUILDING_GUIDE.md), then
## write the building's design into the DESIGN block below, then change the tiers.
## Statics only; every other script of the scene preloads this file.
##
## DESIGN (fill in before modelling; docs/BUILDING_GUIDE.md section 3 has the checklist):
##   name / purpose ......... (empty building: none yet)
##   silhouette ............. a plain stepped slab: foot, three body tiers, a setback top block,
##                            a cap and a mast. Make it differ from the casino (a bundle of
##                            organ-pipe piers with a fan crown) and THE COURIER (a broad stepped
##                            slab with a clock drum and a radio mast).
##   signature features ..... (3 or 4 things that say what the building is from 600 m away)
##   human-scale places ..... (2 or 3: which layer, which face, and the giant composition round each)
##   what is lit ............ (none yet; few tall narrow strips, a handful lit, see the guide)
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The building's axis is
## x = 0, d = 0. The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## In the open world the installer moves the building to its lot's centre and turns it so this
## south face looks the way the lot entry says (openworld/lots/handbuilt.gd BUILDINGS "front").
##
## HEIGHTS come from the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for the walkable
## layers L1..L8), never as plain numbers, so the building keeps fitting the city when the layer
## gap or the depth is tuned. Defaults (layer gap 80, depth 450): ground -450, L1 0, L2 80,
## L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
##
## SIZE: the lot is LOT = 120 m square; the side canyons are 30 m wide, the main canyon 90 m.
## Keep every solid inside +-(LOT / 2) = +-60 m; only named add-ons (a doorstep, a canopy, a blade
## sign, a dock) may reach out further, and never more than about 12 m into a canyon.
##
## PARTS: one region file and one owner each, flat seams between them (the seam heights are the
## functions below). Each part builds only between its seams and closes its OWN top and bottom,
## so a part can be rebuilt alone and the seams never open. The empty building is one file,
## blank/regions/massing.gd, with one marked section per part; move each section into its own
## file (regions/foot.gd, body.gd, top.gd) when you split the work, and list them in scene.gd.
##   foot  ground_y() .. body_y0()   the root down into the clouds (dark, plain, heavy)
##   body  body_y0()  .. top_y0()    the main mass: three square tiers that step in
##   top   top_y0()   .. mast_y()    the setback block, the cap and the mast
## A fourth part for the add-ons on the front (entrance, signs) is usual: it owns the add-ons and
## a keep-out rectangle on the face that the body leaves plain (see press/plan.gd entry_clear()).

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const PROUD := 3.0             ## how far piers / ribs may stand proud of a tier's half width

## Shared face colours. There is NO fog in the design scene, so these are the colours on screen.
## The same values as tower/plan.gd and press/plan.gd: every building of the city uses them.
## In the open world the installer darkens the dark ones to sit in the city fog (TONE).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light (a lantern, a sign, the heart of a glow)
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward

## Layers (indices into OpenPlan.layer_y): the seams.
const BODY_LAYER := 1          ## L2: seam foot | body
const TOP_LAYER := 6           ## L7: seam body | top (the body's roof)

## Half widths (m) of the square tiers, bottom to top.
const HALF_FOOT := 58.0        ## the foot: ground .. L2
const HALF_A := 52.0           ## body tier A: L2 .. L4
const HALF_B := 45.0           ## body tier B: L4 .. L6
const HALF_C := 38.0           ## body tier C: L6 .. L7
const HALF_TOP := 26.0         ## the setback block on the body's roof
const HALF_CAP := 15.0         ## the cap on the setback block
const HALF_MAST := 0.8         ## the mast

## Heights (m) of the top part, above top_y0().
const TOP_H := 80.0            ## the setback block
const CAP_H := 34.0            ## the cap
const MAST_H := 70.0           ## the mast

## The unlit stone's soft height gradient (tower/light.gd Light.stone): [y, extra brightness]
## stops, linear between, flat outside; a value m multiplies the colour by (1 + m) in linear
## light. Darker low down, lighter toward the top. Every part paints its stone with stone_col()
## below, so the colours meet exactly at the seams.
static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [top_y0(), 0.7], [mast_y(), 0.9]]


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## Seam foot | body.
static func body_y0() -> float:
	return OpenPlan.layer_y(BODY_LAYER)


## Seam body | top.
static func top_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func cap_y0() -> float:
	return top_y0() + TOP_H


static func mast_y0() -> float:
	return cap_y0() + CAP_H


static func mast_y() -> float:
	return mast_y0() + MAST_H


## The tiers of each part as [y0, y1, half width], bottom to top.
static func foot_tiers() -> Array:
	return [[ground_y(), body_y0(), HALF_FOOT]]


static func body_tiers() -> Array:
	return [
		[body_y0(), layer_y(3), HALF_A],
		[layer_y(3), layer_y(5), HALF_B],
		[layer_y(5), top_y0(), HALF_C],
	]


static func top_tiers() -> Array:
	return [
		[top_y0(), cap_y0(), HALF_TOP],
		[cap_y0(), mast_y0(), HALF_CAP],
		[mast_y0(), mast_y(), HALF_MAST],
	]


## The unlit stone at point p with outward normal n, for a base colour (WALL / WALL_X / PIER):
## the height gradient plus a small lift on faces turned to the sky side (Light.SKY, south-east).
## Faces looking up or down are DEEP (no visible top faces).
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


## The wall colour for a face: WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
