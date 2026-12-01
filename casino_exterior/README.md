# Casino exterior workshop

One complete building, from its foundation to the lantern crown. Open it with **8**
or start Godot with `-- --scene=casino_exterior`. The existing casino interior is
still on **5**, and the city is on **7**. The default startup scene remains the city.

The tower is **1,200 m high**, from y = −450 to y = 750, with a nominal **112 × 104 m**
base inside the city's 120 m lot size. Its coordinates use the default dimensions
of `openworld/plan.gd`; guest arrival is at L8 (568 m), service arrival at L4 (244 m).
It is a standalone design study; it has not been installed in the generated city.

The two supplied December 1 references inform different faces of this building:

- The public front and crown: tall glowing arches, bronze fanlights, a stepped fan
  crown and a small amber lantern.
- The side and rear: a smaller stepped bronze staff entrance, a wall sconce and
  narrow utility risers.

The reference vehicles, neighbouring buildings, exterior landings and railings
are outside this pass. Doors are closed facade features. This scene has no walking
routes, interior rooms or actors. Architecture uses the shared flat painted
materials with no texture or dynamic lights. Inspection haze is lighter than the
city cloud bank so the entire foundation stays visible.

The orbit camera is an explicit user-approved exception for this workshop. Its
controls reuse the existing local building study. Existing scene cameras and the
shared character rig are unchanged.

![Full tower, crown and service facade](reference/preview.jpg)

| Control | Action |
|---|---|
| Left drag | Orbit the current focus |
| Right drag | Look around from the current camera position |
| Middle drag | Pan |
| Wheel | Zoom |
| WASD, Q/E | Fly horizontally, down/up; Shift speeds up |
| R | Frame the whole tower |
| H / J | Guest entrance / service door |
| C / B | Crown / foundation |
| F3 | Hide/show help |

## Editing and review

`design.gd` holds dimensions, tier outlines and the palette. `regions/building.gd`
builds the whole exterior; `regions/stage.gd` is just the empty ground plane.
Shared changes are limited to the registry and key 8 in `scripts/main.gd` and the
scene registry documentation.

On macOS, with Godot 4.7.2 installed or `GODOT` pointing to it:

```sh
python3 casino_exterior/tools/review.py
```

This uses the existing minimized macOS capture harness. It checks full-height
framing, dimensions, controls, unchanged scene keys and closed facade coverage
from 16 views using magenta/green background comparisons. Empty sky outside the
tower is intentionally excluded from the hole mask. Reports and ten review images
are written to the ignored `screenshots/casino_exterior/review/` directory.

For a single view, use `--exterior-view=overview|front|back|left|right|top|entrance|crown|service|foundation`
after `--scene=casino_exterior` in the game arguments. Windows users should use the
existing hidden `tools/shot.py` runner with `--scene casino_exterior` and
`--extra=--exterior-view=crown`. The macOS review wrapper does not change those tools.
