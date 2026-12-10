# Speeder body workshop

**1** or **M → Speeder · Karosserie-Werkstatt** opens the empty workshop.
AUREL BANK remains available through M. Scene 7 retains the existing speeder.

Two new wheel-less body studies interpret the supplied Mercedes references:

- **Atlas / Tourer:** tall radiator face, long bonnet, upright split windscreen,
  open rear passenger bench and folded roof; a crowned bonnet with rolled shoulders
  opens into a broad scuttle. Long rear fenders contain larger turbine inserts.
- **Velour / Roadster:** lower two-seat cabin, long narrow bonnet, swept fenders and
  tapering boat tail. Its arched bonnet has upright cheeks and curves into the existing
  windscreen base; four rounded turbine inserts sit in the swept fenders.
- **Speedster / Original:** the existing twin-turbine speeder, for comparison.

Each turbine follows the actual fender profile at its upper shoulders. Broad, rounded
lower casings now project both downward and sideways beyond the covers, tapering into
the rear return. The front pair has full circular mouths ahead of the fender tips:
open recessed fans, throats and centre bullets reuse the original speeder's geometry,
deformed together with the casing so the intake stays joined. The central bumper leaves
the openings clear. The tourer's rear inserts are longer and deeper than the front pair;
their noses stay closed pending a possible separate upper intake design.
Thin parting lines distinguish the inserts from the body without hanging mounts.
Both bonnet shells use dedicated crown/shoulder/cheek profiles, with radiator surrounds,
seams and vents following their actual surfaces.

The palette stays painted slate/teal with small amber lamps. The existing full-size
detective, front seats, footwells, yoke and gauges retain their established fit.

| Key | Workshop |
|---|---|
| J / K | Previous / next body |
| WASD, Q / E, mouse | Move around the vehicle |
| Shift, wheel | Move faster / change camera speed |
| H | Home view |
| V | Switch style lens / freely pitched perspective |
| Enter | Fly the selected body at the existing practice jetty |
| Backspace | Return from the flight trial to the workshop |
| Tab, F3, M | Release cursor, hints, scenes |

Flight uses the unchanged `speeder/actors/roadster.gd` and `speeder/camera.gd`:
W/S thrust, wheel 5–350 km/h, A/D roll, local mouse yaw/pitch, Q/E height,
Space brake/undock, F dock/enter/exit, V cockpit, held RMB free look, R reset.
Quiet-input upright recovery, turn stiffness and camera behaviour are unchanged.
The variant collision cylinder is fitted to actual model and driver vertices around
the existing pivot. Only its dimensions differ to cover the longer body.
For the two broader bodies, the workshop's practice jetty moves 0.24 m outward as a
whole, including its rails and colliders. The established boarding exit remains fully
supported. The original speeder's jetty placement is unchanged.

```
Godot --path . -- --scene=coachwork
Godot --path . -- --scene=coachwork --variant=streamliner
Godot --path . -- --scene=coachwork --variant=tourer --flight
```

The workshop uses one vehicle at a time, so only one controller reads input.
`session.gd` remembers the choice and mode during scene reloads. The base vehicle's
model construction is a small overridable method; the original default and city
model are unchanged. New geometry, camera wrapper and selector live in this folder.

The integration check passes **74 assertions**: all three selections, original seated
anchors, full mesh coverage by the final collider, clear dock placement, camera/boarding
behaviour and identical sampled flight traces under the same thrust, mouse and roll input.
Twelve Forward+ round-trip review views (front, rear, both sides, top and underside for
each new body) contain **zero magenta back-face pixels** and no script errors or warnings.
The floor is omitted for underside review; the empty background is intentional.
The 74 assertions and twelve views were repeated after enlarging the turbines and
sculpting the bonnets. An additional 18 clearance checks covered resting hull clearance,
walker support, reboarding, full undocking and assisted redocking for all three bodies.

```sh
"$GODOT" --headless --path . --script res://speeder/variants/check.gd -- --no-hud
"$GODOT" --path . --position -2500,-2500 --script res://speeder/variants/interaction_check.gd -- --hud
```

The native input run passes **29 assertions**, including J/K selection and wraparound,
Enter/Backspace transitions, cockpit switching, boarding, undocking, forward thrust,
speed wheel and held-RMB free look. The harness restores capture with Tab if the OS
releases the off-screen test window during a scene change.

Native input and cockpit captures are written to ignored `screenshots/coachwork/`.
On Windows run native checks through the existing hidden-desktop runner.

![Atlas open tourer with turbines fitted into its fenders](reference/tourer.png)

![Atlas side view showing the larger rear turbine](reference/tourer_side.png)

![Velour roadster with rounded integrated turbines](reference/streamliner.png)

![Velour side view showing the continuous fender and turbine profile](reference/streamliner_side.png)
