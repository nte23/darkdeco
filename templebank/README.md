# AUREL BANK

A painted Art Deco bank with an inhabited vertical city base and an Aztec-inspired
garden pyramid above it. Recessed streets and stair halls expose the life inside
the base like a section through the building. Four main masses form the composition:
the rounded base, the shopping tier, the sloping bank sanctuary and the smaller
lantern tier. A small classical temple crowns the top. The shopping passage and
Babylon-inspired garden terraces are integrated into the supported upper setbacks. This bank remains
separate from AUREL RESERVE (`bank/`).

The **192 × 152 m** base rises vertically from city ground (**−450 m**) to the
shopping terrace at **L2, y80 m**. Its broad **24 m radius corners** continue for
the full height, keeping the same footprint throughout. Gallery edges and the L2
stone parapet follow those curves. Above the passage, the main side flanks incline **20–22°
from vertical**, with front and rear flanks at approximately **17°**. Broad ribs
follow these upper slopes. The smaller lantern tier is more upright.

At default city tuning, the main masses have these dimensions:

| Height | Lower footprint | Upper footprint |
|---|---|---|
| y−450–80 m | 192 × 152 m | 192 × 152 m |
| y80–144 m | 168 × 128 m | 116 × 88 m |
| y144–204 m | 92 × 68 m | 48 × 32 m |
| y204–226 m | 44 × 30 m | 34 × 28 m |

The base contains **24 recessed galleries**, each **14–16 m deep** with **16 m**
clear height. Five front streets at **y−36, −14, 8, 30 and 52 m** connect through
four internal switchback stair halls. Their alternating positions make the routes
visible from the front. Nine galleries occupy the other three upper faces; ten
lower pocket streets extend down to **y−358 m**. The gallery floors, stair rooms,
shopfronts and stone barriers stay inside the constant base footprint. The 64 base
fronts use six shop families plus service entrances: broad cafés, fan-front
jewellers, narrow tailors, low bookshops, planted florists and asymmetric radio
shops. Unequal 11–30 m widths, different entrance layouts, canopies and projecting
signs break up the rows. Glass, sign-only lighting and dark fronts alternate in
loose groups. The five front streets contain 4, 3, 5, 4 and 4 shops respectively.

The shopping street is on **L2, y80 m**. Its **168 m** wide frontage contains an
inset east–west passage **16 m** deep, under a **14 m** ceiling, with seven
shopfronts and open ends joining the terrace. The surrounding **192 × 152 m**
setback has **12 m** deep side and front garden walks, supported by the vertical
base beneath it.

The upper planted terrace is on **L3, y144 m**, supported by the **116 × 88 m**
tier below it. The setback is **12 m** wide at the sides and **10 m** at the front
and rear. It frames the great bank portal and the AUREL BANK name. The sanctuary
rises to **y204 m**, followed by a narrower lantern tier with a tall lit window.
The small classical temple stands at **y226 m** and reaches **y246 m**:
**166 m above the public shopping street**. Its six front columns and triangular
pediments remain a small symbol at the top of the composition.

The upper public floor heights follow `openworld/plan.gd` when the city's layer
spacing changes. The base gallery levels are defined in `plan.gd`. The stated
wall angles use the default spacing.

Press **1**, choose **M → AUREL BANK — Stepped gardens**, or launch with
`--scene=templebank`.

- **H**: the upper pyramid, showing its inclined flanks and garden setbacks.
- **J**: the shopping passage and its planted lower terrace.
- **T**: the upper garden terrace and bank entrance.
- **B**: the complete building, including the continuous vertical city base.
- **K**: the five front gallery streets and their internal stair halls.
- **L**: the middle shopping street up close, with its varied fronts and signs.
- **F**: toggle the city's haze preview.
- Mouse and **WASD**, **E/Q**: fly around the building using the shared style lens.

This is an exterior design scene with no permanent city lot. Bank and shop windows
imply rooms behind them; the passages, galleries and stair halls are real open
volumes with walkable collision. The former isolated freight alcove is absorbed
into the stacked base streets. Thick stone parapets follow the supported garden
and gallery edges. The stair flights join full-depth inner landings and an outer
turn landing; no freestanding balcony is attached to the facade. The upper passage
ends remain open to the adjoining terraces. No city bridge connection is assigned yet.

The building uses the casino's red sky and fog-free design look. Slate-teal stone,
dark horizontal planes, broad Deco reliefs and sparse tall window strips keep the
silhouette clear. Warmth is concentrated around the bank entrance, selected shop
windows and lanterns, with painted falloff on nearby surfaces. Dark foliage and
the game's existing coat-and-hat figures give the terraces a human scale.

`plan.gd` owns dimensions, tiers, public floors, gallery and stair layouts, garden
beds and colours. `base_voids()` describes the gallery/stair union removed from
the foundation. The regions separate that carved structure, facade, inhabited
base streets, upper shopping passage, gardens, stone parapets and rooftop temple.
`kit.gd` supplies closed detail geometry and painted spill; each parapet's stone
wall and collider use the same boundary.

Render the views with `python templebank/tools/views.py --name review`; add
`--inside-check` for the closed-surface check. The four `*_full` views inspect the
entire building from south, southwest, east and north. `massing` includes more of
the vertical support; `hero` and `mid_front` focus on the occupied upper pyramid
and the top of its base. `passage`, `passage_east`, `gardens`, `garden_east`, `entry`
and `service` inspect the occupied places. `base_front` and `base_corner` show the
five connected front streets; `round_corner` shows the broad southeast curve and
shops on both faces. `base_east` and `base_rear` inspect the side galleries.
`base_stairs` shows a complete switchback hall; `base_lower` and `base_deep` inspect
the south pocket streets at y−250 and y−358 m. `glass_corner` inspects the glazing
wrapped around the inclined southeast corner. `east`, `west`, `rear`, `temple`, `roof`,
`down` and `up` cover the side returns, upper planes and undersides.
`python templebank/tools/lit_share.py` compares warm-lit area with the casino tower
using `mid_front` and `front_full`.

On macOS, set `GODOT` to the Godot **4.7.2** executable. Windows uses the existing
hidden desktop renderer. Raw logs remain beside each generated frame in
`screenshots/templebank_work/`; failed renders and checks return a nonzero exit code.

Godot **4.7.2** passes **1299/1299 physics checks** with no errors or warnings. These
cover the rounded structural envelope, curved parapet segments and joins; all 24
gallery floors, ceilings and rear walls; complete stair capsule routes, ramps and
headroom; supported upper terraces, all planter and lamp footprints, and the temple;
and all 25 figures' foot positions.
All **29 normal views** and **29 inside-check views** render cleanly; every
inside check reports **0 back-face pixels**. Four gap-colour views of the base,
rounded corner, shop street and overhead terrace show no unintended openings.
Warm-lit area is **2.33% / 0.53%** (`mid_front` / `front_full`), below the unchanged
casino reference of **2.72% / 1.22%**. Actual-input checks confirm the **K** gallery
and **L** shop inspection cameras.

![Garden temple above the inhabited vertical base](preview/hero.jpg)
![Five recessed streets joined by switchback stairs](preview/base.jpg)
![Distinct shopfronts, projecting signs and painted light](preview/shops.jpg)

The [full contact sheet](preview/sheet.jpg) also shows the straight base from all
sides, the shopping passage, recessed base streets and temple crown.
