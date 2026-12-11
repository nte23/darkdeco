# THE GARDENS: plan data

The files `plan_compact.json`, `plan_mid.json` and `plan_broad.json` hold the mountain's plan, one per width
preset. They are written by `gardens/tools/export_plan.py` from the concept model
`gardens/concepts/spiral2_model.py`. The model is the only place where the geometry is worked out. The game
reads these files through `gardens/plan.gd`. Do not edit them by hand. Re-export instead.

## Re-export and check
    python gardens/tools/export_plan.py --preset all --verify      (all three presets, then the proof)
    python gardens/tools/export_plan.py --preset mid               (one preset)
    python gardens/tools/export_plan.py --preset mid --verify-only (check the file on disk against the model)
The exporter runs the model's `validate()` first and writes nothing if it fails. The verify mode rebuilds the
walkable surface and the solid from the JSON alone, then compares them with the model at seeded random points.
It also checks the counts, and that the model file has not changed since the export (sha256 in `about`).
Each run takes about 15 to 30 s per preset. It never starts Godot.

## Conventions
- Units are metres, degrees and seconds. Floats are rounded to 0.0001.
- Local axes: the origin is the plinth centre, x is east, z is SOUTH (+z is the city face), y is world height.
  World x = local x + `site.world_centre.x`. World d = `site.world_centre.d` - local z.
- A plan rect is `[x0, x1, z0, z1]`, with x0 <= x1 and z0 <= z1. A point is `[x, y, z]` or a plan `[x, z]`.
- Face frame: on face f (S, W, N, E), `a` runs along the walking direction and `r` is the distance out from
  the centre. `a = a_of_xz[f] . (x, z)`, `r = r_of_xz[f] . (x, z)` (see `face_frame`).
- Levels: `m` 0..45. Level 0 is the L2 ring, level 45 the summit (568). Tier m is the solid between levels m and m+1.
- Street k 0..19 is strip id `S<k>`, and k 20 is `SUMMIT_S`. Faces in walking order are S, W, N, E (clockwise).
- Names are the model's own (strip ids, hall ids A B C, lift ids, floor ids such as `HALL_A`, `HALT`, `RING`).

## Top-level keys
| key | shape | meaning |
|---|---|---|
| about | dict | preset, model file, mtime, size, sha256, export time, the validate line, units, axes, the layer heights L1..L8 the model assumes, and the same heights read from `openworld/plan.gd` with a match flag |
| params | dict | the model's MODEL["params"]: street depth, batter, ring, ledge depth per face, clear walk, levels |
| constants | dict | the model's named constants: stair rules, band, hall widths and sides, fin, slot, halt, portal, piers, towers |
| levels | dict | `lv[m]` heights; per face `street[m]` (bool), `tread[m]` (depth, null at the top), `edge[m]` (outer edge distance), `foot[m]` (riser foot), `a_extent[m]`; `street_m[k]` |
| face_frame | dict | faces, the a/r formulas as 2-vectors, outward normals, walk directions, previous and next face |
| site | dict | world centre (x, d), the local-to-world formula, the foot in world x and d, the city edge's local z |
| footprint | dict | plinth top at L2, plinth foot, summit rect at L8, base and summit size, inset and slope per face |
| plinth | dict | `top` rect at y1 (L2), `foot` rect at y0 (-150), ground y; a battered block |
| market_ring | dict | the RING floor (four rects at L2), its depth, the indexes of the ring shops in `shops` |
| strips | list of 21 | street strips: face, lap, m, y, r (inner, outer), a range, `a_level` (where the level part starts), `level_rect`, `zone`, the corner block's `stair` (flight block) and `flight` (a0, a1, y0, y1, r_out, stair_r, planter_r) |
| corner_flights | list of 21 | each corner block explicit: every flight (`a`, `y`, risers, plan `rect`) and landing (`a`, `y`, `rect`), the stair, side-wall and planter r ranges, the block rect, the planter-top rule |
| cells | list | the stepped mass: one convex piece of tier m each. `bottom` rect at `y0`, `top` rect at `y1`; the faces lean linearly from bottom to top (that is the batter). `skip` names the faces not to draw (b bottom, n s e w sides shared with a neighbour); `ij` is the cell's grid index in its tier |
| exposed | list | cut walls between neighbouring cells: four `pts` and the outward normal `n`. Draw them; they close the steps |
| cuts | list | what splits the tiers: kind (notch, hall, bay, band), id, face, a0..a1, tiers m0..m1, and `dist_by_m` = [m, bottom, top] distance of the cut face per tier |
| bands | dict | public stair bands: centres per face (`at`), `runs` (id, face, a, the streets it stops at, top), width, clearance |
| stairs | list | every stair group: corner, palm well, halt, band (one per segment between stops) and residents' core; from and to floor ids, flights, risers, run, landing, slope, length, where |
| halls | list of 3 | halls A, B, C: x, y0, y1, z_front, z_back, z_vault, gable (half-round on straight sides), vault, shoulders, fins, spandrels, `tier_cut` as [m, half-width] pairs, lift and light courts, bridge, lift, well, galleries (rects and palms), floor palms, doors, back hall |
| halt | dict | the terminus inside hall A: platforms, concourse, buffers, train, portal, east gallery, stair, lift; railway text |
| rail | dict | the viaduct: track x, deck y, polyline, end z (piers are in `piers`) |
| piers | list | viaduct piers: z, z range, twin legs, crosshead, y0..y1, where |
| railway | dict | the switch: flag name, default on, not decided, the paths of every railway piece, what stays without it |
| crown | dict | guild hall (`temple`: rect, roof, podium, door, shell, clock), observatory bar, lookout, summit lift bay, summit rect |
| towers | list | the west and east lift towers: rect and top |
| bridges | list | Tower Bridge, High Bridge, ring stubs, L4 footbridge, hall bridges: rect, y, beam depth, from and to |
| berths | list | speeder jetties and the two summit pads |
| solids | list | extra solids with rect and y0..y1: towers, guild hall, podium, bar, fins, shoulders |
| lifts | list of 7 | id, foot point `at`, door `normal`, two stops (floor id and y), shaft and cab sizes, speed, travel time |
| floors | list | every walkable floor id with y and rects (ring, streets, halls, halt, tower galleries, lookout, jetties) |
| laps | dict | the programme per lap (keys "0".."6"): name, use, shop kinds and cluster rules |
| shops | list | shop fronts: floor, lap, face, kind, p0 and p1 on the riser foot (null for the shops inside halls), width, height |
| homes | list | home groups per ledge and villa street: face, m, y, kind, count, storeys, lit share |
| ledges | list | garden ledges: face, m, y, a range, outer edge r, depth, rect, kind, riser above, and the planter strip (`planter_w`, `planter_rect`) |
| street_planters | list | the 1.15 m planter edges along every street's outer edge, as boxes (x, y, z ranges) |
| gardens | list | planted areas: floor, kind, area in m2, palm count, public or private |
| signs | list | THE GARDENS (lines and letters), MARKET, NORTH HILL, and a numeral at the foot of every corner |
| landmarks | list | named places with a point |
| cameras | dict | hero, front, place, place_alt: pos (local), yaw, f, v0 (the concept painter's camera, not Godot's) |
| routes | list | walking routes with length and lift seconds, from the model's route_lengths() |
| massing | dict | sizes that only the model's drawing code knew (vault overrun, portal frame, slab depths, sign frame) |
| surface_rules | dict | how the walkable surface is read from the data (order of lookups, stair width, planter raise) |
| counts | dict | cells, exposed walls, cuts, flights, bands, halls, lifts, shops, homes, ledges, piers, palms and more |

## After model round 4 (walk structure) and round 5 (crown, railway, viaduct)
A file exported from a model that has these tables carries the keys below. A file from an older model simply
lacks them (the exporter tolerates both). All of them are the model's own names, in metres, local axes.

    python gardens/tools/export_plan.py --preset all --verify --model-dir gardens/concepts/next --out-dir DIR
`--model-dir` exports another copy of the model (`about.model_file` names it), `--out-dir` writes somewhere other
than `gardens/data`, `--no-game` skips the game hook. After each export the exporter calls
`gardens/tools/plan_game.py`'s `run(preset, verify=..., data_dir=...)`, which adds the key `game` (see that file).

| key | shape | meaning (after model round 4) |
|---|---|---|
| constants (added) | dict | riser_min, riser_max, slab (0.45), band_spine, band_back, band_mid, head_lintel, clear_under (2.6), clear_open (5.5), well_w, well_off, well_pass_w, well_door_h, public_min_len (24), public_min_walk (1.75), private_from_y (480), join_max (20), band_max; crown: temple_hw, summit_forecourt, guild_risers, guild_sill, guild_run, guild_apron, podium_out, temple_batter, temple_y1, door_h, summit_walk_w, sign_h, sign_y, sign_z, crown_min_w, slopes_round4; railway_default, railway_on; viaduct_span, viaduct_spring, viaduct_crown, viaduct_parapet, frame_head_y, foot_spring_drop, canyon_pier_x, pier_bans [z0, z1, name]; lift_wall, shoulder_slice |
| bands.runs | list | now one per band stack, with `kind` (band, link, ledge link), `foot` and `head` {level, y, at}, `added`, `lanes` {A, spine, B} as a-ranges, `m0`..`m1` (tiers foot..head-1), `top` (a street or a ledge such as `L26`); `layout` is in `band_stairs` |
| band_stairs | list | the same runs with their `layout`: `intervals` (per m: y, rise, flights, risers_per_flight, riser, tread, run, slope_deg, front_r, back_r, lane_length, depth), `trims` as [m, distance] pairs (the tier is cut back to this distance from the centre), `columns` (head cavity and door), `door` {rect, y [bottom, top], width}, `head_wall_r`, `rock_pieces` (pieces that are the rock top itself: listed, never built), `piece_count` (its pieces in `band_pieces`) |
| band_pieces | list | every solid band piece: kind flight, landing, spine, parapet or lintel; `rect`, `y0`, `y1`, `lane`, `m`, `band`, `role` (foot, ledge, head, way in). A flight also has `axis` (x or z), `y_at_lo`, `y_at_hi` (the stair line's height at the rect's low and high coordinate on that axis), `slab`, `risers`, `riser` |
| band_stacks, band_added, public_segments | lists | the model's band placement tables (face, a, lo, hi), the stacks added for reach, the public segments used to place them |
| well_pieces | list | the palm wells' flights and landings in the shape of band pieces, with `hall` and `turn` |
| wells | list of 3 | `halls[i].well` with `hall`: rect, y, lane, turn_rise, turns, flights, landings, `passages` (id, rect, y, tiers, to), columns, lintels, `exit` (kind door: to S16, y, door {x, z, y}, passage; or kind stairwell: to HALL_B / HALL_C, y, rect, landing), void, `shaft` {rect, y}, parapets (text), stair |
| columns | list | plan rects removed from whole tiers m0..m1: kind well shaft, well passage, well door, band head cavity, band head door, corner trench. `cells` already have them cut out |
| lintels | list | lintels over well doors (rect, y0, y1, kind lintel) |
| court_bridges | list | short slabs across a court's mouth so a public run is reached: kind landing, role court bridge, rect, y0, y1, face, m, span, a, from |
| band_parapets | list | where a private run meets a band landing or junction: at (band), run (ledge id), y, a, face, h 1.1, rect |
| ledges (added keys) | list | `id` (LEDGE_<face><m>_<n>), `public`, `access` (text), `planter` (now the model's own planter width; `planter_w` follows it), `clear_walk`; optional `passage`, `cut_off` |
| public_runs, cut_off_runs | lists of ids | the public ledge runs; the runs closed because no stair can reach them |
| walk_graph | dict | `edges` [a, b, how], `start` RING, `lifts` off, `railway` off, `targets`, `unreached` (must be empty), `reached` (every node the search reaches) |
| railway | dict | now the model's switch: `flag` (the model's env name SPIRAL2_RAILWAY), `default` **false**, `on` (the state this file was exported in), `decided` false, `pieces` (id, kind, what, the model's `path`, and `data_path` = where it is in this file; PLATFORMS_OUT carries `rects`), `stays`, `galleries_off`, `railway_signs` (indexes into signs), `game_rule` |
| viaduct | dict | `deck` {x, y, parapet_y, z}, `arches` [{z, x, span, kind segmental / round / girder, spring_y, crown_y, spandrel_to, parapet_y}; a girder has y instead], stations, pier_depth, span_max, springing, crown. Railway only. Its piers are the top-level `piers` (now kind pier or frame, y0, y1, legs, crosshead [x0, x1, y0, y1]) |
| footbridge_piers | list | FOOTBRIDGE_L4's own masonry piers (id, z, z_range, x, y0, y1): built in both states, also in `solids`. `bridges` FOOTBRIDGE_L4 gains `piers`, `arches` and `railway` false |
| gallery_columns | list | the columns under hall A's platform galleries (id, rect, y0, y1): both states, also in `solids` |
| crown (added) | dict | `temple` gains rect_top, batter, portal, steps, forecourt, shell.proj, clock.z; `summit_garden` (pieces: id, kind tea pavilion / basin / pergola / fan-palm bed, rect, y0, y1, palms; also in `solids`), `summit_paths`, `summit_grid` (the 1 m grid; the occupancy itself is not exported), `trench_parapets` (also in `solids`), `trench` (corner 20), `guild_steps`, `forecourt`, `sign_letters` |
| corner_flights[20] | dict | `screened` true: corner 20 runs in a trench; its block is the stair part only (`side_wall_r` and `planter_top` null), with `trench` |
| solids (added) | list | the battered TEMPLE has `rect_top`; TEMPLE_PORTAL, PODIUM, the trench parapets, the summit garden, the gallery columns and the footbridge piers are solids |
| lap5 | dict | lap 5's programme, the indexes of its shops (pavilions and kiosks), their kinds and floors, `ledges_private_from_y` |
| counts (added) | dict | band_stairs, band_pieces, band_rock_pieces, band_flights, band_landings, well_pieces, well_flights, columns, lintels, court_bridges, band_parapets, public_runs, private_runs, cut_off_runs, walk_edges, walk_targets, walk_unreached, viaduct_arches, footbridge_piers, gallery_columns, summit_garden, trench_parapets, railway_pieces, lap5_shops |

The surface rule changes with these files (`surface_rules.order`): after the corner blocks and the hall bridges, the
surface is the MAXIMUM of the cell top (or the plinth) and the top of every piece in `surface_rules.extra_pieces`
(band_pieces, well_pieces, lintels, court_bridges) whose rect holds the point. A flight's top runs linearly along its
axis from `y_at_lo` to `y_at_hi`; any other piece's top is `y1`. In the solid, a flight is the band from top - slab
to top, any other piece the box y0..y1, and a battered solid narrows from `rect` at y0 to `rect_top` at y1.

`--verify` on such a file adds: 5,000 points weighted by area on every band and well flight and landing (surface and
3D solid against the model), the counts of the new tables, the railway default, the walk graph (nothing unreached,
every public run reached), and a mutation test: one band landing raised 0.3 m in memory must be flagged.

## Reading the walkable surface (what `--verify` proves)
In this order: (1) a corner block, if the point is inside its a range and between the street's inner edge and
`r_out`. Within `stair_w` of the inner edge use the flights and landings; beyond it use the sloped planter top.
(2) A hall bridge rect. (3) Cells from the highest tier down: the first whose `top` rect holds the point gives
`lv[m+1]`. (4) The plinth top gives L2. The rect tests use a 1e-6 m tolerance.

## What the game must NOT assume
- Integers arrive as floats in GDScript's JSON. Cast `m`, `k`, counts and indexes with `int()`.
- The halls' `tier_cut` is a list of [m, half-width] pairs, not a dict.
- Do not rely on the order of lists (cells, ledges, shops, stairs). Find things by id, face and m.
- Cells are not one per tier. A tier can have hundreds of cells, and their number changes with every model fix.
- The surface over a hall is its floor, not the glass vault. The vault, the fins and the shoulders are in
  `halls` and `solids`, not in the surface.
- Corner flights are true ramps per flight (risers are not separate steps). Build the risers from `risers`.
- In files from before model round 4, the stair bands' scissor flights have no plan positions inside the groove
  beyond the band's `a` and width. After round 4 every flight, landing, spine and parapet is in `band_pieces`.
- The model rounds corner flight runs to 1 mm, so a block's last flight can end up to 1.4 cm from `a_level`.
- Nothing is fixed between presets or exports: hall widths, band positions, cell counts and the site all move.
  Read every number from the file. The site in the open world is not decided.
- The railway is optional (`railway.decided` is false). Everything listed in `railway.pieces` must switch off
  with one flag, and hall A must still work. After model round 5 the default is OFF (`railway.default` false);
  `railway.on` says which state the file was exported in (floors HALT differs between the two).
- `cameras` are the concept painter's cameras (f in pixels, v0 a pixel row), not Godot camera settings.
- Heights assume the open world's layer heights in `about.layers`. Check them against `OpenPlan.layer_y()` at
  load: if `about.openworld_layers_match` was false, or the game's layers differ, refuse to build.
