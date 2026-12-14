# AGENTS.md — Desk Wars (Godot 4.3+) Engineering Guidelines

## Target & Compatibility
- Target **Godot 4.3+** (`config/features=PackedStringArray("4.3", "Forward Plus")`, GDScript 2.0, scene `format=3`).
- Write clean, strongly typed GDScript (`var hp: float = 100.0`, `func take_damage(amount: float) -> void:`).
- Ensure **zero** missing resource paths, **zero** broken node paths, **zero** deprecated Godot 3 APIs, and **zero** parse errors.
- Avoid relying on binary `.import` files that don't exist yet! If using procedural art/SFX, generate `ImageTexture` and `AudioStreamWAV` at runtime in code, while checking `ResourceLoader.exists("res://assets/...")` first so artists can drop in `.png` / `.glb` / `.wav` files later seamlessly.

## Visual Bar (High Art Standard!)
- Never build a dull graybox! Even with procedural geometry and textures, make the game look **genuinely stylish like an indie comic-book FPS**:
  - Use a custom `shaders/comic_toon.gdshader` with crisp 3-band cel shading, screen-space halftone dots in shadows, rim lighting, and vibrant saturated comic palette (warm oak desk, cobalt/crimson/emerald textbooks with crisp cover titles/stripes, translucent yellow ruler with tick marks, deep navy spilled ink puddles, chalkboard green with chalk doodles).
  - Add bold black comic outlines via a next-pass inverted-hull `shaders/comic_outline.gdshader` on key 3D props!
  - Draw crisp, expressive, thick-black-outlined 2D comic textures via `Image` drawing helpers (`scripts/comic_art_factory.gd`) for:
    - First-person weapons (Mechanical Pencil with grip & clicker; Heavy Metal Stapler with visible staple jaw; Scissors slash frames)
    - Enemies (Angry Sticky Note with folded corner & comic brows; Sharp-legged Compass Striker; Red-ink Ballpoint Sniper; Giant Chalkboard Eraser Boss)
    - Character portraits (2B Pencil & Eraser with normal/hurt/low-hp expressions)
    - Pickups (Tape Roll / Bandage & Ammo Box)
    - Comic UI StyleBoxes (thick `#111111` border, sharp offset drop shadow, vibrant yellow/red/blue/cream fills)
  - Implement 3D floating comic onomatopoeia popups (`BAM!`, `KA-CLACK!`, `SNAP!`, `CRIT!`, `SNIP!`, `POOF!`) using `Label3D` with thick black outline, bold tilted pop animation, and fade-out.
  - Implement comic speed lines overlay during Dash and directional damage arc indicators on HUD.

## Architecture & File Layout
Keep code modular, readable, and easy to iterate on:
- `project.godot` — Input actions, autoloads (`GameState`, `AudioManager`, `ComicArtFactory`), main scene `res://scenes/main.tscn`, 1280x720 stretch mode `canvas_items`.
- `shaders/comic_toon.gdshader` — Cel shading + halftone dot shadows + rim highlight.
- `shaders/comic_outline.gdshader` — Inverted hull crisp black outline.
- `shaders/speed_lines.gdshader` — Radial comic speed lines overlay for CanvasLayer.
- `scripts/game_state.gd` — Global run state, character definitions, weapon definitions, upgrade sticker definitions, score/stats, settings (mouse sensitivity, master volume).
- `scripts/comic_art_factory.gd` — Procedural high-contrast comic 2D texture generator (with disk asset override check in `res://assets/sprites/`).
- `scripts/audio_manager.gd` — Procedural retro-comic WAV sound effects generator + `AudioStreamPlayer` pool (with disk override check in `res://assets/audio/`).
- `scripts/comic_popup.gd` — 3D world-space comic onomatopoeia popup spawner (`BAM!`, `CRIT!`, etc.).
- `scripts/player.gd` — First-person `CharacterBody3D` controller (WASD, mouse look, jump w/ coyote time & jump buffer, dash w/ FOV kick & speed lines, ink slow zone support, 2B Pencil & Eraser active skills, weapon firing/reloading/switching, scissors melee finisher, hitscan + projectile visual trails, headshot detection).
- `scripts/enemy_base.gd` — Base 2.5D Billboard `CharacterBody3D` enemy with comic sprite, hit flash, knockback, death confetti/dust burst, pickup drops, and subclasses/archetypes for Sticky Note, Compass Striker, Ballpoint Sniper, and Chalkboard Boss.
- `scripts/projectile.gd` — Enemy red-ink sniper bolts / boss chalk bombs / visual tracer beams.
- `scripts/pickup.gd` — Floating magnetic health tape & ammo box pickups.
- `scripts/arena_builder.gd` — Builds Level 1 (Desk Frontline) & Level 2 (Podium & Chalkboard) richly styled 3D arenas with custom comic materials, collision shapes, ink slow areas, spawn markers, and `.glb` override hooks.
- `scripts/hud.gd` — Complete comic-book HUD, Title Menu, Character Select, Pause Menu, Upgrade Sticker 3-choice Modal, and Teacher-Graded Result Screen.
- `scripts/main.gd` — Game flow orchestrator (Title -> Playing Level 1 -> Upgrade Choice -> Playing Level 2 -> Victory / Game Over, wave spawning, hitstop, screen shake, clean restarts).
- `scenes/main.tscn` — Root scene wiring everything cleanly.

## Quality Checklist Before Finishing
- Double-check every `preload` / `load` path matches an actual file on disk.
- Double-check all `ShaderMaterial` uniform names match shader source.
- Double-check `CharacterBody3D` collision layers/masks (Layer 1: World, Layer 2: Player, Layer 3: Enemy, Layer 4: Pickup/Trigger) so bullets hit world & enemies cleanly, headshots work via height/zone check, and enemies navigate around obstacles without getting stuck forever.
- Double-check mouse capture (`Input.MOUSE_MODE_CAPTURED` during gameplay, `Input.MOUSE_MODE_VISIBLE` in menus/pause/upgrade/gameover).
- Ensure `ASSETS_GUIDE.md` explains how the user can swap in their own Blender `.glb` models and Photoshop/Illustrator `.png` sprites.
