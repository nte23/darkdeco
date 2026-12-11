# THE GARDENS, direction C reworked: THE SPIRAL with fine steps (key `spiral2`)

Model: `gardens/concepts/spiral2_model.py` (three presets; `--preset NAME` prints the checks, `--all` runs all three). This spec describes preset **mid**.
Drawings: `gardens/concepts/spiral2_draw.py` writes `_work/spiral2_section.png` and `_work/spiral2_plan.png` (other presets get the preset name added). Massing render: `gardens/concepts/spiral2_massing.py --preset NAME`, `--sheet` for the three-up sheet.

## The idea
One street, 7.1 km long, winds clockwise up a broad stepped garden mountain from the market ring at L2 (80) to the guild hall at L8 (568).
Between the five laps of the street, every face is finely stepped: a garden ledge every 8.5 to 12.8 m, 45 treads per face, so the mountain reads large, as B does.
Down the city face, three glass palm halls step up and back one lap at a time (the Glass Cascade), with the North Hill Halt at their foot.

## What changed against the old C, and why
The owner, 9 December 2026: "lets do c but b also looks veryyy good." and "or make the blokcs or steps on c more like B so it feels more llarge".
Two reviewers had found the old C read as "a stepped tower, an office skyscraper with glasshouses on it", with the three halls stacked "as one lit shaft".
- **Fine steps instead of big blocks.** The old C had one sheer riser of 17 to 25 m per face (64 to 100 m per lap) on a 24 m shelf. Now ledge levels run round the whole mountain: the ring, 4 plinth ledges, then 8 levels per lap. Every eighth level on a face is the street (18 m deep); the rest are garden ledges 3.25 m deep (2.25 m on the back). Every riser is battered 0.75 m.
- **Broader and gentler.** Base 649 x 610 m at L2 instead of 456 m; slope 61 degrees on the city face and flanks, 65 on the back, instead of about 71.
- **The cascade steps back.** Each hall's gable stands a whole lap's inset (47 m) behind the one below, so the three arches step up the slope instead of stacking.
- **Kept:** the street levels (144/169/194/219, 244/262/280/298, 316 ... 568), the clockwise walk, the corner flights, the blunt guild hall with the bronze shell and the sign THE GARDENS.
- **Fixed:** the halt is now at the right height (deck 262.4, platforms 263.5), the clock is on the guild hall's south face, the west lift tower stands off the west face.

## Massing of the three presets
| | compact | **mid** | broad |
|---|---|---|---|
| base at L2 (x by z) | 492 x 492 m | **649 x 610 m** | 777 x 703 m |
| summit at L8 | 100 x 100 m | **116 x 116 m** | 124 x 124 m |
| slope, city face / back | 68.1 / 68.1 deg | **61.4 / 65.0 deg** | 56.2 / 62.6 deg |
| street depth (planter + clear walk + arcade) | 14 m (3 + 7 + 4) | **18 m (3.5 + 9.5 + 5)** | 18 m (3.5 + 9.5 + 5) |
| ledge depth, city face and flanks / back | 2.35 / 2.35 m | **3.25 / 2.25 m** | 4.4 / 2.5 m |
| ledge rise | 8.5 to 12.8 m | **8.5 to 12.8 m** | 8.5 to 12.8 m |
| treads per face, L2 to summit | 45 | **45** | 45 |
| glass hall depth | 34 m | **47 m** | 57 m |
| stair bands (S, W, N, E) | 3, 2, 2, 2 | **3, 3, 3, 3** | 4, 3, 4, 3 |
| shopfronts (frontage) | 229 (2265 m) | **309 (3026 m)** | 381 (3718 m) |
| homes | 2853 | **3725** | 4357 |
| lap 1 round, walking | 21.6 min | **27.4 min** | 32.0 min |
| ring to summit on the street | 5695 m, 73 min | **7118 m, 91 min** | 8223 m, 105 min |

- **compact:** about the old footprint; the ledges are planted cornices, not galleries, and it reads most like the old tower. **broad:** B's rhythm of garden-flat galleries; the widest that fits the site (north foot 0.9 m inside the limit).

## Level by level (mid)
| layer | streets | ledge rise | use | shops | homes |
|---|---|---|---|---|---|
| L2 80 to L3 144: the plinth | ring | 12.8 m | THE MARKET RING: stalls, arcade, florists, the cinema; the Market Stair climbs to L3 | 81 | 625 |
| L3 144 to L4 244: lap 1 | S0-S3 | 12.5 m | the everyday lap: grocer, baker, chemist, cobbler, post office | 88 | 1027 |
| L4 244 to L5 316: lap 2 | S4-S7 | 9 m | the boutique lap: hatter, jeweller, cafes; hall A with the Halt Buffet | 86 | 786 |
| L5 316 to L6 412: lap 3 | S8-S11 | 12 m | the mixed lap: a doctor, a dance school, a small hotel; hall B | 41 | 590 |
| L6 412 to L7 480: lap 4 | S12-S15 | 8.5 m | the residential lap: lawns, pergolas, kiosks; hall C | 12 | 424 |
| L7 480 to L8 568: lap 5 | S16-S19 | 11 m | the villa lap: 13 terrace villas behind solid parapets | 0 | 273 |
| L8 568: the summit | summit | | THE GUILD PRECINCT: guild hall, fan palms, observatory bar, the Lookout | 1 | |

Homes are garden flats on the ledges (2669 duplexes on the galleries, 1043 cornice flats on the back) plus the villas. About 533 windows are lit at any time: 1 flat in 7, 1 villa in 4, tall strips only.
Gardens: 62,653 m² public and 67,031 m² private, about 1193 palms, 522 ledge runs 47.0 km long. No deck is bare: each street has a palm planter edge and beds or cafe tables in front of the arcade.

## Circulation and arrival
- **The street.** It is 18 m deep everywhere; where a stair band crosses it, it keeps 14 m. The longest run between two ways up is 146 m, on S2.
- **Corner flights.** There are 21: 16 m wide, 24 degrees, at most 18 risers, 3.5 m landings, with a solid side wall and a sloped planter. Each climbs from the end of one street to the next face's street.
  - The Market Stair (corner 0) runs 224 m along the south face, from the ring to L3.
  - The others are 59 to 88 m long.
- **Garden stair bands.** These are 12 m grooves one ledge step deep, from the ring to the summit. Each has scissor flights in two 5 m lanes and a landing on every ledge.
- **Other stairs.** There are 16 residents' core stairs inside the mass (27.8 degrees), three palm-well stairs and the halt stair. In all there are 2050 flights: 1262 in the bands, 499 in the cores, 192 at the corners, 89 in the palm wells and 8 at the halt.
- **Lifts.** All seven are two-stop expresses on a vertical face:

  | lift | stops | ride |
  |---|---|---|
  | west tower | 80 to 262 (the Tower Bridge to S5) | 24.2 s |
  | east tower | 80 to 388 (the High Bridge to S11) | 36.8 s |
  | halt | 244 to 263.5 | 5.0 s |
  | hall A | 244 to 316 | 10.2 s |
  | hall B | 316 to 412 | 12.6 s |
  | hall C | 412 to 480 | 9.8 s |
  | summit | 480 to 568 (the Lookout) | 11.8 s |

- **The halt.** The high line comes north on the canyon axis, level at 262.4, on piers every 45 m. It ends at the buffers in a cutting with its back wall at z 195.5.
  - Two side platforms at 263.5 are 62 m long. The 52 m train has its roof at 267, and canopies at 271 cover the platforms.
  - From the platforms, a switchback stair (two 7 m lanes, 8 flights) or the halt lift goes down to the L4 street, which runs into the cutting. A door in the fin leads west into hall A.
- **The L4 footbridge** hangs under the same deck at 244, from the grid's north edge to the L4 street. **Speeders** berth at four jetties off the lap-3 west street (340) and on two summit pads.
- **Walking times from the halt to the summit.**

  | way | length | walk | run |
  |---|---|---|---|
  | by lift (halt, A, B, C, summit) | 244 m on foot + 74 s in lifts | 4.4 min | 2.4 min |
  | on foot through the cascade | 1962 m | 25.2 min | 9.6 min |
  | round the street | 4559 m | 58.5 min | 22.3 min |

## The cascade
- **The halls** sit in one ravine 60 m wide (x -76..-16), each one lap high and 47 m deep:

  | hall | floor | glass gable | vault crest, front to back |
  |---|---|---|---|
  | A | 244 | 50 m | 294 to 314 |
  | B | 316 | 56 m | 372 to 410 |
  | C | 412 | 50 m | 462 to 478 |

- **Shape.** The vault radius is 30 m. The barrel vault rises back into the slope to a vertical back wall, which is the next street's riser foot.
- **Streets.** On its own lap, the street passes along the forecourt in front of the hall's gable. On the next lap, the street crosses the hall's head on an 18 m bridge, in front of the next hall's gable.
- **Inside.** Each hall has a square spiral palm-well stair (32 x 24 m) in the back west corner, with 16 m of headroom. Its lift is in the east side wall. Each hall has a cafe or tea room (the Halt Buffet, the Palm Court, the Upper Glass) and a small shop.

## Named places
1. **The Glass Cascade:** three glazed ravines stepping up and back the city face, L4 to L7.
2. **The Palm Well:** hall B's spiral stair round a well of palms.
3. **The North Hill Halt:** the terminus on the axis. The train runs in over the L4 street.
4. **Corner 5:** the signature corner flight at the south-west, lap 2.
5. **The Tower Bridge:** from the west lift tower to the lap-2 west street at 262.
6. **The Market Ring:** the plinth top at L2.
7. **The West Jetties:** four speeder berths off lap 3's west street.
8. **The Guild Precinct:** the guild hall's lit door under the bronze shell (radius 9 m) with the clock above it. The hall is 50 x 40 m, 568 to 610, and its roof is flat.
9. **The Lookout:** a balcony over the summit lift bay. THE GARDENS is lit on the summit's top riser in 8 m letters.

## Risks
- **The ledges don't close.** With 45 steps and the batter, only 3.25 m ledges fit on mid. No preset reaches B's 6 m galleries, and the section still shows a steep mountain, 61 degrees on the city face.
- **Streets that don't read.** In the bare massing the five streets barely stand out from the ledges. Palm lines, shop light and deeper shadow have to make them read.
- **Weak corner flights.** They read as short pale slabs, and on the south face they sit at the east end, far from the cascade.
- **Halt in front of hall A.** From the place camera, the halt deck stands in front of the foot of hall A's gable. Vault ribs at every joint look like a caterpillar from far off; painters should thin them.
- **Stripes and the plinth.** The bands may read as stripes, as on B (their stairs are plan data only). The plinth fills the lower hero frame as one dark slab and needs floor fog.
- **Long walks.** Lap 1 takes 27 minutes to walk round, and the street takes 91 minutes from the ring to the summit. Broad is longer still.
- **Build size.** 3541 tier cells and 2050 flights is a lot of geometry for Godot.
- **The lot shown for scale.** The ghost city lot in the section is a 120 m lot drawn to L6. That is my assumption for scale, not a model number.

## Cameras
- **Hero.** World (x -325, y 420, d 34.5), yaw 30, f 900, v0 240; local (-475, 420, 777.5) on mid. It is the same world position for every preset.
- **Place.** Local (70, 335, 440), yaw -12, f 1000, v0 330, near (60, 200, 170).
