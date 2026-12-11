extends RefCounted
## THE PLAN of scene "station": MERIDIAN, a broad old-school DEPARTMENT STORE with a small
## RAILWAY STATION ("STATION WEST") at its foot. A straight tunnel runs through the whole building
## along x at L2; two of the game's own trains (scene 1's streamliner, scripts/actors/train.gd)
## drive through it and stop in the station hall. Statics only; every other script of the scene
## preloads this file. Copied from blank/ (blank/plan.gd explains the conventions).
##
## DESIGN
##   name / purpose ......... "MERIDIAN" (STORE_NAME): a department store over a railway station;
##                            the line runs straight through the building's foot, west to east.
##   references ............. Berlin's old department stores (Wertheim Leipziger Platz, Karstadt
##                            Hermannplatz, Tietz, KaDeWe), translated into the flat painted style:
##                            close full-height stone piers, one great arched portal, a heavy dark
##                            roof, corner towers ending in light columns, gargoyles (Chrysler).
##   placement .............. lot F4 of the open world, across the 90 m main canyon from THE
##                            COURIER (F3), the front turned to face it: from the Courier's
##                            doorstep at L4 one looks straight across the bridge at the arcade
##                            and, with the lens shifted fully down beside the bridge, at the lit
##                            station at L2 (the lowest layer the lens test shows it clearly).
##   silhouette ............. a block of one lot (114 m), eaves at L6; a steep dark hipped roof
##                            over it; two square corner TOWERS on the front corners, full height,
##                            rising above the roof in two steps and ending in lit LIGHT COLUMNS;
##                            in the middle of the front a CENTRE PAVILION standing forward and
##                            rising above the eaves into a plain stepped GABLE. Not the casino (no
##                            organ-pipe shaft, no fan crown), not THE COURIER (no slab steps,
##                            clock drum, mast or ticker).
##   signature features ..... 1. the stepped GABLE over the centre pavilion, plain stone;
##                            2. at L4 a real ARCADE: a public walk 12 m deep behind five open
##                               round arches on heavy piers, tower to tower; behind it the store's
##                               real front (the inner wall) with a great glowing portal and two
##                               glowing show windows each side, their light falling through the
##                               arches; in front THE PLAZA on two giant stepped brackets and a
##                               flat arch, with lanterns, benches, a stand and people; the walk
##                               runs through both towers onto stubs on the side faces; from the
##                               plaza THE BRIDGE, a broad street across the main canyon;
##                            3. the pier front above: a close even row of slim stone piers, dark
##                               recessed glass; gargoyles on the string course over each pier;
##                            4. the towers with their light columns, one carrying a vertical
##                               blade sign MERIDIAN;
##                            5. at the foot: the station colonnade, over it the TALL FRONT (up to
##                               upper_top()) with STATION WEST in big lit capitals and three tall
##                               glowing bays, seen through the bridge's opening;
##                               the tunnel (28 x 30 m) with its portals, the trains on 150 m of track.
##   human-scale places ..... the arcade walk at L4 (the city's walkway layer, like THE COURIER's
##                            entrance): the plaza, the inner portal, the tower archways and two
##                            stub heads for later bridges (east, west), the bridge to the
##                            Courier's doorstep; the station platforms at L2.
##   what is lit ............ the inner portal and four inner show windows (painted light through
##                            the arches onto piers, soffit, floor and ledge), MERIDIAN over the
##                            centre arch, the blade sign, lit pier-front bays in loose groups
##                            (LIT_BAYS), a few strips in the towers' front slots (TOWER_LIT),
##                            the light columns; the station's glass back wall, its tall front's
##                            bays and sign; a few strips on the other faces (regions/body.gd LIT_PLAN); LIT_BUDGET a part.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0; the
## FRONT is the long SOUTH face. The tunnel runs along x; its mouths are on the west and east faces.
## HEIGHTS from the open world's layer stack (OpenPlan.layer_y). Defaults (gap 80, depth 450):
## ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
## SIZE: one lot: every solid inside x +-LOT_X / 2 = 60 and d +-LOT_D / 2 = 60, except named
## add-ons: THE PLAZA (to o 86) with its brackets, the two walkway stub heads at L4 (into the
## side canyons, for later bridges), THE BRIDGE across the main canyon, the gargoyles' heads (about
## 3 m past the lot) and the track STUBS, which carry the deck and its two tracks out of both mouths to
## x = +-STUB_X on one slim pier each (STUB_PIER_X, mid canyon).
##
## PARTS (region files, flat seams):
##   foot     ground_y() .. body_y0()   plinth and root, just under the station (regions/foot.gd)
##   body     body_y0()  .. top_y0()    the block with the HOLLOW (tunnel + hall) left out, the two
##                                      front towers' shafts, the relief and window runs of the
##                                      north, east and west faces and of the front below the store
##                                      (regions/body.gd)
##   portals  the two mouth frames, the track stubs and piers, the rails (regions/portals.gd)
##   station  the colonnade on the front at L2, the tall front over it with the sign and the tall
##            bays, the platforms, the hall's glass back wall, platform-end railings and the
##            hall's painted light (regions/station.gd)
##   store    the store front between the towers from the shop band to the cornice: the arcade
##            (arch wall, walk floor, inner wall with portal and show windows, painted light),
##            the stub heads, the centre pavilion, the sign, the string course
##            with its gargoyles, the pier front, the blade sign (regions/store.gd)
##   plaza    THE PLAZA, its brackets and flat arch, THE BRIDGE, paving, kerbs, all the L4
##            railings, lanterns, benches and the stand (regions/plaza.gd)
##   top      top_y0() .. the towers' caps: the hipped roof, the towers' steps and light columns,
##            the pavilion's gable (regions/top.gd)
## The arcade walk is a void in the body (walk_voids()): the body's core and tower shafts are built
## round it; the store part builds its floor, arch wall and inner wall relief.
## The HOLLOW (hollow_boxes()) is owned by the body: its floor, walls and ceiling are faces of the
## body's closed solids. The body leaves front_clear(), store_clears() and portal_clear() plain.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT_X := 120.0           ## along x: one lot
const LOT_D := 120.0           ## along d: one lot

## Shared face colours (= blank/plan.gd, backdrop/plan.gd).
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const EDGE := Color("#6f8b93")

## Layers (indices into OpenPlan.layer_y).
const DECK_LAYER := 1          ## L2: the track deck (chosen by the lens test from the Courier's doorstep)
const STORE_LAYER := 3         ## L4: the store's entrance (the layer of the city's walkways)
const TOP_LAYER := 5           ## L6: the eaves (seam body | top)
const FOOT_GAP := 16.0         ## the foot | body seam lies this far below the deck

## Half sizes (m). Pier fronts at HALF_X / HALF_D, the core wall RECESS behind them.
const HALF_X := 57.0
const HALF_D := 57.0
const RECESS := 1.5
const FOOT_OUT := 2.8          ## the plinth stands this far beyond the pier fronts
const CORNICE_H := 8.0         ## the body's head cornice under the eaves

## THE TOWERS: two square shafts on the front corners, body_y0() .. the eaves (body), then two
## steps and a light column above the roof (top). Inner edges at |x| = TOWER_X, d = -TOWER_D;
## they stand TOWER_OUT proud of the pier fronts on the front and the side.
const TOWER_X := 46.0
const TOWER_D := 46.0
const TOWER_OUT := 1.5
const TOWER_STEPS := [[0.0, 32.0], [2.0, 14.0]]   ## above the eaves: [inset, height]
const LIGHT_COL := [3.0, 16.0]                    ## the light column: [inset, height]
const TOWER_CAP := [2.5, 3.0]                     ## its stone cap: [inset, height]

## THE ROOF: a steep dark hipped roof over the main block, from the eaves.
const ROOF_IN := 14.0          ## the ridge plateau stands this far in from the eaves line
const ROOF_H := 30.0           ## its height above the eaves

## THE GARGOYLES: plain waterspouts on the string course over the arcade's piers.
const GARG_LEN := 5.5          ## reach out of the string course

## THE TUNNEL (clear opening, along x through the whole body).
const TUN_D := 0.0             ## centre line (d): the mouths sit centred on the side faces
const TUN_HW := 14.0           ## half width (d): 28 m clear
const TUN_H := 30.0            ## clear height above the deck
const TRACK_DS := [-4.0, 4.0]  ## the two track centre lines (d); south track first
const RAIL_GAUGE := 1.5
const RAIL_TOP := 0.25         ## rail top above the deck (= scripts/actors/train.gd RAIL)
const STUB_X := 75.0           ## the stubs end here (x = +-STUB_X), mid side canyon
const STUB_T := 6.0            ## the stub band's depth below the deck
const STUB_PIER_X := 68.0      ## a slim pier under each stub, in the side canyon, down to the ground
const STUB_PIER_W := 3.0       ## its width along x (across d it is the deck's width less 6 m)

## THE HALL (the tunnel widens into it in the middle, open to the front).
const HALL_HX := 36.0          ## half length along x
const HALL_N := 22.0           ## its back wall (d)
const HALL_H := 40.0           ## ceiling above the deck
const PLAT_H := 1.1            ## platform top above the deck
const PLAT_GAP := 2.2          ## platform edge from a track centre line

## THE COLONNADE (the station's front on the south face).
const FRONT_IN := -51.5        ## inner face of the colonnade wall (d)
const FRONT_OUT := -59.0       ## front of its pylons and head band (d)
const FRONT_PIER := -58.0      ## front of its piers and parapet (d)
const OPEN_N := 5
const OPEN_W := 9.6
const SILL_UP := 1.1           ## sill above the platform top (the parapet is the barrier)
const HEAD_UP := 34.0          ## opening head above the deck
const PYLON_X := 42.0          ## the frame's outer edge (x); the pylons run HALL_HX .. PYLON_X
const FRAME_Y0_DOWN := 8.0     ## the frame starts this far below the deck
const FRAME_TOP_UP := 50.0     ## the head band's top above the deck
const SIGN_TEXT := "STATION WEST"
## THE TALL FRONT (user decision 2026-12-01, "a"): the station's glowing front rises over the
## colonnade between the pylons, under the plaza and between its brackets, so that what one sees
## of MERIDIAN through the bridge's opening is the station: over the head band a SIGN BAND with
## STATION WEST in big lit capitals, over it UPPER_BAYS tall glowing bays between heavy stone (the
## middle one taller, with a stepped head), the crown on top. Heights hang off the layer stack.
const SIGN_H := 7.5            ## letter height (shrunk to fit between the pylons if needed)
const SIGN_BAND_H := 20.0      ## the sign band, from frame_top() up
const SIGN_BAND_OUT := 0.4     ## it stands this much behind the pylons' front (o)
const UPPER_BELOW_SHOP := 38.0 ## the tall front's top (under its crown) lies this far below shop_y0()
const UPPER_BAYS := [[-15.6, 4.8], [0.0, 4.8], [15.6, 4.8]]   ## [centre x, half width]: over the three middle openings
const UPPER_SILL := 1.5        ## the bays' glass starts this far above the sign band
const UPPER_HEAD := 7.0        ## stone over the side bays under the top; the middle bay rises into it
const UPPER_CROWN := [[24.0, 4.0], [13.0, 4.0]]   ## steps on top: [half width, height]
const UPPER_WALL_O := 58.0     ## the wall face round the bays (o); the glass sits on the core face
const UPPER_STRIP_W := 1.4     ## the ONE lit strip in each bay (2026-12-09: the bays are dark glass round it)
## THE GATE PLATE: the station's name, small, in dot-matrix on the west pylon's front at the gate,
## facing the terrace (2026-12-09: the big STATION WEST letters on the sign band are gone; the view
## down through THE BRIDGE's opening stays calm). [centre x, foot above the platform, dot pitch]
const GATE_PLATE := [-39.0, 2.6, 0.038]

## THE PORTALS (west and east mouths): rings around the clear opening, [grow t, grow y, proud].
const PORTAL_RINGS := [[6.0, 6.0, 1.5], [12.0, 13.0, 3.0], [19.0, 21.0, 4.5]]
const PORTAL_DOWN := 14.0      ## the ring posts start this far below the deck
const PORTAL_CROWN := [[20.0, 6.0], [11.0, 5.0]]  ## steps above the outer ring: [half t, height]

## THE STORE FRONT (south face between the towers, the shop band .. the cornice): regions/store.gd.
## Depths on the front are o = -d (out of the building).
const STORE_NAME := "MERIDIAN"
const STORE_SIGN_H := 6.0      ## letter height of the sign over the centre arch
const SHOP_DOWN := 12.0        ## the arcade's base course starts this far below the entrance level
## The arcade: the walk (floor at store_y()) between the inner wall and the arch wall.
const INNER_BACK := 40.5       ## the core's face behind the walk (o); the inner wall's relief stands on it
const WALK_IN := 42.5          ## the inner wall's front = the walk's back (o)
const WALK_OUT := 54.5         ## the arch wall's inner face = the walk's front (o)
const ARCH_FRONT := 57.5       ## the arch wall's front (o)
const WALK_H := 35.0           ## the walk's soffit above the entrance level
const ARC_TOP_UP := 30.0       ## the arch wall's top = the string course's foot, above the entrance
const COURSE_H := 5.0          ## the string course (the gargoyles' seat), up to WALK_H
## The five open arches of the arch wall: the centre one (in the pavilion) and two each side.
const CENTRE_HW := 8.0         ## clear half width of the centre arch
const CENTRE_OUT_HW := 10.0    ## its outer (pavilion) layer
const CENTRE_SPRING_UP := 26.0
const SHOW_C := [22.5, 37.5]   ## the side arches' centres (|x|)
const SHOW_HW := 4.5
const SHOW_SPRING_UP := 22.0
## The store's real front on the inner wall, behind the arches: [hw, outer layer hw, spring up, sill up].
const INNER_PORTAL := [6.0, 7.5, 17.0, 0.0]
const INNER_SHOW := [3.3, 4.3, 14.0, 1.5]
## Outside: the walkway stub heads on the side faces (the plaza and the bridge: below).
const SIDE_STUB_X := 75.0      ## the east / west stub heads end here (|x|), mid side canyon
## The sides (+1 east, -1 west) whose stub head's END edge (x = sx * SIDE_STUB_X) has no railing:
## the open world's link bridge from the start place lands on the east one (world west once the
## store is turned to face north). In this design scene that stub simply ends open in the air, like
## THE BRIDGE does. The side runs stop at the end edge's two corner posts, for the link's rails.
const STUB_OPEN := [1.0]
## THE PLAZA (regions/plaza.gd): the public place at the entrance level in front of the arcade,
## tower to tower and round the towers' front corners into the side stub heads (one walkable
## surface), carried by ONE form: two giant stepped brackets off the towers' fronts with the
## plaza's front fascia between them as a flat arch, a frame round the station below.
const PLAZA_HX := 62.0         ## half width (x): 3.5 m past the towers' outer faces (58.5)
const PLAZA_OUT := 86.0        ## its open front edge (o): 28.5 m out of the arch wall
const PLAZA_T := 2.5           ## slab thickness
## The brackets' x range (|x|), centred under the towers' fronts on the tower axis (52.25); each is
## split by a vertical CHANNEL (|x| BRACKET_CHANNEL, centred on the axis), so the lift slot on the
## west tower and its travelling cab read from the canyon. The east bracket carries the same
## channel without a lift (one symmetric form; reserved for a second lift).
const BRACKET_X := [43.0, 61.5]
const BRACKET_CHANNEL := [50.05, 54.45]
const BRACKET_STEPS := [[86.0, 15.0], [79.0, 28.0], [72.0, 42.0], [65.0, 58.0]]   ## [out to o, depth below the plaza]
const ARCH_DEPTH := [4.5, 15.0]    ## the flat arch (front fascia): depth below the plaza at the centre / at the brackets
const ARCH_T := 4.0            ## its thickness (o), back from the front edge
## THE BRIDGE: a broad street from the plaza's front edge across the rest of the main canyon to
## THE COURIER's doorstep, no piers. In this design scene it simply ends in the air.
const BRIDGE_HW := 7.5         ## half width (x): 15 m
const BRIDGE_END := 154.0      ## its end (o) = the doorstep's edge: lot edge 60 + canyon 90 + the Courier's face 12 m in its lot - its doorstep 8
const BRIDGE_T := 1.8          ## deck thickness
## THE OPENING: one big hole through the deck in the middle of the bridge, so one looks down
## past the plaza's front at STATION WEST far below (the colonnade at L2 under the plaza). A long
## rectangle with chamfered corners, right after the plaza's front band (the nearer the plaza, the
## more of the station's front shows through it: it stands at o 59, under the plaza's front at 86),
## ringed by a very low parapet; round it the bridge widens in one calm form to BRIDGE_WIDE_HW, so
## a walkable strip of about 3 m stays clear each side, and narrows again (45 deg chamfers) to
## BRIDGE_HW before the Courier's doorstep.
const HOLE_HW := 6.0           ## half width (x): 12 m
const HOLE_O := [90.0, 146.0]  ## its ends (o): 56 m long
const HOLE_CHAMFER := 2.0      ## its corners, cut at 45 deg
const PARAPET := [0.5, 0.4]    ## the low parapet round it: height above the deck, thickness (outward)
const BRIDGE_WIDE_HW := 10.0   ## the bridge's half width round the opening (x)
const BRIDGE_WIDE_O := 149.0   ## the wide part runs from the plaza's front to here (o), then chamfers in
const PAVE := 6.0              ## the paving squares (m), one pattern over plaza and bridge
## The furniture: tall lanterns on plinths [x, o] (the same kind on the plaza and along the
## bridge; the last pair stands at the Courier's end), benches [x, o, yaw], the stand.
const LANTERNS := [[-10.5, 84.4], [10.5, 84.4], [-36.0, 84.4], [36.0, 84.4],
	[-9.0, 108.0], [9.0, 108.0], [-9.0, 130.0], [9.0, 130.0], [-6.3, 151.6], [6.3, 151.6]]
const LANTERN_H := 5.8         ## the lantern's top above the floor
const BENCHES := [[-23.0, 82.0, 0.0], [23.0, 82.0, 0.0], [-47.0, 76.0, 0.0]]
const KIOSK := [45.0, 73.0]    ## the stand's centre (x, o); it faces +o (toward the bridge)
const KIOSK_SIZE := [5.0, 3.2, 3.3]   ## width (x), depth (o), height
## The people (station/actors/plaza_people.gd): [x, o, yaw (rad, 0 = facing +o, toward the
## Courier), walk phase (-1 = standing)].
const PLAZA_FIGURES := [
	[-2.4, 63.2, 1.28, -1.0], [0.4, 64.4, -2.03, -1.0], [2.4, 62.3, PI, 0.3],   # at the centre arch
	[43.8, 76.4, 2.55, -1.0], [46.4, 76.7, -2.55, -1.0],                         # at the stand
	[-8.0, 112.0, 0.0, 0.1], [7.1, 124.0, -PI * 0.5, -1.0],                      # on the bridge's strips; one at the opening's low parapet, looking down
	[-30.0, 85.2, 0.0, -1.0],                                                    # at the rail, looking down
	[-17.0, 71.0, 2.76, 0.8],                                                    # crossing the plaza
	[5.2, 89.5, -1.37, -1.0]]                                                    # waiting at the bridge's head
const TOWER_ARCH_H := 26.0     ## the archway through each tower, above the entrance level
## The centre pavilion and its gable (the gable: regions/top.gd).
const PAV_X := 14.0            ## half width
const PAV_FRONT := 60.0        ## its front (o), 2.5 m forward of the arch wall
const PAV_TOP_UP := 12.0       ## its body rises this far above the eaves
const GABLE := [[11.0, 8.0], [8.0, 7.0], [5.0, 6.0]]   ## steps on it: [half width, height]
## The quiet second sign: MERIDIAN stacked on the east tower's EAST (outer side) face, round the
## corner from the front (in the open world it looks west over the side canyon toward the walk in).
## The body leaves that face plain round it (blade_span(); the tower's slot is cut there).
const BLADE_H := 5.0           ## letter height
const BLADE_GAP := 1.0         ## gap between the stacked letters
const BLADE_UP := 12.0         ## its lowest letter's foot above the string course (pier_y0())
const BLADE_PANEL := [0.8, 2.0]   ## its proud panel: margin round the letters across, above / below
## The pier front over the string course: PIER_N + 1 slim piers, even, tower to tower.
const PIER_N := 14
const PIER_W := 2.4
const TRANSOMS := [0.3, 0.56, 0.8]   ## thin stone transoms, as fractions of the pier front height
## The lit bays of the pier front, in loose groups of different lengths and heights, most glass
## still dark (the user asked for more light on the front after the four low bays): [bay index
## 0..PIER_N-1 (bays 5..8 lie behind the pavilion), y0 above pier_y0(), length]. A bay may
## carry more than one lit run.
const LIT_BAYS := [[0, 34.0, 18.0], [1, 4.0, 22.0], [2, 6.0, 16.0], [2, 56.0, 14.0],
	[4, 72.0, 26.0], [9, 42.0, 20.0], [11, 5.0, 24.0], [12, 8.0, 16.0], [12, 66.0, 20.0],
	[13, 24.0, 14.0]]
## Lit pieces of the towers' slim front slots: [side (-1 west, +1 east), y0 above store_y(), length].
const TOWER_LIT := [[-1.0, 58.0, 22.0], [-1.0, 118.0, 14.0], [1.0, 88.0, 18.0]]
## Lit strips a part may draw (station/kit.gd lit_run; backdrop buildings have LIT_MAX 6).
const LIT_BUDGET := 14

## Light budget: LIT_BUDGET lit strips a part (station/kit.gd lit_run).

## THE LIFT (MERIDIAN <-> STATION WEST, the shared module openworld/lift/lift.gd, actor
## station/actors/lift.gd, slot and door frames regions/liftway.gd): on the WEST tower's FRONT face
## (o = HALF_D + TOWER_OUT, normal +o: into the main canyon), on the tower's own axis. Stops at the
## platform level (the TERRACE in front of the station, L2) and at the plaza (L4). The cab waits at
## L4 (home 1), so the door the player sees from the start is open and lit.
const LIFT_X := -52.25                 ## the west tower's axis: -(TOWER_X + HALF_X + TOWER_OUT) / 2
const LIFT_SLOT := [3.4, 2.8]          ## width, depth
const LIFT_SLOT_TOP := 4.6             ## slot head above the upper stop
const LIFT_CAB := [2.6, 3.1, 2.3]
const LIFT_STAND := 1.6                ## the standing spot, m out from the face
const LIFT_LOOK := Vector3(0.944, 0.0, -0.33)   ## after arriving: east along the front, a little in
## THE LIFT PORTAL round the slot mouth at each stop (regions/liftway.gd), three nested stepped
## layers at the tower's own scale (its front is 12.5 m wide): [|dx| inner, |dx| outer, proud,
## height above the stop]. The inner layer's lintel sits over the slot head and carries a small
## dot-matrix plate; the middle layer frames a tall narrow lit strip on the shaft line (LIFT_STRIP)
## under its own head; the outer pylons rise to about the store's arch springing and carry a head
## band and a crown block (LIFT_CROWN). Above it the tower's slim slot runs on (regions/body.gd).
const LIFT_FRAME := [[2.6, 3.4, 0.9, 7.6], [3.4, 4.4, 0.6, 22.0], [4.4, 5.6, 0.35, 28.0]]
const LIFT_HEADS := [[0.0, 7.6], [20.4, 22.0], [26.2, 28.0]]   ## per layer: [lintel foot (0: the slot head), top]
const LIFT_CROWN := [3.0, 2.2, 0.25]   ## the crown block over the head band: |dx|, height, proud
const LIFT_STRIP := [0.75, 8.6, 19.6]  ## the lit strip on the axis: width, foot, head above the stop
## at L4 the strip is a little wider and hotter: width, its source's intensity and reach (the
## light on the middle layer's reveals round it; short, so it stays on the stone next to it)
const LIFT_STRIP_L4 := [1.05, 1.1, 4.0]
## THE DOOR's LIGHT (round 6, the portal leads as a compact bright doorway, not by lit area): per
## stop [L2, L4] the doorway's source, the slot's full width, on the inner reveals [intensity,
## reach, centre y over the floor, half height, half width]: strongest on the reveals right beside
## the door, half gone ~1.5 m higher, plain stone again ~4 m up
const LIFT_DOOR_LIGHT := [[2.2, 1.05, 1.2, 0.9, 1.7], [2.4, 1.05, 1.2, 0.9, 1.7]]
## and the light spilling out of the door sideways onto the inner layer's front, one small source
## per side in front of the door's edge, facing the wall: [|dx| centre, centre y, m out from the
## face, half width, half height, intensity, reach] per stop [L2, L4]. Falls off within ~1.5 m:
## the middle layer takes a trace, the outer layer is stone
const LIFT_SPILL := [[2.4, 1.3, 1.4, 0.4, 0.9, 0.8, 0.9], [2.4, 1.3, 1.4, 0.4, 0.9, 1.1, 0.9]]
## the terrace lantern is a shorter standard than the plaza's (its lit head inside the step-out view)
const TERRACE_LANTERN_H := 4.0
const LIFT_PLATE_PITCH := 0.062        ## the plate's dot pitch (7 dots: 0.43 m letters)
const LIFT_PLATES := ["MERIDIAN", "STATION WEST"]   ## per stop: where the lift goes from here
## THE WAYMARK on the plaza (regions/liftway.gd, blocker nav_l2.gd): one broad stone pylon by
## the plaza's front rail, east of the west lantern, in the right-middle third of the open world's
## start frame (the berth looks out over the plaza's front, the lift door is behind the camera);
## its west and north faces carry one broad lit strip and one large lit chevron pointing toward
## the lift's door, a small dot-matrix STATION / WEST plate under it.
## [x, o, half width (x), half depth (o), height to the crown]
const WAYMARK := [-39.5, 83.0, 1.0, 1.5, 9.5]
const WAYMARK_PLINTH := 0.3            ## the plinth's margin round the shaft (its blocker too)
const WAYMARK_PLINTH_N := 85.8         ## the plinth runs north to here (o): the plaza front rail's inner side (no sliver behind it)


## Game arg --waymark=0: build the plaza without the waymark (and without its blocker), for the
## owner's comparison renders. Default: built.
static func waymark_on() -> bool:
	return not OS.get_cmdline_user_args().has("--waymark=0")


## The waymark plinth's footprint (x0, x1, o0, o1), the same for the drawn plinth and its blocker.
static func waymark_plinth() -> Array:
	var wm: Array = WAYMARK
	var pm := float(WAYMARK_PLINTH)
	return [float(wm[0]) - float(wm[2]) - pm, float(wm[0]) + float(wm[2]) + pm, float(wm[1]) - float(wm[3]) - pm, WAYMARK_PLINTH_N]
const WAYMARK_STRIP := [0.5, 4.4, 0.8] ## the lit strip: width, foot above the floor, gap under the crown
const WAYMARK_CHEVRON := [2.9, 1.0, 0.55, 0.32]   ## centre y above the floor, half height, half depth, thickness
## THE TERRACE at L2 (regions/terrace.gd, colliders regions/nav_l2.gd): a narrow stone ledge at the
## platform's height along the west tower's foot, the pylon and colonnade opening GATE, from the
## lift's lower door to the gate. Pieces [x0, x1, back o] (front at TERRACE_OUT).
const TERRACE_OUT := 65.0
const TERRACE_PIECES := [[-58.5, -46.0, 58.5], [-46.0, -42.0, 55.5], [-42.0, -36.0, 59.0], [-36.0, -24.4, 58.0]]
const TERRACE_T := 2.5
const TERRACE_CORBELS := [[65.0, 3.0], [63.0, 6.0], [61.0, 10.0]]   ## [out to o, depth below the top]
const TERRACE_PARAPET := [1.1, 0.5]    ## height, thickness
## THE GATE: colonnade opening GATE (S.openings(), the westmost in the scene = nearest the lift):
## its parapet is cut down to the platform's top, a threshold flush with platform and terrace.
const GATE := 0
## The platform-edge railing along the south track (drawn and blocking), d of its line.
const EDGE_RAIL_D := -6.35
## The terrace's lantern stands in the arrival view, 3.25 m along from the lift's door axis (out of
## the notch, where its plinth stopped the camera; under the bracket's inner leaf, hidden from the
## bridge's opening), and a stone bench along the parapet just past it (x0, x1, o of its middle).
const TERRACE_LANTERN := [-49.0, 63.6]
const TERRACE_BENCH := [-46.8, -43.2, 63.75]
const TERRACE_BENCH_D := 0.7       ## the bench's depth (its back almost at the parapet's inner face)
const TERRACE_COPING := [0.24, 0.12]   ## the parapet's coping band: height, proud of the outer face
## the slab's canyon face: ONE recessed band (regions/terrace.gd _slab): [its top below the floor,
## its foot below the floor, depth, length of the full-depth end blocks at the terrace's two ends]
const TERRACE_RECESS := [0.75, 2.3, 0.45, 0.8]
## THE HALL's fittings on the south platform, ported from station_hall/ (plan.gd, regions/
## fittings.gd, signs.gd) at this hall's heights (theirs + plat_y()): (x, d).
## The lanterns: three along the track edge, one in front of the pier east of the gate (its light
## falls on that pier and on the floor where one walks in).
const HALL_LANTERNS := [[28.0, -15.0], [6.0, -15.0], [-14.0, -15.0], [-23.4, -48.4]]
## two rows: by the colonnade (d -40) and a second, shorter row nearer the track (d -24), off the
## walk-in route (x -22.5 and west); the west bench of the second row (x -16.5) stands in the view
## from the gate toward the platform
const HALL_BENCHES := [[24.0, -40.0], [0.0, -40.0], [-18.0, -40.0], [14.0, -24.0], [-16.5, -24.0]]
const HALL_BENCH_L := 4.2
const HALL_KIOSK := [14.0, -42.0]               ## the ticket booth's centre (x, d)
const HALL_KIOSK_SIZE := [6.0, 3.6, 3.6]        ## x, height, d
## THE FOCAL GROUP (as station_hall): the departure board STANDING on two posts, two-faced (south
## toward the gate, north toward the track), with the clock hung about 1 m clear over its lid, ON
## THE GATE's AXIS (x = the centre of opening GATE): the first thing one sees walking in. Low
## enough for the walking camera (its lens shows up to ~6.5-7.5 m at 25-30 m).
## Blocker: regions/nav_l2.gd _fittings().
const HALL_CLOCK := [-31.2, 6.3, -30.0]         ## clock centre (x, y above the platform, d)
const HALL_CLOCK_R := 0.9
const HALL_BOARD := [-31.2, 0.6, -30.0]         ## the departure board's bottom edge centre (x, y above the platform, d)
const HALL_BOARD_W := 8.0
const HALL_BOARD_H := 3.3
## The board: the header and three departure lines of 20 characters. Since rail build step 3 the
## lines come from the timetable (station/actors/board.gd, station/rail_view.gd board_lines());
## these three are only the fallback if the timetable is unavailable (the night's start, t = 0).
const HALL_LINES := ["STATION WEST", "21:31  VESPER      1", "21:40  CENTRAL     2", "21:43  VESPER      1"]


## The people of the walk-in (station/actors/plaza_people.gd, rig only, placed last):
## [x, y, o, yaw (0 = facing +o), walk phase (-1 = standing)].
static func walkin_figures() -> Array:
	var y4 := store_y()
	var y2 := plat_y()
	return [
		[-58.2, y4, 63.4, PI - 0.4, -1.0],    # waiting by the lift's L4 door (out of the arrival boom's line), facing the store
		[-42.4, y2, 63.4, 0.15, -1.0],        # on the terrace at the parapet past the bench, looking out over the canyon (in the ride's arrival view)
		[-6.0, y2, 7.2, PI, -1.0],            # waiting behind the edge railing, facing the track
		[-14.0, y2, 7.6, PI + 0.3, -1.0],
		[1.6, y2, 41.0, PI - 0.2, -1.0],      # by the benches
		[8.0, y2, 30.0, PI * 0.5, 0.4],       # crossing the platform
		# the second bench row and a walker toward the gate: dark coats, warm rim against the back wall
		[-2.0, y2, 24.7, PI, -1.0, true],     # by the second bench row, facing the track
		[20.0, y2, 12.5, -PI * 0.5, 0.75, true],   # walking along the platform toward the gate
		# in the walk-in's own sightlines (gate -> platform, platform -> gate), off its route (x -22.5..-29)
		[-20.5, y2, 37.5, PI + 0.4, -1.0, true],   # by the west bench of the first row, facing the track
		[-15.5, y2, 30.0, -0.52, 0.3, true],       # walking from the platform toward the gate
	]


## The south platform's railing: from the west tunnel end along the platform's track edge to the
## east tunnel end, one joined run as (x, d) points (the corner posts shared).
static func edge_rail_path() -> Array:
	var x := HALL_HX - 0.15
	return [Vector2(-x, tun_d0()), Vector2(-x, EDGE_RAIL_D), Vector2(x, EDGE_RAIL_D), Vector2(x, tun_d0())]


static func lift_face_o() -> float:
	return HALF_D + TOWER_OUT


## The lift's SPEC for openworld/lift/lift.gd (node coordinates x, y, z = o).
static func lift_spec() -> Dictionary:
	var face := lift_face_o()
	var out := face + LIFT_STAND
	return {
		"id": "meridian",
		"at": Vector3(LIFT_X, 0.0, face),
		"normal": Vector3(0, 0, 1),
		"slot": Vector2(LIFT_SLOT[0], LIFT_SLOT[1]),
		"bottom": plat_y() - 0.6,
		"top": store_y() + LIFT_SLOT_TOP,
		"cab": Vector3(LIFT_CAB[0], LIFT_CAB[1], LIFT_CAB[2]),
		"speed": 10.0, "ramp": 6.0,
		"home": 1,
		"stops": [
			{"y": plat_y(), "name": "STATION WEST", "stand": Vector3(LIFT_X, plat_y(), out), "look": LIFT_LOOK, "zone": 2.0},
			{"y": store_y(), "name": "MERIDIAN", "stand": Vector3(LIFT_X, store_y(), out), "look": LIFT_LOOK, "zone": 2.0},
		],
		"camera": {"out": 26.0, "side": 0.0, "rise": 1.0, "lag": 0.8},   # out <= 27.5: stays over the plaza at L4 (front edge PLAZA_OUT)
	}


## The slot's void in the west tower [x0, x1, y0, y1, o0, o1], a few cm larger than the slot so
## the module's lining (draw_slot) stands in front of the tower's own faces.
static func lift_void() -> Array:
	var hw: float = float(LIFT_SLOT[0]) * 0.5 + 0.03
	var face := lift_face_o()
	return [LIFT_X - hw, LIFT_X + hw, plat_y() - 0.63, store_y() + LIFT_SLOT_TOP + 0.03,
		face - float(LIFT_SLOT[1]) - 0.03, face]


## The L4 frame's top (the tower's slim front slot starts above it).
static func lift_frame_top() -> float:
	return store_y() + float(LIFT_FRAME[LIFT_FRAME.size() - 1][3]) + float(LIFT_CROWN[1])


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func body_y0() -> float:
	return deck_y() - FOOT_GAP


static func top_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func deck_y() -> float:
	return OpenPlan.layer_y(DECK_LAYER)


static func tunnel_top() -> float:
	return deck_y() + TUN_H


static func hall_top() -> float:
	return deck_y() + HALL_H


static func plat_y() -> float:
	return deck_y() + PLAT_H


static func sill_y() -> float:
	return plat_y() + SILL_UP


static func head_y() -> float:
	return deck_y() + HEAD_UP


static func frame_y0() -> float:
	return deck_y() - FRAME_Y0_DOWN


static func frame_top() -> float:
	return deck_y() + FRAME_TOP_UP


static func core_x() -> float:
	return HALF_X - RECESS


static func core_d() -> float:
	return HALF_D - RECESS


## Outward distance of a face's core wall / pier fronts (face frames of backdrop/base.gd:
## 0 north, 1 south, 2 east, 3 west).
static func core_o(face: int) -> float:
	return core_d() if face < 2 else core_x()


static func half_o(face: int) -> float:
	return HALF_D if face < 2 else HALF_X


static func tun_d0() -> float:
	return TUN_D - TUN_HW


static func tun_d1() -> float:
	return TUN_D + TUN_HW


## The HOLLOW as boxes [x0, x1, y0, y1, d0, d1]: the tunnel (through the core) and the hall
## (from the colonnade's inner face to the back wall).
static func hollow_boxes() -> Array:
	return [
		[-core_x(), core_x(), deck_y(), tunnel_top(), tun_d0(), tun_d1()],
		[-HALL_HX, HALL_HX, deck_y(), hall_top(), FRONT_IN, HALL_N],
	]


## The platforms [x0, x1, d0, d1] (top at plat_y()).
static func platforms() -> Array:
	return [
		[-HALL_HX, HALL_HX, FRONT_IN, float(TRACK_DS[0]) - PLAT_GAP],
		[-HALL_HX, HALL_HX, float(TRACK_DS[1]) + PLAT_GAP, HALL_N],
	]


## The front openings as [x0, x1] between the pylons, OPEN_N of OPEN_W with equal piers.
static func openings() -> Array:
	var span := HALL_HX * 2.0
	var pw := (span - OPEN_N * OPEN_W) / float(OPEN_N - 1)
	var r: Array = []
	for i in OPEN_N:
		var x0 := -HALL_HX + i * (OPEN_W + pw)
		r.append(Vector2(x0, x0 + OPEN_W))
	return r


## The front keep-out the body leaves plain (x0, y0, x1-x0, y1-y0): the colonnade frame and the
## tall front over it with its crown.
static func front_clear() -> Rect2:
	var y0 := frame_y0() - 2.0
	var y1 := upper_top() + upper_crown_h() + 2.0
	return Rect2(-PYLON_X - 2.0, y0, (PYLON_X + 2.0) * 2.0, y1 - y0)


## The sign band's top = the bays' sill.
static func sign_top() -> float:
	return frame_top() + SIGN_BAND_H


## The tall front's top under its crown (about y 194 at the default tuning).
static func upper_top() -> float:
	return shop_y0() - UPPER_BELOW_SHOP


static func upper_crown_h() -> float:
	var h := 0.0
	for s in UPPER_CROWN:
		h += float(s[1])
	return h


## The tall bays' glass [x0, x1, y0, y1]; the middle one reaches higher (its stepped head).
static func upper_bays() -> Array:
	var r: Array = []
	for bay in UPPER_BAYS:
		var xc: float = bay[0]
		var hw: float = bay[1]
		var y1 := upper_top() - (UPPER_HEAD * 0.4 if absf(xc) < 0.1 else UPPER_HEAD)
		r.append([xc - hw, xc + hw, sign_top() + UPPER_SILL, y1])
	return r


## The keep-out on the west and east faces round each mouth, in the face frame t (along the face)
## and y. On the east face t = -d, on the west face t = d (backdrop/base.gd face frames).
static func portal_clear(face: int) -> Rect2:
	var outer: Array = PORTAL_RINGS[PORTAL_RINGS.size() - 1]
	var tc := portal_tc(face)
	var hw := TUN_HW + float(outer[0]) + 2.0
	var y0 := deck_y() - PORTAL_DOWN - 2.0
	var y1 := tunnel_top() + float(outer[1]) + portal_crown_h() + 2.0
	return Rect2(tc - hw, y0, hw * 2.0, y1 - y0)


static func portal_crown_h() -> float:
	var h := 0.0
	for s in PORTAL_CROWN:
		h += float(s[1])
	return h


## The tunnel's centre in a side face's t (face 2 east: t = -d; face 3 west: t = d).
static func portal_tc(face: int) -> float:
	return -TUN_D if face == 2 else TUN_D


static func store_y() -> float:
	return OpenPlan.layer_y(STORE_LAYER)


static func shop_y0() -> float:
	return store_y() - SHOP_DOWN


static func arc_top() -> float:
	return store_y() + ARC_TOP_UP


static func walk_top() -> float:
	return store_y() + WALK_H


static func pav_top() -> float:
	return top_y0() + PAV_TOP_UP


## The walk's open volume [x0, x1, y0, y1, d0, d1]: tower to tower under the soffit, and through
## both towers (to the side faces) under the archways.
static func walk_voids() -> Array:
	return [
		[-TOWER_X, TOWER_X, store_y(), walk_top(), -WALK_OUT, -INNER_BACK],
		[-HALF_X - TOWER_OUT, -TOWER_X, store_y(), store_y() + TOWER_ARCH_H, -WALK_OUT, -INNER_BACK],
		[TOWER_X, HALF_X + TOWER_OUT, store_y(), store_y() + TOWER_ARCH_H, -WALK_OUT, -INNER_BACK],
	]


## The keep-out round the walk's exit on a side face (face frame t, y): the body leaves it open.
static func passage_clear(face: int) -> Rect2:
	var t0 := INNER_BACK if face == 2 else -WALK_OUT
	return Rect2(t0 - 1.0, store_y() - 3.0, WALK_OUT - INNER_BACK + 2.0, TOWER_ARCH_H + 5.0)


## THE OPENING's outline in the bridge deck, (x, o) points counter-clockwise seen from above
## (x east, o out of the front): a rectangle with HOLE_CHAMFER corners.
static func hole_outline() -> PackedVector2Array:
	var h := HOLE_HW
	var k := HOLE_CHAMFER
	var o0: float = HOLE_O[0]
	var o1: float = HOLE_O[1]
	return PackedVector2Array([Vector2(-h + k, o0), Vector2(h - k, o0), Vector2(h, o0 + k), Vector2(h, o1 - k),
		Vector2(h - k, o1), Vector2(-h + k, o1), Vector2(-h, o1 - k), Vector2(-h, o0 + k)])


## The bridge's half width (x) at o: BRIDGE_WIDE_HW round the opening, a 45 deg chamfer in to
## BRIDGE_HW after BRIDGE_WIDE_O.
static func bridge_hw_at(o: float) -> float:
	return clampf(BRIDGE_WIDE_HW - (o - BRIDGE_WIDE_O), BRIDGE_HW, BRIDGE_WIDE_HW)


## The blade's letters (y0 = the lowest letter's foot, y1 = the top letter's head).
static func blade_span() -> Vector2:
	var n := STORE_NAME.length()
	var tall := BLADE_H * n + BLADE_GAP * (n - 1)
	var y0 := walk_top() + BLADE_UP
	return Vector2(y0, y0 + tall)


## The pier front: from the string course's top (= the walk's soffit) to the cornice.
static func pier_y0() -> float:
	return walk_top()


static func pier_y1() -> float:
	return top_y0() - CORNICE_H


## The store front's keep-out on the south face (the body builds nothing there): between the
## towers from the shop band's foot up to the cornice.
static func store_clears() -> Array:
	return [Rect2(-TOWER_X, shop_y0() - 1.0, TOWER_X * 2.0, pier_y1() - shop_y0() + 1.0)]


## The tower shaft on side sx (-1 west, +1 east) as [x0, x1, d0, d1].
static func tower_box(sx: float) -> Array:
	var a := sx * TOWER_X
	var e := sx * (HALF_X + TOWER_OUT)
	return [minf(a, e), maxf(a, e), -(HALF_D + TOWER_OUT), -TOWER_D]


## The stone's soft height gradient (backdrop/plan.gd stone_lift with this building's roof).
static func roof_y() -> float:
	return top_y0()
