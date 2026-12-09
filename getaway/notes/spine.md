# Spine notes (remarks for the lead and the next spine agent)

## State after the second shift (2026-12-09)
- Live play is testable unseen: `--gw-live[=STEP]` (fixed step per PHYSICS tick, Engine.time_scale
  10, the director takes the shot), `--gw-snap`, `--gw-keys`, `getaway/tools/live.py` (one run,
  many frames, a sheet). `python getaway/tools/selftest.py` passes 17 checks + (g).
- Gates hold the clock (`c.idle`), `--gw-auto`, director fallback keys when no ui module.
- The city set builds the open world's ACTORS (figures always; speeder with berths + flight
  colliders in live play only) and the speeder camera (`d.controller`, passive until the hand-over).
- The hand-over: `Cam.chase` is exact (measured 0.0000 m / 0.0000 deg / 0.000 px against
  speeder/camera.gd in the same frame), car body reparented with its world transform kept,
  grace (closed form, at most 4 s), release recipe, restart (Backspace after the hand-over).
- Held first picture (real play only): a dark card "THE GETAWAY", then the build.

## Workarounds for code outside getaway/ (no file outside getaway/ was edited)
- `tools/shot.py` / `scripts/main.gd` count PROCESS frames for the shot; a live run needs physics
  ticks. The director erases `opts["shot"]` (main's opts dictionary, shared by reference) in its
  setup so main never takes the shot, and saves the PNG itself. Hook wanted in main.gd: a
  `rig.has_method("take_shot")` check before `_take_shot.call_deferred()`.
- `speeder/camera.gd` setup() captures the mouse: the director restores the mouse mode after it.
- The vehicle's `_physics_process` switched on inside a physics frame starts only with the next
  frame: the director carries the car on (closed form) until it has moved (`d.physics_live`).
- The speeder's members are written from outside (`_flight_frame`, `_flight_ready`, `heading`,
  `_visual_pitch`, `_visual_bank`, `roll`, `_steering_idle`, `_update_visual`,
  `camera._update_view`): recon read_vehicles.md section 4. A hook trio
  `set_scripted(on)` / `place(pivot_xf)` / `release(velocity)` in speeder/actors/vehicle.gd would
  make this safe against renames.
- In Flight state the speeder's assembly bobs 3.2 cm with Sim.t (vehicle.gd `_update_visual`):
  the car body keeps its world transform at the reparent, so its offset in the assembly is the
  bob of that frame (measured 1.4 cm), permanently.

## Not done / not tested
- Real play (frame-delta clock, the title card, M menu pause and close, leaving with a digit key,
  the restart key) is NOT run: no visible Godot. The fixed-step path is what the self-test covers.
- During the grace the speeder HUD shows 0 km/h (it reads `get_real_velocity()`, which only
  move_and_slide sets) and its prompt line reads "Zum Landen abbremsen · Leertaste".
- The grace is closed form: it does not collide; the speeder camera's boom sweep is not in
  `Cam.chase` (a wall within 10.8 m behind the car at T_HANDOVER would make the camera jump in).
- `place_hall("tower")` still untested; the ghost phase (no home berth) not reached in any run.
- The placeholder last shot (e3) is ~380 m from the car: the 1.2 s ease reads as a fast zoom.
