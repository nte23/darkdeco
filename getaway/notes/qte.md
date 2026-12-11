# The getaway: quick-time events and screen furniture (owner: ui)

Spec for `getaway/ui/qte.gd`, `getaway/ui/hud.gd` and the self-test `--gw-selftest`. It follows
`getaway/DESIGN.md` (sections 2, 4, 5, 7). Numbers marked (file:line) were checked in the code
at the worktree's HEAD (92d03cf plus the spine's placeholder files of 2026-12-09). The mock-up is
`C:/code/darkdeco/screenshots/getaway/ui_mockup_01.png`: true size 1672 x 941, with a strip of
prompt states under it. It was drawn with PIL by
`C:/Users/slein/AppData/Local/Temp/claude/s/551461333158/scratchpad/getaway/ui/mockup.py`.

Everything here is a pure function of screen time `t` and the press log (section 1.1). No
module keeps state that builds up frame by frame. The only things the player can change are
the press log and, after the hand-over, the free flight.

---------------------------------------------------------------------------------------------

## 0. The five decisions that matter most

1. **The keys teach the flight.** The keys change from the brief: Q1 hold **W** (ignition),
   Q2 tap **E** (lift), Q3 tap **W** (punch it), Q4 **D** and Q5 **A** (dodge), Q6 hold **E**
   (pull up). In the speeder, W is thrust, E is climb and A / D are roll
   (`speeder/actors/vehicle.gd:184-186`). After the six events the player has pressed every
   key that free flight needs except the mouse. SPACE is the flight **brake**
   (`vehicle.gd:190`): teaching it as "go" would be backwards, and a SPACE still held at the
   hand-over stops the car at 50 m/s². W still held at the hand-over is exactly what we want.
2. **Results come from a press log, and resolution happens at fixed times.** The director
   keeps a log of key-downs and key-ups in screen time. `Qte.results(QTES, log, t)` turns it
   into `q` with a pure function, so a still, a replay and a live frame agree. The UI answers
   at once, at the press. The **world** branches into its hit or miss variant only at the
   event's fixed `t_close`, inside a hit-stop that the rate keys hold for both results. The
   timing never changes.
3. **The menu is the pause.** M cannot be stopped (the menu reads it in `_input` before
   anything under the director). It pauses the tree, so the sequence clock, the windows and the
   holds stop with it. Esc still quits and the digits still switch scene, as everywhere else in
   the game. **Skip is "hold ENTER 0.5 s"**, allowed until t 10.5; it jumps to t 11.0.
4. **One fixed prompt place: centred in the lower cinema bar.** The bars are 80 px. The
   prompt is a round medallion (radius 34) with the key cap in it, the mode word on the left
   and the verb on the right. It never covers the picture, so the shots keep their action
   above y 861. All UI sits on CanvasLayer 106 / 107, which the post filter does not grade.
   The one exception is the deco title, on layer 95, which is graded like the painting.
5. **The hand-over waits for SPACE (and S) to be let go.** If either is held at T_HANDOVER,
   the director carries the car on along a closed-form glide for up to 4 s and the hint says
   RELEASE SPACE. Only then does it switch physics on. The speeder's HUD fades in only after
   our hint has gone, so the two fonts are never on screen together.

---------------------------------------------------------------------------------------------

## 1. The six events

### 1.1 Common rules (they hold for every event)
Constants (in `getaway/ui/qte.gd`):

| name | value | meaning |
|---|---|---|
| `LEAD` | 0.50 s | the prompt starts sliding in `LEAD` before `t_open` (`t_in = t_open - LEAD`) |
| `SLIDE` | 0.25 s | slide-in and slide-out time |
| `BUFFER` | 0.15 s | a press up to 0.15 s before `t_open` counts, as if made at `t_open` |
| `SWEET` | `[t_close - 0.40, t_close - 0.05]` | the sweet spot of taps and dodges |
| `HOLD_SLACK` | 0.40 s | a hold finished by `t_open + hold + 0.40` grades 1.0 |
| `SHOW` | 0.60 s | the result stays on screen this long after it is known, then slides out |

- **The press log** is an Array of `[t, key, down]` entries. `t` is screen time, `key` is one
  of `"W" "E" "A" "D"`, `down` is a bool, and echoes are never logged. Arrows are aliases:
  `←` logs as `"A"` and `→` logs as `"D"`, because in flight they strafe left and right
  (`vehicle.gd:183`), which is a dodge too. A press is stamped with the `t` of the last
  director update. That is at most one frame early (16 ms), well inside every tolerance, and
  it keeps the stamp deterministic under the self-test's fixed step.
- **Results** are `q[id] = {state: "pending"|"hit"|"miss", grade: 0..1, t: resolution time,
  wrong: bool, p: hold progress 0..1, down: bool}`. They are computed fresh every frame by
  `Qte.results(QTES, log, t)`, using only log entries with `t_entry <= t`. A miss is decided
  only once `t >= t_close`. So `q` at any `t` is "as of t", and stills mid-window show
  "pending" correctly.
- **The world branches at `t_close`**, never at the press. Before `s(t_close)`, path, car, fx
  and cast must be identical for hit and miss. From `s(t_close)` on they may differ. The UI
  reacts at `q.t` (the press, or the moment a hold completes).
- **Grades.** A hit grades 0.5..1 and a miss grades 0..0.5. The world uses only hit or miss
  (and `wrong` for dodges). The grade drives the size of the UI burst and counts on the
  result card.
  - Tap or dodge pressed at `p` (clamped to `>= t_open`):
    - inside the sweet spot: `1 - 0.2 * |p - mid| / half`, so 0.8..1;
    - before it: `0.5 + 0.3 * (p - t_open) / (sweet0 - t_open)`;
    - after it (the last 0.05 s): 0.7.
  - Hold finished at `td`: 1 if `td <= t_open + hold + HOLD_SLACK`, otherwise falling linearly
    to 0.5 at `t_close`. A hold miss grades `0.5 * progress / hold`.
- **Early presses.** A press between `t_in` and `t_open - BUFFER` is ignored: no penalty, and
  the cap gives a 0.25 s refusal shake. The first press inside the window still decides. Taps
  therefore cannot be lost by anticipating. They are lost only by not pressing at all, or, for
  dodges, by pressing the wrong side.
- **Holds** add up held time inside `[t_open, t_close]` from the log's down/up intervals.
  **Re-pressing is allowed.** The progress never drains: the ring keeps its fill and the cap
  dims while the key is up. A key that is already down before `t_open` counts from `t_open`
  (this is the hold version of buffering).
- **Taps need an edge.** A key held down from before `t_open - BUFFER` does not count until it
  is released and pressed again. Holding W from Q1 cannot auto-hit Q3.

### 1.2 The table (screen time t; the anchors go into `timeline.gd` QTES)
The windows are aligned with the spine's placeholder `timeline.gd`. Its `t_close` values are
kept as resolution anchors and its tap windows are shortened to 0.9 s. **The `label` column of
QTES becomes the verb only.** The prompt draws the key from the `key` field and the mode word
from `kind`.

| id | kind | key | t_in | t_open | sweet / target | t_close (branch) | hold | label | mode word |
|---|---|---|---|---|---|---|---|---|---|
| Q1 | hold | W | 12.1 | 12.6 | done by 14.2 | 16.4 | 1.2 | IGNITION | HOLD |
| Q2 | tap | E | 17.8 | 18.3 | 18.80..19.15 | 19.2 | - | LIFT | TAP |
| Q3 | tap | W | 24.9 | 25.4 | 25.90..26.25 | 26.3 | - | PUNCH IT | TAP |
| Q4 | dodge | D | 36.0 | 36.5 | 37.00..37.35 | 37.4 | - | ROLL RIGHT | DODGE |
| Q5 | dodge | A | 39.0 | 39.5 | 40.00..40.35 | 40.4 | - | ROLL LEFT | DODGE |
| Q6 | hold | E | 42.7 | 43.2 | done by 44.6 | 46.0 | 1.0 | PULL UP | HOLD |

The QTES rows for the shots owner (format of DESIGN.md section 5):
```
const QTES := [
	["Q1", "hold",  "W", 12.6, 16.4, 1.2, "IGNITION"],
	["Q2", "tap",   "E", 18.3, 19.2, 0.0, "LIFT"],
	["Q3", "tap",   "W", 25.4, 26.3, 0.0, "PUNCH IT"],
	["Q4", "dodge", "D", 36.5, 37.4, 0.0, "ROLL RIGHT"],
	["Q5", "dodge", "A", 39.5, 40.4, 0.0, "ROLL LEFT"],
	["Q6", "hold",  "E", 43.2, 46.0, 1.0, "PULL UP"],
]
```
Fairness: every prompt is readable 0.5 s before its window opens. A tap or dodge window lasts
0.9 s, and its sweet spot is 0.35 s wide, about two human reaction times after the prompt
appears. A hold window lasts 2.8 to 3.8 s for 1.0 to 1.2 s of holding. No two prompts overlap,
and the closest pair (Q4 and Q5) are 2.1 s apart.

### 1.3 Each event: rule, what the player sees, what the world does
"Sees" is the prompt (section 4). "World" lists effects that **other owners** build, each
starting at `t_close` and written as a pure function of `s - s(t_close)`.

**Q1 IGNITION, hold W (car on the plinth, close on the turbines)**
- Rule: hold W for 1.2 s in total inside 12.6..16.4. Re-pressing is allowed.
- Hit: the ring fills amber clockwise while W is down. When it closes, the burst fires and the
  verb turns amber.
- Miss at 16.4: the ring and cap crack to slate. The unfilled part of the ring stays dark.
- World:
  - Hit (car): the turbines spin up in one clean rise to full by 16.4, the lamps flare once to
    `#ffd08a` and settle, and the beams sweep the hall.
  - Miss (car + fx): the turbines **cough**. The lamps go 0.3 -> 0 -> 1 in two flickers over
    0.5 s. fx adds a short shower of sparks off the left turbine rim and a warm dust veil
    (`#534237`) from the intakes. The car still leaves the plinth at 17.0.
  - Shots: a camera kick at 16.4 (section 2). No hit-stop, because a freeze on a parked car
    reads as a stutter.
- Why W: W is the throttle. "Hold to rev" is the same finger the player needs at t 52.

**Q2 LIFT, tap E (the charge at the dais)**
- Rule: the first E down in [18.15, 19.2] hits.
- World:
  - Hit (path, fx): the car lifts early and clears the table top (y 1.45) by about 0.9 m under
    the chandelier's lowest tier (y 4.92). fx throws cards and chips up in a clean fountain.
    The chandelier sways (a closed-form pendulum in `s`).
  - Miss (path, fx, hall set, car):
    - The car lifts late. Its belly **skims the table rail**: sparks along the rail, the felt
      torn, cards and chips burst sideways.
    - The tail kicks up and the roof fin **clips the chandelier's lowest tier**: crystals fall
      and the lowest tier goes dark (hall set: a `lit` switch per tier).
    - `car_k.damage` gets the bit `belly`.
  - Shots: the hit-stop at 19.2 sits inside the slow motion over the table (section 2).
- Why E: E is "up" in flight (`vehicle.gd:185`).

**Q3 PUNCH IT, tap W (the vestibule run, time slowing)**
- Rule: the first W down in [25.25, 26.3] hits. The nose reaches the glass at T_GLASS 26.5.
- World:
  - Hit (car, fx): a boost glare from the turbines and the nose up 2°. The glass bursts in a
    full sunburst centred on the nose (the fx seed for the "clean" pattern).
  - Miss (path, car, fx):
    - No boost, and the car meets the glass 0.4 m low and off-axis. The window frame's lower
      leading edge catches the **left fender**: sparks along it, and the fender rim stays
      bent.
    - The **left head lamp dies**. It stays dead into free flight (`car_k.damage` bit
      `lamp_l`, P1 "damage that stays on the car").
    - The glass breaks in the second, rougher pattern.
  - Shots: no hit-stop (the rate is already falling to 0.08 by 26.5). Only the camera kick.
- Why W: "punch it" is full throttle.

**Q4 ROLL RIGHT, dodge D (the pier head at y 400)**
- Rule: the first D or A down (or → / ←) in [36.35, 37.4] decides. D (or →) hits; A (or ←) is
  a miss with `wrong = true`, resolved at the press. Presses after the decision are ignored.
- Hit: the burst fires, and the chevron on the right side turns amber.
- Wrong: the prompt cracks at the press. No press at all: it cracks at 37.4.
- World:
  - Hit (path): the car rolls right and the pier head passes 2 m off the left wing. The lit
    slits stream by as dashes.
  - Miss, no press (path, fx, ext): the car stays on line and **scrapes** the pier head with
    its left flank: a 1-2 px spark trail and a short painted scar on the stone. Damage bit
    `flank_l`.
  - Wrong (path, fx): the car rolls **into** the pier: a heavier scrape, a chunk of fluted
    stone breaking off (fx debris on ballistic arcs) and a stronger camera shake. Damage bits
    `flank_l` and `roof`.
  - Shots: hit-stop at 37.4.
- Why D: D is "roll right" in flight (`vehicle.gd:184`).

**Q5 ROLL LEFT, dodge A (the pier head at y 304)**
- The mirror of Q4: A or ← hits, D or → is wrong. Window [39.35, 40.4].
- Damage bits: `flank_r`, and `roof` for the wrong key. Hit-stop at 40.4.

**Q6 PULL UP, hold E (out of the dive under the viaduct, the train above)**
- Rule: hold E for 1.0 s in total inside 43.2..46.0.
- World:
  - Hit (path): a smooth pull-out through the viaduct's opening. The train's lit windows pass
    overhead.
  - Miss (path, fx, ext): the pull-out is 0.6 s late in shape, not in time (the same arrival
    time, a tighter arc). The roof **skims the arcade soffit** (y 259.9): sparks along the
    roof, and **one viaduct lamp dies** (ext: a lamp with an `on` switch). The car's rear
    light flickers twice.
  - Shots: camera kick only. Q6 is the climb into the hand-over and a freeze there breaks the
    flow.
- Why E: E is climb (`vehicle.gd:185`). Holding it is "pull up". If the player still holds E
  at the hand-over, the car simply keeps climbing at `CLIMB_SPEED 5`, which is harmless.

No seventh event. The hand-over cue ("W THROTTLE, mouse steers") is a hint, not an event: no
result and no grade.

### 1.4 What a path variant must guarantee (for the path owner)
`path.car(s, q)`:
- returns the same value for hit and miss while `s < s(t_close)`;
- rejoins the hit path within 1.0 story second after the branch;
- keeps the 3.2 m flight clearance, except at the contact points named above.

`q[id].wrong` selects the third variant of Q4 and Q5. Pending is treated as hit, but this never
matters before the branch.

---------------------------------------------------------------------------------------------

## 2. Fair and deterministic: how the resolution feels

- **Results never change the timing** (DESIGN.md section 4). The rate keys are the same for
  every result. A hit-stop happens at `t_close` whether the player hit or missed.
- **Hit-stop rate keys** for the shots designer. They replace the matching stretch of `RATE`
  and assume a base rate `r` around them. Story time lost per stop is about 0.2 s;
  re-time `SIM_T0` and the train afterwards.
  ```
  # Q2 inside the slow motion over the table (base 0.3)
  [18.9, 1.0], [19.18, 0.45], [19.22, 0.06], [19.32, 0.06], [19.45, 0.3], [20.0, 0.3], [20.4, 1.0],
  # Q4 at the pier head y 400 (base 1)
  [37.36, 1.0], [37.40, 0.10], [37.50, 0.10], [37.64, 1.0],
  # Q5 at the pier head y 304 (base 1)
  [40.36, 1.0], [40.40, 0.10], [40.50, 0.10], [40.64, 1.0],
  ```
  Q1, Q3 and Q6 get no rate key (reasons in section 1.3).
- **Camera kick** at `t_close`. It is a closed form on `u = t - t_close >= 0`, in screen
  pixels of image shift: a lens-shift offset, so it never rotates the camera and never adds a
  second vanishing point. The kick depends on the result, which is still pure because `q` is
  an input.
  - hit: `off = k_dir * 6 px * exp(-u / 0.10)`. `k_dir` is the screen direction of the car's
    motion (Q4: left, Q5: right, others: down). It is one sharp punch.
  - miss: `off = (sin(2π·17·u + 1.3), sin(2π·13·u)) * 10 px * exp(-u / 0.18)`, cut at u 0.6.
  - wrong (Q4/Q5): the same as miss with 14 px.

  The shots owner can implement this as `Cam.shake(pose, t, amp)` or as a frustum offset.
  I need only the amplitudes above.
- **Ring burst** at `q.t` (the press). The UI feedback is immediate even though the world
  waits for `t_close`. That gap is at most 0.9 s and usually under 0.3 s.
- In a still or a sheet, `q` comes from the ideal press script (section 3.6), so the frame at
  any `t` shows the same prompt state as a live run with those presses.

---------------------------------------------------------------------------------------------

## 3. Input

### 3.1 Where keys are read
- `getaway/ui/qte.gd` creates a `Catcher` Node under its own CanvasLayer (the director's
  subtree). It is pausable, which is the default.
- `Catcher._input(event)` takes `InputEventKey` with `physical_keycode`, never `keycode`, so
  it works on any layout. Echoes are ignored.
  - Logged: W, E, A, D and ← → (as A and D).
  - Read for the skip: ENTER and KP_ENTER.
- While the sequence runs (`not c.free_flight`), the catcher **consumes** (marks handled) W E
  A D S, SPACE, the arrows and ENTER. Nothing below it sees them. It does **not** consume Esc,
  1-9, M, F1, F2, F12 or F3.
- Holds are also **polled** each `update(c)` with `Input.is_physical_key_pressed`. If the log
  says down but the key is up (its release was eaten by the menu or lost with the focus), an up
  is logged at `c.t`. If the log says up but the key is down, a down is logged at `c.t`.
  `Input`'s key state is updated even for events a node marks handled, so polling stays true.
- Callback order: `_input` runs in reverse tree order. The menu (added last, `main.gd:165`)
  sees every key before the director's subtree. That is why M cannot be vetoed.

### 3.2 The game's own keys during the sequence
| key | owner (file:line) | during the sequence |
|---|---|---|
| Esc | `main.gd:258` (`quit`, `_unhandled_input`) | **quits**, unchanged. The user expects it everywhere. Not skip. |
| 1-7 | `main.gd:260-263` | **switch scene** (fade + reload), unchanged. The sequence simply ends. |
| M | `scene_menu.gd:130-135` (`_input`) | **opens the menu = pause.** The tree pauses (`scene_menu.gd:97-98`). The director's `_process` stops, so `t` stops; windows and holds freeze. The menu consumes every key while open (`:139`). On close, polling reconciles held keys and the mouse mode comes back (`:110`). Choosing another scene reloads. |
| F1 F2 F12 | `main.gd:248-257` | unchanged (compare modes, screenshot) |
| F3, V, Tab, R, wheel, RMB, mouse motion | `speeder/camera.gd:72-133` | off until the hand-over: the spine disables the camera controller's `_unhandled_input` (R would teleport to MERIDIAN) |
| F, L, SPACE | `speeder/actors/vehicle.gd:154-173` | off until the hand-over (the vehicle's `_unhandled_input` and `_physics_process` are disabled) |
| W A S D, Shift | `scripts/player.gd` polls `Input.get_vector` | the casino walker **polls**, so consuming events does not stop him. The spine must set `player._active = false` (the `seat.gd` take) for the whole sequence. |

Window focus loss (`NOTIFICATION_APPLICATION_FOCUS_OUT`) before the hand-over: the catcher
opens the menu (`main.menu.open()`), so the sequence pauses instead of running on unseen.

### 3.3 The mouse
- The spine **captures the mouse on the first live frame** (not in shot mode, not in the
  self-test), and it stays captured through the sequence. The cursor is hidden in a cutscene,
  and at the hand-over nothing changes mode. Capturing can fail without window focus, and an
  uncaptured mouse brakes (`vehicle.gd:190`), so capturing at t 0 is safer than at t 52.
- Mouse motion during the sequence goes nowhere: the camera controller's input is off, so
  `steer_mouse` is never called. At the hand-over the spine sets `aim_yaw` and `aim_pitch`
  from the car's frame.
- **The left mouse button is not a second key.** LMB does nothing in flight, so it teaches
  nothing, and a second key per event would blur "W is throttle". A click is ignored and not
  consumed.
- SPACE is not an alias either, though the brief used it. It is ignored during the sequence
  (consumed, no effect, no miss) and is only watched at the hand-over.

### 3.4 Keys held at the hand-over
- The speeder polls SPACE as the brake even with events handled and even uncaptured
  (`vehicle.gd:187-190`). S is reverse thrust (`:186`).
- Rule: at `T_HANDOVER` the director calls `Qte.handover_blocked()`, which is true if SPACE or
  S is physically down. While it is true, and for at most `HANDOVER_WAIT = 4.0` s:
  - the car stays scripted on the glide extension
    `pivot(t) = p_h + v_h * (t - T_HANDOVER)` with the frame held. The path owner extends
    `path.car` for 4 s past `s(T_HANDOVER)`, which keeps it pure;
  - the hint reads **RELEASE SPACE** (or RELEASE S).
- Then the director releases, with whatever is held.
- W held at the hand-over is welcome: thrust from the first physics frame. E is climb and
  A / D are roll: harmless.
- The director records `d.t_released` (the t of the actual release). The hint and HUD timing
  below count from it.

### 3.5 Skip the opening
- **Hold ENTER (or KP_ENTER) for 0.5 s while t < 10.5.** The director then seeks to t 11.0, one
  second before Q1's prompt. Seeking is legal because everything is a function of t. Q1 to Q6
  are untouched (all after 11.0), and `Sim.t` is set to `SIM_T0 + s(11.0)`.
- The hint `ENTER  HOLD TO SKIP` sits in the lower bar, right (section 5). It shows from t 1.0
  to 10.5. A 1 px amber-sub line under the cap fills during the hold.
- A shorter tap does nothing.
- Not Esc (it quits) and not SPACE (we keep SPACE silent; see 3.3).
- `--gw-from=T` (spine) and the skip both fill every event with `t_close < T` from the ideal
  script. A jump forward never manufactures misses.

### 3.6 Watch mode and stills
- **`--gw-auto`**: the log is ignored and the director uses `Qte.ideal_presses(QTES, spec)`
  (default all hit), filtered to `<= t` by `results()`.
  - The prompts still appear, and the cap lights at the ideal press. The player can sit back.
  - Real W E A D presses are consumed and do nothing until the hand-over.
  - After the hand-over the player can fly, or not: the car then coasts and brakes, as the
    speeder does without W.
- **Stills** (`tools/shot.py --time T`, `Sim.shot_mode`) use the same ideal script, built from
  `--gw-q`. Grammar: `all-hit | all-miss | Q1:hit,Q2:miss,Q4:wrong,Q3:late`.
  - `hit`: a tap or dodge at the sweet centre `t_close - 0.225` (up 0.12 s later); a hold down
    at `t_open + 0.05`, up at `t_open + hold + 0.30`.
  - `late`: a tap at `t_close - 0.02`; a hold down at `t_close - hold - 0.02`, so it is a hit
    with a low grade.
  - `wrong`: the opposite key at the sweet centre (dodges only; for others it means miss).
  - `miss`: no presses.
- New flag for the spine's table: **`--gw-prompts=0`** hides the QTE prompts and the skip hint
  in stills, alongside `--gw-captions=0` and `--gw-bars=0`.

### 3.7 What the director must provide (requests to the spine, exact)
```
var presses: Array = []          # the live press log [[t, key, down], ...]; qte.gd appends
var auto := false                # --gw-auto
var released := false            # true once physics is handed over
var t_released := INF            # screen t of that moment
var chase_cam = null             # the speeder/camera.gd controller (its .hud is the flight HUD)
func seek(t: float) -> void      # jump the screen clock (skip, --gw-from); fills skipped events
                                 # by appending ideal presses for every QTE with t_close < t
func advance(dt: float) -> void  # one frame with this screen step (the self-test's clock)
```
Each frame, **before** `path.car`:
```
var log: Array = Qte.ideal_presses(Timeline.QTES, q_spec) if (auto or c.still) else presses
c.q = Qte.results(Timeline.QTES, log, c.t)
q = c.q
```
Also:
- clamp the screen step: `dt = minf(delta, 1.0 / 20.0)`, so a hitch cannot jump a window;
- never advance `t` while `get_tree().paused`, and that includes `advance()` called by the
  self-test;
- keep calling `update(c)` on the ui modules after the hand-over, for at least 10 s (with
  `c.free_flight = true` and `c.t` still running). The hint, the result card and the HUD
  fade-in live there.

---------------------------------------------------------------------------------------------

## 4. The prompt

### 4.1 Parts and sizes (canvas px; the canvas is the project viewport 1672 x 941)
`project.godot:20-22` sets 1672 x 941 with `stretch/mode="canvas_items"`. Every size here is a
canvas pixel, and Godot scales the canvas to the window, so no scaling code is needed. Places
are computed from `get_viewport().get_visible_rect().size` (W, H), so they stay right if the
aspect setting ever becomes "expand".

| part | geometry | colour |
|---|---|---|
| centre P | `(W/2, H - BAR/2)` = (836, 901): the middle of the lower bar | - |
| plate | disc radius 34, filled | `C_PANEL #0b1116f2`, 1 px rim `C_FRAME #3c5764` |
| ring track | circle radius 26, 2 px | `C_FRAME_IN #22333a` |
| hold arc | radius 26, 3 px, clockwise from 12 o'clock, `p` of 360° | `C_AMBER #f2a04e` |
| closing ring (tap / dodge) | radius `26 + 22·close`, 1.5 px | `C_SUB #6f8b93`, `C_AMBER` inside the sweet spot |
| key cap | square 30 x 30, 1 px border (the menu's cap is 28, `scene_menu.gd:337`), letter 15 px centred | fill `C_PANEL`, border `C_FRAME`, letter `C_TEXT #b9c7c9`; key down: fill `#28221d`, border and letter `C_AMBER` |
| mode word | `HOLD` / `TAP` / `DODGE`, 11 px wide caps (spacing 4), right-aligned, ending 14 px left of the plate (24 for a left dodge) | `C_SUB` |
| verb | label of QTES, 13 px wide caps, starting 14 px right of the plate (24 for a right dodge) | `C_TEXT`; hit: `C_AMBER` |
| chevron (dodges) | a `>` or `<` of two 1.5 px strokes 6 px tall, 9 px outside the plate on the dodge side | `C_TEXT`; hit: `C_AMBER`; miss: `C_FAINT` |

Fonts are those of the menu (`scene_menu.gd:41, 226-232`): `SystemFont` with
`["Bahnschrift", "Century Gothic", "Futura", "Gill Sans MT", "Gill Sans"]`, and a
`FontVariation` with `spacing_glyph = 4` for the wide caps.
- **No white.** The lightest UI pixel is `C_TEXT`.
- Amber appears only where something lights up (a key down, a closing ring in its sweet spot,
  the burst).
- The largest letter is the 15 px key letter.

### 4.2 States as functions of t (pure; `r = q[id]`, `tr = r.t`)
| state | when | drawing |
|---|---|---|
| hidden | `t < t_in` or `t > tr + SHOW + SLIDE` | nothing |
| slide-in | `t_in .. t_in + SLIDE` | `a = ease_out(u)`, raised `dy = 10·(1 - a)` px from below |
| lead | `.. t_open` | tap: the closing ring at full radius (48), `C_SUB` at `a·0.6` |
| open | `t_open .. tr` | tap/dodge: `close = clamp((mid - t) / (mid - t_open), 0, 1)`, so the ring reaches the track at the sweet centre and turns amber while `t` is in the sweet spot. Hold: `p` arc; the cap is "down" while the log says so. |
| early refusal | 0.25 s after an ignored early press `e` | the plate shifts `x += 2·sin(50(t - e))·exp(-(t - e)/0.06)` |
| hit | `tr ..` | the cap and verb turn amber. **Burst**, `b = (t - tr)/0.35`: a ring from radius 26 to 52, width 2 -> 1, alpha `1 - b`, plus 8 short sunburst ticks (4 if grade < 0.9) just outside it. |
| miss | `tr ..` | ring, plate rim, letters and chevron turn `C_FAINT #4f5c64`. **The crack**: a 6-point jagged split across plate and cap, 3 px `#0d141a` with a 1 px `C_FAINT` edge. The plate shakes `x += 3·sin(40(t - tr))·exp(-(t - tr)/0.08)`. Never red. |
| slide-out | `tr + SHOW .. + SLIDE` | `a` falls to 0, `dy` +8 px (it sinks into the bar) |

The mock-up shows them in order: slide-in, open, sweet spot, hit burst, hold at 60 % with the
key down, and a cracked miss.

### 4.3 Layers
| layer | what | graded by the post filter (layer 100, `look.gd:64`)? |
|---|---|---|
| 95 | the title card (a CanvasGroup) | **yes**: the same 0.45 px blur and grade as the painting, so the lit letters sit in the picture |
| 106 | bars, captions, hand-over hint, result card (`hud.gd`) | no |
| 107 | QTE prompts, skip hint (`qte.gd`) | no: crisp |

The speeder HUD is at 105 (`speeder/hud.gd:18`), the menu at 108 (`scene_menu.gd:62`) and its
dim covers ours, and the fade at 110 (`main.gd:195`). The casino's MoodFrame is at 90
(`casino/camera_rail.gd:546`), under our title.

---------------------------------------------------------------------------------------------

## 5. The rest of the screen

### 5.1 Cinema bars
- Two rects of `#0d141a` (the style's black, never `#000`), **80 px** each at 941. That leaves
  781 px of picture, about 2.14 : 1. They add to the dark proscenium (style rule 5).
- They are fully in from t 0. They slide out from 49.0 to 50.2 with ease-in-out:
  `h = 80·(1 - smoothstep(49.0, 50.2, t))`.
- If the hand-over is delayed (3.4), they are still gone by 50.2. Only the hint waits.
- `--gw-bars=0` hides them.
- **For the shots designer:** the picture between y 80 and y 861 is what the player reads.
  Keep the car and every event's target inside it.

### 5.2 Captions
- The box:
  - left edge x 56, bottom edge 24 px above the lower bar (y 837);
  - text 15 px Bahnschrift `C_TEXT`, line height 21, lines broken by hand (`\n`), at most
    380 px wide;
  - padding 16 / 10;
  - fill `C_PANEL`, a 1 px outer `C_FRAME` and a 1 px inner `C_FRAME_IN` inset 3 px (the
    menu's double frame).
- Timing rule:
  - duration `clamp(1.4 + 0.055·chars, 2.4, 5.0)` s of screen time;
  - in: alpha plus a 6 px rise over 0.25 s; out: 0.35 s;
  - a caption may **never** overlap a prompt's `[t_in, t_close + SHOW + SLIDE]`, the title, or
    the hand-over hint. The self-test checks this.
- Proposed (the lead's call 8: English, small, few):
  - t 0.9: "Three nights at the high table.\nTonight the house knows my face." (until 5.8)
  - t 6.6: "First prize of the night.\nNobody said I had to win it." (until 9.9)

  Nothing more: after 12 s the prompts speak.
- `--gw-captions=0` hides them.

### 5.3 The title card
- **Text** "THE GETAWAY" with the kicker "DARK  DECO" above it (11 px wide caps, `C_SUB`).
- **Letters** come from `press/letters.gd` `shapes(text, h, opts)` (`letters.gd:239`): convex
  polygons with x right from 0 and **y up** from the baseline. Settings: `h = 30` px cap
  height, `{"track": 0.28}`, solid stroke.
- **On a canvas:**
  - each polygon becomes `PackedVector2Array(origin + Vector2(v.x, -v.y))`, drawn with
    `draw_colored_polygon(poly, col)`;
  - centre it with `origin.x = W/2 - Letters.width(text, 30, opts)/2`, baseline y 200;
  - draw it inside a **CanvasGroup**, so overlapping stroke polygons do not double their alpha
    when the group fades (`self_modulate.a`).
- **Colour:** letters `C_AMBER #f2a04e` (lit sign letters, amber as light). A tight halo: the
  same polygons in `#d08e4d` at alpha 0.12, drawn four times offset by 1.5 px, under them.
  - rules: two 1 px `C_FRAME` lines, title width + 80 px, 14 px above the cap line and 12 px
    below the baseline, each with a 5 px diamond at its ends.
- **Timing:**
  - it lights like a sign: letter i switches on at `T_TITLE + 0.07·i` with one flicker
    (off for 0.04 s at +0.05);
  - it holds until `T_TITLE + 1.6` and fades over 0.5 s;
  - proposed `T_TITLE = 29.2`, inside the slow motion (rate 0.08 from 26.5 to 30.5 in the
    placeholder).
- **For the shots designer:** the title zone `x 436..1236, y 120..230` must be calm sky or
  haze in the shot on screen from 29.2 to 31.3 (the wide painting with the freeze).
- **P2, a title while the city builds:** the build blocks the main thread for about 40 s, so
  nothing draws. The same card on a `#0d141a` field with "BUILDING THE CITY" (11 px,
  `C_FAINT`) needs the spine to show two frames before `world.build`, and ideally to yield a
  frame between the big lots so Windows does not mark the window "not responding". That is
  the spine's call.

### 5.4 The hand-over hint
- **Content:** a box like a caption, 380 x 52, centred at (W/2, H - 50), that is, in the
  picture now that the bars are gone. Inside: the key cap `W` + `THROTTLE` (13 px wide caps),
  then a mouse glyph (rounded 16 x 26, 1 px `C_FRAME`, a centre line) + `STEERS`.
- **Timing:**
  - in at t 49.8, while the bars leave;
  - out over 0.4 s starting at `t_released + 4.0`, so it is gone at `t_released + 4.4`;
  - while the hand-over waits (3.4) the box reads `RELEASE  SPACE` (or `S`) in `C_TEXT` instead.
- **Place:** the speeder HUD's prompt panel sits at offsets -188..-144 from the bottom
  (`speeder/hud.gd:40-44`) and its key list at -124..-22 bottom-left (`:33-37`). Our hint at
  -76..-24 does not overlap the prompt panel. It does overlap the key list, which is why the
  HUD waits (5.6).

### 5.5 The result card (optional, P1)
- **Place:** top right, right edge W - 28, top 100 (under where the top bar was). 300 x 96,
  the caption frame. That corner is free in the speeder HUD; the status panel is top-left
  (`hud.gd:23-24`).
- **Content:**
  - `THE  GETAWAY` (11 px wide caps, `C_SUB`);
  - a row of six 12 px diamonds: clean = filled `C_AMBER_SUB #c58557`; scraped = a
    `C_FAINT` outline with a dark crack;
  - then `CLEAN 5 OF 6` (13 px wide caps, `C_TEXT`), with `1 SCRAPED` right-aligned (11 px,
    `C_SUB`). With six clean: `CLEAN 6 OF 6` and no second word.
- **Timing:** in at `t_released + 1.2`, out at `t_released + 8.0` (fade 0.5 s).

### 5.6 The speeder's own HUD after the hand-over
- `speeder/hud.gd` uses another font (Avenir Next / Arial), German text and other panels.
  Mixing it with our Bahnschrift English on one frame would read as two games.
- So:
  - until `t_released + 4.4` (our hint gone), `chase_cam.hud.visible = false`. The spine sets
    it false when it takes the car (the recon recipe);
  - then `hud.visible = true` and its root Control (`hud.get_child(0)`) gets `modulate.a` from
    0 to 1 over 0.6 s;
  - from then on it is the speeder's HUD (F3 toggles it as usual).
- Nothing in `speeder/` is edited. `camera.gd:294` skips its refresh while the HUD is
  invisible, which is fine.

---------------------------------------------------------------------------------------------

## 6. The self-test (`--gw-selftest`)
- **Shape:** a Node created by `qte.gd` when `d.opts.has("gw-selftest")`, with
  `PROCESS_MODE_ALWAYS`. It drives `d.advance(1/60)` itself (the director's own clock is off,
  `Sim.shot_mode` is false). Keys go in through `Input.parse_input_event(ev)` +
  `Input.flush_buffered_events()`, which reaches both `_input` and polling
  (`scene_menu.gd:473-479`, `openworld/walk/selftest.gd`).
- **Output:** one line per check, `[getaway-test] PASS|FAIL what`, then `GETAWAY PASS` or
  `GETAWAY FAIL n`, then `get_tree().quit(0 or 1)`.
- **Two runs:**
  - a fast one, `--gw-set=hall`, with the stand-in mount: every case except 11;
  - a full one, `--gw-city=tower`: case 11.
- It runs through the spine's `getaway/tools/selftest.py`, on the hidden desktop like every
  other Godot run here.

| # | case | how | expect |
|---|---|---|---|
| 1 | all hits | the ideal script pressed for real at each sweet centre / hold start | six `hit`; taps and dodges grade >= 0.95, holds 1.0; `wrong` false |
| 2 | all misses | no presses, step to 52 | every `q` is `pending` before its `t_close` and `miss` (grade 0, t = t_close) from it |
| 3 | press too early | Q2: E at `t_open - 0.30` (ignored), no more presses | Q2 pending until 19.2, then miss; the refusal shake was active at `t_open - 0.2` |
| 3b | early, then in time | Q2: E at `t_open - 0.30`, again at 19.0 | hit, grade >= 0.8 |
| 4 | buffered press | Q3: W at `t_open - 0.10` | hit, `t` = the press, grade 0.5 (evaluated at `t_open`) |
| 5 | hold let go too soon | Q1: W down 12.8..13.4 (0.6 s) | pending, `p` 0.5 after 13.4; miss at 16.4 with grade 0.25 |
| 5b | hold re-pressed | Q1: 12.8..13.4 and 14.0..14.7 | hit at 14.6 (1.2 s reached), grade 0.8 |
| 6 | wrong dodge key | Q4: A at 37.1, then D at 37.2 | miss, `wrong` true, `t` 37.1 (+-1 frame); the D is ignored |
| 7 | arrow alias | Q5: ← at 40.15 | hit |
| 8 | echo ignored | Q2: one E with `echo = true` at 18.9 | not logged; miss at 19.2 |
| 9 | timing never changes | runs 1 and 2: compare `clock.s_of(t)`, the shot id and `c.cam.origin` at t 20, 38, 50 | equal (the camera kick excluded: compare at `t_close + 0.7`) |
| 10 | purity | in run 1, keep `results(log, t)` and `prompt_state` for 30 sampled frames; recompute them after the run from the final log | equal for every sample |
| 11 | key held through the hand-over | (a) SPACE down from 50.0; (b) W down from 50.0 | (a) at 52.0 the vehicle's physics is still off and the hint reads RELEASE SPACE; SPACE up at 53.0: physics on within 2 frames, speed >= 90 % of the path's. (b) physics on at 52.0 (+-1 frame), speed not below the path's after 0.5 s |
| 12 | menu in the middle | at 18.6 (inside Q2), `M` through `parse_input_event` | the menu is open, the tree paused, `c.t` unchanged after 30 `advance` calls; an E while it is open is not logged; then `M` again; an E at 19.0 is a hit; `Input.mouse_mode` is back to what it was |
| 13 | game keys pass | Esc and `1` sent to the catcher's `_input` (called directly with a viewport probe) | not marked handled (quitting and switching stay with `main.gd`); W is marked handled |
| 14 | skip | ENTER down at t 2.0 for 0.6 s; separately, ENTER 0.2 s at t 3.0 | the first jumps `c.t` to 11.0 with every `q` pending; the second changes nothing |
| 15 | watch mode | `--gw-auto`, random presses of A D W E | six hits at the ideal times; the random presses are not logged |
| 16 | focus loss | send `NOTIFICATION_APPLICATION_FOCUS_OUT` to the catcher at 13.0 | the menu opens |
| 17 | result card | the log of case 6 plus all others hit | the card text `CLEAN 5 OF 6` / `1 SCRAPED` (from `Hud.card_text(q)`) |
| 18 | no overlaps | static, over the tables | captions do not overlap prompts, the title or the hint; prompts do not overlap each other; every `t_in > 0` |

---------------------------------------------------------------------------------------------

## 7. The code (**draft, not run**)

### 7.1 `getaway/ui/qte.gd`
```gdscript
extends RefCounted
## draft, not run. The quick-time events of the getaway (getaway/notes/qte.md).
## Statics: results(), ideal_presses(), prompt_state(), handover_blocked() are pure and used by
## the director (q) and the self-test. As a module: setup(d) / update(c) / release(d) draw the
## prompts on CanvasLayer 107 and feed the live press log d.presses.

const Timeline = preload("res://getaway/timeline.gd")

const LEAD := 0.50
const SLIDE := 0.25
const BUFFER := 0.15
const SWEET0 := 0.40       ## sweet spot = [t_close - SWEET0, t_close - SWEET1]
const SWEET1 := 0.05
const HOLD_SLACK := 0.40
const SHOW := 0.60
const BAR := 80.0
const SKIP_HOLD := 0.5
const SKIP_UNTIL := 10.5
const SKIP_TO := 11.0

const KEYS := {"W": [KEY_W], "E": [KEY_E], "A": [KEY_A, KEY_LEFT], "D": [KEY_D, KEY_RIGHT]}
const OPPOSITE := {"A": "D", "D": "A"}
const MODE := {"hold": "HOLD", "tap": "TAP", "dodge": "DODGE"}
## keys the sequence swallows before the hand-over (never Esc, digits, M, F-keys)
const SWALLOW := [KEY_W, KEY_E, KEY_A, KEY_D, KEY_S, KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER]

const C_PANEL := Color("#0b1116f2")
const C_FRAME := Color("#3c5764")
const C_FRAME_IN := Color("#22333a")
const C_TEXT := Color("#b9c7c9")
const C_SUB := Color("#6f8b93")
const C_FAINT := Color("#4f5c64")
const C_AMBER := Color("#f2a04e")
const C_AMBER_SUB := Color("#c58557")
const C_DOWN := Color("#28221d")
const C_CRACK := Color("#0d141a")
const FONT_NAMES := ["Bahnschrift", "Century Gothic", "Futura", "Gill Sans MT", "Gill Sans"]


# =====================================================================================
# pure rules
# =====================================================================================

static func key_name(code: int) -> String:
	for k in KEYS:
		if code in KEYS[k]:
			return k
	return ""


static func _row(r: Array) -> Dictionary:
	return {"id": r[0], "kind": r[1], "key": r[2], "to": float(r[3]), "tc": float(r[4]),
		"hold": float(r[5]), "label": String(r[6])}


static func tap_grade(p: float, to: float, tc: float) -> float:
	var s0 := tc - SWEET0
	var s1 := tc - SWEET1
	p = maxf(p, to)
	if p < s0:
		return 0.5 + 0.3 * (p - to) / maxf(s0 - to, 1e-3)
	if p > s1:
		return 0.7
	var mid := (s0 + s1) * 0.5
	return 1.0 - 0.2 * absf(p - mid) / ((s1 - s0) * 0.5)


static func hold_grade(td: float, to: float, tc: float, hold: float) -> float:
	var ideal := to + hold + HOLD_SLACK
	if td <= ideal:
		return 1.0
	return 1.0 - 0.5 * clampf((td - ideal) / maxf(tc - ideal, 1e-3), 0.0, 1.0)


## Down/up intervals of one key from the log, entries with time <= t only; an open one ends at t.
static func intervals(log: Array, key: String, t: float) -> Array:
	var out: Array = []
	var down := -1.0
	for e in log:
		if float(e[0]) > t or String(e[1]) != key:
			continue
		if bool(e[2]) and down < 0.0:
			down = float(e[0])
		elif not bool(e[2]) and down >= 0.0:
			out.append(Vector2(down, float(e[0])))
			down = -1.0
	if down >= 0.0:
		out.append(Vector2(down, t))
	return out


## q as of screen time t. log: [[t, key, down], ...] in time order.
static func results(qtes: Array, log: Array, t: float) -> Dictionary:
	var q := {}
	for raw in qtes:
		var w := _row(raw)
		var r := {"state": "pending", "grade": 0.0, "t": INF, "wrong": false, "p": 0.0, "down": false, "early": []}
		var lo: float = w.to - BUFFER
		if w.kind == "hold":
			var need: float = maxf(w.hold, 1e-3)
			var acc := 0.0
			for iv in intervals(log, w.key, t):
				var a := maxf(iv.x, w.to)
				var b := minf(iv.y, minf(w.tc, t))
				r.down = iv.y >= t and iv.x <= t
				if b <= a:
					continue
				if acc + (b - a) >= need and r.state == "pending":
					var td := a + (need - acc)
					r.state = "hit"
					r.t = td
					r.grade = hold_grade(td, w.to, w.tc, w.hold)
				acc += b - a
			r.p = clampf(acc / need, 0.0, 1.0)
			if r.state == "pending" and t >= w.tc:
				r.state = "miss"
				r.t = w.tc
				r.grade = 0.5 * r.p
		else:
			var keys := [w.key]
			if w.kind == "dodge":
				keys.append(OPPOSITE[w.key])
			for e in log:
				var et := float(e[0])
				if et > t or not bool(e[2]) or not (String(e[1]) in keys):
					continue
				if et < lo:
					if String(e[1]) == w.key and et >= w.to - LEAD:
						r.early.append(et)
					continue
				if et > w.tc:
					break
				if String(e[1]) == w.key:
					r.state = "hit"
					r.grade = tap_grade(et, w.to, w.tc)
				else:
					r.state = "miss"
					r.wrong = true
				r.t = et
				break
			if r.state == "pending" and t >= w.tc:
				r.state = "miss"
				r.t = w.tc
		q[w.id] = r
	return q


## The press script for watch mode, stills and the self-test. spec: "all-hit" | "all-miss" |
## "Q1:hit,Q2:miss,Q4:wrong,Q3:late" (unnamed events: hit).
static func ideal_presses(qtes: Array, spec := "all-hit") -> Array:
	var want := {}
	for part in spec.split(",", false):
		var kv := part.split(":")
		if kv.size() == 2:
			want[kv[0]] = kv[1]
	var log: Array = []
	for raw in qtes:
		var w := _row(raw)
		var how := "miss" if spec == "all-miss" else String(want.get(w.id, "hit"))
		if how == "miss":
			continue
		if w.kind == "hold":
			var d0: float = w.to + 0.05 if how != "late" else w.tc - w.hold - 0.02
			log.append([d0, w.key, true])
			log.append([d0 + w.hold + 0.25, w.key, false])
		else:
			var p: float = w.tc - (SWEET0 + SWEET1) * 0.5
			if how == "late":
				p = w.tc - 0.02
			var k: String = OPPOSITE[w.key] if (how == "wrong" and w.kind == "dodge") else w.key
			log.append([p, k, true])
			log.append([p + 0.12, k, false])
	log.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	return log


## Everything the prompt of one event draws at t (pure).
static func prompt_state(raw: Array, r: Dictionary, t: float) -> Dictionary:
	var w := _row(raw)
	var t_in: float = w.to - LEAD
	var tr: float = r.t
	var st := {"visible": false}
	if t < t_in or t > tr + SHOW + SLIDE:
		return st
	var a := _ease(clampf((t - t_in) / SLIDE, 0.0, 1.0))
	var dy := 10.0 * (1.0 - a)
	var out := clampf((t - tr - SHOW) / SLIDE, 0.0, 1.0)
	a *= 1.0 - out
	dy += 8.0 * out
	var shake := 0.0
	for e in r.early:
		var u: float = t - float(e)
		if u >= 0.0 and u < 0.25:
			shake += 2.0 * sin(50.0 * u) * exp(-u / 0.06)
	var phase := "open" if t >= w.to else "lead"
	var close = null
	var sweet := false
	if w.kind != "hold":
		var mid: float = w.tc - (SWEET0 + SWEET1) * 0.5
		close = 1.0 if t < w.to else clampf((mid - t) / maxf(mid - w.to, 1e-3), 0.0, 1.0)
		sweet = t >= w.tc - SWEET0 and t <= w.tc - SWEET1
	var burst := -1.0
	var crack := false
	if t >= tr:
		phase = String(r.state)
		close = null
		if r.state == "hit":
			burst = clampf((t - tr) / 0.35, 0.0, 1.0)
		elif r.state == "miss":
			crack = true
			shake += 3.0 * sin(40.0 * (t - tr)) * exp(-(t - tr) / 0.08)
	return {"visible": a > 0.003, "a": a, "dy": dy, "shake": shake, "phase": phase,
		"close": close, "sweet": sweet, "fill": r.p if w.kind == "hold" else 0.0,
		"down": bool(r.down) or (w.kind != "hold" and r.state == "hit" and t - tr < 0.15),
		"burst": burst, "ticks": 8 if float(r.grade) >= 0.9 else 4, "crack": crack,
		"side": (1 if w.key == "D" else -1) if w.kind == "dodge" else 0,
		"key": w.key, "mode": MODE[w.kind], "verb": w.label}


static func _ease(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


## True while a key that would brake or reverse the car at the hand-over is down.
static func handover_blocked() -> String:
	if Input.is_physical_key_pressed(KEY_SPACE):
		return "SPACE"
	if Input.is_physical_key_pressed(KEY_S):
		return "S"
	return ""


# =====================================================================================
# the module
# =====================================================================================

var d                     ## the director
var layer: CanvasLayer
var canvas: Control
var catcher: Node
var font: Font
var font_wide: Font
var _t := 0.0             ## screen t of the last update (the stamp of presses)
var _c = null
var _enter_down := -1.0   ## screen t ENTER went down, -1 = up
var _skip_u := 0.0


class Catcher extends Node:
	var m   ## the module

	func _input(event: InputEvent) -> void:
		var k := event as InputEventKey
		if k == null or m.d.released:
			return
		var code := int(k.physical_keycode)
		if code in SWALLOW:
			get_viewport().set_input_as_handled()
		if k.echo:
			return
		if code == KEY_ENTER or code == KEY_KP_ENTER:
			m._enter(k.pressed)
			return
		var n := key_name(code)
		if n != "" and not m.d.auto:
			m._log(n, k.pressed)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_APPLICATION_FOCUS_OUT and m != null and not m.d.released and not Sim_shot():
			var main := get_tree().current_scene
			if main != null and main.get("menu") != null:
				main.menu.open()

	func Sim_shot() -> bool:
		return preload("res://scripts/sim.gd").shot_mode


func setup(p_d) -> void:
	d = p_d
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(FONT_NAMES)
	font = sf
	var wide := FontVariation.new()
	wide.base_font = sf
	wide.spacing_glyph = 4
	font_wide = wide
	layer = CanvasLayer.new()
	layer.name = "GetawayQTE"
	layer.layer = 107
	d.add_child(layer)
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw)
	layer.add_child(canvas)
	catcher = Catcher.new()
	catcher.m = self
	layer.add_child(catcher)
	layer.visible = not d.opts.has("gw-prompts") or String(d.opts["gw-prompts"]) != "0"
	if d.opts.has("gw-selftest"):
		var Test = load("res://getaway/ui/selftest.gd")
		if Test != null:
			var node: Node = Test.new()
			node.setup(d, self)
			d.add_child(node)


func update(c) -> void:
	_c = c
	_t = c.t
	if not c.still and not d.released:
		_reconcile()
		if _enter_down >= 0.0:
			_skip_u = clampf((c.t - _enter_down) / SKIP_HOLD, 0.0, 1.0)
			if _skip_u >= 1.0 and c.t < SKIP_UNTIL:
				_enter_down = -1.0
				_skip_u = 0.0
				d.seek(SKIP_TO)
	canvas.queue_redraw()


func release(_d) -> void:
	# the prompts are over; the layer stays until the last result has slid out, then hides
	pass


func _log(n: String, down: bool) -> void:
	d.presses.append([_t, n, down])


func _enter(down: bool) -> void:
	if down and _t < SKIP_UNTIL:
		_enter_down = _t
	elif not down:
		_enter_down = -1.0
		_skip_u = 0.0


## Bring the log in line with the keys really held (a release eaten by the menu, focus loss).
func _reconcile() -> void:
	if d.auto:
		return
	for n in KEYS:
		var held := false
		for code in KEYS[n]:
			held = held or Input.is_physical_key_pressed(code)
		var logged := false
		for i in range(d.presses.size() - 1, -1, -1):
			if String(d.presses[i][1]) == n:
				logged = bool(d.presses[i][2])
				break
		if held != logged:
			_log(n, held)


# =====================================================================================
# drawing (pure: from _c.t and _c.q)
# =====================================================================================

func _draw() -> void:
	if _c == null:
		return
	var size := canvas.get_viewport_rect().size
	var P := Vector2(size.x * 0.5, size.y - BAR * 0.5)
	for raw in Timeline.QTES:
		var r: Dictionary = _c.q.get(raw[0], {})
		if r.is_empty():
			continue
		var st := prompt_state(raw, r, _c.t)
		if st.visible:
			_draw_prompt(P + Vector2(st.shake, st.dy), st)
	if _c.t >= 1.0 and _c.t < SKIP_UNTIL and not _c.still:
		_draw_skip(Vector2(size.x - 230.0, P.y))


func _col(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


func _draw_prompt(p: Vector2, st: Dictionary) -> void:
	var a: float = st.a
	var miss: bool = st.crack
	var hit: bool = st.phase == "hit"
	canvas.draw_circle(p, 34.0, _col(C_PANEL, a))
	canvas.draw_arc(p, 34.0, 0.0, TAU, 64, _col(C_FAINT if miss else C_FRAME, a), 1.0, true)
	canvas.draw_arc(p, 26.0, 0.0, TAU, 64, _col(C_FRAME_IN, a), 2.0, true)
	if st.fill > 0.0:
		canvas.draw_arc(p, 26.0, -PI * 0.5, -PI * 0.5 + TAU * st.fill, 64, _col(C_FAINT if miss else C_AMBER, a), 3.0, true)
	if st.close != null:
		var lead := 0.6 if st.phase == "lead" else 1.0
		canvas.draw_arc(p, 26.0 + 22.0 * float(st.close), 0.0, TAU, 72, _col(C_AMBER if st.sweet else C_SUB, a * lead), 1.5, true)
	var down: bool = st.down or hit
	var cap := Rect2(p - Vector2(15, 15), Vector2(30, 30))
	canvas.draw_rect(cap, _col(C_DOWN if down else C_PANEL, a))
	canvas.draw_rect(cap, _col(C_AMBER if down else (C_FAINT if miss else C_FRAME), a), false, 1.0)
	_text(font, String(st.key), p + Vector2(0, 5.5), 15, _col(C_AMBER if down else (C_FAINT if miss else C_TEXT), a), HORIZONTAL_ALIGNMENT_CENTER)
	var side: int = st.side
	if side != 0:
		var x := p.x + side * 43.0
		var cc := C_AMBER if hit else (C_FAINT if miss else C_TEXT)
		canvas.draw_polyline(PackedVector2Array([Vector2(x - side * 3, p.y - 6), Vector2(x + side * 3, p.y), Vector2(x - side * 3, p.y + 6)]), _col(cc, a), 1.5, true)
	if st.burst >= 0.0:
		var b: float = st.burst
		var rr := 26.0 + 26.0 * b
		canvas.draw_arc(p, rr, 0.0, TAU, 72, _col(C_AMBER, a * (1.0 - b)), 2.0 - b, true)
		var n: int = st.ticks
		for i in n:
			var ang := TAU * (float(i) + 0.5) / float(n)
			var dir := Vector2(cos(ang), sin(ang))
			canvas.draw_line(p + dir * (rr + 3.0), p + dir * (rr + 3.0 + 7.0 * (1.0 - b)), _col(C_AMBER, a * (1.0 - b)), 1.0, true)
	if miss:
		var pts := PackedVector2Array([Vector2(24, -31), Vector2(7, -9), Vector2(12, -2), Vector2(-6, 13), Vector2(-2, 17), Vector2(-19, 30)])
		for i in pts.size():
			pts[i] += p
		canvas.draw_polyline(pts, _col(C_CRACK, a), 3.0, true)
		for i in pts.size():
			pts[i] += Vector2(1.5, 0)
		canvas.draw_polyline(pts, _col(C_FAINT, a), 1.0, true)
	var lc := C_FAINT if miss else C_SUB
	var vc := C_FAINT if miss else (C_AMBER if hit else C_TEXT)
	_text(font_wide, String(st.mode), Vector2(p.x - 34.0 - (24.0 if side < 0 else 14.0), p.y + 4.0), 11, _col(lc, a), HORIZONTAL_ALIGNMENT_RIGHT)
	_text(font_wide, String(st.verb), Vector2(p.x + 34.0 + (24.0 if side > 0 else 14.0), p.y + 5.0), 13, _col(vc, a), HORIZONTAL_ALIGNMENT_LEFT)


func _draw_skip(p: Vector2) -> void:
	var a := clampf((_c.t - 1.0) / 0.4, 0.0, 1.0) * (1.0 - clampf((_c.t - (SKIP_UNTIL - 0.4)) / 0.4, 0.0, 1.0))
	var cap := Rect2(p - Vector2(29, 15), Vector2(58, 30))
	canvas.draw_rect(cap, _col(C_PANEL, a))
	canvas.draw_rect(cap, _col(C_FRAME_IN, a), false, 1.0)
	_text(font, "ENTER", p + Vector2(0, 4), 11, _col(C_SUB, a), HORIZONTAL_ALIGNMENT_CENTER)
	if _skip_u > 0.0:
		canvas.draw_rect(Rect2(p + Vector2(-29, 19), Vector2(58.0 * _skip_u, 1)), _col(C_AMBER_SUB, a))
	_text(font_wide, "HOLD  TO  SKIP", p + Vector2(42, 4), 11, _col(C_FAINT, a), HORIZONTAL_ALIGNMENT_LEFT)


## Text with its anchor on the baseline; RIGHT / CENTER align on x.
func _text(f: Font, s: String, at: Vector2, px: int, col: Color, align: int) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= w
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= w * 0.5
	canvas.draw_string(f, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
```
Note: `_skip_u` is live input state, not a function of t. It only draws the skip bar before
the first event and never reaches `q`, so purity holds for everything that matters. In stills
the skip hint is not drawn.

### 7.2 `getaway/ui/hud.gd`
```gdscript
extends RefCounted
## draft, not run. The getaway's screen furniture (getaway/notes/qte.md section 5): cinema bars,
## captions, the hand-over hint, the result card (CanvasLayer 106, not graded) and the title card
## (CanvasLayer 95 in a CanvasGroup, graded by the post filter). Everything is drawn from c.t,
## c.q and d.t_released; the speeder's HUD is faded in after the hint.

const Letters = preload("res://press/letters.gd")
const Qte = preload("res://getaway/ui/qte.gd")
const Timeline = preload("res://getaway/timeline.gd")

const BAR := 80.0
const BARS_OUT := Vector2(49.0, 50.2)
const HINT_IN := 49.8
const HINT_STAY := 4.0          ## after the release
const CARD := Vector2(1.2, 8.0) ## after the release
const HUD_FADE := 0.6
const T_TITLE := 29.2
const TITLE := "THE GETAWAY"
const TITLE_H := 30.0
const TITLE_OPTS := {"track": 0.28}
const TITLE_BASE_Y := 200.0
## [t0, text]: the duration follows the reading rule
const CAPTIONS := [
	[0.9, "Three nights at the high table.\nTonight the house knows my face."],
	[6.6, "First prize of the night.\nNobody said I had to win it."],
]

var d
var _c = null
var layer: CanvasLayer
var canvas: Control
var title_layer: CanvasLayer
var title_group: CanvasGroup
var title_canvas: Control
var font: Font
var font_wide: Font
var _title_polys: Array = []   ## per letter: Array of PackedVector2Array (screen px)
var _title_w := 0.0
var _hud_on := false
var show_bars := true
var show_caps := true


static func caption_span(cap: Array) -> Vector2:
	var chars := String(cap[1]).replace("\n", " ").length()
	return Vector2(float(cap[0]), float(cap[0]) + clampf(1.4 + 0.055 * chars, 2.4, 5.0))


static func card_text(q: Dictionary) -> Array:
	var clean := 0
	for id in q:
		if String(q[id].get("state", "")) == "hit":
			clean += 1
	var scraped := q.size() - clean
	return ["CLEAN %d OF %d" % [clean, q.size()], "" if scraped == 0 else "%d SCRAPED" % scraped]


func setup(p_d) -> void:
	d = p_d
	show_bars = String(d.opts.get("gw-bars", "1")) != "0"
	show_caps = String(d.opts.get("gw-captions", "1")) != "0"
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(Qte.FONT_NAMES)
	font = sf
	var wide := FontVariation.new()
	wide.base_font = sf
	wide.spacing_glyph = 4
	font_wide = wide
	layer = CanvasLayer.new()
	layer.name = "GetawayHUD"
	layer.layer = 106
	d.add_child(layer)
	canvas = _control(layer)
	canvas.draw.connect(_draw)
	title_layer = CanvasLayer.new()
	title_layer.name = "GetawayTitle"
	title_layer.layer = 95
	d.add_child(title_layer)
	title_group = CanvasGroup.new()
	title_layer.add_child(title_group)
	title_canvas = _control(title_group)
	title_canvas.draw.connect(_draw_title)
	_build_title()


func _control(parent: Node) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _build_title() -> void:
	# one entry per letter, so letters can switch on one by one
	_title_w = Letters.width(TITLE, TITLE_H, TITLE_OPTS)
	var x := 0.0
	var tr := float(TITLE_OPTS["track"]) * TITLE_H
	for i in TITLE.length():
		var ch := TITLE[i]
		var polys: Array = []
		for poly: PackedVector2Array in Letters.glyph_shapes(ch, TITLE_H, TITLE_OPTS):
			var p := PackedVector2Array()
			for v in poly:
				p.append(Vector2(x + v.x, -v.y))   # y up -> screen y down; origin added at draw time
			polys.append(p)
		_title_polys.append(polys)
		x += Letters._adv(ch, TITLE_H, TITLE_OPTS) + tr


func update(c) -> void:
	_c = c
	canvas.queue_redraw()
	title_canvas.queue_redraw()
	_flight_hud(c)


func release(_d) -> void:
	pass   # the hint, card and HUD fade keep running on update(c) after the hand-over


## The speeder's HUD comes in only after our hint is gone (no two fonts on one frame).
func _flight_hud(c) -> void:
	var cam = d.get("chase_cam")
	if cam == null or cam.hud == null or not d.released:
		return
	var t0: float = d.t_released + HINT_STAY + 0.4
	if c.t < t0:
		cam.hud.visible = false
		return
	if not _hud_on:
		_hud_on = true
		cam.hud.visible = true
	var root := cam.hud.get_child(0) as Control
	if root != null:
		root.modulate.a = clampf((c.t - t0) / HUD_FADE, 0.0, 1.0)


# =====================================================================================
# drawing
# =====================================================================================

func _col(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)


func _draw() -> void:
	if _c == null:
		return
	var t: float = _c.t
	var size := canvas.get_viewport_rect().size
	if show_bars:
		var h := BAR * (1.0 - smoothstep(BARS_OUT.x, BARS_OUT.y, t))
		if h > 0.0:
			canvas.draw_rect(Rect2(0, 0, size.x, h), Qte.C_CRACK)
			canvas.draw_rect(Rect2(0, size.y - h, size.x, h), Qte.C_CRACK)
	if show_caps:
		for cap in CAPTIONS:
			var span := caption_span(cap)
			if t >= span.x and t <= span.y + 0.35:
				var a := clampf((t - span.x) / 0.25, 0.0, 1.0) * (1.0 - clampf((t - span.y) / 0.35, 0.0, 1.0))
				var rise := 6.0 * (1.0 - clampf((t - span.x) / 0.25, 0.0, 1.0))
				_caption(String(cap[1]), Vector2(56.0, size.y - BAR - 24.0 + rise), a)
	_hint(t, size)
	_card(t, size)


func _frame_box(r: Rect2, a: float) -> void:
	canvas.draw_rect(r, _col(Qte.C_PANEL, a))
	canvas.draw_rect(r, _col(Qte.C_FRAME, a), false, 1.0)
	canvas.draw_rect(r.grow(-3.0), _col(Qte.C_FRAME_IN, a), false, 1.0)


func _caption(text: String, bottom_left: Vector2, a: float) -> void:
	var lines := text.split("\n")
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	var h := lines.size() * 21.0 + 20.0
	var r := Rect2(bottom_left.x, bottom_left.y - h, w + 32.0, h)
	_frame_box(r, a)
	for i in lines.size():
		canvas.draw_string(font, Vector2(r.position.x + 16.0, r.position.y + 25.0 + 21.0 * i), lines[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, _col(Qte.C_TEXT, a))


func _hint(t: float, size: Vector2) -> void:
	if t < HINT_IN:
		return
	var t_out: float = (d.t_released + HINT_STAY) if d.released else INF
	var a := clampf((t - HINT_IN) / 0.3, 0.0, 1.0) * (1.0 - clampf((t - t_out) / 0.4, 0.0, 1.0))
	if a <= 0.0:
		return
	var c := Vector2(size.x * 0.5, size.y - 50.0)
	_frame_box(Rect2(c - Vector2(190, 26), Vector2(380, 52)), a)
	var blocked := "" if d.released else Qte.handover_blocked()
	if blocked != "" and t >= Timeline.T_HANDOVER:
		_wide_center("RELEASE  " + blocked, c + Vector2(0, 5), 13, _col(Qte.C_TEXT, a))
		return
	var k := Rect2(c + Vector2(-165, -15), Vector2(30, 30))
	canvas.draw_rect(k, _col(Qte.C_PANEL, a))
	canvas.draw_rect(k, _col(Qte.C_FRAME, a), false, 1.0)
	canvas.draw_string(font, Vector2(k.position.x + 9.5, c.y + 5.5), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, _col(Qte.C_TEXT, a))
	canvas.draw_string(font_wide, c + Vector2(-126, 5), "THROTTLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, _col(Qte.C_TEXT, a))
	# the mouse: a rounded body (two arcs and two sides) and the button split
	var m := c + Vector2(30, 0)
	canvas.draw_arc(m + Vector2(0, -5), 8.0, PI, TAU, 16, _col(Qte.C_FRAME, a), 1.0, true)
	canvas.draw_arc(m + Vector2(0, 5), 8.0, 0.0, PI, 16, _col(Qte.C_FRAME, a), 1.0, true)
	canvas.draw_line(m + Vector2(-8, -5), m + Vector2(-8, 5), _col(Qte.C_FRAME, a), 1.0)
	canvas.draw_line(m + Vector2(8, -5), m + Vector2(8, 5), _col(Qte.C_FRAME, a), 1.0)
	canvas.draw_line(m + Vector2(0, -13), m + Vector2(0, -4), _col(Qte.C_FRAME, a), 1.0)
	canvas.draw_string(font_wide, m + Vector2(22, 5), "STEERS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, _col(Qte.C_TEXT, a))


func _wide_center(s: String, at: Vector2, px: int, col: Color) -> void:
	var w := font_wide.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	canvas.draw_string(font_wide, Vector2(at.x - w * 0.5, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _card(t: float, size: Vector2) -> void:
	if not d.released or _c.q.is_empty():
		return
	var u: float = t - d.t_released
	var a := clampf((u - CARD.x) / 0.4, 0.0, 1.0) * (1.0 - clampf((u - CARD.y) / 0.5, 0.0, 1.0))
	if a <= 0.0:
		return
	var r := Rect2(size.x - 28.0 - 300.0, BAR + 20.0, 300.0, 96.0)
	_frame_box(r, a)
	canvas.draw_string(font_wide, r.position + Vector2(18, 24), "THE  GETAWAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, _col(Qte.C_SUB, a))
	var i := 0
	for row in Timeline.QTES:
		var hit := String((_c.q.get(row[0], {}) as Dictionary).get("state", "")) == "hit"
		var p := r.position + Vector2(26.0 + 20.0 * i, 46.0)
		var dia := PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)])
		if hit:
			canvas.draw_colored_polygon(dia, _col(Qte.C_AMBER_SUB, a))
		else:
			dia.append(dia[0])
			canvas.draw_polyline(dia, _col(Qte.C_FAINT, a), 1.0, true)
			canvas.draw_polyline(PackedVector2Array([p + Vector2(-3, -4), p + Vector2(1, 0), p + Vector2(-1, 2), p + Vector2(3, 5)]), _col(Qte.C_CRACK, a), 1.2, true)
		i += 1
	var txt := card_text(_c.q)
	canvas.draw_string(font_wide, r.position + Vector2(18, 78), txt[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, _col(Qte.C_TEXT, a))
	if txt[1] != "":
		var w := font_wide.get_string_size(txt[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		canvas.draw_string(font_wide, r.position + Vector2(300.0 - 18.0 - w, 78), txt[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, _col(Qte.C_SUB, a))


## The title: deco capitals from press/letters.gd, lit one by one like a sign (graded layer 95).
func _draw_title() -> void:
	if _c == null:
		return
	var t: float = _c.t
	var tt: float = T_TITLE
	if t < tt - 0.3 or t > tt + 2.1:
		title_group.self_modulate.a = 0.0
		return
	title_group.self_modulate.a = 1.0 - clampf((t - (tt + 1.6)) / 0.5, 0.0, 1.0)
	var size := title_canvas.get_viewport_rect().size
	var o := Vector2(size.x * 0.5 - _title_w * 0.5, TITLE_BASE_Y)
	var rule_a := clampf((t - tt + 0.3) / 0.3, 0.0, 1.0)
	# kicker and rules
	var kw := font_wide.get_string_size("DARK  DECO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	title_canvas.draw_string(font_wide, Vector2(size.x * 0.5 - kw * 0.5, o.y - TITLE_H - 26.0), "DARK  DECO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, _col(Qte.C_SUB, rule_a))
	for y in [o.y - TITLE_H - 14.0, o.y + 12.0]:
		var x0 := o.x - 40.0
		var x1 := o.x + _title_w + 40.0
		title_canvas.draw_line(Vector2(x0, y), Vector2(x1, y), _col(Qte.C_FRAME, rule_a), 1.0)
		for x in [x0, x1]:
			title_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 2.5), Vector2(x + 2.5, y), Vector2(x, y + 2.5), Vector2(x - 2.5, y)]), _col(Qte.C_FRAME, rule_a))
	# letters, each switching on at tt + 0.07 i with one flicker
	for i in _title_polys.size():
		var on := tt + 0.07 * i
		var lit := t >= on and not (t >= on + 0.05 and t < on + 0.09)
		if not lit:
			continue
		for poly: PackedVector2Array in _title_polys[i]:
			var p := PackedVector2Array()
			for v in poly:
				p.append(o + v)
			for off in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
				var h := PackedVector2Array()
				for v in p:
					h.append(v + off)
				title_canvas.draw_colored_polygon(h, Color("#d08e4d", 0.12))
		for poly: PackedVector2Array in _title_polys[i]:
			var p2 := PackedVector2Array()
			for v in poly:
				p2.append(o + v)
			title_canvas.draw_colored_polygon(p2, Qte.C_AMBER)
```
Notes for the builder of these drafts:
- `Letters._adv` is a private static. Calling it from outside is the repo's habit (DESIGN
  quotes `_set_arm` and others). If you would rather not, sum
  `Letters.width(ch, h, opts) + track` per letter; it is the same number.
- The halo copies are drawn inside the same CanvasGroup as the letters, so the group fade has
  no double alpha. The halo's own overlaps are faint enough (0.12) not to matter.
- `T_TITLE` should move into `timeline.gd` once the shots owner fixes the wide painting shot.
  hud.gd then reads `Timeline.get("T_TITLE")` if it exists.

### 7.3 Self-test skeleton (`getaway/ui/selftest.gd`, cases in section 6)
```gdscript
extends Node
## draft, not run. --gw-selftest: see getaway/notes/qte.md section 6.
const Qte = preload("res://getaway/ui/qte.gd")
const Timeline = preload("res://getaway/timeline.gd")
const DT := 1.0 / 60.0
var d
var m
var _fails := 0

func setup(p_d, p_m) -> void:
	d = p_d; m = p_m
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok: _fails += 1
	print("[getaway-test] %s %s" % ["PASS" if ok else "FAIL", what])

func key(code: int, down: bool, echo := false) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = down
	ev.echo = echo
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func to_t(t: float) -> void:      # step the director with the fixed step until t
	while d.t + DT * 0.5 < t and not get_tree().paused:
		d.advance(DT)

func _run() -> void:
	# case 2 (all misses) first, then reset with d.seek(0) and d.presses.clear() between cases ...
	# (one function per row of the table in qte.md section 6)
	print("GETAWAY PASS" if _fails == 0 else "GETAWAY FAIL %d" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)
```

---------------------------------------------------------------------------------------------

## 8. Corrections to DESIGN.md
1. **Section 2, keys of Q1 to Q3:** SPACE becomes **W / E / W** (Q1 hold W, Q2 tap E, Q3 tap W).
   SPACE is the flight brake, polled at `speeder/actors/vehicle.gd:187-190`. W is thrust
   (`:186`) and E is climb (`:185`). The spine's placeholder `timeline.gd` QTES still says
   SPACE; section 1.2 has the replacement rows (the windows shortened to 0.9 s, the label is
   the verb only).
2. **Section 3, "the speeder reads keys only while the mouse is captured":** true for W S A D
   Q E and the arrows (`vehicle.gd:181-186`). **Not for SPACE:** the brake is
   `is_physical_key_pressed(KEY_SPACE) or not captured` (`:190`), so it brakes in every mouse
   mode. L toggles the rear light uncaptured too (`:164`).
3. **Section 3, input:** M cannot be blocked by the sequence. The menu reads it in `_input`
   (`scene_menu.gd:130-135`) and is added after the camera rig (`main.gd:165` after `:159-162`),
   so it receives every key before any node under the director. The design therefore treats
   the menu as the sequence's pause.
4. **Section 3:** Esc quits through the input action `quit` in `main.gd` `_unhandled_input`
   (`main.gd:258-259`, bound at `:300`). It is not a raw keycode, but the effect is the same,
   and a node that marked Esc handled in `_input` would stop the quit. We do not.
5. **Section 5:** the context fields are `c.set_id` and `c.free_flight` in the spine's
   `ctx.gd`, not `set` and `free` (both clash with Object methods). The module code here uses
   the spine's names.
6. **Section 7, screen furniture:** the speeder HUD's key list sits bottom-left at
   -124..-22 px (`speeder/hud.gd:33-37`), exactly where our captions go. That is why the
   flight HUD is held back until our hint is gone (section 5.6). The UI canvas is the project
   viewport 1672 x 941 with `canvas_items` stretch (`project.godot:20-22`): sizes in canvas px
   need no scaling code.
7. Verified as written: post filter on layer 100 (`scripts/look.gd:64`), HUDs on 105
   (`speeder/hud.gd:18`, `openworld/hud.gd:26`), menu on 108 (`scene_menu.gd:62`), fade on
   110 (`main.gd:195`), key caps 28 x 28 (`scene_menu.gd:337`), the menu palette
   (`scene_menu.gd:31-41`).

## 9. Open questions only the user can answer
1. **W / E / W instead of SPACE** for the first three events. This is my call, so that the
   events teach the flight keys. Does the user want SPACE back as the classic "action" key?
2. **The title text:** "THE GETAWAY" with "DARK DECO" above it? Or another name?
3. **Captions:** a first-person noir voice ("Tonight the house knows my face"), or none at
   all?
4. **Difficulty:** taps cannot be failed by mashing early (early presses are ignored, not
   punished). Only no press at all, or the wrong dodge side, scrapes. Generous enough, or does
   the user want early presses to count as misses?
5. **The result card** after the hand-over: wanted, or does it break the "seamless" feeling?
6. **Esc and the digit keys** stay live during the sequence (Esc quits, a digit leaves). Fine,
   or should the sequence swallow the digits?

## 10. What the next phase must know first
- **Spine (director):**
  - section 3.7: the press log, `seek`, `advance`, `auto`, `released` / `t_released`,
    `chase_cam`;
  - `q = Qte.results(...)` computed **before** `path.car` every frame;
  - the dt clamp, no advance while paused, modules updated after the hand-over;
  - the hand-over gated on SPACE / S (section 3.4);
  - the casino walker deactivated (`player._active = false`) because he polls W A S D;
  - the mouse captured on the first live frame;
  - the `--gw-prompts=0` flag.
- **Shots:**
  - the new QTES rows (1.2) and the hit-stop rate keys (section 2); re-time `SIM_T0` and the
    train after them;
  - the camera kick amplitudes;
  - the picture is y 80..861 while the bars are in, and the prompt lives in the lower bar;
  - the title zone x 436..1236, y 120..230 at t 29.2..31.3.
- **Path, car, fx, cast, ext:**
  - the world branches at `t_close` only;
  - the miss variants and damage bits of section 1.3 (`belly`, `lamp_l`, `flank_l` / `_r`,
    `roof`);
  - the path extended 4 s past the hand-over for the SPACE wait;
  - path variants rejoin within 1 story second.
