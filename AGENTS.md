# AGENTS.md — Desk Wars (Godot 4.3+) Spider-Verse 3D Upgrade Spec

## Core Mandate (User Feedback — MUST HIT 100%)
1. **TRUE 3D rendered to look like 2D (《蜘蛛侠：平行宇宙 / Spider-Verse》 aesthetic)** — NO flat 2D billboard `Sprite3D` enemies, NO flat 2D HUD-painted weapons!
   - **First-Person 3D Viewmodel Weapons** mounted to the player's `Camera3D` (using a dedicated SubViewport or near-camera 3D rig with crisp lighting & outline):
     - **Mechanical Pencil Rifle (自动铅笔)**: True 3D hexagonal yellow barrel, metallic tapered nose cone, graphite lead tip, pocket clip, ribbed dark grip, red top clicker cap, and stylized 3D comic hand gripping it. Animates with **stepped 12fps (Spider-Verse "on twos")** bob, snappy recoil kick, clicker push, and magazine/lead-tube reload tilt!
     - **Heavy Stapler Shotgun (重型订书机)**: True 3D crimson metal upper jaw + steel anvil base + silver staple channel + spring detail + 3D comic hand. Upper jaw visibly snaps/clamps on fire and hinges open during reload!
     - **Dual-Blade Scissors Melee (剪刀快斩)**: True 3D twin metallic blades + red handle rings that visibly sweep across screen and snap shut on melee slash!
   - **True 3D Articulated Stationery Enemies** (no flat `Sprite3D`!):
     - Every enemy is built from stylized **3D meshes** with comic toon+halftone+outline materials, **real shadow casting**, expressive 3D comic eyes/brows, and **Spider-Verse 12fps stepped animation** (`floor(age * 12.0) / 12.0`):
       - **便利贴杂兵 (Sticky Note Grunt)**: 3D thick curled sticky-note body (with folded bottom-right corner prism), angry 3D brows & eyes, stubby animated limbs hopping/charging.
       - **圆规突击兵 (Compass Striker)**: 3D metallic A-frame twin compass legs striding aggressively, blue hinge head + top knob + angry 3D eyes, leans forward & raises needle tips during charge telegraph!
       - **圆珠笔狙击手 (Ballpoint Sniper)**: 3D red-and-white cylindrical pen body, clip backpack, giant red glowing sniper scope eye + real 3D laser beam.
       - **黑板擦巨兽 (Chalkboard Crusher Boss)**: Massive 3D wooden-backed felt eraser mech with riveted brass trim, heavy swinging 3D arms, glowing red comic eyes, and ground-slam shockwave!
   - **Spider-Verse Shader Pipeline (REAL LIGHTING + SHADOWS!)**:
     - NEVER use `render_mode unshaded` on the main 3D toon shader!
     - `shaders/comic_toon.gdshader` MUST implement a real Godot 4 `light()` function so ALL meshes receive:
       - Real `DirectionalLight3D` directional sun + **real-time shadows** (`ATTENUATION`),
       - Real `SpotLight3D` / `OmniLight3D` (desk lamp, muzzle flash, ink glow, laser glow),
       - **3-step crisp cel shading** with **warm sunlit highlights & cool violet/indigo comic shadows** (classic Spider-Verse color contrast!),
       - **Screen-space Ben-Day / Halftone dots** in shadowed areas AND subtle **diagonal comic cross-hatching lines** in deep shadow troughs,
       - **Strong comic rim lighting** (Fresnel highlight),
       - Optional procedural oak wood grain (`oak`) or subtle paper grain.
     - `shaders/comic_outline.gdshader`: Crisp black inverted-hull 3D outline (`render_mode cull_front, unshaded`) with safe normal/vertex extrusion (`length(VERTEX) > 0.0001 ? normalize(VERTEX) : NORMAL`, or hybrid smooth-normal extrusion so boxes, cylinders, and 3D weapons/enemies all have razor-sharp ink outlines without broken gaps!).
     - Optional subtle Spider-Verse screen-space post-processing overlay (`shaders/comic_post.gdshader` on a full-screen `ColorRect` or CanvasLayer): very subtle edge chromatic aberration (RGB offset near screen edges during high action/damage), subtle halftone paper vignette, and dramatic speed lines during dash!

2. **DRAMATIC LIGHTING & ATMOSPHERE (光影与氛围感!)**
   - **WorldEnvironment** MUST enable:
     - `tonemap_mode = Environment.TONE_MAPPER_ACES` (or FILMIC) for rich comic filmic contrast
     - `glow_enabled = true` (moderate bloom so sunbeams, muzzle flashes, sniper lasers, pickups, and glowing ink look electric!)
     - `fog_enabled = true` (atmospheric warm golden haze in Level 1, cool dusty classroom twilight fog in Level 2)
     - Sky / warm-cool ambient gradient (`ProceduralSkyMaterial` or rich tinted ambient light — NEVER flat sterile white ambient!)
   - **Level 1: 课桌前线 (Golden Hour Sunset Classroom 放学后的夕阳教室)**:
     - Dramatic low-angle **warm amber-gold sunset `DirectionalLight3D`** (`shadow_enabled = true`, crisp shadows cast from stacked textbooks, pencil holder, ruler bridge, and enemies across the oak desk!).
     - **Volumetric-style angled God-Ray Sunbeams** (translucent additive light shafts streaming diagonally from the giant classroom windows onto the desk!).
     - **Floating sunlit chalk dust motes** (`GPUParticles3D` / animated drifting lit dust particles catching the golden sunbeams!).
     - **Giant Architect Desk Lamp** standing at one corner casting a warm glowing `SpotLight3D` cone onto the desk!
     - **Cool blue-indigo spilled ink pools** with subtle emissive rim glow + cool fill `OmniLight3D` creating warm-vs-cool Spider-Verse contrast!
   - **Level 2: 讲台高地 (Dramatic Dusk / Fluorescent & Podium Spotlight 剧场感讲台)**:
     - Moody dusk indigo ambiance outside the windows, **overhead cool cyan-white classroom fluorescent strip lights**, plus a **warm dramatic amber spotlight** illuminating the chalkboard & Boss arena, swirling chalk dust particles, and glowing chalk highlights!
   - **Dynamic Combat Lighting**:
     - Firing a weapon flashes a brief warm `OmniLight3D` at the muzzle illuminating nearby books and walls!
     - Enemy sniper laser, boss shockwave, and Eraser Guard shield emit real light & glow!

3. **100% CHINESE UI (全中文界面!)**
   - Every single user-facing string in Title Menu, Character Cards, Controls/Help, Combat HUD, Wave Banner, Boss Bar, Pause Menu, Upgrade Sticker Modal, Result Screen, and 3D Comic Popups MUST be natural, punchy **Simplified Chinese**!
   - Examples:
     - Title: `课桌大战` (small stylish comic subtitle badge `DESK WARS` is fine only as tiny stamp, or pure Chinese `课桌大战 · 教室大乱斗`)
     - Characters: `2B 铅笔`（「草稿急冲」：高速冲刺并获得 0.35 秒无敌，立刻装填 6 发弹药）、`软胶橡皮`（「擦除护盾」：2.5 秒格挡弹幕并反弹 50% 伤害，结束时震退周围敌人）
     - Weapons: `[1] 自动铅笔`, `[2] 订书机`, `[F] 剪刀斩`
     - Controls / Buttons: `开始战斗`, `操作说明`, `退出游戏`, `继续战斗`, `重开本关`, `返回主菜单`, `鼠标灵敏度`, `主音量`, `暂停休战！`, `课间强化 · 三选一`, `考试通过！`, `再接再厉！`, `再战一局`
     - HUD: `第1关：课桌前线 ｜ 第 1/3 波 ｜ 剩余敌人：5`, `第2关：讲台高地`, `Boss：黑板擦巨兽`, `墨水减速 -35%`, `擦除护盾`, `双杀！/ 三杀！/ 势不可挡！`
     - Stickers: `2B 加粗铅芯`, `双排订书钉`, `草稿飞毛腿`, `课间满分急救`, `强力磁铁贴纸`, `神速换弹手法`
     - Results: `通关用时`, `总击杀数`, `暴击次数`, `剩余生命`, `最终得分`, `评定等级`
     - 3D Comic Popups: `咔哒!`, `砰!`, `暴击!`, `咔嚓!`, `嘭!`, `危险!` (big bold Chinese comic onomatopoeia!)
   - Font loading in BOTH `hud.gd` and `comic_popup.gd`:
     - Use a `SystemFont` prioritizing `["PingFang SC", "Hiragino Sans GB", "STHeiti", "Heiti SC", "Microsoft YaHei", "Noto Sans CJK SC"]` as the primary `base_font` (with `ThemeDB.fallback_font` as fallback) so Chinese characters render razor-sharp, bold, and properly aligned everywhere (including 3D `Label3D` popups and chalkboard/book labels!).

## Verification & Compatibility
- Target **Godot 4.3+** (`Forward Plus` & `GL Compatibility` compatible).
- Keep all existing gameplay features, balance, `assets/models/*.glb` override hooks, and `tests/smoke.gd` working cleanly.
- Update `tests/smoke.gd` to ALSO capture rendered screenshots (`title.png`, `level1_combat.png`, `level2_boss.png`) to `/Users/hhl/.gemini/antigravity/brain/5b758a65-15c8-45f6-a147-2bbb68c47bf8/scratch/screenshots/` when running in non-headless mode so we can visually inspect the real 3D Spider-Verse look, lighting, and Chinese UI!
- Run Godot headless + Forward+ rendered validation (using `/private/tmp/desk-engine/Godot.app/Contents/MacOS/Godot`) and verify ZERO errors/warnings before finishing!
