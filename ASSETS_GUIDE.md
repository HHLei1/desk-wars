# Desk Wars asset guide

Import `project.godot` in Godot 4.3 or later and press F5. Choose a character and click **Start Battle**. The **Controls** page lists the bindings. Esc opens sensitivity and volume controls during combat.

The game starts with empty asset folders. To replace a generated asset, copy the file under the matching name below, let the Godot editor finish importing it, then restart the game. File names are lowercase and case sensitive. Remove the file and restart to restore that fallback. Keep the original source files in version control. Godot recreates the local `.godot/` cache.

## Blender models

Export **glTF 2.0 → GLB** with embedded materials. Center each object at the origin, apply rotation and scale, and normalize its bounding box to 1 × 1 × 1 before export. Use Blender's default glTF Y-up conversion. In Godot, X is width, Y is height, Z is depth, and the front cover faces +Z. The builder scales each model to its placement. A book may appear in several proportions.

| Path | Placement |
| --- | --- |
| `assets/models/desk.glb` | Entire desktop, 34 or 38 units square and one unit thick. The top becomes floor height zero. |
| `assets/models/textbook.glb` | Each platform book including pages, stripes and lettering |
| `assets/models/ruler.glb` | Bridge deck including tick marks, 9 × 0.18 × 2.2 |
| `assets/models/pencil_holder.glb` | Cup, 2.6 × 4 × 2.6. Pencils can extend above its rim. |
| `assets/models/pencil_case.glb` | Rear zippered case, 9 × 1.52 × 1.68 |
| `assets/models/chalkboard.glb` | Board including frame and chalk writing, 38 × 12 × 0.6 |

Export visual geometry only. Leave collisions, cameras and lights out of the GLB. The builder retains its gameplay shapes, navigation grid and spawn points. To change footprints, update the matching `solid()` calls in `scripts/arena_builder.gd`. Imported models use their own materials. For a matching comic finish use saturated colors and a dark inverted hull.

## Photoshop or Illustrator sprites

Export individual square RGBA PNGs with transparent backgrounds, preferably 512 × 512 in sRGB. Use a dark outline 8–14 pixels wide at that size. Use the same canvas and pivot for every expression or animation frame. Keep feet near the bottom edge and the face in the upper 38% for critical hits. Center the pickup art. Draw first-person weapons diagonally with the tip near the top left and the grip reaching the bottom right.

All paths below are relative to `assets/sprites/`.

| Set | Files |
| --- | --- |
| Weapons | `weapon_pencil.png`, `weapon_stapler.png`, `weapon_scissors_open.png`, `weapon_scissors_closed.png` |
| Enemies | `enemy_sticky.png`, `enemy_compass.png`, `enemy_sniper.png`, `enemy_boss.png` |
| Pencil | `portrait_pencil.png`, `portrait_pencil_hurt.png`, `portrait_pencil_low.png` |
| Eraser | `portrait_eraser.png`, `portrait_eraser_hurt.png`, `portrait_eraser_low.png` |
| Pickups | `tape.png`, `ammo.png` |

The texture factory checks each file separately. For example, replacing only the normal portrait leaves generated hurt and low-health expressions in use. Use lossless texture import and check alpha edges on a light background.

## Audio

Put short, non-looping PCM WAV files in `assets/audio/`. The generated sounds use 16-bit mono at 22,050 Hz. Keep some headroom for overlapping effects.

- Weapons and handling use `pencil.wav`, `stapler.wav`, `snip.wav`, `reload.wav` and `click.wav`.
- Feedback uses `hurt.wav`, `crit.wav`, `poof.wav`, `skill.wav`, `alert.wav` and `clear.wav`.

## Check changes

Run from the project folder with the Godot executable on your path.

```sh
godot --headless --fixed-fps 60 --quit-after 1700 tests/smoke.tscn
godot --rendering-method forward_plus --fixed-fps 60 --quit-after 1700 tests/smoke.tscn
godot --rendering-method gl_compatibility --fixed-fps 60 --quit-after 1700 tests/smoke.tscn
```

Keep the window focused during rendered runs. The smoke test simulates controls, checks wave counts and boss reinforcements, applies scripted damage to clear each wave, then exercises both result screens. Look for `Desk Wars smoke test passed`. Rendered runs also save screenshots in the Godot user data folder for visual review. Headless runs skip sound playback and transient rendering effects.
