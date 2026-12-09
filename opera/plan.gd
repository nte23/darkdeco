extends RefCounted
## THE PLAN of scene "opera": THE ORPHEON, the city opera, one hero building of the high-society
## street (lot C3, front SOUTH onto the main canyon; the casino D3 30 m to the east, HOTEL VESPER
## across the canyon on the same axis). Brief: screenshots/citypass/_data/street/opera.md (outside
## the repo); the decisions taken on it and what each later pass must do: opera/NOTES.md.
## Statics only; every other script of the scene preloads this file.
##
## DESIGN
##   name / purpose ......... THE ORPHEON, the opera. "Every seat is a box, and every box a secret."
##   lore ................... Paid for by the casino's money; on a first night the street comes over
##                            THE PROMENADE from the hotel. A box-holder dies in the second act; the
##                            detective watches the boxes through the arch, waits at the stage door
##                            (L2) and searches the scenery dock (L1) for the crate marked ACT III.
##   silhouette ............. ONE GREAT ARCH, A DRUM, A FLY TOWER. A broad low lot-wide stone SCREEN
##                            (L4 .. L6) that is one giant arch, framed by two blunt corner pylons;
##                            behind it the half-hidden DRUM of the auditorium bulging out east and
##                            west; behind that the sheer flat-topped FLY TOWER (to 520) with ONE
##                            statue on its front edge. The only building whose tallest part is at
##                            the back. Below L4 a broad podium on pier rhythm, below L1 a heavy
##                            trunk on buttresses into the haze.
##   signature features ..... 1 the GREAT ARCH: clear 72 m wide, L4 .. 384, round head, three nested
##                              4 m reveals (outer frame 96 m), filled with clean glass, only the
##                              LOWER THIRD lit (brightest at the bottom); the reveals take the light.
##                            2 the MARQUEE across the arch's foot: 64 m, ORPHEON in 10 m lit capitals,
##                              a dot-matrix line of tonight's work under it (pass 3).
##                            3 the FLY TOWER: 68 x 44 m, blind, one lit slit 4 x 90 m on its south
##                              face right under the statue (axis: arch, marquee, slit, statue).
##                            4 APOLLO raising his right arm, a lyre in the left: 32 m on a 6 m
##                              plinth on the fly tower's front parapet, bronze-dark, rim-lit.
##   human-scale places ..... THE RICH DOOR, south, L4: seven glass doors 6 x 12 m in the arch's foot
##                              under the marquee (pass 3), inside the giant arch.
##                            THE CARRIAGE TERRACE, south, L4: 48 x 12 m, cantilevered into the main
##                              canyon on two giant stepped brackets; a clear 20 x 10 car bay on the
##                              axis; rails on the open edges with a 14 m opening on the axis where
##                              THE PROMENADE lands. The marquee shades it.
##                            THE STAGE DOOR, south, L2: a small lit door in a 12 x 20 m recess on
##                              the axis, a ledge 18 x 8 m on corbels.
##                            THE SCENERY DOCK, west, L1: a 24 x 36 m opening 8 m deep under the
##                              fly tower, a steel deck 24 x 8 m out into the side canyon.
##   what is lit ............ the arch's lower third and its reveals (the brightest thing on the
##                            street), the marquee name, the fly slit, the statue's rim, later: the
##                            dot line, the door bays, terrace lamps, two drum slits, the stage door,
##                            the dock lamps, the lift stops. NO office windows anywhere.
##   downstairs ............. L2 stage door on the street face; L1 scenery dock on the WEST face;
##                            one LIFT slot on the EAST face (toward the casino); below L1 the trunk.
##   lift ................... east face, d LIFT_D0 .. LIFT_D1 (8 m), back wall at x LIFT_BACK_X
##                            (6 m deep behind the face): a dark slot from L1 up through the podium
##                            and the east stage-house wing. Stops L1, L2, L4, L5 (the flymen's door
##                            into the fly tower at L5). See lift_stops().
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x = 0, d = 0.
## FRONT = SOUTH face (toward -d, world +z). Installed front south, so local = world.
##
## HEIGHTS only through OpenPlan.layer_y (defaults: ground -450, L1 0, L2 80, L3 144, L4 244,
## L5 316, L6 412, L7 480, L8 568). The lot is 120 m; solids inside +-60 m; named add-ons (terrace,
## marquee, stage-door ledge, dock deck) at most 12 m into the main canyon, 8 m into a side canyon.
##
## THE PLAN SHAPE (plan view, d up = north):
##        d 58 +--------+==============+--------+
##             | stage  |  FLY TOWER   | stage  |  wings x 34..58, lean-to roofs (DEEP)
##        d 14 | wing W |  x +-34      | wing E |  <- lift slot on the east face, d 22..30
##             +--.     +--------------+     .--+
##             | talus  ( DRUM r 40, c -7 )  talus|  drum bulges to x +-40, lid pitched 372 -> 392
##       d -28 +--------------------------------+
##             |  SCREEN: rings of the GREAT ARCH|  L4 .. L6, front pylons x +-48..58 to 424
##       d -58 +====[ marquee ]=================+
##       d -70      [ terrace +-24 ]
##
## PARTS AND SEAMS (massing.gd holds them all in pass 1, one marked section each; the later
## passes split them into these files and list them in scene.gd REGIONS):
##   foot   regions/foot.gd    ground_y() .. door_y() (L4): trunk, podium, stage door, scenery dock,
##                             the lift slot below L4, the front and back corner pylons below L4
##   house  regions/house.gd   door_y() .. screen_top_y(): screen + arch rings + glass, drum and its
##                             lid, the drum-flank taluses, the front pylons above L4
##   fly    regions/fly.gd     door_y() .. fly_top_y() + statue: fly tower, stage-house wings, the
##                             lift slot above L4, slit, roof house, statue
##   front  regions/front.gd   add-ons: terrace + brackets, marquee + letters, doors, lamp pylons,
##                             stage-door ledge, dock deck
##   (later) promenade.gd, nav.gd (owner decision on THE PROMENADE; walk surfaces)
## Seams: L4 (foot | house and fly). The drum meets the fly tower on the plane d = FLY_D0, and the
## screen on d = SCREEN_D1. Build time target: under 3 s (light subdivision only near a source).

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "THE ORPHEON"
const SIGN := "ORPHEON"          ## the marquee's letters

const LOT := 120.0
const HALF := 58.0               ## the building's face plane on every side (lot half 60)
const PROUD := 1.5               ## the front pylons stand this far proud of the front (d -59.5)

## Shared face colours (no fog in the design scene: the colours on screen). As tower / press.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and pylon fronts
const DEEP := Color("#10181d")        ## recesses, undersides, roofs, faces looking up or down
const RECESS := Color("#141e23")      ## the back walls of deep recesses (slot, dock, stage door)
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const LIT_LOW := Color("#8a5834")     ## the lit glass where it fades out (painting)
const GLASS_DARK := Color("#131b20")
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const TEAL := Color("#3c5764")        ## the city's haze teal: the stone's light end
const BRONZE := Color("#1b2328")      ## the statue: bronze-dark, no warm tint (amber only as light)

## Layers (indices into OpenPlan.layer_y).
const DOCK_LAYER := 0            ## L1: scenery dock floor (west) and the lift's lowest stop
const STAGE_DOOR_LAYER := 1      ## L2: the stage door on the front
const DOOR_LAYER := 3            ## L4: THE RICH DOOR, the terrace, the seam foot | house, fly
const STAGE_HOUSE_LAYER := 4     ## L5: the stage-house wings' eaves stand STAGE_EAVE above it
const SCREEN_LAYER := 5          ## L6: the screen's top
const FLY_REF_LAYER := 7         ## L8: the fly tower's top is FLY_BELOW_L8 under it

## Trunk (ground .. L1) and podium (L1 .. L4).
const TRUNK_CORE := 52.0         ## the trunk's core half width
const TRUNK_HEAD := 57.0         ## the heavy band under L1 (the cove, pass 4)
const TRUNK_HEAD_H := 16.0
const BUTTRESS_SN := [-30.0, -12.0, 12.0, 30.0]   ## trunk buttress centres on the south / north faces (x),
const BUTTRESS_EW := [-38.0, -12.0, 17.0, 33.0]   ## and on the east / west faces (d): under the podium piers
const BUTTRESS_W := 8.0
const BUTTRESS_STEP_Y := -260.0  ## below this the buttresses stand to HALF, above to HALF - 2
const PODIUM_CORE := 55.0        ## podium wall plane (bays); piers stand out to HALF
const PODIUM_INNER := 52.0       ## the podium's inner core (the back walls of its recesses)
const PIER_W := 6.0
const PIERS_SN := [-30.0, -12.0, 12.0, 30.0]   ## pier centres on the south and north faces (x)
const PIERS_EW := [-38.0, -12.0]               ## pier centres on the east / west faces (d), south part
const CORNER_W := 10.0           ## the corner pylons: 10 x 10 m, x / d from HALF - 10 to HALF

## The screen and the GREAT ARCH (house).
const SCREEN_D0 := -58.0
const SCREEN_D1 := -28.0
const PYLON_ABOVE := 12.0        ## the front pylons rise this far above the screen's top
const ARCH_HALF := 36.0          ## clear opening half width (72 m)
const REVEAL := 4.0              ## each of the three reveals: 4 m wide, 4 m deep
const REVEALS := 3
const SPRING_ABOVE := 104.0      ## the arch springs this far above L4 (348), crown 384
const GLASS_D := -45.0           ## the glass plane (1 m behind the last reveal)
const GLASS_LIT_H := 56.0        ## the lit lower third: L4 .. L4 + 56 (fading from ~40)
const MULLIONS := 6              ## the glass's stout bars: 6 mullions, 3 transoms (heights above L4)
const TRANSOMS := [60.0, 82.0, 104.0]
const BAR_W := 0.9
const RING_DARKEN := 0.14        ## each reveal's face is this much darker (toward DEEP) than the one before
const SCREEN_PITCH := 6.0        ## the screen's back roof falls 6 m from d -46 to the drum (DEEP)

## The drum (auditorium): a circle in plan, clipped by the screen and the fly tower.
const DRUM_C_D := -7.0
const DRUM_R := 40.0             ## meets the fly tower's +-34 exactly at d FLY_D0 and the screen at d -28
const DRUM_WALL_ABOVE := 128.0   ## the lid's low edge (at the screen): L4 + 128 = 372
const DRUM_LID_RISE := 20.0      ## the lid rises toward the fly tower: 392 at d FLY_D0
const DRUM_CORNICE_OUT := 1.6    ## the drum's crowning band: proud of the wall ...
const DRUM_CORNICE_H := 8.0      ## ... 8 m tall under the lid, 1 m above it
const FLANK_OUT_H := 12.0        ## the drum-flank taluses: a wall to L4 + 12 at the face, then a steep
const FLANK_IN_H := 74.0         ## battered slope (69 deg: it reads as stone, not as a dark roof) to
                                 ## L4 + 74 at x +-34 (inside the drum)

## The fly tower and the stage-house wings (fly).
const FLY_HALF := 34.0
const FLY_D0 := 14.0
const FLY_D1 := 58.0
const FLY_BELOW_L8 := 48.0       ## top 520
const PARAPET_H := 2.0
const CHANNEL_HALF := 4.0        ## the one deep vertical channel on the fly tower's north face
const CHANNEL_DEEP := 3.0
const SLIT_HALF := 2.0           ## the lit fly slit on the south face: 4 m wide ...
const SLIT_H := 90.0             ## ... from L6 up, 90 m
const STAGE_EAVE := 16.0         ## the wings' outer eave: L5 + 16 = 332 ...
const STAGE_RISE := 20.0         ## ... rising to 352 at the fly tower
const ROOF_HOUSE := [20.0, 34.0, 54.0, 10.0]   ## grid winch house on the fly roof: half x, d0, d1, h

## The statue (fly).
const PLINTH_H := 6.0
const STATUE_H := 32.0
const STATUE_D := 21.0           ## the figure's centre line (front parapet zone d 14 .. 26)

## The rich door, terrace and marquee (front), measured from door_y() (L4).
const TERRACE_HALF := 24.0
const TERRACE_OUT := 12.0        ## d -70 .. -58
const TERRACE_SLAB := 3.0
const CAR_BAY := Vector2(20.0, 10.0)
const PROMENADE_HALF := 7.0      ## the opening on the axis in the terrace's south rail
const RAIL_H := 1.2
const BRACKET_X := 18.0          ## centres of the two stepped brackets
const BRACKET_W := 6.0
const MARQUEE_HALF := 32.0
const MARQUEE_OUT := 10.0        ## d -68 .. the glass
const MARQUEE_Y0 := 16.0
const MARQUEE_Y1 := 30.0
const LETTER_H := 10.0
const DOORS := 7                 ## seven glass doors 6 x 12 m (pass 3)
const DOOR_W := 6.0
const DOOR_H := 12.0

## The stage door (L2, south) and the scenery dock (L1, west).
const STAGE_DOOR_HALF := 6.0     ## the recess 12 x 20, 3 m deep
const STAGE_DOOR_H := 20.0
const LEDGE_HALF := 9.0
const LEDGE_OUT := 8.0
const DOCK_D0 := 20.0
const DOCK_D1 := 44.0            ## a 24 m opening ...
const DOCK_H := 36.0             ## ... 36 m tall (the roller door 24 x 30 + the hoist beam above)
const DOCK_OUT := 8.0            ## the steel deck reaches 8 m into the 30 m side canyon

## The lift (east face).
const LIFT_D0 := 22.0
const LIFT_D1 := 30.0
const LIFT_BACK_X := 52.0        ## the slot's back wall (6 m behind the face; = PODIUM_INNER)


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## The rich door's level and the seam foot | house, fly.
static func door_y() -> float:
	return OpenPlan.layer_y(DOOR_LAYER)


static func stage_door_y() -> float:
	return OpenPlan.layer_y(STAGE_DOOR_LAYER)


static func dock_y() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


static func screen_top_y() -> float:
	return OpenPlan.layer_y(SCREEN_LAYER)


static func pylon_top_y() -> float:
	return screen_top_y() + PYLON_ABOVE


static func spring_y() -> float:
	return door_y() + SPRING_ABOVE


static func arch_crown_y() -> float:
	return spring_y() + ARCH_HALF


## Half width of reveal ring k (0 = the outer frame at the face, REVEALS = the glass).
static func ring_half(k: int) -> float:
	return ARCH_HALF + REVEAL * float(REVEALS - k)


## d range of ring k: the three reveals 4 m deep each, then the body of the screen to SCREEN_D1.
static func ring_d(k: int) -> Vector2:
	if k < REVEALS:
		return Vector2(SCREEN_D0 + REVEAL * k, SCREEN_D0 + REVEAL * (k + 1))
	return Vector2(SCREEN_D0 + REVEAL * REVEALS, SCREEN_D1)


static func glass_lit_y() -> float:
	return door_y() + GLASS_LIT_H


static func drum_lid_y(d: float) -> float:
	var t := clampf((d - SCREEN_D1) / (FLY_D0 - SCREEN_D1), 0.0, 1.0)
	return door_y() + DRUM_WALL_ABOVE + DRUM_LID_RISE * t


static func stage_eave_y() -> float:
	return OpenPlan.layer_y(STAGE_HOUSE_LAYER) + STAGE_EAVE


static func fly_top_y() -> float:
	return OpenPlan.layer_y(FLY_REF_LAYER) - FLY_BELOW_L8


static func statue_top_y() -> float:
	return fly_top_y() + PLINTH_H + STATUE_H


static func marquee_y0() -> float:
	return door_y() + MARQUEE_Y0


static func marquee_y1() -> float:
	return door_y() + MARQUEE_Y1


## The lift's stops (y of each floor it serves).
static func lift_stops() -> Array:
	return [layer_y(0), layer_y(1), layer_y(3), layer_y(4)]


## The car bay on the terrace: (x_min, d_min, x_size, d_size), clear of everything.
static func car_bay() -> Rect2:
	return Rect2(-CAR_BAY.x * 0.5, SCREEN_D0 - TERRACE_OUT + 1.0, CAR_BAY.x, CAR_BAY.y)


## The stone's lean toward the haze teal with height (as press/regions/body.gd), a soft ramp
## [y, amount]: dark in the trunk, a mid teal at the screen, lightest at the fly tower's top.
static func teal_ramp() -> Array:
	return [[ground_y(), 0.0], [layer_y(0), 0.1], [door_y(), 0.22], [fly_top_y(), 0.5]]


## The unlit stone at point p with outward normal n for a base colour (WALL / WALL_X / PIER):
## the teal ramp, plus a small lift on faces turned to the sky side (Light.SKY). Faces looking up
## or down are DEEP (no visible top faces).
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	var c := base.lerp(TEAL, Light._ramp(teal_ramp(), p.y))
	return Light.stone(c, n, p.y, [], 1.0)


## WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The arch glass at height y: brightest at the foot, the lower third lit, dark glass above.
static func glass_col(y: float) -> Color:
	var t := y - door_y()
	if t <= 14.0:
		return LIT_HOT.lerp(LIT, clampf(t / 14.0, 0.0, 1.0))
	if t <= 40.0:
		return LIT.lerp(LIT_LOW, (t - 14.0) / 26.0)
	if t <= GLASS_LIT_H:
		return LIT_LOW.lerp(GLASS_DARK, (t - 40.0) / (GLASS_LIT_H - 40.0))
	return GLASS_DARK.lerp(Color("#1d2a31"), clampf((t - GLASS_LIT_H) / 90.0, 0.0, 1.0))
