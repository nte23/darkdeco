# The port (round 3): the dive's final cut moved from the lab into the real scene

Source: `getaway/lab/dive_final.gd`, `dive_final_paint.gd`, notes `dive_final.md` (the lead deletes the lab folder).

## Where each thing lives now
| what | file | names |
|---|---|---|
| the cuts S19..S28 | `getaway/timeline.gd` SHOTS | S19 BRINK 32.00, S20 DROP 33.30, S21 NOSE1 34.25, S22 FALL1 35.20, S23 LEDGE 37.85, S24 FALL2 39.30, S25 NOSE2 40.92, S26 pull-up chase 43.30, S27 scene 1 45.60, S28 hand-over 47.10 |
| the seven dive cameras | `getaway/shots.gd` pose(), branches "S19".."S25" | helpers at the end of the file: `_fall`, `_pin`, `_carlook`; constants `Z_LINE1` -57.0, `Z_LINE2` -50.5, `DIVE_HEAD` |
| the old S25/S26/S27 cameras | `getaway/shots.gd` | now "S26", "S27", "S28", code unchanged |
| the grade per shot | `getaway/mood.gd` GRADE "S19".."S25" | ease 0 (hard on the cut) |
| the thinned fog of the down shots | `getaway/mood.gd` `_dive(c)`, `_dive_fog_back()` | `DIVE_T0` 32.0, `DIVE_T1` 43.3, `DOWN_SHOTS` S20 S22 S24, `DOWN_FOG_DENSITY`, `DOWN_FOG_BELOW`, `DOWN_FOG_MAX` |
| the proscenium polygons | `getaway/mood.gd` `_dive_polys(shot)`, `_draw_dive_frame()`, Control `dive_frame` (DiveFrame) on mood's layer 90 | `DIVE_INK` #0d141a |
| veils, lip lamps and bands, LEDGE halos | `getaway/ext/ext.gd` (module id ext) + `getaway/ext/ext_paint.gd` | `VEILS`, `LIPS`, `HEAD_R`, `LAMPS`, `DOWN_SHOTS`, `HALO_SHOTS := ["S23"]`; root node `GetawayExt` under `d.stage.fx_world` |
| the board's labels and city modes | `getaway/tools/shots_board.py` LABELS, CITY | |

## Differences from the lab
- The lab put its frame polygons on its own layer 89; they are now on mood's layer 90 (both under the post filter at 100; nothing else draws between).
- The lab overrode c.cam after fx ran, so fx's streaks were drawn from the old cameras; now fx sees the real dive cameras.

## Checks (frames in `screenshots/getaway_work/port/`, compare script `cmp.py` there)
- shots_events.py: 0 flags. No SCRIPT ERROR / Parse Error at t 8 (hall), the dive stills (city) and 51.9 (hand-over).
- Stills `p_t*.png` (default modules, lite, all hit) vs the lab's `dive_final/b_t*.png`, share of pixels off by > 8:
  32.90 0.82 %, 33.80 0.78 %, 34.75 3.35 %, 36.20 0.62 %, 38.60 0.64 %, 40.20 0.78 %, 41.90 6.57 %. Camera, tower,
  city, fog, grade, veils and frame polygons match. Over 1 % (34.75, 41.90, seen in `diff_p_b_t*.png`): the pale streaks
  (now from the real camera), the car's lamps, beams and grille, and the driver's pose. The car and cast owners changed
  those files this round; the lab frames are older.
- 44.5 (S26) with the default modules = the same still with `--gw-mods=car,cast,fx,ui`: 0.000 %.
- Live run `pure_t*.png` from 35.4: 41.9 and 44.5 equal the stills (0.000 %; 44.5 proves the fog and grade are back
  after the stretch); 36.2 0.38 % and 38.6 0.08 %, only on the car's lamps and the driver (car/cast files changed
  between the two renders).
- selftest: 24 passed, 1 failed: "car: after the lamps event the lamps, beams, tail lamps and lift glows are on" (car owner's).
