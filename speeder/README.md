# Speeder flight prototype

Open with **M → Speeder · Flugtest** or `--scene=speeder`.
Key **1** opens the new [body workshop](variants/README.md): Atlas tourer, Velour roadster
and the original speeder, with free inspection and the unchanged flight controller.
The original city remains available through **M → City** and `--scene=city`.
**Scene 7** now starts beside this speeder on the MERIDIAN forecourt, with the city’s
terraces, roofs and loading platforms available; see `openworld/speeder/README.md`.

The scene now starts seated at **Teststeg 01**, one floating practice jetty above an
untextured slate floor. There are no walls, ceiling or fog. **Space** releases the berth
and moves the speeder clear of the platform; **F** exits onto the jetty instead.

## Self-righting flight trial

The speeder trial and scene 7 use the same agile flight controller with full axial rolls and a
idle attitude assistance. Full loops, inverted flight and connected roll/pitch
manoeuvres remain controllable. The city subclass adds landing and ground starts;
all flight tuning is inherited unchanged. `--classic-flight` selects the earlier
controller in either scene for comparison and regression checks.

## Playtest controls

| Input | Flying | On the jetty |
|---|---|---|
| Mouse | Local yaw / pitch, including through full loops; up pulls toward the craft’s roof | Orbit the character |
| Wheel up / down | Raise / lower the speed limit (5–350 km/h) | — |
| V | Switch chase / first-person cockpit camera | — |
| Hold right mouse | Look around; release to return to the flight view | Release/capture cursor |
| W / S | Forward thrust / brake, then slow reverse | Forward / back |
| A / D | Roll left / right; quiet attitude input eventually recovers upright | Left / right |
| Left / right arrows | Strafe left / right | Left / right |
| Q / E | Descend / climb | — |
| Space | Strong brake to hover; a fresh press while docked undocks | — |
| F | Dock when the prompt appears; exit when parked | Enter near the boarding opening |
| Shift | — | Run |
| R | Reset to the berth, seated | Reset to the berth, seated |
| L | Toggle rear light | Toggle rear light |
| Tab | Release or capture cursor; flight brakes while released | Release or capture cursor |
| F3 / M | Hints / scene menu | Hints / scene menu |

A/D controls roll speed, allowing complete rolls in either direction at rest
and while flying. Mouse pitch has no angular stop: loops, vertical flight and
inverted flight remain possible. Both views use the craft's local axes, so pulling
up when inverted first points the nose downward. A half roll followed by pulling
through a descending half-loop can reverse course. The chase camera's delayed
bank follow does not rotate these control axes.

Deliberate mouse or A/D input takes priority over attitude assistance. On release,
angular roll momentum damps quickly, leaving a short handoff window for the next
part of a manoeuvre. After **0.65 seconds** without attitude input, assistance fades
in over **0.45 seconds**, allowing the body to catch its aim first (up to 1.2 seconds).
It then returns the **combined** orientation to level at every speed, including
with W held and from exactly inverted or vertical poses. Already-upright poses
after a half-loop plus half-roll are not tipped again by independent springs.

Q/E changes height with world-vertical thrusters. Space brakes translation while
pitch and rolls remain available. Thrust and right-mouse free look do not postpone
recovery. Mouse-led turns add a small bank of up to **18°**; A/D rolls do not force yaw.

The flight response is agile: forward acceleration is **32 m/s²**, lateral
correction **40 m/s²**, vertical acceleration **20 m/s²**, and Space braking
**50 m/s²**. The high-speed mouse resistance remains, with a yaw-rate cap that
falls from **35°/s** to about **17.4°/s** at 350 km/h. Mouse target lead stays
within 0.6 seconds of attainable rotation, preventing long queued turns.
Speed-limit reductions remain smooth, and mixed-axis input cannot create
new overspeed. These are playtest handling values for a fictional repulsor craft.

Manual roll speed ranges from **90°/s** in hover to **130°/s** at full authority;
pitch rate is capped at **85°/s**. These are angular-rate limits, not limits on the
angles a manoeuvre may reach. Complete orientations are retained as rotation bases,
so passing vertical does not flip the controls or lose an inverted attitude.

The exterior camera follows rolls once relative bank exceeds about **45°**,
keeping the vehicle's upper side visible. During loops the boom follows the actual
body attitude, so a leading mouse target cannot swing it below the hull. It settles upright with the body even
at cruising speed. The cockpit follows the driver's real orientation.

The wheel sets the speed limit from **5 to 350 km/h**, starting at **125 km/h**, with
finer steps at the low end. The HUD shows actual speed and the selected limit. W
still gives thrust; lowering the limit decelerates smoothly. Parking, re-entry and R
keep the selected limit. Reverse remains 3.2 m/s, lateral/vertical 5 m/s; the selected
limit also caps combined movement at low settings for precise manoeuvring.

The chase view shares the current vehicle position, keeping the ship centred and at
a steady distance even at 350 km/h and through curves. A sphere sweep protects the
camera's near plane around obstacles. **V** switches to the existing driver's eye
point, using a 78-degree perspective lens and a 4 cm near plane. The cockpit follows
pitch and full roll; mouse steering follows the craft’s local axes in both views. Head/hat are
hidden only in this view, with hands and controls retained. HUD hints sit above the
windshield. Exiting returns to the walking camera and re-entry restores the chosen
flight view. Hold **right mouse** to look around without changing the ship’s mouse
aim; thrust and keyboard flight continue. Releasing it smoothly recentres the view.
Free-look mouse motion stays relative to the view. Tab releases the cursor. Menus,
focus loss, resets and view/boarding transitions cancel the look hold. V and right
mouse retain their original inspection controls in `--inspect` mode.

Approach **in the direction of the amber arrow**, from behind the berth (world +X),
alongside the platform. Slow below 2.5 m/s, match its height within 0.7 m and its
heading within 25 degrees, and move close to the berth centreline. The context hint
explains which adjustment remains. **F** accepts a clear approach within 8 m;
the speeder aligns and glides into place over 1.8 seconds. The gate opens only after
arrival. A held brake cannot trigger undocking: release Space and press it again.
The waypoint keeps the test jetty findable after flying away; **R** restarts the trial.

Entry/exit currently switches between the seated pose and the same detective's
normal walking rig with a camera transition. A climbing-in animation, damage,
and city traffic are outside this playtest. Scene 7 provides the open-world test.

Earlier reference captures of the vehicle and camera layout:

![Full roll with the chase camera following the bank](reference/spring_roll.png)

![Self-righting recovery after releasing A/D](reference/spring_recovered.png)

![Parked beside the practice jetty](reference/flight_docked.png)

![The detective on the jetty after exiting](reference/flight_walking.png)

## Vehicle design

The design combines the broad roadster silhouette and exposed
front turbines of the user's yellow XJ6 images with the curved windscreen of the red
landspeeder. It uses the game's painted slate/teal palette and small amber lamps.

The driver uses the existing detective rig, at normal scale
with the established player outfit, both hands on the yoke and feet in the footwell.
The vehicle and all its controls are uniformly 20% smaller than the first occupied
pass; the NPC keeps his original size. Both seats sit 8 cm farther back and 3.2 cm
lower, with backrests reclined about 19 degrees. The driver's hips sit 9 cm above
the cushion; his 18-degree recline lowers his head by about 4.7 cm while adding room
between his torso and the yoke. Leg IK keeps his feet on the existing heel pads.
The pedals sit farther
forward to leave space for full-size shoes. The seated pose follows the vehicle’s flight and hover. The
passenger seat stays empty. `--no-driver` shows the vehicle alone for comparison;
the unoccupied cockpit detail images below use that arrangement.

![Existing detective seated at the controls](reference/npc.png)

![Driver pose inside the cockpit](reference/npc_cockpit.png)

![Lower, slightly reclined driving position](reference/npc_profile.png)

The front is **−X**, the rear **+X**. The vehicle is about **6.6 × 2.5 m** in plan.
Two large forward turbines hang between narrow side strips and a low bumper.
The strips sit close to the intake envelope and blend into the body flanks.
Their recessed mouths contain broad fan vanes, dark center bullets and three casing
bands. Behind them are a low curved cowl, a deep two-seat cockpit, a wraparound
windscreen and a high rear deck that begins at roughly windscreen height behind the
cabin. It stays almost level for a short stretch before rolling softly into the round
tail. Two shallow headrest ridges follow that same gentle profile. One continuous amber
light bar follows both rear corners and joins across the centre of the tail. Its
6.4 cm face has a narrow bezel; **L** switches
the light and painted bezel spill together.

![Slim continuous rear light bar](reference/lightbar.png)

Short seat cushions leave deep separate footwells in front of both seats, with clear
space under the suspended dash.
Contoured backrests, head pads, seat rails, buckles and side armrests define the seats.
An aircraft-style two-horn yoke has curved grips, thumb controls and a stepped column.
Three analog instruments, two pedals, a central throttle and a passenger grab handle
complete the cabin. The actual scene was checked for an unscaled NPC, reachable
grips, supported soles and knee clearance after resizing.

![Two-seat cabin with recessed footwells](reference/cockpit.png)

![Aircraft-style yoke and analog instruments](reference/driver.png)

![Reference-based speeder, front quarter](reference/three_quarter.png)

![Raised rear deck and slim turbine-side strips](reference/side.png)

![High rear body rolling into the rounded tail](reference/rear.png)

![Cockpit, windscreen and exposed turbine arrangement](reference/top.png)

## Inspection camera

Start with `--inspect` for the original empty workshop and free camera.
`--pose` or `--free` also selects inspection mode, with no jetty or gameplay physics.

**WASD** move, **E/Q** up/down, **mouse** look, **Shift** faster,
**wheel** change speed, **Tab/right mouse** release/capture the cursor,
**H** home, **V** style lens/free perspective, **F3** hints.

The home view fits the resized vehicle from the front quarter, with both intakes in view.
Speed starts at 3.4 m/s for working around one vehicle. The style lens keeps verticals
parallel; **V** enables full pitch for looking down onto the cockpit or inspecting
the underside. `--pose=x,y,z,yaw[,pitch]` and `--free` work for review shots.

## Implementation and scope

`model.gd` assembles reusable geometry, authored in model coordinates. Its `SCALE = 0.80`
is applied to a `Model` node beneath the unscaled hovering assembly; the driver is
its sibling, so he retains his normal size. The shadow and inspection framing use the same
scale. `body.gd` supplies the curved shell and closed
cockpit well; `cockpit.gd` builds the seats as a separate offset assembly, plus footwells and controls, with the swept
steering assembly in `yoke.gd`. `engine.gd` builds the twin turbines; `windscreen.gd` supplies a curved,
closed glass shell; `rear_lights.gd` fits the lamps to the tail. The vehicle actor is a `CharacterBody3D` with a longitudinal cylinder covering all roll angles and five
states: flight, docking, docked, undocking and walking. Its unscaled `Speeder` child
provides the visual bank, pitch and ±3.2 cm free-flight hover. `dock.gd` owns the
closed platform, rails and matching gate collider. `pilot.gd` reuses the established
player controller without changing the shared actor scripts. `camera.gd` supplies
the chase/walking camera; `inspection_camera.gd` preserves the old review camera. `driver.gd` attaches the existing rig
and reuses the casino's seated coat drape and arm reach. `set_rear_light(on)` remains available to other controls. Camera changes stay inside this scene's `camera.gd` and `roll_follow.gd`.

The self-righting trial is implemented by `actors/roadster.gd`, which inherits the
boarding, collision hull, driver and speed selection from `actors/vehicle.gd`.
The city vehicle inherits this controller directly and adds its surface-landing
and ground-start behaviour.

The prototype stays inside `speeder/`. The shared registry and scene documentation
only identify the new scene and its controls. Collision layers: world/rails 1,
walker 2, vehicle 4. The vehicle collides with the world; the walker with world and
vehicle. Flight input uses physics ticks and exponential damping.

`--start-flight` starts on the approach, `--start-walking` starts on the jetty,
and `--hud` includes the controls in a screenshot. A normal shot keeps gameplay
still; the seated and walking screenshots therefore reproduce the starting states.

Review options: `--no-speeder`, `--no-driver`, `--no-rear-light`, `--shot-time=T`,
`--inside-check` (magenta back-face twins on opaque vehicle meshes). Check front,
rear, both sides, top and underside. The workshop's open background is intentional;
whole-frame background differences are not a hole test for this scene.

## Validation

The free-manoeuvre controller passed **281 native assertions**. After the chase-boom
correction, the targeted camera/manoeuvre subset passed **113 assertions**, including
new checks that the boom stays above the hull through loops, reversals and recovery.

`tools/upright_check.gd` checks the default controller: both-direction full loops
and rolls at 0/125/350 km/h, real half-roll/pull-through reversals in chase and cockpit,
local control axes despite chase-camera lag, pole continuity, combined-pose recovery,
speed/acceleration, collisions, docking/reset, free look and 30/60/144 Hz. Run on macOS:

```sh
"$GODOT" --path . --position -2500,-2500 --script res://speeder/tools/upright_check.gd -- --scene=speeder --hud
```

Append `--camera-maneuvers-only` for the targeted loop, reversal and camera subset.
Both native runs have no errors or warnings.

The older spring-roll reference captures above document the vehicle/camera layout.
Current manoeuvre captures and city integration validation are in
`openworld/speeder/README.md`.

The earlier full-orientation suites below require `--classic-flight` when using
scene 1. The bank/free-look suite was rerun in that comparison mode: 83 checks
passed with the new profile selection and shared camera/HUD interface. They describe the optional comparison profile, not the current default flight model.


`speeder/tools/flight_check.gd` instantiates the real scene and runs 59 checks:
entry/exit and input guards, all movement axes, coasting/braking, docking eligibility
and interpolation, scale preservation, and actual hull/player/rail/gate collisions.
Run it with the project’s Godot 4.7.2 executable on macOS:

```sh
"$GODOT" --path . --position -2500,-2500 --script res://speeder/tools/flight_check.gd -- --scene=speeder --cam=0,8,15,0,-15 --classic-flight --no-hud
```

It needs a native display: Godot’s headless display does not support captured mouse
input. On Windows use the existing hidden-desktop runner, per `AGENTS.md`.
`speeder/tools/pitch_check.gd` additionally checks unrestricted mouse steering,
vertical flight at 350 km/h, continuous loops, centred framing, full-orientation hull
collision and independent walking orbit. `speeder/tools/speed_check.gd` checks wheel
input guards, both ends of the speed range, deceleration and high-speed collisions.
`speeder/tools/camera_check.gd` adds 72 checks for high-speed following at 30/60/144 Hz,
first-person controls/visibility/transitions and camera clearance.
`speeder/tools/lookaround_check.gd` passes 83 checks for bank following and held-RMB
free look, including continuous rolls, untouched flight aim, smooth return, keyboard
flight during free look and pause/focus/input guards. `speeder/tools/dynamics_check.gd`
adds 199 checks for actual-speed angular response, stable upright recovery from
combined attitudes, wall contact, parking yaw/strafe, free look during recovery and
the handoff to berth animation. It also checks manual 3D hover steering with and
without Space, target catch-up before recovery, slow manoeuvres, idle reset,
blocked-rotation timeout and free look without renewed steering grace. Recoveries
are checked at 30/60/144 Hz. Six Forward+ views of the
berth, flight, walker, underside and original workshop report no script errors or
visible opaque back faces with `--inside-check`.
`speeder/tools/steering_check.gd` adds 78 checks for exponential horizontal response,
physical turn radii at 125/250/350 km/h, bounded target lead and reversals, acceleration
without further mouse input, bank/pole/cockpit axes and unchanged free-look sensitivity.
