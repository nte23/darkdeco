# THE GARDENS paint kit: the painter's cheat-sheet

This kit paints concept frames of THE GARDENS (the terraced concrete pyramid with hanging gardens)
in the game's flat painted style, in pure Python. You describe the place in **world metres**, pick a
camera, and the kit paints camera-facing flat polygons on a `layerkit.Kit`. The same world renders from
any camera. The target look is the owner's reference, `gardens/reference/concept_user.png`.

| file | what it is |
|---|---|
| `cam.py` | the one camera (shared contract: never pitches or rolls; looking down is a lens shift `v0`) |
| `gk3d.py` | the concrete: `Scene` (boxes, battered tiers, prisms, stairs, parapets, rails, floors, washes, exact painter's sort), `backdrop`, `near_slab`, the materials |
| `gkflora.py` | everything that is not concrete: palms, bushes, ferns, vines, flowers, planters, garden beds, uplights, shops, windows, lanterns, bollards, the cafe, the palm house, people |
| `proof.py` | the reference re-staged from kit calls only (close view and far view of ONE world) |
| `example_min.py` | the 40-line example at the end of this file |
| `measure.py` | the gate (palette and values, never form) |
| `compare.py` | a reference crop next to a render crop, at the same scale |
| `post.py` | post a frame to the owner's watch folder with a caption bar |

`tools/layerkit.py` is frozen: import it, never edit it. Run everything from the worktree root.

## 1. Imports

Every snippet below runs after this block (it is the setup the snippets share):

```python
import sys
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")
from layerkit import Kit
from cam import Cam
from gk3d import (Scene, Mat, backdrop, near_slab, CONCRETE, CONCRETE_DARK, FASCIA, FLOOR, STAIR, PARAPET,
                  NEAR, DEEP, RAIL)
import gkflora as gf

kit = Kit("city")                 # Kit("city", ss=1) renders about 2.5x faster for previews
cam = Cam((69.5, 12.4, 49.9), yaw_deg=-44.3, v0=462.0)
sc = Scene(kit, cam, lit_y=-1.5, black_y=-24.0)
```

World axes are the game's: **x east, y up, z south**, metres. North is -z.

## 2. Two camera recipes that worked

Both are in `proof.py` and look at the same world: the pyramid's main face looks south (+z), the
promenade is at y 0, five to eight tiers 6 m high step back 9 m each, and the axial stair climbs
north at x -5..5.

**Close 3/4 view from a neighbouring balcony** (the reference's view): camera south-east of the stair
foot, 12 m above the promenade, 70 to 150 m from the faces it sees. The main face recedes to the left,
the stairs climb up and to the right, and the summit sits at the top centre.

```python
close = Cam((69.5, 12.4, 49.9), yaw_deg=-44.3, f=1000.0, u0=836.0, v0=462.0)
# backdrop(kit, close, seed=2, viaduct_d=300.0, viaduct_span=(-120.0, 760.0), lift=110.0)
```

**Far hero view from about 300 m** (the whole piece in the haze, sky above): camera south-west, 52 m up,
yaw +22. The backdrop must be scaled down (`scale=0.55`), and its tower feet dissolve into the canyon
haze (`floor_fog=0.8`):

```python
far = Cam((-160.0, 52.0, 200.0), yaw_deg=22.0, f=1000.0, u0=836.0, v0=370.0)
# backdrop(kit, far, seed=2, viaduct_d=1100.0, viaduct_span=(-200.0, 560.0), viaduct_row=far.v0 - 12,
#          scale=0.55, floor_fog=0.8)
```

Hints for placing a camera:
- `yaw_deg` is degrees to the right of north (0 looks north, 90 looks east). With a south-facing main
  face, a negative yaw (camera south-east) makes the face recede to the left, as in the reference.
- A smaller `v0` raises the horizon and shows more ground. 420 to 470 fits a close view, 370 to 380 a
  far one.
- To aim, print `cam.project(p)` for key points (the stair foot, the temple door, a shop) and move the
  camera until they land where you want them. `proof.py` places them about like the reference: stair foot
  (470, 640) and summit (1000, 150).
- A dark near building that crops the frame edge must be square to the view. Build its footprint in
  the camera's own frame. See `near_pt()` and `NEAR_FOOT` in `proof.py` (its broad face is at depth 17 m,
  and its edge falls at u 190).

## 3. gk3d: the concrete

```python
sc.box(-40, 40, 0, 6, -60, 0, mat=CONCRETE, skip="tbn")   # x0 x1 y0 y1 z0 z1; skip faces t b n s e w (n = -z)
sc.tier((-21, 21, -30, -9), (-19, 19, -28, -11), 6, 14, mat=CONCRETE)   # battered (talud) frustum: bottom rect -> top rect
sc.prism([(50, 0, 60), (60, 0, 55), (55, 0, 45)], 30.0, mat=NEAR)        # vertical prism over a convex footprint
sc.floor(-40, 40, 0, 10, 0)                                # a walkable top: x0 x1 z0 z1 y
sc.stair((-5, 0, 7.5), (5, 0, 7.5), 6.0, 7.5, side_walls=True, wall_w=1.6, wall_h=1.0, wall_mat=PARAPET)
#   foot_a -> foot_b = the lower nosing line; climbs to the LEFT of a->b seen from above (west->east: north),
#   or along direction=(x, z); returns {top_a, top_b, dir, n_steps}
sc.stair((-104, -14, 12.4), (-104, -14, 16.4), 14.0, 17.0, side_walls=False, direction=(1, 0))  # open profile
sc.parapet((-40, 6, -0.2), (-8, 6, -0.2), h=1.0, t=0.4)     # side -1/0/+1: band left / centred / right of p0->p1
sc.rail((-40, 0, 9.85), (40, 0, 9.85), h=1.1, post_m=2.15)  # thin dark railing (top rail, mid rail, posts)
sc.quad([(-1.9, 0, 0.05), (1.9, 0, 0.05), (1.9, 4.8, 0.05), (-1.9, 4.8, 0.05)], ("#c57d3f", "#f3ab52"), kind="glow")
#   any planar convex polygon; kind wall|top|under|glow; a Mat is shaded by its normal, a fill is used as is
sc.wash((14, 1.4, 1.6), 9.0, 1.4)                          # painted warm light: point, reach m, strength
st = sc.flush()                                             # sort and paint; call once, after all solids
u, v, d = sc.at((0, 0, 7.5))                                # screen point and depth of a world point
```

`Scene(kit, cam, haze=1.0, light_yaw=None, lit_y=None, black_y=None, split_m=7.0, haze_from=60.0,
lips=True, lip_px=1.3, step_px=3.4)`. Values that worked: `split_m=6.0`, `lit_y` just below the lowest
level that should stay lit (`-1.5` under a promenade at y 0), `black_y` 20 to 25 m lower.
- **Light**: by default it comes from the picture's left and a little from the scene
  (`cam.yaw + 315`). Faces turned strongly left are the warm-grey lit side, faces turned to the camera
  are mid slate, faces turned right are dark slate. Battered faces (`tier`) look up and lighten. Walls
  below `lit_y` fall to `DEEP` (#10191e) by `black_y`.
- **Lips**: every visible top edge gets a 1.3 px light lip automatically, which is how the
  reference's terrace edges read.
- **Stairs** are stylised: each riser is at least `step_px` tall on screen (no moire). Light treads
  (#67625b) and dark risers.
- `flush()` returns `{"faces", "pieces"}` and sets `sc.stats_order = {"pairs", "cycles"}` (cycles
  should be 0).

**Materials** (`Mat(name, lit=(top, foot), shade=(top, foot), top=(far, near), under, slope, foot_dark)`;
`mat.tinted("name", k)` scales every colour). Measured on the reference:

| Mat | lit side | camera-facing / shade | tops (floors) | use |
|---|---|---|---|---|
| `CONCRETE` | #4c4a48 .. #42413f | #232b31 .. #1d252b | #3c3f41 .. #35393c | tier walls, temple, piers |
| `CONCRETE_DARK` | #403f3f .. #363839 | #1f272d .. #1a2227 | #36393b .. #303436 | edge slabs, piers under the promenade |
| `FASCIA` | #353d3f .. #2e3638 | #243036 .. #1d282e | #3b3c3a .. #363737 | walls under terraces, bridge decks |
| `FLOOR` | (floors) | | #3e4142 .. #373b3d | walkable tops |
| `STAIR` | risers #43423f | #2b3135 | treads #67625b .. #5f5a54 | stairs |
| `PARAPET` | #55524f .. #4b4948 | #2c3338 | #57544f .. #504d4a | stair side walls (light sloped tops), portal |
| `NEAR` | #18242b | #0f161b | #1a2328 | the near-black neighbouring tower that crops a frame edge |

Other constants: `DEEP = "#10191e"`, `RAIL = "#16191b"`, `BEHIND = 10000.0` (backdrop z offset).

**Backdrop and near slab** (screen space):

```python
backdrop(kit, cam, seed=2, viaduct=True, train=True, viaduct_d=300.0, viaduct_span=(-120.0, 760.0),
         viaduct_row=None, behind=True, lift=110.0, scale=1.0, floor_fog=0.0)
near_slab(kit, side="left", width_px=200, windows=3, d=16.0, seed=0)   # legacy screen-space slab
```

`backdrop` paints the sky with its streaks, the haze backstop, four layers of far deco towers, two hero towers and the
viaduct with the streamliner. With `behind=True` everything sorts behind the place. `lift` raises the
tower tops in px (110 makes the sky a band above the city, as in the reference). `scale` shrinks the
towers for far views (0.55 from 300 m). `floor_fog` dissolves their feet into the haze. Prefer a world
`sc.prism(..., mat=NEAR)` with `gf.window` and `gf.vines` to `near_slab`: the slab is screen space and
does not follow another camera.

For `scale` below 0.8 the far city is now drawn as a few loose clusters of towers of clearly varied
width (thin shafts to broad slabs) in four haze layers, with blunt setback crowns and plain haze
between the clusters, instead of the dense layers that read as a palisade. No parameters changed,
`scale=1.0` is pixel-identical to before, and no tower rises above the old height envelope, so far
views need no workaround.

## 4. gkflora: plants, shops, glass, light, people

All take `(kit, cam, ...)` and world points. Plants are flat cut-outs facing the camera at their base
point. Planters, awnings, washes, umbrellas and the palm house are true 3D polygons.

```python
gf.palm(kit, cam, (-20, 6, -4), 9.0, kind="feather", lit=0.75, seed=1, lean=0.4)   # feather | fan | banana
gf.uplight(kit, cam, (-20, 6.1, -3.5), 3.0, 0.8)           # the concealed warm light at a plant's foot
gf.bush(kit, cam, (-16, 6, -4), 2.2, 1.6, lit=0.8, seed=2)   # base, width m, height m
gf.fern(kit, cam, (-13, 6, -3.5), 1.2, lit=0.8, seed=3)      # base, radius m
gf.flowers(kit, cam, (-11, 6.6, -3.2), 0.9, seed=4)          # a small red cluster (the only red off the sky)
gf.vines(kit, cam, (-40, 0, 10.05), (-10, 0, 10.05), drop_m=(1.2, 6.5), seed=5, density=0.8, lit=0.55)
gf.planter(kit, cam, (38.6, 0, 1.6), (39.9, 0, 1.6), h_m=1.0, depth_m=1.3)
gf.garden_bed(kit, cam, (-38, 6, -0.15), (-12, 6, -0.15), depth_m=1.8, seed=6, palms=2, lit=0.8,
              palm_h=(6.0, 9.5), vine_drop=(1.5, 5.5))      # front edge ON the terrace edge: vines hang over the wall
gf.garden_bed(kit, cam, (-92.85, 6, -10), (-92.85, 6, -22), depth_m=1.6, palms=1, facing=(-1, 0))  # side terrace, faces west
gf.shopfront(kit, cam, (8, 0, 0.02), (20, 0, 0.02), height_m=3.6, awning="maroon", inside="cafe", door=False,
             lamp=True, seed=1, wash=False)                 # awning maroon|slate|None; inside display|cafe|figures|empty
gf.window(kit, cam, (24, 3.6, 0.02), (1, 0, 0), w_m=1.3, h_m=2.6, lit=True, seed=2)   # bottom-left, along-wall vector
gf.lantern(kit, cam, (6.5, 2.6, 0.3), 0.6)                  # centre point
gf.bollard(kit, cam, (-5.6, 1.25, 7.8), 0.9)                # foot point
gf.umbrella(kit, cam, (13, 6, -4.5), 1.5)                   # foot of the pole
gf.cafe_table(kit, cam, (13, 6, -4.5), seats=2, seed=0, occupied=0.7)
gf.glasshouse(kit, cam, 16, 52, -17.4, -10.0, 12.0, wall_h=12.0, axis="x", bays=9, seed=4)  # x0 x1 z0 z1 y0
gf.person(kit, cam, (2, 0, 5), "walker", flip=True)          # walker | bridge | stairs | counter (seated)
```

Values that worked in `proof.py`:
- Palms on terraces: 8 to 12 m high, `lit` 0.7 with an `uplight` at the foot. Bed palms `palm_h=(6, 9.5)`.
  Palms seen against the sky or a lit glass wall: `lit` 0 to 0.3 (silhouettes).
- Beds: `depth_m` 1.6 to 1.8 and `lit` 0.8 to 0.85. Put the front edge 0.15 m inside the terrace edge so the
  vines fall down the wall below. Use `vines=False` for beds that do not stand on an edge, otherwise the vines hang onto the floor.
- Vines along a promenade edge: `drop_m=(1.2, 6.5)`, `density=0.8`. Vines on a near building's ledge:
  `drop_m=(0.8, 3.2)`, `density=1.6`, `lit=0.35`.
- Shops: 7 to 10 m wide, with one big cafe of 17 m (`height_m=4.2`, maroon awning, `door=False`).
  Shops are lit; residents' windows are tall pairs, `w_m=1.0..1.5`, `h_m=2.6..3.6`, about 3 in 4 lit.
  Keep them few, never in grids.
- Palm house: `wall_h` 12 m on a 7 to 8 m deep terrace, 9 bays over 36 m. A second, taller vault can stand
  one terrace up (`halo=False`).

Helpers: `gf.hz(colour, d, k=1.0)` (aerial perspective toward #3d5361), `gf.haze_amount(d)`,
`gf.set_haze(color=None, length_m=None, d0=None, max_amount=None)`, `gf.leaf_ramp(b)` (foliage colour for
brightness 0..1), `gf.quad3d(kit, cam, pts3, fill, z=None, zoff=0.0, at="mean"|"min"|"max")`, and
`gf.stroke3d(kit, cam, pts3, w_m, colour, min_px=0.7)`. Colour constants: `HAZE`, `LEAF`, `LEAF_BACK`,
`CONC`, `WARM`, `AWNING`, `FLOWER`, `UMBRELLA`, `INK`.

```python
gf.quad3d(kit, cam, [(0, 0, 0), (2, 0, 0), (2, 2, 0)], gf.hz("#904846", 80.0), at="min")
gf.stroke3d(kit, cam, [(0, 3, 0), (10, 3, 0)], 0.06, "#16191b")
print(gf.leaf_ramp(0.8), gf.hz("#454546", 500.0), round(gf.haze_amount(500.0), 2))
```

## 5. Palette (measured on the reference)

| what | colours |
|---|---|
| concrete, camera-facing and in shade | slate #21272d .. #2c3337 .. #263037 (this is most of the building) |
| concrete, lit side and battered faces | #454546 .. #53504f .. #5b5754 |
| concrete washed by lamps | #5a5049 / #6e5e50 / #745d4e |
| walls far below the lights | #10191e |
| foliage | shadow #252c1f .. #2c3221, mid #343924, uplit #494b27 .. #636129 .. #867f2d; fronds against light #1f2726 |
| warm light | #825c37 / #ab7442 / #e59949, hot cores #eba04c / #fcd16f, shop interiors about #dd873f, glass glow #a57844 |
| red | sky #7e4244 with darker streaks; awnings #6a3d39; flowers #904846 (dim #553127). Never stone. |
| haze | canyon #3d5361 .. #394f5e, far towers #21323e |

## 6. Painter's order: what to know

- Each part sorts by its own depth `z` (far first). Ties keep call order. It does **not** matter whether
  you call `sc.flush()` before or after the gkflora calls. Every part carries its depth.
- gk3d cuts faces into pieces (`split_m`) and orders overlapping pieces by an exact plane test. Each piece's z is
  its true depth, nudged only where the order needs it. **Floors sort at their far edge**, so anything
  standing on a floor (plants, planters, people, cafe tables) always draws over it.
- gkflora sorts a plant at its foot. Long things are cut so that each piece sorts at its own depth:
  `garden_bed` builds `seg_m` (4.5 m) segments, and `glasshouse` sorts per bay (its glowing body sits behind
  everything in that bay, its front bars at the bay's near edge). Keep a single `shopfront` under about
  17 m. It sorts at its nearest corner.
- Things fixed **on** a wall (shops, windows, lanterns) sort 0.01 m in front of the wall's nearest corner.
  Their wall must have its face at that line (`z + 0.02` in front of a south wall is right).
- **Light on floors in a Scene: use `sc.wash`, and call `shopfront(..., wash=False)`.** The shop's own floor
  wash sorts at the wall line, so the floor pieces in front would cover it. `sc.wash` is painted onto
  every face piece it reaches, in the right order.
- Things seen from behind: give `planter` / `garden_bed` a `facing=(x, z)` (the outward normal of the
  terrace edge). Without it the trough is built away from the camera, which is wrong for a bed along an
  edge you see from the inside.
- The backdrop always sorts behind (`behind=True`). Do not put world parts beyond 10 km.

## 7. Haze

- gk3d uses the game's city fog counted from `haze_from = 60 m` (the measured colours are already the
  on-screen colours at the reference's distance). gkflora's `hz` uses the same curve (`d0 = 60`, 900 m
  length): about 4 % at 100 m and 0.4 at 500 m. **If you change one, change the other** (`gf.set_haze(...)`).
- Self-lit things (windows, lamps, glass) take partial haze (k 0.3 to 0.6), so they cut through.
- From 300 m the pyramid turns pale slate with warm points. That is right. Keep a dark foreground (a roof, a
  near tower) in a far view, or the frame has no near-black and fails the hero gate.

## 8. The gate

```
python gardens/concepts/measure.py IMAGE.png --profile place     # close views (bands round the reference)
python gardens/concepts/measure.py IMAGE.png --profile hero      # far views
python gardens/concepts/proof.py --compare IMAGE.png             # reference and frame stacked + side by side
python gardens/concepts/compare.py IMAGE.png "560,440,1100,760" "300,420,840,740" OUT.png --h 420
python gardens/concepts/post.py IMAGE.png WHO "honest caption"
```

The gate checks palette and values only. Passing it says nothing about form. Always judge the frame next to
the reference. Do not use `tools/style_check.py` (the reference itself fails it).

Last results (`proof.py`): the close view passes `place` with warm 11.7, green 9.3 (band to 9.5:
more foliage area fails it, because even shadow leaves count as green), teal 50.1, median 0.212 and 101 edges
per row (the reference has 221). The far view passes `hero`. Its warm (1.8, band 1.5), edges (45, band 40)
and flat tiles (23.1, band 24) are close to their limits.

## 9. Known limits and traps

- **Speed**: the proof's close view is about 55 000 parts and takes 1.5 to 3.5 min at `ss=3` and 1 to 1.5 min at
  `ss=1`. The pair loop of the sort is pure Python: keep `split_m` at 6 or more for big scenes.
- **Seeds**: any int works (negative seeds wrap).
- **Vines** need their edge: `vines()` hangs from the line you give, whatever is under it.
  `garden_bed(vines=True)` hangs them from the trough's front edge. Put that edge on the terrace edge.
- **Above eye level** you cannot see a terrace's floor. Its beds show only their fronts, and the vines and
  palms above them.
- **Glass is transparent**: the palm house's glow hides what stands behind it, and its bars do not.
  Nothing in front is hidden by glass.
- **Stairs** show at most `px(rise)/step_px` steps. From far away a flight is a few chunky steps. Under
  1.4 px per riser it turns into a sloped band.
- **The backdrop is screen space**, tuned for `v0` 370 to 470. Use `lift`, `scale` and `floor_fog`. Its tower
  field is a bit regular in far views.
- **Planter tops** only draw when the camera is above them.
- **Shops on battered walls** are not supported (they need a vertical wall).
- `near_slab` is screen space. For a frame that must hold from another camera, build the near tower in
  world metres (`proof.py`: `NEAR_FOOT`, `near_pt`).

## 10. A minimal runnable example (`example_min.py`)

A terrace with a shop, a garden bed, a stair and the backdrop (about 20 s):

```python
import sys
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/tools")
sys.path.insert(0, "C:/code/darkdeco/.claude/worktrees/gardens/gardens/concepts")
from layerkit import Kit
from cam import Cam
from gk3d import Scene, backdrop, CONCRETE, FASCIA, PARAPET
import gkflora as gf

kit = Kit("city")
cam = Cam((30.0, 9.0, 40.0), yaw_deg=-35.0, v0=430.0)        # 9 m above the terrace, looking north-west
backdrop(kit, cam, seed=2, lift=60.0)                        # sky, far towers, viaduct (always behind)

sc = Scene(kit, cam, lit_y=-1.0, black_y=-20.0)               # walls below the terrace fall to near-black
sc.floor(-40, 40, 0, 10, 0)                                  # the terrace (y 0), its front edge at z 10
sc.box(-40, 40, -30, 0, 9.6, 10, mat=FASCIA, skip="tbn")     # the wall under it
sc.box(-40, 40, 0, 7, -60, 0, mat=CONCRETE, skip="tbn")      # the next tier: its south wall at z 0
sc.floor(-40, 40, -60, 0, 7)                                 # ... and its roof terrace
sc.stair((-3, 0, 7), (3, 0, 7), 7.0, 7.0, wall_mat=PARAPET)  # climbs north from z 7 to the wall line
sc.rail((-6, 0, 9.85), (40, 0, 9.85))                        # thin railing where no bed guards the edge
sc.wash((14, 1.4, 1.6), 9.0, 1.4)                            # the shop's warm light on floor and wall
sc.flush()                                                   # sort and paint the solids

gf.shopfront(kit, cam, (8, 0, 0.02), (20, 0, 0.02), awning="maroon", inside="cafe", door=False, wash=False)
gf.window(kit, cam, (24, 3.6, 0.02), (1, 0, 0), w_m=1.3, h_m=2.6)
gf.garden_bed(kit, cam, (-30, 0, 9.85), (-8, 0, 9.85), depth_m=1.6, palms=2, lit=0.85, seed=4,
              palm_h=(6.0, 8.0), vine_drop=(1.5, 4.0))                    # vines hang over the terrace edge
gf.garden_bed(kit, cam, (-30, 7, -0.15), (-6, 7, -0.15), depth_m=1.6, palms=1, lit=0.8, seed=9)
for k in range(2):
    gf.bollard(kit, cam, (-3.8 + 7.6 * k, 1.2, 7.3), 0.9)
gf.person(kit, cam, (2, 0, 5), "walker")
gf.person(kit, cam, (-1, 3.5, 3.5), "stairs", flip=True)
gf.person(kit, cam, (12, 0, 3), "walker", flip=True)
kit.render("C:/code/darkdeco/screenshots/gardens/_work/example_min.png")
```
