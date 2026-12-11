# THE CRESCENT (direction D): spec

Source of truth: `crescent_model.py` (MODEL, validate(), build_massing()). The drawings are
`_work/crescent_section.png` and `_work/crescent_plan.png`. The massing render is `_work/crescent_massing.png`.

## The idea
A stepped concrete horseshoe, 706 m across, opens south toward the city. A glass palm house fills its mouth.
The terraces of both arms climb to L5 316, and the closed north end rises as a cavea of steps to a rim
garden at L6 412, where a lit temple loggia stands against the red sky. Inside the horseshoe, the visitor
walks a ring of shop promenades round a glowing glass lake, with a stone stem at the centre carrying lifts,
bridges, a clock and a bronze gardener.

## Massing (local x east, z south; y = world height)
- **Court:** x +-120 (240 m wide), from the mouth at z 230 to the arc centre at z 40, then a nine-facet
  half-polygon. Its floor is L3 144.
- **Arms (ring profile):** inner risers at 244 / 262 / 280 / 298 / 316 with terraces 10-20 m deep, a crest
  at L5 316, then five outer steps of 20 m back down to L2 80 (battered 0.2).
  - Outer extent: x +-353, z -217 .. 322 (plinth).
- **Cavea (north sector, theta 40-140 deg):** steps continue at 340 / 364 / 388 to the rim garden at L6 412,
  which is 60 m deep. The private outer back steps down in 14 m benches.
- **Temple:** 80 x 40 x 56 m (412-468) on the rim, axis north. It has seven lit loggia bays and one fret relief.
- **Palm house:** five half-elliptic glass vaults, each 48 m wide, on 24 m walls. They spring at 168 and
  crown at 228, 16 m under the L4 promenade. The house measures 240 x 274 m; the glass roof covers 14.6 ha.
- **Stem:** 38 x 38 m, from 144 to 330. On top stand a statue plinth and the Gardener (to 352), and a clock
  (8 m) sits on the south face at 325.
- **Halt and Mouth Bridge:**
  - The high line (y 262) arrives up the E|F canyon on piers and ends in the mouth: deck z 230-345,
    platform 90 m.
  - The Mouth Bridge (y 262, 300 m, 16 m wide) spans the mouth tip to tip and carries the NORTH HILL letters.
- **Lower levels:** the forecourt tongue at L3 (x +-120, z 230-290) and the L2 Lower Market apron
  (x +-353, z 230-322). The city bridge at L4 (145 m) runs south to lot F1.

## Level by level (public, upper-middle-class)
- **L2 80, Lower Market:** 84 stalls under the halt piers, plus grocer, baker, delicatessen and the post
  office. The tip lifts and the market lift start here.
- **L3 144:**
  - Forecourt: florist, cafe, the gable doors.
  - Palm Floor: the Glass Lake (0.84 ha), the tea pavilion, and fern courts under 705 palms (estimate).
- **L4 244, Glass Promenade (arrival):** 20 m deep, with cafes, bookshop, stationer, chemist, tailor, hatter
  and watchmaker along the riser. This is the densest frontage. The two Arcades (shoulder passages,
  100 m each, 32 units) cut through the shoulders to the outer terraces.
- **262 / 298 lanes:** narrow, residential front doors, planters.
- **L4+36 280, Upper Promenade:** galleries, a record shop, the music school, a cinema and tea rooms.
- **L5 316:**
  - Crest walk round the arms (Garden Walk loop).
  - The Horns (groves at the arm tips).
  - The stem ring under the clock.
- **340 / 364 / 388 cavea steps:** wine bar, a small cafe, homes behind the risers.
- **L6 412, rim garden and temple:** a public garden hall, and the loggia restaurant looking south over the
  glass to the city.
- **Totals:**
  - Shops: 111, with 1054 m of shopfront, plus 84 stalls. By kind: cafe 17, florist 8, stationer 8,
    baker 6, chemist 6, shoes 6, haberdasher 6, barber 6, and others.
  - Homes: 1877 flats in the risers and outer steps.
  - Planted area: 10.0 ha.

## Circulation (walk 1.3 m/s, run 3.4 m/s; lifts dist/10 + 3 s ramp + 6 s boarding)
- **Open stairs:**
  - Arm stairs: four runs per arm, 7 flights each of 17 risers (23.5 deg, 4 m landings). They are cut
    half into each riser and form one long diagonal rising north.
  - Cavea chevron: 2 x 2 runs of 9 flights (23.7 deg) converging on the axis landing at 364.
  - Enclosed: the temple stair hall 364-412, the tip halls, and the outer stair halls.
- **Flight counts:** 412 flights in total, at most 18 risers and 2.78 m per flight.
- **Lifts:** 7, all two-stop on plain vertical faces.
  - Stem W, L3 to L4: 13.0 s.
  - Stem S express, L3 to L5, on the axis: 20.2 s.
  - Tip W and E, L2 to L5: 27.6 s each.
  - Cheek W and E, L4 to L6: 19.8 s each.
  - Market, L2 to L3: 9.4 s.
- **Bridges:** 8. City bridge 145 m; W4 / E4 / N4 at L4 (95-101 m); W5 / E5 at L5 (150 m); halt 115 m;
  Mouth Bridge 300 m.
- **Loops:**
  - Glass Loop: 659 m, 8.5 min walking / 3.2 min running.
  - Garden Walk: 957 m, 12.3 / 4.7 min.
  - Horn to horn: 792 m, 10.2 / 3.9 min.
- **Arrival to the temple door:**
  - On foot: 870 m, 11.2 min walking / 4.3 min running.
  - With lifts (east arcade plus cheek lift): 9.3 min walking / 3.8 min running.
- **Other routes:**
  - Arrival to the tea pavilion: 7.7 min.
  - Halt to the tea pavilion: 8.9 min.
  - Lower Market to the temple: 11.3 min.
- validate() checks that all 32 public floors are reachable from the arrival floor, that every floor and
  bridge is at least 6 m clear, and that there are no bare decks.

## Arrival
The arrival is the city bridge at L4 from lot F1. It lands on the east arm's Glass Promenade, where the
first view is across the glowing vaults to the stem and the cavea. Alternatives are the high line to the
NORTH HILL halt in the mouth, the speeder berths (2 at the rim, 2 on the crests), or the L2 market from
the street.

## Site: option A (cleared outer lots, centre world x 150, d 840)
- It is the only site that takes a 706 x 540 m footprint without cutting the plan's built lots.
- The mouth faces south toward the city, so the hero view and the arrival bridge both look in from the city.
- The high line can be extended up the E|F canyon, which is already a rail corridor.
- The 412-468 rim stays below the casino (721), so the skyline hierarchy holds.

## Palm house
- Five vaults, N-S, between the arms. The central vault is cut by the stem.
- The south gables are mullioned glass walls with doors to the forecourt.
- Inside: the lake, the tea pavilion on an island, palms to about 40 m, and fern courts under the arm
  overhangs.
- It is lit from inside, and it is the one big warm mass of the frame.

## Temple use
The temple is the Rim Garden Hall: a public conservatory hall with a loggia restaurant (seven lit bays
facing south) and the Gardeners' Society rooms behind. No cult, no crown.

## Named places
1. The Glass Lake (from the Glass Promenade cafes)
2. The Palm Floor and Tea Pavilion
3. The Stem (clock, cabs, the Gardener)
4. North Hill Halt and the Mouth Bridge
5. The Upper Promenade
6. The West Horn
7. The East Horn
8. The Cavea Steps (the chevron meets the axis)
9. The Temple Loggia
10. The Lower Market
11. The Arcades

## Lighting plan
- **The glass:** the one warm mass, lit from inside, brighter low and darker toward the crown.
- **Sign and clock:** the THE GARDENS sign (9 m letters on the cavea axis riser 316-340) and the stem
  clock are the two pale/warm accents above it.
- **Loggia:** seven tall bays at 412.
- **Shops:** shopfronts glow only at the promenade feet, as warm bands broken by planters. No window
  grids; homes show a few tall lit slots per riser at most.
- **Movement:** lift cabs as small moving lights in dark slots, and the halt train's window row.

## What a detective does here
- Tails a suspect round the Glass Loop, keeping the vaults between them.
- Questions a florist in the Arcades.
- Meets an informant in the tea pavilion, reached only by the stem lift.
- Watches the halt from the Mouth Bridge.
- Climbs the cavea at night to the loggia, where the society keeps its ledgers.
- Escape routes: the arm stairs (long, visible) or the tip lifts (fast, a dead end at the Horns).

## Cameras
- **HERO:** pos (-300, 300, 775), yaw 19, f 1000, u0 836, v0 470, backdrop scale 0.45.
  - SSW of the mouth, 453 m from the plinth south face (z 322).
  - In frame: the west arm's stepped flank, the glowing gables under the halt and the Mouth Bridge, the stem
    and clock, the cavea bands, and the temple against the red sky. The foot is in haze, with the near
    slab on the right.
- **PLACE:** pos (-66, 272, 132), yaw -8, f 1000, v0 380.
  - About 63 m from the Glass Promenade cafe terrace (west arm, z 100), eye 28 m above L4, over the vaults.
  - In frame: the terraces of the west arm and cavea, the vault crowns, the west stem bridge.

## Risks
- From the south the arms read as plain stepped walls. The idea depends on planting, shop glow and the
  arm-stair diagonal, which the bare massing cannot show yet.
- The glass vault field is huge (14.6 ha), which affects the glass draw budget. Vault valleys currently
  render as glowing "drips" where the gable fans meet: a painter's-order fault to fix.
- The place frame is dominated by dark risers. It needs plants, shops and lit fronts before it can be judged.
- 412 flights is a lot of stair geometry for the near LOD.
- Times to the top are long (more than 9 min walking even with lifts).
- The temple at 468 may read as a pyramid cap: it is kept blunt, flat-topped and loggia-faced, with no
  teeth.

## Decided by me
- A faceted horseshoe (nine 20-deg facets) with the stem at the arc centre. Arms crest at L5; the cavea
  rises to L6 in the north sector only.
- The stem is kept low (352) so it never reads as a second tower. The clock is on its south face, and the
  express lift is on its south face on the axis, visible from the city.
- The halt is moved into the mouth, ending against a new Mouth Bridge at 262, instead of running to the stem.
  The stem stair to the halt is dropped; the tip halls reach 262 instead.
- The vaults are taller (half-ellipse, 60 m rise from 168) so the glass reads from the hero distance.
  The mullioned gables get doors.
- Shoulder Arcades were added; the outer stair halls are internal; the back of the cavea is private.
- Ribs every 12 m (near) / 24 m (far), not 4 m.
- The backdrop skyline is drawn at 0.45 scale in the hero so the rim and temple sit against the sky.
