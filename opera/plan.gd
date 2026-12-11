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
##                            behind it the DRUM of the auditorium, rising 28 m over the screen and bulging east and
##                            west; behind that the sheer flat-topped FLY TOWER (to 520) with ONE
##                            statue on its front edge. The only building whose tallest part is at
##                            the back. Below L4 a broad podium on pier rhythm, below L1 a heavy
##                            trunk on buttresses into the haze.
##   pass 2 ................. the DRUM now rises 28 m clear of the screen (wall top 440, lid to 454
##                            at the fly tower), so the three parts read from the front and the
##                            corners: screen 412 / drum 440 / fly 520; the fly slit moved up to
##                            458 .. 508 over the drum's lid; APOLLO re-cut in broad masses.
##   pass 3 ................. THE RICH DOOR (front.gd): a dark bronze DOOR SCREEN in the arch's foot
##                            (L4 .. the marquee's underside, d -46.1 .. -45.1, x +-36), seven doors
##                            6 x 12 (door_x()), the middle three open (lit lobby), four shut (dark
##                            leaves, a lit seam); the MARQUEE x +-33 rests on the portals and hangs
##                            from two pairs of tie rods into the outer reveal; ORPHEON 9 m + one dot
##                            line (DOTS); two 9 m DOOR LAMPS at x +-10, d -59.6; the BOX OFFICE window
##                            (west portal) and the LIFT's lit surround (east portal); railings
##                            (front.gd rail_runs()); a programme pillar and a bench fill the west
##                            terrace; the car bay is 13 x 8 (x 9.5 .. 22.5). THE PROMENADE
##                            (promenade.gd) to the hotel's deck edge d PROM_D1. Walk colliders: nav.gd.
##                            Figures: actors/entry_people.gd (front.gd FIGURES).
##   pass 5 ................. THE PUBLIC FACE: door LEAVES 4.4 m (LEAF_H; were 9.5) under a bronze
##                            transom, push rails at 1.05 m, a glass column with two bars up to the
##                            sunburst fan (FAN_FROM .. FAN_TOP); the porch takes only the near sources
##                            (part.gd srcs_porch: doors, lamps, box office, lift, a weak marquee edge):
##                            pools fan out of the three doors and die within ~10-12 m, the door screen
##                            stays slate; coffers lit only over the open doors; the arch glass over
##                            the marquee is ONE WARM DEPTH (glass_col(y, x): hot low on the axis, dark
##                            by L4 + 56 and toward the jambs, the bars warm-edged there); the FLY TOWER
##                            has broad piers between dark channels on every face (FLY_PIERS_SN / _EW)
##                            under a 14 m head band 2.2 m proud; APOLLO lowers the arm and holds a
##                            KITHARA upright at his left side, a cloak falls to the plinth; a stronger
##                            stone height ramp and wider, lighter corner strips; the bench stands
##                            against the south rail (off the west path); LORE: a DOORMAN at the middle
##                            door, a SOLD OUT / TUTTO ESAURITO easel at the box office (EASEL).
##   pass 5 fix round 1 ..... the marquee soffit: DARK coffers and one soft wash over each open door
##                            (front.gd soffit_wash); the posts beside the open doors warm at their
##                            edges (jamb_k); the runner takes the middle door's pool; the arch glass
##                            over the marquee dark by L4 + 46 (GLASS_GLOW_H); the fly slit 6 m wide and
##                            hotter, a hot PLINTH_GLOW under APOLLO; APOLLO with a real LYRE outline
##                            (part.gd _lyre, LYRE_*: bowed horns, yoke, a U) turned to face south-east,
##                            a tapered octagonal head, a cloak trapezoid to the plinth, darker bronze;
##                            each screen side face cut by one full-height CHANNEL (SIDE_CH, 5 m deep,
##                            dark back, the tall lit stair strip in it) between two broad piers, and
##                            east / west faces darker low (SIDE_LOW_DARK); the lift's gate (4.4 m
##                            leaves) at the slot's mouth; the doorman keyed from the door behind him.
##   signature features ..... 1 the GREAT ARCH: clear 72 m wide, L4 .. 384, round head, three nested
##                              4 m reveals (outer frame 96 m), filled with clean glass, only the
##                              LOWER THIRD lit (brightest at the bottom); the reveals take the light.
##                            2 the MARQUEE across the arch's foot: 64 m, ORPHEON in 10 m lit capitals,
##                              a dot-matrix line of tonight's work under it (pass 3).
##                            3 the FLY TOWER: 68 x 44 m, blind, corner piers and a head band, one
##                              lit slit 6 x 37 m on its south face right under the statue (axis:
##                              arch, marquee, drum, slit, statue); on its roof the winch house and
##                              two smoke hatches.
##                            4 APOLLO (pass 5: the arm lowered) holding a lyre at his left side (its
##                              plane facing south-east), a cloak to the plinth: 35 m on a 6 m plinth on the fly tower's
##                              front parapet, bronze-dark, rim-lit.
##   human-scale places ..... THE RICH DOOR, south, L4: seven glass doors 6 x 12 m in the arch's foot
##                              under the marquee (pass 3), inside the giant arch.
##                            THE CARRIAGE TERRACE, south, L4: 48 x 12 m, cantilevered into the main
##                              canyon on two giant QUADRANT CONSOLES (a quarter ellipse 13 out, 44
##                              down: the arch's curve, not stepped corbels); two 5 m ARMS run on
##                              along the front to the portals at x +-39. Open to the sky: the
##                              marquee stands only 2 m proud (d -60). The axis x +-7 is the WALK
##                              from THE PROMENADE's 14 m rail opening to the doors; the CAR BAY
##                              15 x 10 lies east of it (car_bay(), x 8 .. 23). Rails on the open
##                              edges, joined at the corners.
##                            THE TWO PORTALS at the arch's foot, x +-(33 .. 45), L4 .. L4 + 30
##                              (the marquee's top line): stone jambs and lintel round a dark slot.
##                              EAST = the LIFT's head (the cab arrives here); WEST = the BOX OFFICE
##                              niche (the brief's ticket kiosk, lit in pass 3).
##                            THE STAGE DOOR, south, L2: a small lit door in a 12 x 20 m recess on
##                              the axis, a ledge 18 x 8 m on corbels, and a 4 m WALK east along the
##                              podium front to the lift slot.
##                            THE PORTERS' LANDING, south, L1: 12 x 6 m at the foot of the lift slot.
##                            THE SCENERY DOCK, west, L1: a 24 x 36 m opening 8 m deep under the
##                              fly tower, a steel deck 24 x 8 m out into the side canyon.
##   what is lit ............ the arch's lower third and its reveals (the brightest thing on the
##                            street), the marquee name, the fly slit (a 1.5 m recess, its panel
##                            lights the stone round it), the statue's rim, later: the dot line,
##                            the door bays, the box office, terrace lamps, two drum slits, the stage
##                            door, the dock lamps, the lift cab and stops. NO office windows anywhere.
##   downstairs ............. L2 stage door + walk on the street face; L1 porters' landing at the
##                            lift's foot (front) and the scenery dock on the WEST face; below L1
##                            the trunk.
##   lift ................... FRONT (south) face, the east bay x LIFT_X +- 4 (35 .. 43), 6 m deep
##                            (back d -52), from L1 to the portal's lintel (L4 + 26). Stops L1
##                            (porters' landing), L2 (the stage-door walk), L4 (the terrace's east
##                            arm, 20 m from the car bay, 40 m from the doors). lift_spec() holds the
##                            shared lift module's SPEC (exchange format), lift_slot() its AABB.
##                            (Moved in the fix round of pass 1 from the east stage wing, where no
##                            stop had anywhere to stand: see NOTES.md.)
##   keep-outs .............. keepouts(): arch_clear, car_bay, walk_axis, terrace_arms,
##                            stage_door_clear, walk_l2, dock_clear, lift_clear, fly_slit_clear,
##                            each with the part that owns it.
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
##             | stage  |  FLY TOWER   | stage  |  wings x 34..58: wall to 332, then a steep
##        d 14 | wing W |  x +-34      | wing E |  (61 deg) stone slope to 376 at the tower
##             +--.     +--------------+     .--+
##             | talus  ( DRUM r 40, c -7 )  talus|  drum bulges to x +-40, wall to 440, lid -> 454
##       d -28 +--------------------------------+
##             |  SCREEN: rings of the GREAT ARCH|  L4 .. L6, front pylons x +-48..58 to 424
##       d -58 +=[BOX]===[ marquee ]====[LIFT]==+  portals x +-(33..45) at the arch's foot
##       d -63    [arm  [ terrace +-24 ]  arm]      arms to the portals, 5 m
##       d -70          [ walk | car bay ]
##
## PARTS AND SEAMS (pass 2: the massing is split; each part is a region listed in scene.gd
## REGIONS and extends the shared base opera/part.gd, which holds the helpers, the colours and the
## painted light sources several parts use):
##   foot   regions/foot.gd    ground_y() .. door_y() (L4): trunk, podium, stage door, scenery dock,
##                             the lift slot below L4, the four corner pylons below L4, the L1
##                             landing, the stage-door ledge and the L2 walk, the dock deck
##   house  regions/house.gd   door_y() .. drum_top_y() + lid: screen + arch rings + glass, the
##                             DRUM (lower: clipped behind the screen; upper: the full circle, rising
##                             28 m clear of the screen) with its cornice, lid and six slits, the
##                             drum-flank taluses, the front pylons above L4, the screen's two side
##                             faces (one window run each between two piers)
##   fly    regions/fly.gd     door_y() .. fly_top_y() + statue: fly tower with its corner piers and
##                             head band, the lit slit, stage-house wings and their window runs, the
##                             back corner pylons above L4, roof gear (winch house, two smoke
##                             hatches), APOLLO and his plinth
##   front  regions/front.gd   add-ons at L4: terrace + arms + consoles, marquee + letters, the two
##                             portals (lift head, box office); doors and lamps (pass 3)
##   promenade regions/promenade.gd (pass 3): the footbridge deck x +-7, d -70 .. PROM_D1, its arch
##                             rib (d -55 .. -154, springing L4 - 34) and cross walls, rails, lamps
##   nav    regions/nav.gd     (pass 3) walk colliders at L4 and rail / furniture blockers
## KEEP-OUTS added in pass 3: nothing on walk_axis but the dark runner; nothing in the car bay but
## its outline; the door screen's posts and the portals' faces carry nothing more; the promenade's
## corridor (x +-7, d -70 .. -138, L4 - 36 .. L4 + 8) is the bridge's alone.
## Seams: L4 (foot | house, fly, front). The drum meets the fly tower on the plane d = FLY_D0 (the
## upper drum's chord there is the tower's width), the screen's top from inside (its foot
## drum_upper_y() is inside the solid screen). Build time target: under 3 s.
## KEEP-OUTS added in pass 2: nothing new in the arch, the portals or the terrace; the screen's
## side faces carry only their one run (no more windows there); the drum's flanks only the slits.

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
const BUTTRESS_STEP_T := 0.42    ## the buttresses step back 2 m at this fraction ground .. L1 (buttress_step_y)
const PODIUM_CORE := 55.0        ## podium wall plane (bays); piers stand out to HALF
const PODIUM_INNER := 52.0       ## the podium's inner core (the back walls of its recesses)
const PIER_W := 6.0
const PIERS_SN := [-30.0, -12.0, 12.0, 30.0]   ## pier centres on the south and north faces (x)
const PIERS_EW := [-38.0, -12.0]               ## pier centres on the east / west faces (d), south part
const PIERS_E_BACK := [17.0, 33.0]             ## the east face's two back piers (d), over the buttresses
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
const GLASS_GLOW_H := 16.0       ## pass 5 fix round 1: over the marquee the glow is dark this far above its top (L4 + 46; was 26)
const MULLIONS := 6              ## the glass's stout bars: 6 mullions, 3 transoms (heights above L4)
const TRANSOMS := [60.0, 82.0, 104.0]
const BAR_W := 0.9
const RING_DARKEN := 0.14        ## each reveal's face is this much darker (toward DEEP) than the one before
const SCREEN_PITCH := 22.0       ## the screen's back falls 22 m (412 -> 390, over the arch's crown 388) ...
const SCREEN_PITCH_D := 12.0     ## ... over its last 12 m (d -40 .. -28): a 61 deg stone slope, not a lid
const SCREEN_PARAPET_H := 2.6    ## fix round: a proud parapet on the screen's front edge (x +-48, 1.5 m
const SCREEN_PARAPET_T := 1.5    ## thick, a coping on it) and behind it a low pitched slate roof rising
const SCREEN_ROOF_RISE := 5.5    ## to top + 5.5 at d -40 (the flat top read as a black band from the air)

## The drum (auditorium): a circle in plan, clipped by the screen and the fly tower.
const DRUM_C_D := -7.0
const DRUM_R := 40.0             ## meets the fly tower's +-34 exactly at d FLY_D0 and the screen at d -28
const DRUM_ABOVE_SCREEN := 28.0  ## pass 2: the drum's wall rises CLEAR of the screen: its top 28 m
                                 ## over L6 (440), so the curve shows over the screen from the front
                                 ## and between screen and fly tower from the corners and sides
const DRUM_LID_RISE := 14.0      ## the lid (slate) rises toward the fly tower: 454 at d FLY_D0 ...
const LID_SEGS := 10             ## ... cut into ten lean-to segments with broad standing seams (fix round
                                 ## after the public-face gate: the plain oval read as an empty deck)
const VENT_R := 16.0             ## the auditorium's vent house: a blunt half drum r 16 against the fly
const VENT_H := 8.0              ## tower's face, 8 m over the lid there, louvred; the fly slit rises from it
const DRUM_UPPER_BELOW := 20.0  ## the upper drum (the full circle, clipped only by the fly tower)
                                 ## starts this far under the screen's top (drum_upper_y()), inside the
                                 ## solid screen top; below it the lower drum stays clipped at SCREEN_D1
const DRUM_SLITS := [-21.0, 0.0, 21.0]   ## the box-corridor slits on each flank: angles (deg) from
                                 ## due east / west; the middle one of each side lit
const DRUM_SLIT_W := 3.0
const DRUM_SLIT_FROM_TOP := [-74.0, 6.0]   ## relative to the screen's top: 338 .. 418 (80 m); drum_slit_y()
const DRUM_SLIT_PIER := 1.6      ## the slit's two flanking piers: 1.6 m wide, 1.2 m proud
const DRUM_SLIT_PIER_OUT := 1.2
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
const SLIT_HALF := 3.0           ## the lit fly slit on the south face: 6 m wide (pass 5 fix round 1: 4 m; the
                                 ## far read wanted one compact hot point high on the axis) ...
const SLIT_TOP_BELOW := 18.0     ## (pass 5: 18, under the heavier head) ... from 4 m over the drum lid's back edge to 4 m under the head band
                                 ## (pass 2: 458 .. 508, the drum now rises in front of its old foot) ...
const SLIT_DEEP := 1.5           ## ... a real recess; its lit panel on the back plane lights the face round it
const STAGE_EAVE := 16.0         ## the wings' outer eave: L5 + 16 = 332 ...
const STAGE_RISE := 44.0         ## ... a steep stone slope (61 deg) rising to 376 at the fly tower
const ROOF_HOUSE := [20.0, 34.0, 54.0, 10.0]   ## grid winch house on the fly roof: half x, d0, d1, h
const HATCHES := [24.0, 32.0, 30.0, 55.0, 4.0, 7.0]   ## the two smoke hatches either side of it:
                                 ## x from, x to (mirrored), d0, d1, eave h, ridge h (pitched, DEEP)
const FLY_PIER_W := 5.0          ## pass 2: the fly tower's corner piers, 5 m wide, proud ...
const FLY_PIER_OUT := 1.2
const FLY_HEAD_H := 14.0         ## ... under a HEAVY BLUNT HEAD band (pass 5: 14 m, proud 2.2 m; was 8 / 1)
const FLY_HEAD_OUT := 2.2
## Pass 5, THE FLY TOWER IS NOT A PLAIN BOX: each face one composition of broad piers (proud 1.4 m)
## between deep dark channels (3 m), under the heavy head. Spans along the face (x on S / N, d on E / W).
const FLY_FACE_OUT := 1.4
const FLY_PIERS_SN := [[4.0, 14.5], [17.5, 26.0]]          ## mirrored in x; the channel x +-4 (N) / the slit (S)
const FLY_PIERS_EW := [[22.0, 33.5], [36.5, 50.0]]         ## d, both sides

## The statue (fly).
const PLINTH_H := 6.0
const PLINTH_HALF := 10.0        ## pass 2: a plinth 20 m wide (the gate: the figure was spindly)
const STATUE_H := 35.0           ## pass 5: to the head's top (the arm is lowered: no raised hand any more)
const APOLLO_LYRE := [16.5, -1.5, 3.5, PI * 0.25]   ## pass 5 fix round 1: the LYRE at his left side: centre
                                 ## x, d offset from STATUE_D, foot y over the plinth, the angle of its
                                 ## plane's long axis from east toward north (45 deg: the plane faces
                                 ## SOUTH-EAST, toward the city's views; its U clears the body there and
                                 ## from the south). Outline: part.gd LYRE_* (about 15 x 19.6 m).
const PLINTH_GLOW := [5.0, 2.4, 3.8]   ## pass 5 fix round 1, the far focal: a hot panel in the plinth's face
                                 ## over the parapet: half width, y0, y1 over the fly tower's top
const STATUE_D := 21.0           ## the figure's centre line (front parapet zone d 14 .. 26)

## The screen's two side faces (x +-HALF, d -48 .. -28, behind the front pylons): one tall window
## run each (the foyer stair), between two flanking piers; one stretch of it lit.
const SIDE_RUN_D := -36.6          ## fix round 1: in the channel's north half (from the south-west the channel's near wall hides its south half)
const SIDE_RUN_W := 2.4
const SIDE_PIERS := [[-47.5, -41.5], [-34.5, -28.5]]   ## the flanking piers (d), 1.2 m proud (fix round 1:
                                 ## broad, full height L4 .. the screen top, edge strips on their corners)
const SIDE_RUN_Y := [30.0, 140.0]        ## above L4
## Pass 5 fix round 1, THE SIDE FACE'S ONE BIG FORM (judges: one calm plane, nothing composed): a
## full-height CHANNEL cut 5 m into the screen's side face, d -41.5 .. -34.5, from a 10 m sill over
## L4 up to the screen's back roof (390), its back DEEP-dark (the stair run in it), its walls dark.
const SIDE_CH := [-41.5, -34.5]
const SIDE_CH_DEEP := 5.0
const SIDE_CH_SILL := 10.0
const SIDE_LOW_DARK := 0.5       ## east / west faces lean this far toward DEEP at L4 and below, none at L6
const SIDE_LIT := {1: [50.0, 104.0], -1: [36.0, 98.0]}  ## the lit stretch above L4, east (1) / west (-1) (fix round 1: taller, the channel's one tall strip)
## The stage-house wings' side walls (x +-HALF, d 14 .. 58): two tall runs each, one stretch lit.
const WING_RUNS := [24.0, 44.0]
const WING_RUN_Y := [20.0, 80.0]         ## above L4 (the wall's eave is L5 + 16 = 332, L4 + 88)
const WING_LIT := {1: [44.0, 0, 30.0, 52.0], -1: [24.0, 0, 22.0, 46.0]}  ## side: [run d, unused, y0, y1 above L4]

## The rich door, terrace and marquee (front), measured from door_y() (L4).
const TERRACE_HALF := 24.0
const TERRACE_OUT := 12.0        ## d -70 .. -58
const TERRACE_SLAB := 3.0
const ARM_OUT := 5.0             ## the terrace's two arms: d -63 .. -58, from the terrace to the portals
const CAR_BAY_X := 9.5           ## the car bay: x 9.5 .. 22.5, d -69 .. -61 (13 x 8), east of the walk ...
const CAR_BAY := Vector2(13.0, 8.0)   ## (pass 3: was 15 x 10; the door lamps stand at its inner corner)
const PROMENADE_HALF := 7.0      ## ... the axis x +-7 is the walk from THE PROMENADE's opening to the doors
const RAIL_H := 1.2
## THE PROMENADE (pass 3, regions/promenade.gd): the footbridge at L4 on the axis from the terrace's
## outer edge (d -70, world d 35) to the hotel's landing deck edge (hotel/NOTES.md: world d -33 =
## local d -138 here), 14 m wide, a thin deck on ONE flat arch springing from the two faces.
const PROM_D1 := -138.0          ## the hotel's deck edge (world d -33)
const PROM_SLAB := 2.2           ## the deck: a thin band
const PROM_HOTEL_FACE := -152.0  ## the hotel's front face plane (world d -47): the arch's far springing
const PROM_SPRING_BELOW := 34.0  ## the arch springs this far under L4 at both faces ...
const PROM_RIB_HALF := 5.0       ## ... a rib 10 m wide ...
const PROM_RIB_T := 2.6          ## ... 2.6 m deep (radial)
const PROM_LAMPS := [-92.0, -116.0]   ## lamp standards on both rails (d)
## THE RICH DOOR (pass 3, regions/front.gd): a dark bronze DOOR SCREEN in the arch's foot, in front of
## the glass, from L4 to the marquee's underside: seven doors 6 x 12 between 2.25 m posts; the middle
## three stand OPEN (the lit lobby), the outer four shut (dark leaves, a lit seam).
const SCREEN_T := 1.1            ## the door screen's depth (d GLASS_D - 1.1 .. GLASS_D)
const DOOR_POST := 2.25
const DOORS_OPEN := [-1, 0, 1]   ## door indices (-3 .. 3) that stand open
const PORCH_LIFT := 0.04         ## the porch floor lies this far over L4 (the podium's tops lie AT L4: z-fighting)
const LEAF_H := 4.4              ## pass 5: every door LEAF is 4.4 m (a figure is 1.8 m; the casino's leaves
const LEAF_TRANSOM := 0.5        ## are 4.6 / 3.0 / 2.8): a bronze transom bar 0.5 m over the leaves, a push
const PUSH_Y := 1.05             ## rail at 1.05 m; above the transom a glass column (two slim bars) up to ...
const FAN_FROM := 9.5            ## ... a second transom at L4 + 9.5 ...
const FAN_TOP := 15.2            ## ... and over it a lit SUNBURST FAN up to L4 + 15.2 (into the head band)
const FAN_RAYS := 9              ## the fan's dark rays
const COFFER := 1.7              ## the marquee soffit's lit coffers: squares 1.7 m on its 3 m grid
const DOOR_LAMP_X := 10.0        ## the pair of door lamps either side of the walk, on the terrace's
const DOOR_LAMP_D := -59.6       ## inner edge right under the marquee's front edge ...
const DOOR_LAMP_H := 9.0         ## ... 9 m to the top of the lamp head
const DOTS := "TONIGHT  LA NOTTE NERA"   ## the marquee's one dot-matrix line under the name
const DOT_PITCH := 0.42
const PILLAR := [-19.5, -66.0, 1.6, 7.0]   ## the programme pillar on the west terrace: x, d, r, h
const BENCH := [-15.5, -11.0, -69.5, -68.3]  ## the stone bench against the terrace's south rail (pass 5: it
                                 ## closed the west end, the path terrace -> west arm): x0, x1, d0, d1
const EASEL := [-34.0, -59.4]    ## pass 5, lore: the box office's SOLD OUT easel on the west arm (x, d)
const BRACKET_X := 18.0          ## centres of the two quadrant consoles under the terrace
const BRACKET_W := 6.0
const CONSOLE_OUT := 13.0        ## the consoles: a quarter ellipse 13 m out from the podium bay ...
const CONSOLE_H := 44.0          ## ... and 44 m down
const MARQUEE_HALF := 33.0       ## pass 3: its ends rest on the two portals' inner jambs (x +-33)
const MARQUEE_OUT := 2.0         ## d -60 .. the glass: the terrace in front stays open to the sky
const MARQUEE_Y0 := 16.0
const MARQUEE_Y1 := 30.0
const LETTER_H := 9.0            ## pass 3: 9 m (was 10) to make room for the dot line under it
const LETTER_Y := 4.4            ## the letters' foot above the marquee's underside (dots below)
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

## The lift (FRONT, east bay between the pier at x 30 and the front pylon at x 48) and its twin.
const LIFT_X := 39.0             ## the slot's centre (x); the twin, the BOX OFFICE niche, at -LIFT_X
const LIFT_HW := 4.0             ## 8 m wide (x 35 .. 43)
const LIFT_DEPTH := 6.0          ## back wall at d -52 (= -PODIUM_INNER)
const PORTAL_JAMB := 2.0         ## above L4 the slot is framed by a stone portal: jambs 2 m ...
const PORTAL_H := 30.0           ## ... to L4 + 30 (the marquee's top line), lintel 4 m
const PORTAL_BACK := 2.0         ## ... and a back wall 2 m thick (d -52 .. -50)
const LANDING_HW := 6.0          ## the L1 landing: 12 x 6 m on the trunk's head band at the slot
const LANDING_OUT := 6.0
const WALK_OUT := 4.0            ## the L2 walk: from the stage-door ledge east to the slot, 4 m out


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


## The drum's wall top (its lid's low edge, at the front of the circle).
static func drum_top_y() -> float:
	return screen_top_y() + DRUM_ABOVE_SCREEN


## The upper drum's foot (inside the solid screen top).
static func drum_upper_y() -> float:
	return screen_top_y() - DRUM_UPPER_BELOW


## The drum slits' foot and head (y).
static func drum_slit_y() -> Vector2:
	return Vector2(screen_top_y() + float(DRUM_SLIT_FROM_TOP[0]), screen_top_y() + float(DRUM_SLIT_FROM_TOP[1]))


## The drum's lid at depth d: rising from the circle's front (d DRUM_C_D - DRUM_R) to the fly tower.
static func drum_lid_y(d: float) -> float:
	var d0 := DRUM_C_D - DRUM_R
	var t := clampf((d - d0) / (FLY_D0 - d0), 0.0, 1.0)
	return drum_top_y() + DRUM_LID_RISE * t


## The lit fly slit on the fly tower's south face: from just over the drum lid to under the top.
static func slit_y0() -> float:
	return drum_lid_y(FLY_D0) + VENT_H + 3.0


static func slit_y1() -> float:
	return fly_top_y() - SLIT_TOP_BELOW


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


static func buttress_step_y() -> float:
	return lerpf(ground_y(), layer_y(0), BUTTRESS_STEP_T)


static func portal_top_y() -> float:
	return door_y() + PORTAL_H


## The lift's stops (y of each floor it serves): L1 landing, L2 walk, L4 terrace arm.
static func lift_stops() -> Array:
	return [layer_y(DOCK_LAYER), layer_y(STAGE_DOOR_LAYER), layer_y(DOOR_LAYER)]


## The lift slot in plan: x LIFT_X +- LIFT_HW, d -HALF .. -HALF + LIFT_DEPTH; open from L1 to
## portal_top_y() - 4 (the lintel).
static func lift_slot() -> AABB:
	return AABB(Vector3(LIFT_X - LIFT_HW, dock_y(), -HALF), Vector3(2.0 * LIFT_HW, portal_top_y() - 4.0 - dock_y(), LIFT_DEPTH))


## The SPEC for the shared lift module (format of exchange/plan.gd lift_spec(); node-local x, y,
## z = -d). The slot opens SOUTH onto the main canyon; every stop's stand point is 3 m in front of
## the face on the walk surface of that level (L1 landing, L2 walk, L4 terrace arm).
static func lift_spec() -> Dictionary:
	var face_z := HALF
	var names := ["PORTERS' LANDING", "STAGE DOOR WALK", "CARRIAGE TERRACE"]
	var ys := lift_stops()
	var stops: Array = []
	for k in ys.size():
		var y: float = ys[k]
		stops.append({"y": y, "name": names[k], "stand": Vector3(LIFT_X, y, face_z + 3.0),
			"look": Vector3(0, 0, 1), "zone": 2.0})
	return {
		"id": "orpheon",
		"at": Vector3(LIFT_X, 0.0, face_z),
		"normal": Vector3(0, 0, 1),
		"slot": Vector2(LIFT_HW * 2.0, LIFT_DEPTH),
		"bottom": dock_y(),
		"top": portal_top_y() - 4.0,
		"face_top": portal_top_y(),
		"cab": Vector3(6.0, 4.0, 3.2),
		"speed": 6.0, "ramp": 2.0, "home": 2,
		"stops": stops,
		"camera": {"out": 26.0, "side": -10.0, "rise": 3.0, "lag": 0.25},
	}


## The car bay on the terrace: (x_min, d_min, x_size, d_size), east of the axis walk, open to the sky.
static func car_bay() -> Rect2:
	return Rect2(CAR_BAY_X, SCREEN_D0 - TERRACE_OUT + 1.0, CAR_BAY.x, CAR_BAY.y)


## The centre (x) of door k (-3 .. 3) in the door screen.
static func door_x(k: int) -> float:
	return float(k) * (DOOR_W + DOOR_POST)


## The door screen's half width: the glass's (its ends close the arch's foot to ring 3's jambs).
static func door_screen_half() -> float:
	return ARCH_HALF


## The terrace arms run from the terrace to the arch's outer jamb (x +-48), where they meet the
## front pylons (x 48 .. 58, from d -59.5): the rail's end is joined to the pylon.
static func arm_x1() -> float:
	return ring_half(0)


## THE PROMENADE's arch: its springing points (d, y) at the opera's and the hotel's face and the
## crown under the deck at the middle; returns the rib's lower edge y at depth d (a circular arc).
static func prom_arch_y(d: float) -> float:
	var d0 := -HALF
	var d1 := PROM_HOTEL_FACE
	var ys := door_y() - PROM_SPRING_BELOW
	var yc := door_y() - PROM_SLAB - PROM_RIB_T
	var half := (d0 - d1) * 0.5
	var rise := yc - ys
	var r := (half * half + rise * rise) / (2.0 * rise)
	var dm := (d0 + d1) * 0.5
	var t := d - dm
	return yc - r + sqrt(maxf(r * r - t * t, 0.0))


## KEEP-OUTS: local AABBs (x, y, d). Only the part named may put anything inside one, and only
## what the place itself needs. Later passes: no slits, relief, bands, furniture or figures here.
static func keepouts() -> Dictionary:
	var y4 := door_y()
	var y2 := stage_door_y()
	var y1 := dock_y()
	var h := HALF
	var out := {
		# house.gd: the arch's rings and its glass, the whole opening to the crown
		"arch_clear": AABB(Vector3(-ring_half(0), y4, SCREEN_D0), Vector3(2.0 * ring_half(0), arch_crown_y() + REVEAL * REVEALS - y4, SCREEN_D1 - SCREEN_D0)),
		# front.gd: the car bay, open to the sky (nothing over it below the marquee's top + 20)
		"car_bay": AABB(Vector3(CAR_BAY_X, y4, -h - TERRACE_OUT + 1.0), Vector3(CAR_BAY.x, 50.0, CAR_BAY.y)),
		# front.gd: the walk on the axis from THE PROMENADE's opening to the doors (no furniture)
		"walk_axis": AABB(Vector3(-PROMENADE_HALF, y4, -h - TERRACE_OUT), Vector3(2.0 * PROMENADE_HALF, 6.0, TERRACE_OUT + h + GLASS_D)),
		# front.gd: the terrace arms, kept free as walks to the portals
		"terrace_arms": AABB(Vector3(-LIFT_X - LIFT_HW - PORTAL_JAMB, y4, -h - ARM_OUT), Vector3(2.0 * (LIFT_X + LIFT_HW + PORTAL_JAMB), 4.0, ARM_OUT)),
		# foot.gd: the stage door recess and its ledge
		"stage_door_clear": AABB(Vector3(-LEDGE_HALF, y2 - 4.0, -h - LEDGE_OUT), Vector3(2.0 * LEDGE_HALF, STAGE_DOOR_H + 8.0, LEDGE_OUT + h - PODIUM_INNER)),
		# foot.gd: the L2 walk from the ledge to the lift
		"walk_l2": AABB(Vector3(LEDGE_HALF, y2, -h - WALK_OUT), Vector3(LIFT_X + LIFT_HW + PORTAL_JAMB - LEDGE_HALF, 4.0, WALK_OUT)),
		# foot.gd: the scenery dock, its opening and deck (west face)
		"dock_clear": AABB(Vector3(-h - DOCK_OUT, y1 - 3.0, DOCK_D0), Vector3(DOCK_OUT + h - PODIUM_INNER, DOCK_H + 3.0, DOCK_D1 - DOCK_D0)),
		# foot.gd (below L4) / front.gd (the portal): the lift slot and 2 m round it, and the L1 landing
		"lift_clear": AABB(Vector3(LIFT_X - LIFT_HW - 2.0, y1 - 2.0, -h - LANDING_OUT), Vector3(2.0 * LIFT_HW + 4.0, portal_top_y() - y1 + 2.0, LANDING_OUT + LIFT_DEPTH)),
		# fly.gd: the fly slit's column and the statue's plinth zone
		"fly_slit_clear": AABB(Vector3(-SLIT_HALF - 6.0, slit_y0(), -FLY_D0 - 1.0), Vector3(2.0 * SLIT_HALF + 12.0, statue_top_y() + 12.0 - slit_y0(), 14.0)),
	}
	return out


## The stone's lean toward the haze teal with height (as press/regions/body.gd), a soft ramp
## [y, amount]: dark in the trunk, a mid teal at the screen, lightest at the fly tower's top.
static func teal_ramp() -> Array:
	# pass 5 (stone and side faces, beside the casino): a stronger height gradient, darker low and
	# fog-lighter high (was 0 / 0.1 / 0.22 / 0.5)
	return [[ground_y(), 0.0], [layer_y(0), 0.06], [door_y(), 0.16], [screen_top_y(), 0.36], [fly_top_y(), 0.56]]


## The unlit stone at point p with outward normal n for a base colour (WALL / WALL_X / PIER):
## the teal ramp, plus a small lift on faces turned to the sky side (Light.SKY). Faces looking up
## or down are DEEP (no visible top faces).
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	var c := base.lerp(TEAL, Light._ramp(teal_ramp(), p.y))
	# pass 5 fix round 1: the side faces (east / west) visibly darker low, fog-lighter high
	if absf(n.x) > 0.5:
		c = c.lerp(DEEP, SIDE_LOW_DARK * (1.0 - smoothstep(door_y(), screen_top_y(), p.y)))
	return Light.stone(c, n, p.y, [], 1.0)


## WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## The arch glass at height y: brightest at the foot, the lower third lit, dark glass above.
static func glass_col(y: float, x := 0.0) -> Color:
	var t := y - door_y()
	# pass 5: over the marquee (L4 + 30) ONE WARM DEPTH: hot right over the marquee on the axis,
	# dying out by L4 + 54 and toward the jambs (the old band read as a row of tall lit panes)
	# pass 5 fix round 1 (judges: over the marquee it read as two tiers of lit panes, mid_front 3.2 %
	# over the casino's 2.7): the glow ends GLASS_GLOW_H over the marquee's top (L4 + 46): hot only
	# in the first 4 m, the first transom (L4 + 60) and all above it dark on dark
	if t >= MARQUEE_Y1 and t <= GLASS_LIT_H:
		var w := 1.0 - 0.6 * smoothstep(6.0, 30.0, absf(x))
		var u := t - MARQUEE_Y1
		var c: Color
		if u <= 4.0:
			c = LIT_HOT.lerp(LIT, u / 4.0)
		elif u <= 10.0:
			c = LIT.lerp(LIT_LOW, (u - 4.0) / 6.0)
		else:
			c = LIT_LOW.lerp(GLASS_DARK, smoothstep(0.0, 1.0, clampf((u - 10.0) / (GLASS_GLOW_H - 10.0), 0.0, 1.0)))
		return GLASS_DARK.lerp(c, w)
	# pass 2: the warm part fades sooner (lit share at mid_front was 6.2 %, the casino's 2.7 %)
	if t <= 10.0:
		return LIT_HOT.lerp(LIT, clampf(t / 10.0, 0.0, 1.0))
	if t <= 40.0:
		return LIT.lerp(LIT_LOW, smoothstep(0.0, 1.0, (t - 10.0) / 30.0) * 0.6 + (t - 10.0) / 30.0 * 0.4)
	if t <= GLASS_LIT_H:
		return LIT_LOW.lerp(GLASS_DARK, (t - 40.0) / (GLASS_LIT_H - 40.0))
	return GLASS_DARK.lerp(Color("#1d2a31"), clampf((t - GLASS_LIT_H) / 90.0, 0.0, 1.0))
