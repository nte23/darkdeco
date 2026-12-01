# Dark Deco

A living art-deco city vignette in Godot 4.7, built to match `reference/concept.jpg` from a
fixed camera: a streamliner crosses the viaduct, people walk the walkways, and you steer
one of them.

## Run
Open the folder in Godot 4.7 (Forward+) and press F5, or from a terminal:

```
"C:\Users\slein\Tools\Godot_v4.7.2\Godot_v4.7.2-stable_win64.exe" --path C:\code\darkdeco
```

## Controls
| key | action |
|---|---|
| WASD / arrow keys | walk (W = away from the camera) |
| Shift | run |
| mouse position | lean the camera a little (parallax: near buildings slide against the far city) |
| mouse wheel / + - | zoom in on the walker (up to 5x; the view follows them) |
| middle mouse | reset zoom to the full composition |
| M | scene menu: every scene, grouped, with its key (W / S choose, Enter or a click switches, M / Esc close) |
| 1 | Vale House |
| 2 - 7 | rooftops, undercity, interior, casino, cornertest, openworld |
| F1 | split-screen compare with the concept art (move the mouse to slide) |
| F2 | crossfade compare with the concept art (mouse x = blend) |
| F12 | screenshot to `user://screenshots` |
| Esc | quit (closes the scene menu instead while it is open) |

The camera trails your walker by a couple of meters as you move, so the city shows real
depth. It only slides, never turns, inside a range tested to have no holes
(`scripts/camera_rig.gd`, values per scene in `scripts/scenes/city.gd`). Screenshots and the F1/F2
compare use the exact concept view.

## Matching tools
```
python tools/shot.py out/shot.png            # render the concept pose (t = 0) at 1672x941
python tools/shot.py out/later.png --time 12 # the same scene 12 s later
python tools/compare.py out/shot.png --out out/cmp --region 760,400,1420,760 --zoom 2
```

See `docs/DESIGN.md` for how it works, and `docs/WORLD_PLAN.md` / `docs/AGENT_GUIDE.md` for
the scene contract and the authoring API.
