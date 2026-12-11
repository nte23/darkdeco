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
##   silhouette ............. A CUT JEWEL BOX ON A STEM, WITH ONE LANTERN. The lowest hero of the row.
##                            THE BOX is the widest mass: +-HALF_BOX (116 m square, chamfers
##                            CHAMF_BOX 18, a cut stone) from box_y0() (L2 + BOX_ABOVE_L2 = 106) to
##                            L5 (316), 210 m of closed stone, flush on three sides; on the front its
##                            upper part (L4..L5) is set back TERRACE_D for the terrace, a loggia cut
##                            into the box. Under it a heavy SILL band (SILL_H, SILL_OUT proud) and
##                            a 13 m overhang casting one clear shadow line. Below: THE STEM, a
##                            narrower chamfered shaft +-HALF_STEM (90 m) from the ground to the
##                            box, carried by giant piers to +-HALF_STEM + STEM_PIER_OUT (50) and
##                            four chamfer buttresses, into the haze. On top: a cornice band at L5,
##                            low lead roofs (ROOF_RISE 12) pitched up from the eaves to ONE broad
##                            low octagonal GLASS PAVILION (42 m across, 22 m of tall glass since
##                            pass 5) under a lid overhanging 4 m (lid_y1() = 358), pitched up to a
##                            low dark ventilator drum (top 367.3).
##                            Different from: the casino (organ-pipe bundle, fan crown), THE
##                            COURIER (stepped slab, clock drum, mast), MERIDIAN (hip and light
##                            columns), VALMONT (pavilion + statue at 790), the backdrop BEACON
##                            TOWER (slim octagon + drum: here a broad SQUARE box wider than its
##                            stem, a low broad pavilion), and the other five of the row: the only
##                            box wider than its shaft, the only chamfered plan, the only low hero.
##   signature features ..... 1. THE PAVILION: octagonal glass drum (LANTERN_HALF), tall glazing
##                               (two lights per face, thin bars), eight stone corner piers, a flat
##                               lid with a thick edge; lit evenly warm gold.
##                            2. FOUR CHAMFER SLITS ("four gems at the corners"): one tall lit slit
##                               per body chamfer face (SLIT_*), in a 14 m DEEP-toned outer reveal.
##                            3. NO LARGE NAME (the street's letters rule): ESTREL & CIE small
##                               (letters at most 2.5 m) on the door frame only (pass 3). The SIGN_*
##                               band of pass 1 is gone; SIGN_* constants are unused.
##                            4. THE SALON WINDOW: over the door, inside the door's stepped frame
##                               (SALON_*): DARK glass with its light low and deep inside (only the
##                               lowest 7 m glow), two thin bars (pass 3).
##   PASS 5 (the public face) .. door leaves 4.2 m (rail 1.0..1.22 m) in a 6 x 4.6 m doorway under
##                            the stepped grille: ONE warm depth (GRILLE_STEPS, brighter low) behind
##                            GRILLE_BARS dark bronze bars proud of a darker field; THE JEWELLER'S
##                            CASE: two door vitrines (CASE_*) on the old lamp spots, one object lit
##                            low and deep in each; THE SALE EASEL (EASEL: TONIGHT / LOT 14 /
##                            MIDNIGHT, letters <= 0.39 m); a low kerb across the car opening
##                            (KERB_H); the figures' floor shadows (FIG_SHADOW) and world-space keys;
##                            the lantern's glass LANTERN_H 22 m; the lid pitched to a louvred
##                            VENTILATOR DRUM (VENT_*; top lid_y1() + LID_TOP_H + LID_PITCH +
##                            VENT_H + VENT_CAP_H = 367.3); two giant piers on the east face.
##   human-scale places ..... * THE RICH DOOR, L4 (entry_y()), local south (world west), on the set-
##                              back front face (d BODY_D0): a tall narrow portal DOOR_W x DOOR_H
##                              with bronze doors at the back of a FRAME_W x FRAME_H stepped frame
##                              (three 2 m reveals) that also holds the salon window; ESTREL & CIE small on it;
##                              a bronze canopy and two lamp standards (pass 3).
##                            PASS 3 BUILT (regions/door.gd): the doorway DOOR_W x DOOR_H lit by
##                              the lobby, two dark bronze leaves standing open (65 deg), a bronze
##                              sill; over it the NAME PLATE (ESTREL NAME_H 2.2 m, "& CIE" NAME_H2
##                              1.0 m: the building's only letters); the bronze CANOPY (CANOPY_*,
##                              lit soffit, lit line under the fascia) carried by two tie rods to
##                              anchor plates at L4 + ROD_TOP beside the salon; two bars in the
##                              salon (SALON_BAR_*); two lamp standards (LAMP_*); figures (FIGURES,
##                              actors/door_people.gd).
##                            * THE WEST TERRACE, L4: the box's top in front of the set-back face,
##                              d -HALF_BOX .. BODY_D0, x +-(HALF_BOX - CHAMF_BOX) plus the two
##                              chamfer bands; terrace_rect(). Two VITRINES (12 x 12 x 16 lit glass
##                              cases, stone sides, stone lid) stand against the body's front at
##                              x +-VITRINE_X0..X1, 4 m back from the canyon edge. Parapet / rail on
##                              every open edge (the front edge, both box chamfer edges, both short
##                              side edges x = +-HALF_BOX), an opening on the axis for the car.
##                              THE LANDING: landing_rect(), 16 x 10 on the axis before the door.
##                              BRIDGE SOCKET: bridge_socket_rect(), 4 m of the local-east short edge
##                              (x = +HALF_BOX), toward the flight deck: a rail now, a bridge later.
##                            * THE JEWELLER'S SHOP, L2 (shop_y()), local south, on the STEM's front
##                              under the box's overhang: a lit shopfront in a recess, on a railed
##                              ledge (LEDGE_*), the box's sill above it as its roof.
##                            * THE ARMOURED DOCK, L1 (dock_y()), local west (world north), on the
##                              stem: a deep sally-port mouth (MOUTH_*) glowing at the back under a
##                              heavy hood, a round strongroom door (flat dark steel disc in a square
##                              stone frame) in its back wall, a deck (DECK_*), guard lamps, an
##                              armoured van, two guards.
##   what is lit ............ the pavilion, the four slits, the salon window, the door and canopy,
##                            the two vitrines' canyon faces only (dark glass, a low glow),
##                            terrace lamps, the shop, the dock's mouth and guard lamps, the lift
##                            cab. ONLY three window runs in all (the cutters' workshop on local
##                            north, one lit). Very dark otherwise.
##   downstairs ............. L2 the jeweller's shop (public), L1 the armoured dock (strongrooms),
##                            below L1 the stem, blind, on its giant piers and chamfer buttresses.
##   the lift ............... ONE slot LIFT_W x LIFT_DEEP on local EAST (world south), on the axis
##                            (d 0), at x = HALF_BOX. Below the box it is cut into THE LIFT SPINE
##                            (lift_spine_rect(): a pier x HALF_STEM..HALF_BOX, d +-LIFT_SPINE_HW,
##                            ground to box_y0(), in a lighter "frame" stone), from L1; through the
##                            box it is a notch in the box's east face flanked by two lighter
##                            cheek piers (LIFT_CHEEK_*), up to lift_slot_y1() (under the cornice).
##                            NOTHING of the lift stands above the eaves. Stops LIFT_STOPS: L1
##                            (strongrooms), L2 (shop back), L4 (the sale rooms' back hall: an
##                            INTERIOR stop; the route to the terrace runs through the building to
##                            the front door), L5 (top stop, interior, under the roof; a stair and
##                            hatch lead up to THE ROOF WALK, roof_walk_rect(): the plinth's ring on
##                            the pavilion's local-east side, 6 x 10 at roof_walk_y()).
##                            lift_stop_rect(layer) = the landing floor in front of the cab door.
##   parts and seams ........ (pass 2: regions/*.gd extend auction/kit.gd: shared light sources,
##                            stone colours, helpers; scene.gd REGIONS lists them)
##                            stem    ground_y() .. box_y0()     stem, piers, buttresses, spine,
##                                                               shop recess, dock mouth (as massed)
##                            box     box_y0() .. entry_y()      profiled sill (2 steps), box to
##                                                               L4, chamfer channels, piers, lift
##                                                               cheeks, lower halves of the north
##                                                               and west fields, lower cutters' runs
##                            body    entry_y() .. top_y()       the box above L4 (front set back),
##                                                               door frame (kept clear), salon,
##                                                               slits, pylons, upper fields and
##                                                               runs, cheeks, slot head, profiled
##                                                               cornice (2 steps)
##                            roof    top_y() .. lid top         lead roofs, 8 hip ribs, standing
##                                                               seams, plinth, pavilion (proud
##                                                               corner piers, barred glass), lid +
##                                                               a smaller flat step, halo
##                            front   add-ons                    parapets, vitrines (dark glass, low
##                                                               glow), shop ledge, dock deck + hood
##                            door    L4 add-ons (pass 3)        leaves, name plate, canopy + rods,
##                                                               salon bars, lamps, paving (lit),
##                                                               newels, planters, lift L4 surround
##                            nav     colliders (pass 3)         terrace + threshold floors; parapet,
##                                                               body, jamb, leaf, pylon, vitrine,
##                                                               planter, lamp blockers
##                            Seams: box_y0(), L4 (entry_y()), L5 (top_y()). Fields that cross L4
##                            (north, west) are cut there (kit.gd clip_hole: no floor / head at the
##                            seam). Each part closes its own top and bottom.
##   faces (one composition each, calm stone between):
##                            front (local S, world W)  the door frame between two pylons running
##                                                      L4 into the cornice; two piers below L4
##                            chamfers                  the four lit slits; dark channels below L4
##                            local N (world E)         THE CUTTERS' PANEL: recessed field PANEL_HW
##                                                      between the piers, panel_y0()..panel_y1(),
##                                                      three tall dark window runs (RUN_T), broken
##                                                      round L4; two lit stretches (run_lit())
##                            local W (world N)         THE VAULT FACE: the same field blind, a
##                                                      deeper field (VAULT_IN_*) nested in it
##                            local E (world S)         the lift's lighter cheeks and the slot
##   keep-outs .............. entry_clear() (door composition, built in pass 3); landing_rect()
##                            (x +-8, d -58..-48: clear; the newels stand outside it, the
##                            figures stand on it until a car is placed: pass 5 decides); the
##                            footbridge door the rail plan reserves (front face, local x -20..-24,
##                            L4 + 19.5..23, only if the high line goes north) stays plain stone;
##                            roof_walk_rect(); the slot; bridge_socket_rect().
## ===========================================================================================
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The building's axis is
## x = 0, d = 0 (the body above L4 and the pavilion sit BODY_DC north of it: the terrace takes the front).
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
const LIMIT := 60.0            ## no solid but a named add-on beyond +-LIMIT (the street contract)
const PROUD := 1.5             ## piers / bands may stand this far proud of the box (58 + 1.5 < 60)

## Shared face colours (no fog in the design scene: the colours on screen). As tower/ and press/.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
## (pass-5 gate fix, point 9) plane value steps: the FRONT (local south, world west) one step lighter
## than the side faces, the CHAMFER faces one clear step darker than both (as the casino's planes)
const WALL_FRONT := Color("#2e424b")  ## the front plane (local south)
const WALL_CHAMF := Color("#151f24")  ## the eight chamfer planes (stem, box, body)
const PIER_FRONT := Color("#354a54")  ## piers keep their step above the wall on each plane: front ...
const PIER_CHAMF := Color("#202e35")  ## ... and chamfer (the other planes: PIER)
const PIER := Color("#283840")        ## pier and rib fronts
const FRAME := Color("#30444c")       ## the lift's lighter stone frame (spine, cheeks)
const DEEP := Color("#10181d")        ## recesses, undersides, roofs, every face looking up / down
const BRONZE := Color("#1d1d1a")      ## (pass 3) dark bronze: door leaves, canopy, rods, lamp posts
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the pavilion's heart, the sign, the slits' cores
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const TEAL := Color("#3c5764")        ## the city's haze teal: the stone's light end

## Layers (indices into OpenPlan.layer_y).
const DOCK_LAYER := 0          ## L1: the armoured dock floor (local west) and the lift's bottom
const SHOP_LAYER := 1          ## L2: the jeweller's shop (local south)
const ENTRY_LAYER := 3         ## L4: THE RICH DOOR, the terrace, the landing; seam box | body
const TOP_LAYER := 4           ## L5: the eaves; seam box | roof
const LIFT_STOPS := [0, 1, 3, 4]

## ---- tiers (m) --------------------------------------------------------------------------
## THE STEM: ground .. box_y0(), square +-HALF_STEM with CHAMF_STEM chamfers
const HALF_STEM := 45.0
const CHAMF_STEM := 14.0
## THE BOX: box_y0() .. L5, square +-HALF_BOX with CHAMF_BOX chamfers; above L4 its front is set
## back to BODY_D0 (the terrace), the other three faces run flush to the eaves.
const HALF_BOX := 58.0
const HALF_A := 58.0           ## (alias used by fly_cam.gd for the home pose)
const CHAMF_BOX := 18.0
const BOX_ABOVE_L2 := 26.0     ## the box's underside: L2 + 26 (the shop sits under its overhang)
const SILL_H := 5.0            ## the sill band at the box's foot ...
const SILL_OUT := 1.5          ## ... this far proud (to 59.5)
const CORNICE_H := 3.0         ## the cornice band under the eaves ...
const CORNICE_OUT := 1.2       ## ... this far proud
## the body = the box above L4: x +-HALF_BOX, d BODY_D0 .. HALF_BOX, chamfers CHAMF_BOX
const BODY_HX := HALF_BOX
const BODY_D0 := -42.0
const BODY_D1 := HALF_BOX
const BODY_DC := 8.0           ## the body's (and the pavilion's) centre in d
const CHAMF_BODY := CHAMF_BOX
const TERRACE_D := 16.0
## the roof: lead planes from the eaves (L5) up to the pavilion's plinth
const ROOF_RISE := 12.0
## THE PAVILION (an octagon: regular, so chamfer = half x OCT)
const OCT := 0.5858            ## 2 - sqrt(2): the chamfer of a regular octagon per unit half width
const PLINTH_HALF := 27.0      ## the plinth's ring (PLINTH_HALF - LANTERN_HALF = 6 m) is the roof walk
const PLINTH_BELOW := 2.0      ## the plinth starts this far below the roof's top (buried)
const PLINTH_H := 3.0          ## ... and stands this far above it
const LANTERN_HALF := 21.0     ## across flats 42 m: low and broad, a skylight pavilion
const LANTERN_H := 22.0        ## the glass drum (pass 5: 15 -> 22, taller glass so it reads at 400-600 m)
const LANTERN_PIER := 2.4      ## the stone corner piers (glass between them)
const LANTERN_SILL := 0.8      ## stone above and below the glass
const LID_HALF := 25.0         ## overhangs the glass by 4 m
const LID_H := 5.0             ## a thick edge

## ---- the giant pier rhythm -----------------------------------------------------------------
## stem (ground .. box_y0()): two giant piers on each main face at t = +-PIER_T (on local east at
## +-STEM_PIER_T_EAST, clear of the lift spine) and a buttress on each chamfer face
const PIER_T := 16.0
const STEM_PIER_W := 9.0
const STEM_PIER_OUT := 5.0     ## to +-50
const STEM_PIER_T_EAST := 26.0
const CHAMF_BUTT_W := 10.0
const CHAMF_BUTT_OUT := 5.0
## box (box_y0() .. L5): two piers on the north and west faces, front pylons above L4, none on
## the east (the lift's frame is that face's one composition); the box's front below L4 carries
## two piers too
const PIER_W := 6.0
const PIER_OUT := 1.5          ## to 59.5
## box chamfer channels: one deep dark vertical channel per box chamfer face under L4, leading the
## eye up to the slit above (calm, unlit)
const CHANNEL_W := 6.0
const CHANNEL_DEEP := 2.0
const CHANNEL_Y0 := 18.0       ## above box_y0() + SILL_H
const CHANNEL_Y1 := 14.0       ## below L4
## (gate fix) two giant piers frame each box chamfer's channel, sill to L4
const CHANNEL_PIER_T := 5.5    ## their centres this far either side of the channel's axis
const CHANNEL_PIER_W := 3.0
const CHANNEL_PIER_OUT := 1.2
## (gate fix) THE FLUTED FIELDS: the box's front below L4 (the face the canyon sees), outside its two
## piers: three broad shallow flutes per side, as tall as the chamfer channels (one composition with
## them; the piers and the door above stay the axis)
const FLUTE_X := [23.5, 29.5, 35.5]
const FLUTE_W := 3.4
const FLUTE_DEEP := 1.0
const BODY_PIER_T := 16.0      ## the front pylons at x +-BODY_PIER_T (L4 .. the sign band)
const BODY_PIER_W := 5.0
const BODY_PIER_OUT := 2.0

## ---- THE RICH DOOR (front, L4), measured from entry_y() on the body's front face ----------
const FRAME_W := 24.0          ## outer opening of the stepped frame
const FRAME_H := 56.0
const REVEAL := 2.0            ## three reveals, each REVEAL deep and REVEAL narrower per side
const REVEALS := 3
const REVEAL_TOP := 2.0        ## each reveal's head steps down this much
const DOOR_W := 6.0           ## (gate fix: 8 -> 6) the walk-through doorway ...
const DOOR_H := 4.6           ## ... (gate fix: 12 -> 4.6: no giant door) its leaves DOOR_H - 0.4 tall
const DOOR_DEEP := 2.4        ## (gate fix) the vestibule: the lit lobby glass sits this far behind the door plane
## (gate fix) THE STEPPED GRILLE over the doorway, DOOR_H .. NAME_PLATE[0]: a dark bronze field with
## five vertical lights whose tops step up to the axis (the frame's own stepped motif): [x, top]
const GRILLE := [5.2, 5.0, 12.0]   ## half width, foot (above entry_y()), head
## (pass 5) ONE warm depth behind dark bronze bars: the stepped opening's half widths per step
## [half width, top] (above entry_y()); the bars stand proud of a darker field in front of it
const GRILLE_STEPS := [[4.0, 9.0], [2.4, 10.2], [0.8, 11.3]]
const GRILLE_BARS := 5         ## vertical bronze bars across the opening (gate fix round 1: 7 -> 5)
const GRILLE_BAR_W := 0.55     ## (gate fix round 1: 0.3 -> 0.55, the bars no longer read as slots' edges)
const GRILLE_FOOT := 5.7       ## the opening's foot (above entry_y())
const GRILLE_RECESS := 0.7     ## the warm depth sits this far behind the bronze field
const SALON_W := 12.0
const SALON_Y0 := 22.0         ## the salon window: L4 + 22 .. L4 + 50
const SALON_H := 28.0
const SALON_BAR_X := 2.0       ## (pass 3) the salon window's two thin bars at x +-SALON_BAR_X
const SALON_BAR_W := 0.3
const SALON_GLOW := 3.6       ## (gate fix) the salon's glow rises from its sill and fades out by this height
## the sign band above the frame
const SIGN_LETTER := 9.0
const SIGN_Y0 := 13.0          ## the letters' foot BELOW top_y()
const CANOPY_W := 15.2         ## (pass 3) bronze canopy over the door (inside the inner reveal), its underside ...
const CANOPY_Y := 17.4         ## ... this far above entry_y() ...
const CANOPY_OUT := 6.0        ## ... reaching this far out of the body's front face (12 m from the door)
const CANOPY_T := 1.0          ## the slab; its front fascia ...
const CANOPY_FASCIA := 1.8     ## ... this tall (from CANOPY_Y - 0.2)
const ROD_TOP := 31.0          ## the two bronze tie rods carry the canopy's front corners from here (L4 + ROD_TOP, on the back plane)
## (pass 3) THE NAME: ESTREL & CIE on a bronze plate over the doorway, at the back of the frame,
## under the canopy (the street's letters rule: no large name; these letters <= 2.5 m)
const NAME_PLATE := [12.15, 16.8]   ## (gate fix round 1: foot 12.4 -> 12.15, room for a 1.2 m "& CIE")   ## the plate's y range above entry_y()
const NAME_PLATE_W := 12.6
const NAME_H := 2.2            ## ESTREL (the tallest letter of the building)
const NAME_H2 := 1.2           ## & CIE under it
## (pass 3) two lamp standards before the frame, the newels of the car's opening, the planters
## (pass 5) THE JEWELLER'S CASE: the lamp standards are replaced by two DOOR VITRINES on the same
## spots: a stone plinth, a dark glass case in a bronze frame, one object on a small plinth inside,
## lit low and deep (no lantern post: not the BOURSE / MONTFORT door)
const LAMP_X := 12.6           ## the door vitrines' x (both sides), d ...
const LAMP_D := -45.2          ## ... in front of the frame, beside the pylons
const LAMP_H := 5.6            ## (unused since pass 5: the old lantern's centre)
const CASE_HW := 1.0           ## half width (x) of a door vitrine ...
const CASE_HD := 0.75          ## ... half depth (d)
const CASE_PLINTH := 1.0       ## stone plinth height
const CASE_GLASS := 2.3        ## glass height above the plinth
const CASE_CAP := 0.35         ## bronze cap
## (pass 5) THE SALE EASEL at the door (lore): a bronze easel with tonight's sale on a dark board
## (letters EASEL_LETTER, far under the 1.2 m plate limit): [x, d] at entry_y(), on the threshold
const EASEL := [5.9, -38.6]
const EASEL_W := 2.0            ## (fix round 2: 1.6 -> 2.0, MIDNIGHT overran the board under the left leg)
const EASEL_LETTER := 0.28
const NEWEL_W := 1.4           ## the car opening's two newels (with marker lamps)
const NEWEL_H := 1.9
const KERB_H := 0.35           ## (pass 5) the low stone kerb between the newels: the car's way in (as THE QUORUM)
const PLANTER := [11.0, 23.0, -54.6, -48.2]  ## x0, x1, d0, d1 (both sides): fills the deck beside the landing (pass 5: -55.5..-47.2 -> -54.6..-48.2, 2 m walk lanes past the newel and the door vitrine)
const PLANTER_H := 1.0         ## the stone kerb; the dark clipped mass above it ...
const HEDGE_H := 2.1           ## ... to this height

## ---- THE WEST TERRACE and THE LANDING (L4) -------------------------------------------------
const PARAPET_H := 1.2
const PARAPET_T := 0.6
const OPENING_HW := 8.0        ## the car's opening in the canyon-edge parapet, on the axis
const LANDING_W := 16.0
const LANDING_D := 10.0
## the two vitrines: x +-VITRINE_X0 .. +-VITRINE_X1, d VITRINE_D0 .. BODY_D0 (against the body's
## front, VITRINE_BACK from the canyon edge), VITRINE_H of glass, a stone lid
const VITRINE_X0 := 26.0
const VITRINE_X1 := 38.0
const VITRINE_BACK := 4.0
const VITRINE_D0 := -HALF_BOX + VITRINE_BACK     ## -54: 12 x 12
const VITRINE_H := 16.0
const VITRINE_LID := 0.9      ## (gate fix: 2 -> 0.9, a thinner lid)
## the bridge socket: on the terrace's local-east short edge (x = +HALF_BOX), this wide
const SOCKET_W := 4.0

## ---- the four chamfer slits (body chamfer faces), above entry_y() ------------------------
const SLIT_W := 3.0            ## (pass 2: 4 -> 3, the lit share)
const SLIT_Y0 := 6.0
const SLIT_Y1 := 58.0
const SLIT_DEEP := 3.0
const SLIT_REVEAL_W := 14.0    ## the outer DEEP-toned reveal round the slit
const SLIT_REVEAL_DEEP := 3.0

const SLIT_LIGHT := 1.1        ## the slits' painted light (the pavilion is the one bright thing)

## ---- the side faces' compositions (pass 2), one per face, calm stone between -------------
## local NORTH (world east): THE CUTTERS' PANEL: one recessed field between the face's two piers,
## from the sill to under the cornice, with three tall window runs (the cutters' workshop), broken
## once round L4; one lit stretch high on the middle run, one low on the west run.
const PANEL_HW := 12.7         ## half width (the piers' inner sides stand at PIER_T - PIER_W / 2)
const PANEL_DEEP := 2.5
const PANEL_Y0 := 26.0         ## above box_y0() + SILL_H
const PANEL_Y1 := 12.0         ## below top_y() - CORNICE_H
const RUN_W := 2.4             ## the window runs
const RUN_T := [-7.0, 0.0, 7.0]
const RUN_BREAK := 8.0         ## stone between the lower and upper runs, centred on L4
const RUN_END := 7.0           ## stone above / below the runs inside the panel
## local WEST (world north, over the armoured dock): THE VAULT FACE: the same field, blind, with a
## second deeper field inside it (nested, no windows: the strongrooms are behind it)
const VAULT_IN_HW := 6.5
const VAULT_IN_DEEP := 2.0
const VAULT_IN_INSET := 12.0   ## the inner field stops this far inside the outer one (top, bottom)
## local EAST (world south): the lift's lighter cheeks and slot are the composition (no field)
## the profiled bands: sill (two steps) and cornice (two steps)
const SILL_STEP := 2.5         ## the sill's lower, prouder step (SILL_OUT); above it SILL_OUT / 2
const CORNICE_STEP := 1.4      ## the cornice's lower step (CORNICE_OUT / 2); above it CORNICE_OUT
## the roof: hips and a few standing seams on the lead
const RIB_W := 0.9
const RIB_H := 0.8
const SEAMS := [0.3, 0.5, 0.7] ## standing seams on the four main roof planes (fractions along)
const LANTERN_PIER_OUT := 0.9  ## the pavilion's corner piers stand this far proud of the glass
const LID_TOP_HALF := 20.0     ## a second, smaller flat step on the lid ...
const LID_TOP_H := 1.6         ## ... this high
## (pass 5) THE LID is no bare flat octagon from above: the step pitches up (lead) to a low dark
## VENTILATOR DRUM (the sale room's air), louvred, under a flat dark cap. No point, no ball.
const LID_PITCH := 2.0         ## the lead pitch from the step's edge up to the drum's foot
const VENT_HALF := 8.0         ## the drum (an octagon) ...
const VENT_H := 3.0            ## ... this tall above the pitch's top
const VENT_CAP_HALF := 9.4     ## its flat cap overhangs
const VENT_CAP_H := 0.9
const VENT_LOUVRES := 3        ## dark louvre slots per drum face

## ---- THE JEWELLER'S SHOP (L2, local south, on the stem) -----------------------------------
const SHOP_W := 16.0           ## the lit shopfront ...
const SHOP_H := 9.0
const SHOP_RECESS_W := 22.0    ## ... at the back of a recess in the stem's front
const SHOP_RECESS_H := 14.0
const SHOP_RECESS_DEEP := 3.0
const LEDGE_W := 22.0          ## the railed ledge in front (side canyon: at most 8 m out)
const LEDGE_OUT := 8.0
const LEDGE_SLAB := 1.5

## ---- THE ARMOURED DOCK (L1, local west = world north, on the stem) ------------------------
const MOUTH_W := 20.0
const MOUTH_H := 16.0
const MOUTH_DEEP := 14.0
const HOOD_W := 30.0           ## the heavy hood slab over the mouth
const HOOD_H := 6.0
const HOOD_OUT := 5.0
const DECK_W := 16.0           ## the deck in front of the mouth (along the face) ...
const DECK_OUT := 8.0          ## ... and out: local west faces world north, a 30 m side canyon: 8 m max
const DECK_SLAB := 2.0
const VAULT_D := 14.0          ## (pass 4) the round strongroom door in the back wall

## ---- THE LIFT (local east = world south) -------------------------------------------------
const LIFT_W := 8.0
const LIFT_DEEP := 4.0
const LIFT_SPINE_HW := 10.0    ## the spine below the box: d +-10, x HALF_STEM .. HALF_BOX
const LIFT_CHEEK_W := 5.0      ## the two lighter cheek piers flanking the slot on the box ...
const LIFT_CHEEK_OUT := 1.5    ## ... this far proud
const LIFT_SLOT_END := 4.0     ## the slot ends this far under the cornice band
const LIFT_LANDING_D := 4.0    ## each stop's landing floor in front of the cab door (inside)
const LIFT_DOOR_H := 3.6       ## (pass 3) the L4 stop's lit surround on the cheeks: up to here above the floor
const LIFT_CAB := Vector3(3.2, 3.2, 3.0)   ## the cab the shared module draws (width, height, depth: openworld/lift/lift.gd)

## ---- figures (pass 3): [x, d, yaw] at entry_y(); yaw 0 faces local south (out of the door, as
## press/actors/entry_people.gd): the doorman beside the doorway, two clients talking on the
## landing, one walking in
## (gate fix) the clients moved off the landing to the threshold before the first reveal; the doorman
## stands in the inner reveal beside the (now 6 m) doorway
const FIGURES := [[-4.6, -37.4, 0.15], [2.4, -41.4, 1.75], [3.9, -41.7, -1.4], [-1.3, -39.6, 3.0], [-1.6, -46.4, 3.1]]
## (pass 5) the figures' painted floor shadows: length (m), away from the doorway
const FIG_SHADOW := 3.0
## (pass-5 gate fix round 1) THE LANDING's structure: paving joints along the axis (JOINT_X, lighter
## slate) and three pairs of low marker BOLLARDS beside the landing rectangle, each with a small warm
## pool on the paving (BOLLARD_POOL m), so the floor reads without a warm wash; a bronze hand rail on
## every terrace parapet (RAIL_UP above the stone)
const JOINT_X := [1.5, 3.0, 4.5, 6.0, 7.5, 9.0, 10.5]
const JOINT_W := 0.08          ## (fix round 2: 0.06 -> 0.08, the joints read from 25 m)
const JOINT_CROSS := 3.0       ## (fix round 2) cross joints across the landing every this many m
const BOLLARD_X := 8.7
const BOLLARD_D := [-53.2, -48.6, -44.0]
const BOLLARD_W := 0.5
const BOLLARD_H := 0.95
const BOLLARD_POOL := 1.4
const RAIL_UP := 0.32
const RAIL_POST := 2.4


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


## The box's underside (the sill's foot); seam stem | box.
static func box_y0() -> float:
	return shop_y() + BOX_ABOVE_L2


## THE RICH DOOR's floor, the terrace, the landing; the front's setback.
static func entry_y() -> float:
	return OpenPlan.layer_y(ENTRY_LAYER)


## The eaves (L5); seam box | roof.
static func top_y() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func roof_top_y() -> float:
	return top_y() + ROOF_RISE


## The roof walk's floor: the plinth's top.
static func roof_walk_y() -> float:
	return roof_top_y() + PLINTH_H


static func lantern_y0() -> float:
	return roof_top_y() + PLINTH_H


static func lid_y0() -> float:
	return lantern_y0() + LANTERN_H


static func lid_y1() -> float:
	return lid_y0() + LID_H


static func sign_y0() -> float:
	return top_y() - SIGN_Y0


static func lift_slot_y1() -> float:
	return top_y() - CORNICE_H - LIFT_SLOT_END


## The side-face field (north: the cutters' panel; west: the vault face): y range.
static func panel_y0() -> float:
	return box_y0() + SILL_H + PANEL_Y0


static func panel_y1() -> float:
	return top_y() - CORNICE_H - PANEL_Y1


## The cutters' window runs [y0, y1] (each of the three columns): one below L4, one above.
static func run_spans() -> Array:
	return [[panel_y0() + RUN_END, entry_y() - RUN_BREAK * 0.5], [entry_y() + RUN_BREAK * 0.5, panel_y1() - RUN_END]]


## The lit stretches of the cutters' runs: [column index, y0, y1, intensity].
static func run_lit() -> Array:
	return [[1, entry_y() + 22.0, entry_y() + 44.0, 0.95], [0, entry_y() - 48.0, entry_y() - 32.0, 0.8]]


## The stone's soft height gradient [y, extra brightness] (Light.stone): darker low in the fog,
## lighter toward the pavilion. Every part paints with stone_col(), so the seams match.
static func stone_lift() -> Array:
	# (pass-5 gate fix, point 9) a steeper ramp over the box and body: darker at the sill (0.3 -> 0.0),
	# fog-lighter under the cornice (0.75 -> 1.05), so the body reads darker low, lighter high
	return [[ground_y(), -0.35], [dock_y(), -0.15], [box_y0(), -0.1], [entry_y(), 0.45], [top_y(), 1.3], [lid_y1(), 1.4]]


# ===========================================================================================
# plan shapes

## Chamfered rectangle x0..x1, d0..d1 with chamfer c: eight (x, d) points CCW from above,
## starting at the front edge's west end (edge 0 = south).
static func cham(x0: float, x1: float, d0: float, d1: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x0 + c, d0), Vector2(x1 - c, d0), Vector2(x1, d0 + c), Vector2(x1, d1 - c),
		Vector2(x1 - c, d1), Vector2(x0 + c, d1), Vector2(x0, d1 - c), Vector2(x0, d0 + c)])


static func stem_outline() -> PackedVector2Array:
	return cham(-HALF_STEM, HALF_STEM, -HALF_STEM, HALF_STEM, CHAMF_STEM)


static func box_outline() -> PackedVector2Array:
	return cham(-HALF_BOX, HALF_BOX, -HALF_BOX, HALF_BOX, CHAMF_BOX)


## The box above L4: the front set back to BODY_D0.
static func body_outline() -> PackedVector2Array:
	return cham(-BODY_HX, BODY_HX, BODY_D0, BODY_D1, CHAMF_BODY)


## An outline grown by g on every edge (chamfered rectangles only): for the sill and cornice.
static func grow(o: PackedVector2Array, g: float) -> PackedVector2Array:
	var x0 := o[7].x
	var x1 := o[2].x
	var d0 := o[0].y
	var d1 := o[4].y
	var c := x1 - o[1].x
	return cham(x0 - g, x1 + g, d0 - g, d1 + g, c + g * (sqrt(2.0) - 1.0))


## A regular octagon of half width h round the pavilion's centre (0, BODY_DC).
static func oct_outline(h: float) -> PackedVector2Array:
	return cham(-h, h, BODY_DC - h, BODY_DC + h, h * OCT)


## Inserts the lift slot as a notch into an outline's east edge (x = x_face, d +-LIFT_W/2); the
## slot's back is always at x = HALF_BOX - LIFT_DEEP (one plane from L1 to the eaves).
static func with_lift_notch(o: PackedVector2Array, x_face: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var hw := LIFT_W * 0.5
	for i in o.size():
		out.append(o[i])
		var a := o[i]
		var bq := o[(i + 1) % o.size()]
		if absf(a.x - x_face) < 0.01 and absf(bq.x - x_face) < 0.01 and a.y < -hw and bq.y > hw:
			out.append(Vector2(x_face, -hw))
			out.append(Vector2(HALF_BOX - LIFT_DEEP, -hw))
			out.append(Vector2(HALF_BOX - LIFT_DEEP, hw))
			out.append(Vector2(x_face, hw))
	return out


## The lift spine below the box in plan: (x_min, d_min, x_size, d_size).
static func lift_spine_rect() -> Rect2:
	return Rect2(HALF_STEM - 1.0, -LIFT_SPINE_HW, HALF_BOX - HALF_STEM + 1.0, LIFT_SPINE_HW * 2.0)


## The landing floor in front of the cab door at a stop (inside the building, at layer_y(layer)):
## (x_min, d_min, x_size, d_size). Keep it clear: it is the cab's door.
static func lift_stop_rect(_layer: int) -> Rect2:
	return Rect2(HALF_BOX - LIFT_DEEP - LIFT_LANDING_D, -LIFT_W * 0.5, LIFT_LANDING_D, LIFT_W)


## The roof walk at roof_walk_y(): the plinth's ring on the pavilion's local-east side, reached by a
## stair and hatch from the L5 stop. Keep-out for anything but rails and the hatch.
static func roof_walk_rect() -> Rect2:
	return Rect2(LANTERN_HALF, BODY_DC - 5.0, PLINTH_HALF - LANTERN_HALF, 10.0)


## The terrace's walkable floor at entry_y() in plan (the main strip; the two chamfer bands
## beyond x +-(HALF_BOX - CHAMF_BOX) belong to it too): (x_min, d_min, x_size, d_size).
static func terrace_rect() -> Rect2:
	return Rect2(-(HALF_BOX - CHAMF_BOX), -HALF_BOX, 2.0 * (HALF_BOX - CHAMF_BOX), TERRACE_D)


## THE LANDING (clear, flat, at entry_y()): (x_min, d_min, x_size, d_size).
static func landing_rect() -> Rect2:
	return Rect2(-LANDING_W * 0.5, -HALF_BOX, LANDING_W, LANDING_D)


## The bridge socket on the terrace's local-east short edge (x = +HALF_BOX, between the box's
## chamfer corner and the body's chamfer corner): a gap in the rail later, a rail now.
static func bridge_socket_rect() -> Rect2:
	var dm := (-(HALF_BOX - CHAMF_BOX) + (BODY_D0 + CHAMF_BODY)) * 0.5
	return Rect2(HALF_BOX - 2.0, dm - SOCKET_W * 0.5, 2.0, SOCKET_W)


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


## (pass-5 gate fix round 1) the pier stone per plane: a step above that plane's wall.
static func pier_base(n: Vector3) -> Color:
	var ax := absf(n.x)
	var az := absf(n.z)
	if ax > 0.35 and az > 0.35:
		return PIER_CHAMF
	if n.z > 0.7:
		return PIER_FRONT
	return PIER


static func wall_base(n: Vector3) -> Color:
	var ax := absf(n.x)
	var az := absf(n.z)
	if ax > 0.35 and az > 0.35:
		return WALL_CHAMF
	if n.z > 0.7:
		return WALL_FRONT
	return WALL_X if ax > az else WALL
