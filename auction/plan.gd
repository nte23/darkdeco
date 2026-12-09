extends RefCounted
## THE PLAN of scene "auction": ESTREL & CIE, auctioneers and court jewellers, one hero building of
## the high-society street (brief: screenshots/citypass/_data/street/auction.md; the row:
## BIBLE.md there). Statics only; every other script of the scene preloads this file.
## Reference level: the casino tower (tower/) and THE COURIER (press/).
##
## DESIGN ===================================================================================
##   name ................... ESTREL & CIE (sign: ESTREL). "Jewels, Old Masters, and the people who
##                            own them."
##   lore ................... A small, very old auction house with a jeweller's salon; sales at
##                            midnight under the lantern. The victim's sapphire was sold here twice:
##                            the detective sits in on a sale, finds the provenance forged and reads
##                            the strongroom ledger at the armoured dock.
##   lot / front ............ open-world lot F2, front (local SOUTH) turned WORLD WEST onto the E|F
##                            side canyon (30 m), facing VALMONT's east flank. Local east = world
##                            south (toward THE COURIER), local north = world east, local west =
##                            world north. Installing is a later step (not in this folder).
##   silhouette ............. A CUT JEWEL BOX WITH ONE LANTERN. The lowest hero of the row: a broad
##                            closed box with deep 45-degree chamfered corners (a cut stone) up to
##                            L5 (316), low lead roofs pitched up from its eaves to ONE blunt
##                            octagonal glass lantern (34 m across) under a flat stone lid (top
##                            lid_y1() = 360). Below L4 a broad podium (+-58, chamfers 18), below
##                            L1 the chamfered trunk on four chamfer buttresses into the haze.
##                            Different from: the casino (organ-pipe bundle, fan crown), THE
##                            COURIER (stepped slab, clock drum, mast), MERIDIAN (hip and light
##                            columns), VALMONT (pavilion + statue at 790), and the other five of
##                            the row (blade + sky hole, arch screen + fly tower, cube + lettered
##                            lid, sheer block + cornice, oriel tower + pergola): the only chamfered
##                            plan, the only low hero, the only octagonal lantern.
##   signature features ..... 1. THE LANTERN: octagonal glass drum (LANTERN_HALF), eight stone
##                               corner piers, flat lid; lit evenly warm gold.
##                            2. FOUR CHAMFER SLITS ("four gems at the corners"): one tall lit slit
##                               per body chamfer face (SLIT_*), in a deep reveal.
##                            3. ESTREL in 9 m lit capitals on the front's sign band (SIGN_*).
##                            4. THE SALON WINDOW: one tall lit window over the door, inside the
##                               door's stepped frame (SALON_*), clean glass, two thin bars.
##   human-scale places ..... * THE RICH DOOR, L4 (entry_y()), local south (world west): a tall
##                              narrow portal DOOR_W x DOOR_H with bronze doors at the back of a
##                              FRAME_W x FRAME_H stepped frame (three 2 m reveals) that also holds
##                              the salon window; ESTREL above; a bronze canopy and two lamp
##                              standards (front pass). Square-headed, vertical, slim.
##                            * THE WEST TERRACE, L4: the podium's front strip between the two
##                              VITRINE pavilions (lit glass cases with a stone lid, glass and glow
##                              only), terrace_rect(). Parapet on the open (canyon) edge with an
##                              opening on the axis for the car. THE LANDING: landing_rect(),
##                              16 x 10 on the axis in front of the door, under the canopy's edge.
##                            * THE JEWELLER'S SHOP, L2 (shop_y()), local south: a lit vitrine
##                              shopfront in a recess, on a railed ledge (LEDGE_*) on coved corbels.
##                            * THE ARMOURED DOCK, L1 (dock_y()), local west (world north): a deep
##                              sally-port mouth (MOUTH_*) glowing at the back under a heavy hood,
##                              a round strongroom door (flat dark steel disc in a square stone
##                              frame) in its back wall, a deck (DECK_*), guard lamps, an armoured
##                              van, two guards.
##   what is lit ............ the lantern, the four slits, the salon window, the door and canopy,
##                            ESTREL, the two vitrines, terrace lamps, the shop, the dock's mouth
##                            and guard lamps, the lift cab. ONLY three window runs in all (the
##                            cutters' workshop on local north, one lit). Very dark otherwise; lit
##                            share near the casino's at mid_front, low at front_full.
##   downstairs ............. L2 the jeweller's shop (public), L1 the armoured dock (strongrooms),
##                            below L1 the calm chamfered trunk, blind, on a buttress at each
##                            chamfer and two shallow buttress piers per face, into the fog.
##   the lift ............... ONE slot LIFT_W x LIFT_DEEP on local EAST (world south, toward THE
##                            COURIER's back), on the axis (d 0), cut into the podium's east face
##                            from L1 and continued in the LIFT TOWER (lift_tower_rect()), a block
##                            that fills the 8 m setback from L4 to lift_head_y1(); the slot ends at
##                            lift_slot_y1() under the tower's head. Stops: LIFT_STOPS (L1
##                            strongrooms, L2 shop, L4 terrace side door, L5 roof walk at the eave
##                            beside the head house).
##   parts and seams ........ (pass 1: everything is in regions/massing.gd, marked by part)
##                            podium  ground_y() .. entry_y()   trunk, podium, rim skirts' base,
##                                                               shop recess, dock mouth, lower lift
##                            body    entry_y() .. top_y()       chamfered body, slits, door frame,
##                                                               salon window, ESTREL, rim skirts,
##                                                               lift tower
##                            roof    top_y() .. lid_y1()        lead roofs, plinth, lantern, lid
##                            front   add-ons                    canopy, vitrines, terrace parapet,
##                                                               lamps, shop ledge, dock deck + hood
##                            Seams: L4 (entry_y()), L5 (top_y()). Each part closes its own top and
##                            bottom. Build time target: well under 3 s.
## ===========================================================================================
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The building's axis is
## x = 0, d = 0 (the body and the lantern sit BODY_DC north of it: the terrace takes the front).
## The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
##
## HEIGHTS only through OpenPlan.layer_y(i) (i = 0..7 for L1..L8). Defaults (gap 80, depth 450):
## ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
##
## PLAN SHAPES: every tier is a CHAMFERED RECTANGLE, cham(x0, x1, d0, d1, c): eight points CCW
## seen from above, starting at the front edge. Edge index: 0 south (front), 1 SE chamfer, 2 east,
## 3 NE chamfer, 4 north, 5 NW chamfer, 6 west, 7 SW chamfer.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "ESTREL"
const LOT := 120.0
const PROUD := 3.0             ## piers / buttresses may stand this far proud of a tier's outline

## Shared face colours (no fog in the design scene: the colours on screen). As tower/ and press/.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, undersides, roofs, every face looking up / down
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the lantern's heart, the sign, the slits' cores
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const TEAL := Color("#3c5764")        ## the city's haze teal: the stone's light end

## Layers (indices into OpenPlan.layer_y).
const DOCK_LAYER := 0          ## L1: the armoured dock floor (local west) and the lift's bottom
const SHOP_LAYER := 1          ## L2: the jeweller's shop (local south)
const ENTRY_LAYER := 3         ## L4: THE RICH DOOR, the terrace, the landing; seam podium | body
const TOP_LAYER := 4           ## L5: the body's eaves; seam body | roof
const LIFT_STOPS := [0, 1, 3, 4]

## ---- tiers (m) --------------------------------------------------------------------------
## trunk: ground .. L1, square +-HALF_TRUNK with CHAMF_TRUNK chamfers
const HALF_TRUNK := 56.0
const CHAMF_TRUNK := 18.0
## podium: L1 .. L4, square +-HALF_PODIUM with CHAMF_PODIUM chamfers
const HALF_PODIUM := 58.0
const HALF_A := 58.0           ## (alias used by fly_cam.gd for the home pose)
const CHAMF_PODIUM := 18.0
## body: L4 .. L5, x +-BODY_HX, d BODY_D0 .. BODY_D1, chamfers CHAMF_BODY. The front is set back
## TERRACE_D from the podium's front edge, the other three sides SETBACK.
const BODY_HX := 50.0
const BODY_D0 := -42.0
const BODY_D1 := 50.0
const BODY_DC := 4.0           ## the body's (and the lantern's) centre in d
const CHAMF_BODY := 16.0
const TERRACE_D := 16.0
const SETBACK := 8.0
## the rim skirts: lead lean-tos from the podium's edge (at L4) up against the body
const SKIRT_RISE := 10.0
## the roof: lead planes from the body's eaves (L5) up to the lantern's plinth
const ROOF_RISE := 12.0
## the lantern (an octagon: regular, so chamfer = half x OCT)
const OCT := 0.5858            ## 2 - sqrt(2): the chamfer of a regular octagon per unit half width
const PLINTH_HALF := 20.0
const PLINTH_BELOW := 2.0      ## the plinth starts this far below the roof's top (buried)
const PLINTH_H := 4.0          ## ... and stands this far above it
const LANTERN_HALF := 17.0     ## across flats 34 m (30 in the brief: lost at 600 m)
const LANTERN_H := 22.0        ## the glass drum
const LANTERN_PIER := 2.6      ## the stone corner piers (glass between them)
const LANTERN_SILL := 1.0      ## stone above and below the glass
const LID_HALF := 19.5
const LID_H := 6.0

## ---- the giant pier rhythm -----------------------------------------------------------------
## podium (L1 .. L4): two big piers on each main face, at t = +-PIER_T from the face centre
const PIER_T := 16.0
const PIER_W := 6.0
const PIER_OUT := 2.5
## trunk (ground .. L1): two shallow buttress piers per main face (under the podium's piers) and a
## heavy buttress on each chamfer face whose head slopes back into the podium's underside
const TRUNK_PIER_W := 8.0
const TRUNK_PIER_OUT := 3.0
const CHAMF_BUTT_W := 10.0
const CHAMF_BUTT_OUT := 4.0
const CHAMF_BUTT_HEAD := 26.0  ## the sloped head's height under L1
## podium chamfer channels: one deep dark vertical channel per podium chamfer face, leading the eye
## up to the slit above (calm, unlit)
const CHANNEL_W := 6.0
const CHANNEL_DEEP := 2.0
const CHANNEL_Y0 := 24.0       ## above L1
const CHANNEL_Y1 := 14.0       ## below L4
## body (L4 .. L5): two pylons flanking the door frame on the front, two piers on each other face
const BODY_PIER_T := 16.0      ## front: pylons at x +-BODY_PIER_T; north the same
const BODY_SIDE_PIER_T := 18.0 ## east / west: +-this from the body's centre (d BODY_DC)
const BODY_PIER_W := 5.0
const BODY_PIER_OUT := 2.0

## ---- THE RICH DOOR (front, L4), measured from entry_y() on the body's front face ----------
const FRAME_W := 24.0          ## outer opening of the stepped frame
const FRAME_H := 56.0
const REVEAL := 2.0            ## three reveals, each REVEAL deep and REVEAL narrower per side
const REVEALS := 3
const REVEAL_TOP := 2.0        ## each reveal's head steps down this much
const DOOR_W := 8.0
const DOOR_H := 18.0
const SALON_W := 12.0
const SALON_Y0 := 22.0         ## the salon window: L4 + 22 .. L4 + 50
const SALON_H := 28.0
## the sign band above the frame
const SIGN_LETTER := 9.0
const SIGN_Y0 := 13.0          ## the letters' foot BELOW top_y()
const CANOPY_W := 16.0         ## (front pass) bronze canopy over the door, its underside ...
const CANOPY_Y := 20.0         ## ... this far above entry_y() ...
const CANOPY_OUT := 6.0        ## ... reaching this far out over the landing

## ---- THE WEST TERRACE and THE LANDING (L4) -------------------------------------------------
const PARAPET_H := 1.2
const PARAPET_T := 0.6
const OPENING_HW := 8.0        ## the car's opening in the canyon-edge parapet, on the axis
const LANDING_W := 16.0
const LANDING_D := 10.0
## the vitrine pavilions closing the terrace's two ends: x +-VITRINE_X0 .. +-VITRINE_X1, from the
## parapet's inner face back to the body's front, VITRINE_H tall (glass), with a stone lid
const VITRINE_X0 := 28.0
const VITRINE_X1 := 40.0
const VITRINE_H := 16.0
const VITRINE_LID := 2.0

## ---- the four chamfer slits (body chamfer faces), above entry_y() ------------------------
const SLIT_W := 4.0
const SLIT_Y0 := 6.0
const SLIT_Y1 := 58.0
const SLIT_DEEP := 3.0
const SLIT_REVEAL_W := 9.0     ## the outer reveal round the slit
const SLIT_REVEAL_DEEP := 1.5

## ---- THE JEWELLER'S SHOP (L2, local south) ------------------------------------------------
const SHOP_W := 18.0           ## the lit shopfront ...
const SHOP_H := 9.0
const SHOP_RECESS_W := 24.0    ## ... at the back of a recess in the podium's front
const SHOP_RECESS_H := 14.0
const SHOP_RECESS_DEEP := 3.0
const LEDGE_W := 24.0          ## the railed ledge in front (side canyon: at most 8 m out)
const LEDGE_OUT := 8.0
const LEDGE_SLAB := 1.5

## ---- THE ARMOURED DOCK (L1, local west = world north) --------------------------------------
const MOUTH_W := 20.0
const MOUTH_H := 16.0
const MOUTH_DEEP := 14.0
const HOOD_W := 30.0           ## the heavy hood slab over the mouth
const HOOD_H := 6.0
const HOOD_OUT := 5.0
const DECK_W := 16.0           ## the deck in front of the mouth (along the face) ...
const DECK_OUT := 8.0          ## ... and out: local west faces world north, a 30 m side canyon: 8 m max
const DECK_SLAB := 2.0
const VAULT_D := 14.0          ## (lower-levels pass) the round strongroom door in the back wall

## ---- THE LIFT (local east = world south) -------------------------------------------------
const LIFT_W := 8.0
const LIFT_DEEP := 4.0
const LIFT_TOWER_HW := 10.0    ## the lift tower: d -10 .. 10, from the body's east face out to the
const LIFT_HEAD_H := 14.0      ## podium's; its solid head above top_y() ...
const LIFT_SLOT_TOP := 8.0     ## ... the slot ends this far above top_y()


# ===========================================================================================
# heights

static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func dock_y() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


static func shop_y() -> float:
	return OpenPlan.layer_y(SHOP_LAYER)


## THE RICH DOOR's floor, the terrace, the landing; seam podium | body.
static func entry_y() -> float:
	return OpenPlan.layer_y(ENTRY_LAYER)


## The body's eaves (L5); seam body | roof.
static func top_y() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func roof_top_y() -> float:
	return top_y() + ROOF_RISE


static func lantern_y0() -> float:
	return roof_top_y() + PLINTH_H


static func lid_y0() -> float:
	return lantern_y0() + LANTERN_H


static func lid_y1() -> float:
	return lid_y0() + LID_H


static func sign_y0() -> float:
	return top_y() - SIGN_Y0


static func lift_slot_y1() -> float:
	return top_y() + LIFT_SLOT_TOP


static func lift_head_y1() -> float:
	return top_y() + LIFT_HEAD_H


## The stone's soft height gradient [y, extra brightness] (Light.stone): darker low in the fog,
## lighter toward the lantern. Every part paints with stone_col(), so the seams match.
static func stone_lift() -> Array:
	return [[ground_y(), -0.35], [dock_y(), 0.0], [entry_y(), 0.45], [top_y(), 0.75], [lid_y1(), 0.9]]


# ===========================================================================================
# plan shapes

## Chamfered rectangle x0..x1, d0..d1 with chamfer c: eight (x, d) points CCW from above,
## starting at the front edge's west end (edge 0 = south).
static func cham(x0: float, x1: float, d0: float, d1: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x0 + c, d0), Vector2(x1 - c, d0), Vector2(x1, d0 + c), Vector2(x1, d1 - c),
		Vector2(x1 - c, d1), Vector2(x0 + c, d1), Vector2(x0, d1 - c), Vector2(x0, d0 + c)])


static func trunk_outline() -> PackedVector2Array:
	return cham(-HALF_TRUNK, HALF_TRUNK, -HALF_TRUNK, HALF_TRUNK, CHAMF_TRUNK)


static func podium_outline() -> PackedVector2Array:
	return cham(-HALF_PODIUM, HALF_PODIUM, -HALF_PODIUM, HALF_PODIUM, CHAMF_PODIUM)


static func body_outline() -> PackedVector2Array:
	return cham(-BODY_HX, BODY_HX, BODY_D0, BODY_D1, CHAMF_BODY)


## A regular octagon of half width h round the lantern's centre (0, BODY_DC).
static func oct_outline(h: float) -> PackedVector2Array:
	return cham(-h, h, BODY_DC - h, BODY_DC + h, h * OCT)


## Inserts the lift slot as a notch into an outline's east edge (x = x_face, d +-LIFT_W/2).
static func with_lift_notch(o: PackedVector2Array, x_face: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var hw := LIFT_W * 0.5
	for i in o.size():
		out.append(o[i])
		var a := o[i]
		var bq := o[(i + 1) % o.size()]
		if absf(a.x - x_face) < 0.01 and absf(bq.x - x_face) < 0.01 and a.y < -hw and bq.y > hw:
			out.append(Vector2(x_face, -hw))
			out.append(Vector2(x_face - LIFT_DEEP, -hw))
			out.append(Vector2(x_face - LIFT_DEEP, hw))
			out.append(Vector2(x_face, hw))
	return out


## The lift tower in plan: (x_min, d_min, x_size, d_size).
static func lift_tower_rect() -> Rect2:
	return Rect2(BODY_HX - 1.0, -LIFT_TOWER_HW, HALF_PODIUM - BODY_HX + 1.0, LIFT_TOWER_HW * 2.0)


## The terrace's walkable floor at entry_y() in plan: (x_min, d_min, x_size, d_size).
static func terrace_rect() -> Rect2:
	return Rect2(-VITRINE_X0, -HALF_PODIUM, VITRINE_X0 * 2.0, TERRACE_D)


## THE LANDING (clear, flat, at entry_y()): (x_min, d_min, x_size, d_size).
static func landing_rect() -> Rect2:
	return Rect2(-LANDING_W * 0.5, -HALF_PODIUM, LANDING_W, LANDING_D)


## The part of the body's FRONT face the door composition owns: (x_min, y_min, x_size, y_size).
static func entry_clear() -> Rect2:
	return Rect2(-FRAME_W * 0.5, entry_y(), FRAME_W, FRAME_H)


# ===========================================================================================
# colour

## The unlit stone at p with outward normal n: the shared gradient plus the sky-side lift.
## Faces looking up or down are DEEP (no visible top faces).
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
