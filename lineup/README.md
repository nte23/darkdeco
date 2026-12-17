# The buildings

Press **2** for the three residences and the broadcast tower. All four are exterior studies for the free camera. Their entrances line up with the exhibition's main promenade level (L4). They have no apartment interiors or assigned lots in Lantern Quarter.

![The new exteriors from the south](reference/studies.png)

| From left to right | Height above L4 | Details |
| --- | ---: | --- |
| Twin towers | 222 m | One vaulted glass salon spans the two apartment wings. The arch beneath it opens through the full depth of the building. |
| Riviera | 202 m | Curved balconies, a winged sunrise and a penthouse lounge. This is the only one with its name on the facade. |
| Terrace house | 190 m | Four planted terraces below a glazed winter garden. |
| Broadcast house | 408 m to the aerial tip | Fluted setbacks, a winged diamond, a faceted lantern and a lattice mast. |

For comparison, MERIDIAN reaches 233 m above L4 in the exhibition. The compressed version in Lantern Quarter reaches 174.75 m. These measurements exclude the shafts below the promenade and any glow above the roof.

## Camera

- **N / P** steps forward or back. From the overview use **N** for the twin towers or **P** for the broadcast house.
- **Z / X** shows the entrance or roof of the current study. **B** returns to the four together.
- **WASD** and the mouse fly freely. **E / Q** rises or descends. Scroll for speed, hold **Shift** to accelerate, **V** switches lenses, **F** previews city haze and **F3** hides both displays.
- **H** loads the other 20 buildings the first time, then frames the whole collection. Large buildings can take several seconds each. In the full row **N / P** also visits the original models, including Séraphine. Press **1** to return to the playable quarter.

![The shared roof salon seen with X](reference/salon.png)

## Reproducing the views

Start with `-- --scene=lineup`. For the complete collection from the outset use `--lineup-all`. For a selection pass `--lineup-only=bellavista,riviera,palmcourt,mercury`. These internal IDs also work with `--lineup-at`. Scene 2 uses the hand-built lot installer with the original colors and no file watcher.

On macOS run `"$GODOT" --path . --position -2500,-2500 --script res://lineup/check.gd -- --hud --check-all` using Godot 4.7.2. Omit `--check-all` to skip the older buildings. Add `--lineup-shots=/private/tmp/lineup-views` to capture the overview, facades, doors and crowns. On Windows follow the repository's hidden-desktop instructions.
