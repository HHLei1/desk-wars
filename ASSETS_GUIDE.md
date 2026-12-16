# Desk Wars asset guide

Import `project.godot` in Godot 4.3 or later and press F5. Choose a character and click **开始战斗**. The **操作说明** page lists the bindings. Esc opens sensitivity and volume controls during combat.

## Blender models

The game loads the checked-in GLBs under `assets/models/`. To rebuild them from the project root with Blender 5.3 and Godot 4.3, run the following commands.

```sh
for asset in room cast weapons grain; do
    /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python-exit-code 1 -P "tools/blender/$asset.py" || exit 1
done
/private/tmp/desk-engine/Godot.app/Contents/MacOS/Godot --headless --editor --quit
```

The generators adapt the desk, articulated enemy and weapon builders from the adjacent xiao-dong-xi project. They run independently. Keep the GLBs and their Godot import settings together. Characters and first-person weapons retain their full geometry so automatic simplification cannot remove small facial details or bevels. The scenery uses generated LODs.

| Source | Runtime contract |
| --- | --- |
| `tools/blender/studio.py` and `room.py` | The Blender front is −Y, exported as +Z. Desk and book dimensions are 34 × 1 × 34 and 6 × 1.2 × 4.5 in Godot. Keep the fan pivot named `FanBlades`. |
| `cast.py` | Keep `ArmL`, `ArmR`, `LegL`, `LegR` and the clock’s `Clapper` pivots. Each body faces +Z. The avatar script turns it toward the camera forward axis. |
| `weapons.py` | The muzzle faces −Z in Godot. Preserve `Glove`, `Clicker`, `Jaw`, `BladeL` and `BladeR` for viewmodel and remote animation. |
| `grain.py` | Bakes seamless grain, relief and paper noise into the RGB channels of `assets/textures/grain.png`. Keep mipmaps enabled. |

Use material names of the form `mat_rrggbb` with lowercase sRGB hex values. `scripts/models.gd` interprets these names for the comic shader, metal, CRT shell and luminous surfaces. Geometry is visual only. Keep collision volumes, navigation and spawn locations in Godot. Enemy skins share the established combat types and network IDs. The alarm clock appears in co-op and solo pencil runs. Solo eraser runs use the blackboard eraser with the same boss behavior.

## Photoshop or Illustrator sprites

Export individual square RGBA PNGs with transparent backgrounds, preferably 512 × 512 in sRGB. Use a dark outline 8–14 pixels wide at that size. Use the same canvas and pivot for every expression or animation frame.

All paths below are relative to `assets/sprites/`.

| Set | Files |
| --- | --- |
| Pencil | `portrait_pencil.png`, `portrait_pencil_hurt.png`, `portrait_pencil_low.png` |
| Eraser | `portrait_eraser.png`, `portrait_eraser_hurt.png`, `portrait_eraser_low.png` |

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

The smoke scene disables automatic focus-loss pausing during synthetic input. The smoke test simulates controls, checks wave counts and boss reinforcements, applies scripted damage to clear each wave, then exercises both result screens. Look for `Desk Wars smoke test passed`. Rendered runs also save screenshots in `tmp_shots/` for visual review. Headless runs skip sound playback and transient rendering effects.
