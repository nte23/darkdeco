extends RefCounted
## THE PLAN of scene "plaza": lot E3, between the casino (D3, west), VALMONT (E2, north) and THE
## COURIER (F3, east), on the main canyon's north side. Statics only; every script of the scene
## preloads this file.
##
## DESIGN (user, 2026-12-04, second version: "make the plaza not as prunk ... put it on the level
## of the train station ... the casino and this millionaire's mansion just share like a flight
## deck or parking space there, but the main space goes down to the station level"):
##   THE PLAZA ...... an everyday public square of the city at L2 (the level of STATION WEST's
##                    track deck and concourse), the flat top of a low closed PODIUM that fills
##                    the lot. Plain and calm: dark paving in big fields, a low basin of water, a
##                    few ordinary street lamps, benches, a kiosk, a clock post, passers-by.
##   THE GARAGE ..... an L-shaped building standing on the plaza in the lot's north-west corner (the
##                    corner nearest both entrances), from L2 up to L4: a heavy calm wall behind the
##                    square with a few giant hangar bays (two dimly lit, a parked machine half
##                    seen). A lift tower at the L's inner corner (doors on the plaza and the deck).
##   THE FLIGHT DECK  the garage's roof at L4, shared by the casino and VALMONT: guests arrive by
##                    flying car and park. Painted bay lines, a landing pad, a few low marker
##                    lamps, parked cars, a valet and guests. Two short NECKS at L4: west across the
##                    D|E canyon to the casino's stub, north across the cross street to VALMONT's
##                    gate.
##   what is lit .... a few street lamps and the kiosk on the plaza; the basin's water; two hangar
##                    bays; the deck's marker lamps and the cars' lamps. Nothing else.
##   parts .......... podium (ground .. L2), square (the plaza's floor and furniture at L2), garage
##                    (L2 .. L4 and the deck's things), neck_w / neck_n (one region each), cars (the
##                    flying cars, static), nav (walk colliders), actors/square_people (figures).
##
## THE CONTRACT with the casino entry (tower/) and VALMONT's doorstep (valmont/), both at L4:
## necks 16 m wide (8 m either side of the axis), slab 2 m deep, a shallow girder, solid parapets
## PARAPET_H x PARAPET_T with a cap CAP_T high standing CAP_O proud. West neck on local d 0 from the
## casino stub's open end (local x NECK_W_X0 = world x -9) to the garage's west face; north neck on
## local x 0 from the garage's north face to VALMONT's gate (local d NECK_N_D1 = world d 191).
##
## AXES: x east, d = depth NORTH, world z = -d, y up. In the open world it stands in lot E3 with its
## front SOUTH: world x = 75 + x, world d = 105 + d.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0
const PROUD := 3.0

## Shared face colours (= tower/plan.gd).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, undersides, every face looking up or down
const LIT := Color("#d08e4d")         ## warm light (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const FLOOR := Color("#121b20")       ## the paving (a dark floor; the light on it is painted)
const JOINT := Color("#1b272d")       ## the paving's thin lighter joints
const LINE := Color("#3b4c53")        ## the deck's painted bay lines (dull, not lit)

const PLAZA_LAYER := 1         ## L2: the plaza (= station/plan.gd DECK_LAYER)
const DECK_LAYER := 3          ## L4: the flight deck (the casino's and VALMONT's entrances)
const HALF := 58.0             ## the podium's half width
const PARAPET_H := 1.25
const PARAPET_T := 0.7
const CAP_T := 0.16            ## the parapet's lighter cap strip: height ...
const CAP_O := 0.05            ## ... and how far it stands proud of both faces (= the casino stub's)
const CORNICE := [2.6, 1.0]    ## a cornice band under a roof edge: height, how proud

## THE GARAGE: two arms [x0, x1, d0, d1] (local), L2 .. L4; the L's inner corner is (W_ARM[1], N_ARM[2]).
const W_ARM := [-58.0, -30.0, -16.0, 58.0]
const N_ARM := [-58.0, 16.0, 30.0, 58.0]
const BAY_DEPTH := 7.0         ## the hangar bays' depth into the faces toward the plaza
## hangar bays: [face "w" (the west arm's east face) | "n" (the north arm's south face), u0, u1
## (d on "w", x on "n"), y0, y1 above the plaza, lit (0..1)]
const BAYS := [
	["w", -8.0, 8.0, 0.0, 22.0, 0.55],
	["w", -8.0, 8.0, 96.0, 118.0, 0.0],
	["n", -16.0, -4.0, 52.0, 74.0, 0.35],
	["n", -16.0, -4.0, 124.0, 144.0, 0.0],
]
## THE FACES' COMPOSITION (the casino's language): broad stepped piers full height with blunt
## stepped heads standing PIER_HEAD over the deck's edge; the bays in two stepped reveals; on the
## north arm's south face (the face the square looks at) one tall lit sign.
## piers: [face "w" (x -30, looking east) | "n" (d 30, looking south) | "ww" (x -58, west) |
## "nn" (d 58, north), u (d on w/ww, x on n/nn)]
const PIERS := [["w", -13.0], ["w", 13.0], ["n", -20.0], ["n", 0.0], ["n", 14.2],
	["ww", 22.0], ["ww", 42.0], ["nn", -40.0], ["nn", -21.0], ["nn", 12.4]]
const PIER_W := [3.6, 2.0]     ## the pier's two steps: widths ...
const PIER_P := [1.0, 2.0]     ## ... and how far each stands proud of the face
const PIER_HEAD := [1.8, 3.2]  ## the head's two steps above the deck (m)
const REVEAL := [[2.0, 0.5], [1.0, 1.0]]   ## the bays' reveal frames: [width, proud] outer, inner
const SIGN := "GARAGE"
const SIGN_SLAB := [2.6, 11.6, 1.2, 12.0, 76.0]   ## x0, x1, proud, y0, y1 above the plaza (face "n")
const SIGN_H := 7.0            ## the letters' height
## the lift tower at the inner corner [x0, x1, d0, d1]; it rises LIFT_TOP above the deck
const LIFT := [-33.0, -22.0, 19.0, 33.0]
const LIFT_TOP := 7.0
## THE LIFT (openworld/lift/lift.gd, actor plaza/actors/lift.gd): a cab rides a vertical SLOT cut
## into the lift tower's south face on the square's main axis (x ROUTE_X), from the square (L2) to
## the deck (L4). Its upper door opens onto a small LANDING at deck level in front of the tower's
## south face, joined to the west arm's deck (its inner parapet opens there; the canopy's west run
## ends at it).
const SLOT := [3.4, 2.8]       ## the slot's width and depth
const SLOT_TOP := 4.6          ## the slot's head above the deck
const CAB := [2.6, 3.1, 2.3]   ## the cab's width, height, depth
const LANDING := [-24.4, 15.6] ## the upper landing (L4): its east edge x and south edge d (it runs
                               ## from the west arm's deck edge x W_ARM[1] to the tower's face d LIFT[2])
const LIFT_STAND := 1.6        ## the standing spot in front of each door (m out from the face)
const LIFT_ARRIVE := 7.0       ## at L2 the walk-out ends this far out (the boom behind him stays outside the face and its halo)
const LIFT_SIGN := "LIFT"      ## the small lit door word over the slot's head at the deck (English, as
                               ## every sign of the city; read walking to the door, not from far)
const LIFT_SIGN_H := 1.2
## the lift's far mark is the shaft itself: two thin lit lines up the slot's cheeks (lift spec "edge",
## openworld/lift/lift.gd), no letters

## The necks at L4 (contract above).
const NECK_HALF := 8.0
const NECK_SLAB := 2.0
const GIRDER := [3.0, 2.0]     ## half width, depth below the slab
const NECK_W_X0 := -84.0       ## the west neck's west end (world x -9: the casino stub's open end)
const NECK_N_D1 := 86.0        ## the north neck's north end (world d 191: VALMONT's gate)

## The deck's furniture (local x, d).
const PAD := [-53.0, -41.0, -12.0, 22.0]       ## a landing pad on the west arm [x0, x1, d0, d1] (painted)
## parking bays: [x, d, yaw deg (0 = the car's nose north)]; the cars stand in them (cars.gd)
## [x, d, yaw deg, lit (head lamps and cabin: the ones by the canopy)]
const PARKED := [
	[-50.0, 38.0, 90.0, 0.0], [-50.0, 28.0, 90.0, 0.0], [-36.0, 51.5, 180.0, 0.0], [-22.0, 51.5, 180.0, 0.0],
	[-12.0, 37.2, 270.0, 1.0],
]
const BAY_LINES := [[-43.0, -29.0, -15.0], 45.5]   ## x of the north row's bay dividers, their d0
const ARRIVING := [-47.0, 6.0, 6.5, 0.0]       ## a car hovering over the pad: x, d, height, yaw deg (along the arm)
## THE CANOPY: a long flat covered drop-off along the route between the necks, in two runs that
## meet the lift tower (the west run ends at the lift's landing, the north run covers the walk
## from the north neck along the tower's back): [x0, x1, d0, d1] each; slab at CANOPY_Y over the
## deck, CANOPY_T thick; slim posts along the open side every CANOPY_POST m.
const CANOPY := [[-39.0, -30.7, -6.0, 19.0], [-33.0, -3.0, 33.0, 41.0]]
const CANOPY_Y := 5.5
const CANOPY_T := 0.7
const CANOPY_POST := 8.0
## pylon lamps at the necks' heads (on the deck): [x, d]
const NECK_LAMPS := [[-55.0, -10.6], [-55.0, 10.6], [-10.6, 55.0], [10.6, 55.0]]
const NECK_LAMP_H := 7.5
const CAR_LEN := 8.4
const CAR_HALF_W := 1.15
## low marker lamps on the deck: short lit lines [x0, d0, x1, d1] at the pad's corners
const MARKERS := [[-53.0, -12.0, -49.0, -12.0], [-45.0, -12.0, -41.0, -12.0], [-53.0, 22.0, -49.0, 22.0], [-45.0, 22.0, -41.0, 22.0]]

## THE PLAZA at L2: its furniture (local x, d). The main route runs from the lift's plaza door
## (x -27.5, d 19) straight south to the south edge, between two rows of tall street lamps.
const ROUTE_X := -27.5
const BASIN := [-10.0, 14.0, -30.0, -14.0]     ## a low basin [x0, x1, d0, d1] (outer kerb)
const KERB := [0.5, 0.45]                       ## the kerb: thickness, height
const WATER_Y := 0.3
## street lamps, two rows of four along the route: [x, d]
const LAMPS := [[-36.0, 6.0], [-36.0, -10.0], [-36.0, -26.0], [-36.0, -42.0],
	[-19.0, 6.0], [-19.0, -10.0], [-19.0, -26.0], [-19.0, -42.0]]
const LAMP_H := 9.5
## long plain benches round the basin [x, d, along "x" | "d"]
const BENCHES := [[2.0, -10.6, "x"], [2.0, -33.4, "x"], [17.6, -22.0, "d"]]
const BENCH_HALF := 4.0
const KIOSK := [-45.0, -18.0]                   ## centre; its window faces east onto the route
const KIOSK_SIZE := [5.0, 7.0, 4.4]             ## x, d, height
const CLOCK := [-27.5, -49.0]                   ## a clock post on the route near the south edge
const CLOCK_H := 11.0
## THE WALKWAY SPOT: the later walkway east to STATION WEST's concourse (about 76 m at L2, along the
## main canyon's north edge to the concourse head's west face, world x 209) opens the south
## parapet here, x WALKWAY_SPOT[0] .. [1] at d -HALF. Not open yet; keep furniture off this corner
## (x > WALKWAY_SPOT[0] - 6, d < -HALF + 16).
const WALKWAY_SPOT := [42.0, 57.3]
## THE TWO FOOTBRIDGES at L2 (the foot kit's street/bridge part, built by the neighbours' feet: a thin
## band on one flat arch, 3.4-3.5 m clear between its rails). The square's parapet opens exactly the
## bridge's clear width (its rails stand on the opening's two ends); local d0 .. d1 of each opening:
##   EAST: from THE COURIER's west walk (world x 159.5) straight west over the E|F canyon's mouth to the
##         east parapet (x HALF), world d 50 .. 53.5 (press/regions/foot_shared.gd, west face t -55 ..
##         -51.5). Straight, not from the WALKWAY SPOT: THE COURIER's walk turns its SW corner at world
##         d 44.5, south of this podium (d 47), so a bridge from the south parapet needs a landing and a
##         turn in the main canyon; the WALKWAY SPOT stays reserved and closed.
##   WEST: from the casino's east walk (world x -9) straight east over the D|E avenue to the west
##         parapet (x -HALF), world d 75.53 .. 79.02 (tower/regions/foot_shared.gd, east face t 25.98 ..
##         29.47: Plan.FOOT_BRIDGE_T snapped by street.gd to the walk's 0.4987 m outline step).
const EAST_BRIDGE := [-55.0, -51.5]
const WEST_BRIDGE := [-29.472, -25.981]
## Each bridge lands on the square's own paving (no separate deck); the square's furniture keeps at
## least 8 m clear of both openings (nearest today: the kiosk, 10.5 m from the west one).


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


## The plaza's floor (L2).
static func plaza_y() -> float:
	return OpenPlan.layer_y(PLAZA_LAYER)


## The flight deck (L4).
static func deck_y() -> float:
	return OpenPlan.layer_y(DECK_LAYER)


## The unlit stone's soft height gradient: [y, extra brightness] stops.
static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [plaza_y(), 0.2], [deck_y(), 0.5]]


static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The flight deck's open edges at deck_y(): parapet runs [x0, x1, d0, d1] (each PARAPET_T thick,
## inside the edge), joined at the corners; openings at the two necks; the lift tower closes the
## inner corner.
static func deck_parapets() -> Array:
	var t := PARAPET_T
	var w: Array = W_ARM
	var n: Array = N_ARM
	var h := NECK_HALF
	var l: Array = LIFT
	return [
		[w[0], w[0] + t, w[2], -h], [w[0], w[0] + t, h, n[3]],          # west edge, either side of the west neck
		[n[0], -h, n[3] - t, n[3]], [h, n[1], n[3] - t, n[3]],          # north edge, either side of the north neck
		[n[1] - t, n[1], n[2], n[3] - t],                               # the north arm's east end
		[w[0] + t, w[1], w[2], w[2] + t],                               # the west arm's south end
		[w[1] - t, w[1], w[2] + t, LANDING[1]],                         # the west arm's inner edge, to the lift's landing
		[w[1] - t, LANDING[0], LANDING[1], LANDING[1] + t],             # the landing's south edge
		[LANDING[0] - t, LANDING[0], LANDING[1] + t, l[2]],             # the landing's east edge, to the lift tower
		[l[1], n[1] - t, n[2], n[2] + t],                               # the north arm's inner edge, from the lift tower
	]


## The lift's spec for openworld/lift/lift.gd (node coordinates: x, y, z = -d).
static func lift_spec() -> Dictionary:
	var face := float(LIFT[2])
	var out := face - LIFT_STAND
	var sw := float(SLOT[0]) * 0.5
	var t := PARAPET_T
	return {
		"id": "plaza",
		"at": Vector3(ROUTE_X, 0.0, -face),
		"normal": Vector3(0, 0, 1),
		"slot": Vector2(SLOT[0], SLOT[1]),
		"bottom": plaza_y() - 0.6,
		"top": deck_y() + SLOT_TOP,
		"face_top": deck_y() + LIFT_TOP,
		# the tower's south face either side of the slot (x LIFT[0] .. LIFT[1]); west of x W_ARM[1]
		# below the deck the arm's mass hides that spill
		"face_w": Vector2(ROUTE_X - sw - float(LIFT[0]), float(LIFT[1]) - (ROUTE_X + sw)),
		# east of the slot no face stands at right angles to catch the cab's light (west: the arm's east
		# face below): the tower's own face there takes a stronger spill, so the slot's edge glows on
		# both sides as the cab passes (1.2: more washes the faces by the doors pale)
		"face_gain": Vector2(0.8, 1.2),
		# the west arm's east face beside the slot (x W_ARM[1], looking east), up to the deck's edge
		"side_faces": [{"x": float(W_ARM[1]) - ROUTE_X, "facing": 1.0, "reach": 8.0, "top": deck_y()}],
		# the far mark: the module's lit lines at the cheeks with their narrow fall (a little
		# wider and brighter than the defaults so they still read from 230 m, still under the lit cab)
		"edge": {"w": 0.55, "peak": 0.75},
		# rail and edge are alternatives (the rail strip showed as a brown band out of the L2 door's head)
		"rail": null,
		# the tower's flight copy has a hole where the slot is cut (the ride check found the mouth open
		# on the flight layer at both stops and mid-shaft): the module's box over the mouth keeps the
		# walking camera's boom and the speeder out of it, off during rides
		"camera_stop": true,
		"cab": Vector3(CAB[0], CAB[1], CAB[2]),
		"speed": 10.0,
		"ramp": 6.0,
		"home": 0,
		"stops": [
			# L2: he walks out onto the avenue and looks south down it (camera behind him); the doorway's
			# light stops at the west arm's face (x W_ARM[1])
			{"y": plaza_y(), "name": "PLATZ", "stand": Vector3(ROUTE_X, plaza_y(), -out),
				"arrive": Vector3(ROUTE_X, plaza_y(), -(face - LIFT_ARRIVE)), "look": Vector3(0, 0, 1),
				"apron": Vector3(ROUTE_X - float(W_ARM[1]), 4.5, 7.0)},
			# L4: he looks west along the landing to the deck; the light stays inside its parapets
			{"y": deck_y(), "name": "FLUGDECK", "stand": Vector3(ROUTE_X, deck_y(), -out), "look": Vector3(-1, 0, 0),
				"apron": Vector3(4.5, LANDING[0] - t - ROUTE_X, face - (LANDING[1] + t))},
		],
		# close and low at the square, wider and further out as he rises (the square, then the city
		# over the garage's edge); low on the ride the cab stands high in the frame over the lit
		# square, high on it low under the sky; the camera's sweep starts past the landing's south
		# parapet (LANDING[1], 3.4 m out from the face, its cap 3.45 m), or it collapses the shot
		"camera": {"out": 15.0, "side": 14.0, "out_top": 38.0, "side_top": 18.0, "rise": 1.6, "lag": 0.8,
			"clear_from": face - float(LANDING[1]) + CAP_O + 0.75, "frame": Vector2(0.42, -0.42)},
	}


## The plaza's open edges at plaza_y() (the garage closes the rest): parapet runs [x0, x1, d0, d1],
## opened where the two footbridges land (EAST_BRIDGE, WEST_BRIDGE).
static func plaza_parapets() -> Array:
	var t := PARAPET_T
	var h := HALF
	var e: Array = EAST_BRIDGE
	var w: Array = WEST_BRIDGE
	return [
		[-h, h, -h, -h + t],                         # south
		[h - t, h, -h + t, float(e[0])],             # east, south of THE COURIER's bridge
		[h - t, h, float(e[1]), h],                  # east, north of it
		[-h, -h + t, -h + t, float(w[0])],           # west, south of the casino's bridge
		[-h, -h + t, float(w[1]), float(W_ARM[2])],  # west, north of it to the garage
		[float(N_ARM[1]), h - t, h - t, h],          # north, east of the garage
	]
