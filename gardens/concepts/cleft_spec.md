# THE CLEFT: design spec (direction B, key `cleft`)

The single source of truth is `cleft_model.py` (`MODEL`). Every number here comes from it.
`python gardens/concepts/cleft_model.py` prints the checks and counts and writes the drawings
`screenshots/gardens/_work/cleft_section.(svg|png)` and `cleft_plan.(svg|png)`.
`cleft_massing.py` renders the bare massing from the hero camera.

**Coordinates.** All positions are local metres: x is east, z is SOUTH (+z is the city side), and y is world height.
The origin is the plan centre at **world x 150, d 820** (site option A). To convert:
world x = x + 150, world d = 820 - z.

## The idea
A long concrete ridge of garden terraces is split down the middle by a sheer gorge 80 m wide.
The gorge continues the E|F canyon into the building. The outer faces step down to the city as
battered terraces of palms and flats. The gorge walls are the high street: verandas, shopfronts,
vine curtains, two long stair diagonals and four lift slots. Bridges cross the gap at four layers,
the glass vaults of the Palm Market glow on the gorge floor, and a blunt stone lintel, the Temple
Gate, closes the slit at the top. Scene 1's canyon of bridges and a train is made into a garden,
and from the city it reads as a mountain pass, not a tower.

## Massing
- **Plinth.** 760 x 540 m at L2 80 (x -380..380, z -270..270; world d 550..1090). It is battered
  25 m on its outer sides down to y -150, where it is lost in the haze.
- **Gorge.** x -40..40 along its whole length and open at both mouths. Its walls are vertical from
  the haze up to the hill top.
- **Hills.** WEST HILL is 340 m wide and rises to L7 480. EAST HILL rises to L6 412, which gives the
  asymmetric crown.
- **Steps.** Every riser is battered 1 m. Between layers there are ledges every 13.6-16 m (L2-L3 4
  steps, L3-L4 7, L4-L5 5, L5-L6 6, L6-L7 5):
  - **South and north faces** (the gentler city face): 18 m promenades on the layers, 6 m
    garden-flat galleries on the ledges, and a 16 m L2 ring.
  - **Outer east and west faces** (steeper): 16 m promenades and 3 m planted cornices.
  - **Promenade insets** from the L2 edge, south/north then outer: L3 38/29, L4 99/70, L5 146/103,
    L6 200/140, L7 247/173.
- **Summits.** WEST is 167 x 46 m at L7 (x -207..-40, z -23..23). EAST is 200 x 140 m at L6
  (x 40..240, z -70..70).
- **Wall height at the gorge edge.** At the gorge edge the hills stand above L3 for |z| < 214,
  above L4 for 153, above L5 for 106, above L6 for 52 (west; the east summit is at L6 for |z| <= 70),
  and at L7 for |z| <= 23 (west). The verandas fit inside those ranges.
- **THE TEMPLE GATE.** One blunt slab, x -42..60, z -23..23, y 412-481.4: 102 x 46 x 69 m.
  - Its west end is engaged in the West Hill's L7 summit, and the roof is continuous with it. Its
    east end bears 20 m on the East summit.
  - It has a solid 1.4 m parapet and nothing above it.
  - The south face carries one composition: a lit bronze door (6 x 20 m), one fret relief panel
    (20 x 24 m) over it, and the sign THE GARDENS (letters 6.5 m) in one line above that.
- **Other solids.** The East Club is a low glass-fronted pavilion, 64 x 52 x 10 m, on the East
  summit. The LE-B lift house is 12 x 20 x 12 m, flat-topped, at the gorge edge of the East summit.

## Level by level (36 public floors, 40 residential ledges)
| level | what is there | depth | shops |
|---|---|---|---|
| L2 80 | Lower ring (service yards on the outer ends). **LOWER MARKET** in four lantern-lit verandas at both gorge mouths | ring 16, verandas 14 | 60: noodle bar, lantern stalls, cobbler, ironmonger, key cutter, radio repair, tobacconist, flower stalls, cafes |
| L3 144 | **PALM MARKET** (see below). South-mouth arcades GW3S/GE3S. Market terraces on the outer faces | 18 / 14 | 38 in the palm house, 20 arcade, 16 terrace (baker, grocer, chemist, newsagent, hairdresser, post office, cafes) |
| L4 244 | **THE GORGE PROMENADE**: both walls, 306 m each, 14 m verandas under the wall above. The step-garden promenades on the south faces (the reference's cafe terrace). B4S, B4M (bridge cafe), B4N | 18 / 14 | 38 boutiques and cafes (tailor, hatter, bookshop, florist, jeweller, records, stationer, watchmaker, gallery, perfumery, chocolatier, gloves, wine, the little cinema), plus 8 on the south faces |
| L4+18 262 | **NORTH HILL HALT** in the gorge | 12 m platforms | newsstand, flower kiosk |
| L5 316 | Gorge verandas GW5/GE5 (the gorge flats' street, speeder bays). Garden promenades outside with a clinic, a school, a tea house, a chemist, wine and books | 18 / 14 | 19 |
| L6 412 | West L6 terrace and veranda GW6 (wine bar, bookshop). East summit: lawns, pergola, **EAST CLUB**, speeder pad. Gate hall (public passage through the lintel) | 18 / 14 | 6 |
| L7 480 | West summit and **GATE ROOF**: fan-palm lawn, pergola, telescopes on the north edge | | |

- **Totals.** 2,484 m of shopfront in 208 shops: 37 cafes, then chemists, florists, books, wine,
  bakers and grocers.
- **The market is upper middle class.** Fine shops sit only on the L4 gorge promenade. The rest is
  everyday trade.
- **Homes: 2,428.**
  - 2,156 garden flats (duplexes with a 12 m front) on the 40 ledge galleries.
  - 272 "gorge flats": tall loggia duplexes in four bands in the gorge walls between L4 and L6,
    with hanging balconies and vine curtains.
- **Gardens.** About 67,000 m² of public beds, lawns and groves, plus 48,000 m² of private ledge
  planters. That is about 2,100 palms (estimate).
  - Every promenade has a 3 m edge planter on its rail line with uplights.
  - Every veranda has a 2 m lip planter with a vine curtain over the wall below.
  - Every bridge has planter troughs on both parapets.

## Circulation
- **Lifts (4, all two-stop, all checked).** Each runs in a slot in a 20 m plain pier flush with a
  gorge wall; the verandas pass behind the pier. Each stop has a 6 m deep, 20 m long balcony in
  front of the slot. Each ride shot has 26 m of gorge air (checked clear of bridges, the halt, the
  vaults and the gate).

  | lift | where | stops | travel |
  |---|---|---|---|
  | LW-A | west wall, z 52 | L2 to L4 | 19.4 s |
  | LE-A | east wall, z 52 | L3 Palm Market to L4 | 13.0 s |
  | LW-B | west wall, z -40 | L4 to L6 | 19.8 s |
  | LE-B | east wall, z -45 | L5 to the L6 summit | 12.6 s |

- **Gorge diagonals ("THE LONG STAIR").** One on each wall, L4 to L5. Each is 26 straight flights
  of 2.77 m at 24°, 12 m wide, with 4 m landings, recessed 14 m into the wall under 8 m of clear
  height. Each runs 262 m along the wall: the east one from (z 141, L4) north to (z -121, L5), the
  west one mirrored. Seen down the gorge, the two read as an X. They pass the gorge flats' gallery
  at L4+36.
- **Outer stair bands (14, 43 legs).** Each band is 30 m wide: two 12 m scissor flights in a 15 m
  deep recess, with a landing on every ledge.
  - South and north faces: bands at x ±100 run to the top, bands at x ±240 run to L4.
  - Outer faces: bands at z 0 run to the top, bands at z ±150 run L2 to L3.
- **Short stairs.** The halt stairs (7 flights each, in stair halls in both walls) and the gate
  stair (25 flights, inside the gate, L6 to L7).
- **Flight totals.** 1,438 flights at 20.9-24.0°, at most 18 risers or 2.77 m per flight. Every
  public floor is reachable on foot as well.
- **Bridges (9).** Each has a 3 m slab and solid 1.2 m parapets with planters, and is railed both
  sides into the promenade and veranda rails.

  | bridge | level | size | what it is |
  |---|---|---|---|
  | B3N | L3 | 80 x 26 m | the palm house's north gable terrace |
  | B4S | L4 | 80 x 18 m | the south promenade carried across the mouth; the city bridge lands on it |
  | B4M | L4 | 80 x 24 m | the BRIDGE CAFE, over the glass |
  | B4N | L4 | 80 x 18 m | the north promenade carried across |
  | B5S, B5N | L5 | 80 x 18 m | the two L5 crossings |
  | B6S | L6 | 80 x 16 m | the DOOR GALLERY along the gate's south face |
  | B6N | L6 | 80 x 18 m | the north L6 crossing |
  | CB | L4 | 184 x 24 m | the city bridge from E1 |

- **Loops.**

  | loop | route | length | walking | running |
  |---|---|---|---|---|
  | BRIDGE LOOP | B4M, east veranda, B4S, west veranda | 512 m | 6.6 min | 2.5 min |
  | GORGE LOOP | L4, up the Long Stair, B5N, down the west diagonal | 1,266 m | 16.2 min | 6.2 min |
  | FIGURE EIGHT | L4 round both hills | 1,856 m | 23.8 min | 9.1 min |

- **From the city-bridge landing to the gate roof:**
  - by lift (LW-B, then the gate stair): 10.6 min walking, 4.3 min running
  - by stairs only: 16.6 min walking, 6.3 min running
  - from the city bridge to the Palm Market by LE-A: 5.7 min

## Arrival
- **High line (y 262).** The viaduct comes straight up the E|F canyon on x 0, passes 11 m over B4S
  and ends in the **NORTH HILL HALT** inside the south mouth.
  - The halt is at z 72-144: two 12 m side platforms, 72 m long, either side of the track, with a
    buffer stop facing the palm house's south gable.
  - Cross decks lead to scissor stair halls in both walls, 18 m down to the gorge promenade.
  - It has a station clock and a NORTH HILL fascia.
- **On foot.** The city bridge CB (L4, 24 m wide, 184 m long) runs from E1's north face to B4S, west
  of the viaduct.
- **Speeder.** Two berth bays cut into the gorge walls at L5 (west z -100..-76, east z 64..88),
  entered from the open north mouth at about y 322. One pad on the East summit.
- **Low line.** An L2 halt in the south mouth is optional and not modelled.

## Site
Option A: centre (150, d 820), front south, at the head of the E|F canyon. The gorge is the
canyon's continuation, which is the whole point of this direction. The site stands in city air
(tone 0.7) with neighbours on three sides, and the planned high line already ends here. The south
face is 85 m from the grid's north edge.

## The palm house: THE PALM MARKET
- **Size.** Twin barrel vaults fill the gorge from z -206 to 34: 240 m long, 2 x 38 m wide.
- **Structure.**
  - Each vault is semi-elliptic: half width 19 m, rise 32 m, springing at 196, crest at 228.
  - The vaults spring from corbels on the gorge walls and from a central spine of paired cast-iron
    columns 52 m tall at x 0, 8 m apart: 30 bays.
  - Every second rib is drawn, and the bars are few and thin.
  - The crest is 16 m under the L4 bridges. The vault tops are the one sanctioned visible top: ribs
    and glow, seen from every bridge. The gables are glazed and 84 m tall.
- **Inside (the composition sits at 0-8 m).**
  - 40 shopfronts in 8 m deep, 12 m tall arcades in both walls: florists, fruiterers, bakers,
    cheese, tea, seeds and plants, delicatessen.
  - The flower market on the central walk.
  - 14 palm beds with 25-30 m palms, and fern banks.
  - The basin court, 40 x 20 m, under B4M.
  - Three cafes.
- **Walking through.** Enter by the south gable terrace (PHS; from the L3 arcades and lift LE-A) or
  by the north gable terrace (B3N). Walk 240 m along either aisle or the flower walk.
- **Build.** Glass goes in overlays, with an invisible layer-8 shell.

## The temple top
THE TEMPLE GATE is the lintel over the slit.
- **L6:** the gate hall, a public passage across the gorge and the foyer of the observatory club.
  The lit door opens onto the Door Gallery.
- **Club floors:** L6+12 to L6+56.
- **L7:** the roof garden, continuous with the West summit: a fan-palm lawn, a pergola and
  telescopes.
- From the door you look straight down the gorge, over the bridges and the halt, to the city.

## Named places (key letters on the drawings)
A THE GORGE from the L5 bridge; B NORTH HILL HALT; C THE PALM MARKET; D THE BRIDGE CAFE; E THE
TEMPLE GATE / door gallery; F THE GATE ROOF; G THE LONG STAIR (east diagonal); H THE STEP GARDENS
(east L4 promenade, the reference's cafe terrace); I THE LOWER MARKET; J THE EAST CLUB.

## Lighting plan
- **The one big glowing form is the gorge.** The palm house glows (warm gables, vault tops bright
  at the crest), and its painted bounce warms both gorge walls up to about L5, fading to teal-dark
  above. From the city the cleft is one tall warm slit with dark bridge bands across it and the
  lintel as a dark bar. Its one lit door and the THE GARDENS sign sit at the top.
- **Small lights:**
  - planter uplights on the promenade edges, one shared term per row
  - bollards on the flights, in groups, never a lit ribbon
  - the shop glass of the L4 gorge promenade and the south-face cafe terraces
  - the lantern markets at L2
  - the halt canopy, the station clock and the train
  - the lift cabs
- **Residents' windows.** Few. In the gorge walls, 2-3 loose groups of tall lit loggia slots per
  wall. On the outer faces, about 1 flat in 6, in loose clusters near the stair bands. The north
  and outer cornices stay mostly dark.

## What a detective does here
- Stake out the Bridge Cafe and watch both walls of the promenade, plus who rides which lift.
- Tail a suspect down the Long Stair: 262 m in plain sight across the gorge wall.
- Meet an informant among the palms at the basin court (the bridges overhead see everything).
- Get off the high line at NORTH HILL unseen in the crowd.
- Search a gorge flat behind a vine curtain.
- Go up through the gate hall to the roof garden, where the club's guests watch the city.

## Cameras
- **Hero.**
  - pos (-100, 280, 920), yaw 6°, f 1000, v0 470.
  - 650 m from the south face, eye between L4 and L5.
  - In frame: the whole ridge across about 69 % of the width (u 275-1423); the slit just right of
    centre with the halt, the bridges and the warm south gable in it; the West Hill's flat L7 top
    and the gate on the left; the lower East summit on the right; the foot in the haze; a
    near-black slab on the left.
- **Place.**
  - pos (-8, 330, 188), yaw 4°, f 1000, v0 350: the speeder hovering in the south mouth.
  - 73 m from the centre of B5S and 14 m above its deck.
  - In frame: B5S across the lower middle; the twin glowing vaults below, with B4M crossing them;
    the east wall with verandas, the Long Stair and lift slots; B5N beyond; the gate's soffit as a
    dark bar at the top edge; haze and far towers through the north mouth.

## Risks
- The lintel must stay one low slab: no towers either side of it, nothing above its parapet.
- The gorge walls invite window grids. Use tall loggia slots in 2-3 lit groups per wall, and calm
  concrete between a few long vine curtains.
- The gorge must be warm low and teal-dark high, not one orange box.
- The 80 x 240 m glass roof seen from the bridges can turn sparkly or CG. Use few ribs and broad
  glowing panes.
- The bottom of the slit is busy from the city: halt, viaduct, B4S and the city bridge.
- 1,438 flights, 14 stair bands and 2 diagonals need one flight generator.
- Nine bridges need rails joined to the verandas (plan first).
- The faces the city never sees (north, outer) still cost build time.

## Decided by me
1. **Plinth 760 x 540, not 440.** The south and north faces need 18 m promenades and 6 m ledges
   down to an L6 summit 140 m deep.
2. **Outer east and west faces are steeper** (16 m promenades, 3 m planted cornices that are not
   walkable; flats open onto them by loggias). With the south profile on all faces, the first
   massing read as a pyramid with a crack. Now it is a broad ridge.
3. **The gate is 102 x 46 x 69 m, not 120 x 50 x 68.** Its depth equals the West Hill's L7 summit.
   The 1.4 m parapet replaces an attic to 490, so the roof garden keeps its view.
4. **Lifts.**
   - LE-A is L3 to L4, not L3 to L5. Routing showed the Palm Market was 10 min from the L4
     promenade without it; now it is 13 s.
   - LE-B is L5 to L6, not L5 to L7. The east wall ends at 412, and the gate's faces have no floor
     in front at L7.
   - L6 to L7 is the gate stair. All lifts stand on piers with 6 m balconies.
5. **Gorge flights.** Two straight diagonals, L4 to L5, one per wall, instead of a flight per
   veranda. The direction's 320 m gorge loop is impossible at 24-28°: it is 1,266 m.
6. **Main flights are 24°** (not 27.8), so the 5.5 m boom survives the descent (rule 7.1).
7. **The intermediate gorge levels** (L4+36, L5+48) are residential galleries of the gorge flats,
   not public verandas.
8. **Halt position.** The halt is a terminus inside the south mouth, between B4S and the palm
   house. The viaduct passes 11 m over B4S. Stair halls are in both walls.
9. **The palm house is not centred** (z -206..34), to leave room for the lifts' ride shots and the
   halt. Its section is semi-elliptic, with a cast-iron spine.
10. **Two crossings added:** B3N (north gable terrace) at L3, and the Door Gallery as the south L6
    crossing. A separate L6 bridge in front of the gate would hide the lit door from the city.
11. **Speeder bays at L5** (as directed), placed clear of the diagonals. The outer-face pad moved
    to the East summit.
12. **City bridge** from E1 at x -36..-12, west of the viaduct, landing on B4S.
13. **Hero camera** nearly on the gorge axis (yaw 6°). The direction's SSW at 700 m looked past the
    slit and showed mostly the West Hill.
14. **Place camera** is a speeder hover; no balcony exists at that height in the mouth.
15. **Bay widths, shop kinds** and the sign texts (THE GARDENS, NORTH HILL, PALM MARKET, BRIDGE
    CAFE, station clock).
