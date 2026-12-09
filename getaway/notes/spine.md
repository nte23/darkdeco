# Spine notes (remarks for the lead and the next spine agent)

## What the skeleton is
- `getaway/scene.gd` has empty REGIONS and ACTORS: main.gd's World and Actors build nothing.
  The director (CAMERA_RIG) builds the sets through `getaway/stage.gd` in its `setup`, because
  what is built depends on `--gw-set` and the shot time.
- LOOK is the open world's; `stage.show_set()` switches fog, background and post per set.
- The hall: casino REGIONS without `nav` (its colliders: the car is scripted), then
  `getaway/hall/*.gd` (sorted), under `Stage/hall/regions` (a world_shim; regions are its direct
  children for the reflection). Actors under `Stage/hall/actors`: people, players, reflection.
  NOT built: `seat` (takes the player, mouse handlers) and `foreground` (a stage flat that only
  makes sense from the casino's table camera). The casino detective is removed from group
  "player", `_active = false`, no physics / input, put in group `getaway_detective` (the cast
  owner can find him there).
- The table shot (`--pose=table` of the casino) renders WITHOUT the casino's table-stage mood
  (the dark ring wash and the screen frame live in `casino/camera_rail.gd`, which we do not run):
  the floor around the dais reads brighter and more orange than in the casino scene. The shots
  or hall-set owner should decide whether to rebuild that mood.

## Deviations from the contract (DESIGN.md sections 5 and 6 are updated to match)
- `Cam.free` is `Cam.free_cam`; ctx `set` is `set_id`, ctx `free` is `free_flight`; stage
  `show(set)` is `show_set(set)`. Reason: `free`, `set` and `show` are methods of Object / Node3D,
  GDScript refuses members of those names.
- `--gw-cam` style / free overrides show the city (hall override shows the hall); with
  `--gw-set=studio` the studio.
- Added `--gw-standin=0`.
- `--gw-prop` places props in the FIRST shown set's frame (the set of the shot at the start time).

## Measured (this machine, one render at a time, 6-10 other Godot processes running)
- hall still: 5.4-5.7 s wall clock (hall build 1.06 s, regions 0.65 s).
- studio still: 3.9 s.
- city still `--gw-city=tower`: 13.5 s (city build 8.7 s, of which the casino tower 8.1 s).
- city still `--gw-city=full`: 57 s (city build 52.4 s).

## Open (for the next spine agent; also in the final report)
- Live play is NOT tested (no visible Godot allowed): the clock advance, Sim.t freezing, the set
  switches in a running game, the hand-over stub.
- The speeder (`d.vehicle`) is not set up; the car mount is the director's own node.
- The hand-over is a stub: at T_HANDOVER Sim.t runs free, modules get `release(d)`, the camera
  holds the last shot pose, the car stops at the path's last key.
- Live quick-time events: no input yet; a window that closes while pending counts as a hit
  with grade 0.5 (`director._live_q`). The ui owner replaces that.
- `place_hall("tower")` is written, not tested (and the mirror cannot work there).
- The city's flight colliders are not refreshed on a set switch (no vehicle yet).
- Keys 1-7 / M / Esc are not consumed during the sequence.
- `Cam.chase` is an approximation of `speeder/camera.gd`; verify before the hand-over.
- The hall's hidden colliders: none built (nav skipped); the casino people's detective is a
  CharacterBody3D with physics off.

## Suggestion for DESIGN.md section 3 (lead)
- Recon said the tower window is on the tier face d 69 (scout_tower); section 3 says the glass
  plane is d 76.94 (portal.gd). The GLASS still (`screenshots/getaway_work/spine/city_tower_t027.60.png`)
  with the car pivot at z -76.7 shows the car on the terrace in front of the lit window, which
  is consistent with 76.94 being the glass, but nobody has measured the hole yet.
