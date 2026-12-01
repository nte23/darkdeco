# Casino building study

The requested `blank` scene now contains one complete casino exterior. The main entrance
and the quieter east service facade belong to the same building. The design uses the
casino references in `tower/reference/` and the `darkdeco-style` skill.

At the default city settings it is **1,200 m tall**, from ground **−450 m** to mast **750 m**,
inside a **120 × 120 m** lot. Heights follow `openworld/plan.gd`; guest doors are at L7
(480 m), service doors at L2 (80 m). The study has no exterior walks, balconies, dock
platforms, neighbouring buildings or traversable interior. Doorways are closed facade
studies ready for the next design pass. It is not installed in the open world.

Start the game with `--scene=blank` after the engine's `--` separator:

```sh
"$GODOT" --path . -- --scene=blank
```

The camera starts with the entire building visible. **H** returns to the full view;
**J** frames the guest arch; **O** the service side; **C** the crown. Fly with **WASD**,
**Q/E** for down/up, **Shift** for speed, and **Tab** to release the mouse. **F** toggles
the optional city-haze preview. The default style lens keeps verticals vertical.

Edit `plan.gd` for dimensions, `regions/foot.gd`, `body.gd`, `front.gd` and `crown.gd`
for the four parts. `kit.gd` contains closed solids and painted light; no engine lights
or textures are used. The existing city, `tower` and `press` geometry is unchanged.

Checks (Pillow and NumPy required for the Python tools):

```sh
python blank/tools/views.py --name review
python blank/tools/views.py --name review --inside-check
python blank/tools/lit_share.py --tag review
"$GODOT" --headless --path . --script res://blank/tools/check.gd -- --scene=blank
```

Windows renders retain the existing hidden-desktop runner. macOS uses the installed
Godot 4.7.2 runtime with Metal; `GODOT` overrides discovery. Rendered views and logs go
to the ignored `screenshots/blank_work/` folder. `preview/design.jpg` is the reviewed
overview committed for the pull request.
