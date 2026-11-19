# Skully Gulch — Design & Architecture

**Engine:** Godot 4.7.2 stable (GDScript, no GDExtension required)  
**Genre:** Isometric-styled side-crawl / light dungeon-crawler with first-person shooter vignettes  
**Setting:** Wild West frontier decayed into a Gothic-Victorian wasteland  
**Protagonist:** Skully Gulch, a skeleton sheriff delivering justice on both sides of the law  
**Level 1 finale:** Boss fight against **Snek**, a giant desert serpent

---

## 1. High concept

> A lawman made of bone rides the last stagecoach into a desert that forgot the sun. He walks a narrow strip of wasteland in an isometric-looking dungeon crawl, ducking into abandoned mines and iron-banded mission houses where the view snaps to first person and the revolver does the talking. At the end of the trail waits Snek.

### 1.1 Design pillars

| Pillar | Meaning in the game |
| --- | --- |
| **Sideways crawl, isometric soul** | Traversal is left-to-right along a horizontal "trail", but art, lighting, depth sorting, and encounter layouts are authored in a three-quarter isometric idiom. Three shallow depth lanes give players room to dodge without turning the game into a platformer. |
| **Two lenses, one lawman** | The outdoor crawl uses a 2D presentation; caves and buildings are compact 3D FPS arenas. Both lenses share the same player state, inventory, and damage model. |
| **Grit meets gilt** | Dust, sun-bleached bone, rusted iron, and revolver smoke collide with brass filigree, stained glass, candelabra light, and cathedral shadow. |
| **Justice is a loop** | Read the threat → choose a lane → draw and fire → collect bounty → descend. Every encounter teaches the next. |
| **Everything is data** | Enemies, weapons, drops, and rooms are `Resource`s. Designers tune `.tres` files, not scripts. |

### 1.2 Core loop

```mermaid
flowchart LR
    A[Trail segment] --> B{Encounter trigger}
    B -- No --> C[Scavenge / bounty / lore]
    B -- Yes --> D[2D lane combat]
    D --> E{Interior marker?}
    E -- Yes --> F[SceneDirector transition]
    F --> G[3D FPS vignette]
    G --> H[Return to trail with rewards]
    E -- No --> C
    C --> I{Snek gate open?}
    H --> I
    I -- No --> A
    I -- Yes --> J[Snek arena: 2D approach]
    J --> K[Sinkhole cavern: FPS finale]
    K --> L[Level 2]
```

---

## 2. Engine baseline and Godot 4.7.2 feature usage

The project is pinned to **Godot 4.7.2 stable**. All game logic is statically typed GDScript. `@tool` scripts are limited to editor-only validation; runtime code never depends on editor state.

### 2.1 Renderer strategy

| Target | Renderer | Notes |
| --- | --- | --- |
| Windows / macOS / Linux Wayland | **Forward+** | Enables HDR output, `AreaLight3D`, glow, and the full post stack. Desert sun and muzzle flashes are authored in scene-linear HDR. |
| Mid-tier / handheld | **Mobile** | Same feature set with lower baseline cost. |
| Web / Linux X11 | **Compatibility** | HDR output is not available on these backends in 4.7; the game falls back to SDR with a pre-baked tone curve and an emissive-only "fake HDR" shader for muzzle flashes. |

`project.godot` sets `rendering/renderer/rendering_method` to `forward_plus` and provides `mobile`/`gl_compatibility` overrides per export preset. HDR is enabled via `display_settings/hdr_output` where supported, and `make check-godot` verifies the installed binary reports `4.7.2`.

### 2.2 Godot 4.7 features deliberately adopted

| 4.7 feature | Where it is used |
| --- | --- |
| `DrawableTexture2D` | Bullet holes, hoof scuffs, and Snek oil decals are painted directly into persistent trail textures instead of pooling hundreds of `Sprite2D` nodes or building a `SubViewport` rig. |
| `GradientTexture2D.FILL_CONIC` | Radial sand shading, sunset halos, and the heat-haze mask under the Snek arena use conic gradients for cheap, painterly falloff. |
| `CollisionShape2D.one_way_collision_direction` | Canyon rims, mine ledges, and collapsed beams use arbitrary one-way directions rather than rotated workaround shapes. |
| `Control.offset_transform_*` | HUD hit markers, bounty tickers, and boss health bars animate with offset transforms so `Container` sorting never fights the tween. |
| `Tween.tween_await()` | Cutscenes wait on gameplay signals (`player_entered_room`, `snek_phase_changed`) instead of chaining `yield`-style callbacks. |
| `AreaLight3D` | Rectangular light sources in FPS interiors: saloon windows, stained-glass panels, mine shaft entrances. Replaces emissive + GI fakes. |
| `VirtualJoystick` | Optional touch controls for web/mobile builds; no third-party add-on. |
| `InputEvent.device` IDs | `InputRouter` tags keyboard/mouse events so future local co-op and gyro aim do not collide with gamepad input. |
| 2D **Scene Paint Mode** | Level artists scatter bones, cacti, and rubble as real nodes in the editor (`B` shortcut) before baking static props. |
| Screen-reader **landmark navigation** | Menus and HUD regions expose landmarks so the title/settings screens are navigable with assistive tech. |
| New per-platform export template downloader | Documented in `make templates`; CI downloads only the platform it exports. |
| Inline shader previews & monospace inspector symbols | Artist/developer workflow only; never a runtime dependency. |

### 2.3 Best-practice guardrails

- **Typed GDScript everywhere:** `var health: int = 100`, typed signals, typed arrays, `@export var data: EnemyData`.
- **Scenes are prefabs:** every actor, projectile, pickup, and UI widget is its own `.tscn` with a single root script.
- **Signals go up, calls go down:** children emit events; parents/services issue commands. No child reaches into a sibling.
- **Composition over deep inheritance:** `HealthComponent`, `HurtboxComponent`, `HitboxComponent`, `MotionComponent`, and `LootComponent` are composed into actors. Inheritance is limited to one layer (`Actor2D` / `Actor3D` bases).
- **Resources for data:** enemies, weapons, rooms, and levels are `Resource` subclasses in `resources/`, instantiated as `.tres` files.
- **Input actions, not raw keys:** all gameplay reads named actions (`move_left`, `draw`, `interact`, `aim_up`) from `InputMap`.
- **Unique node names:** runtime lookups use `%NodeName`; no fragile `get_node("../../...")` chains.
- **Physics discipline:** movement in `_physics_process`, visual interpolation in `_process`, hit detection through `Area2D` layers, never manual `distance_to` for damage.
- **Deferred scene swaps:** `SceneDirector` changes scenes only at the end of a physics frame and never while iterating a physics query.
- **No orphan nodes:** tests use GUT's orphan guard; pooled projectiles are explicitly `queue_free()`d on room exit.

---

## 3. Layer architecture

```mermaid
flowchart TB
    subgraph Presentation
        S2D[2D Trail Scenes<br/>Camera2D + YSort]
        S3D[3D Interior Scenes<br/>Camera3D + AreaLight3D]
        UI[HUD / Menus<br/>CanvasLayer]
    end
    subgraph Gameplay
        ACT[Actors & Components]
        SM[State Machines]
        COMBAT[Combat & Damage]
        AI[Navigation / Encounter AI]
    end
    subgraph Services [Autoload Services]
        EV[EventBus]
        GS[GameState]
        SD[SceneDirector]
        AUD[AudioDirector]
        IN[InputRouter]
    end
    subgraph Data
        RES[Resources .tres]
        SAVE[Save Game JSON]
        MAN[Sprite / Asset Manifest]
    end
    S2D --> ACT
    S3D --> ACT
    UI --> EV
    ACT --> SM
    ACT --> COMBAT
    ACT --> AI
    ACT --> RES
    EV <--> GS
    GS --> SD
    SD --> S2D
    SD --> S3D
    GS --> SAVE
    AUD --> EV
    IN --> ACT
    MAN --> S2D
    MAN --> S3D
```

### 3.1 Autoload services

| Autoload | Script | Responsibility | Key API |
| --- | --- | --- | --- |
| `EventBus` | `scripts/core/event_bus.gd` | Typed global signal hub for cross-cutting events only. Never stores state. | `damage_dealt`, `enemy_defeated`, `room_entered`, `snek_phase_changed`, `scene_transition_requested` |
| `GameState` | `scripts/core/game_state.gd` | Single source of truth for health, ammo, bounties, inventory, checkpoint, and active level. Emits change signals; owns save/load serialization. | `apply_damage(amount)`, `add_ammo(count)`, `add_bounty(value)`, `set_checkpoint(key)`, `reset()` |
| `SceneDirector` | `scripts/core/scene_route.gd` (pure routing rules) + `scripts/autoload/scene_director.gd` (runtime node) | Maps logical scene keys to resource paths, enforces legal transitions, drives the fade overlay, and calls `change_scene_to_packed()` deferred. | `request_transition(key, payload)`, `can_transition(from, to)`, `current_key` |
| `AudioDirector` | `scripts/autoload/audio_director.gd` | Cross-fades music between trail/room/boss buses, one-shot SFX through pooled players. | `play_music(track)`, `play_sfx(id, position)` |
| `InputRouter` | `scripts/autoload/input_router.gd` | Normalizes keyboard/mouse/gamepad/touch into a `InputFrame` resource; respects `InputEvent.device`. | `sample()`, `set_context(CRAWL or FPS)` |

Autoloads are intentionally few. Gameplay rules stay in plain `RefCounted` classes under `scripts/core/` so they can be unit tested without a scene tree.

### 3.2 Core logic modules (100% unit-tested)

| Module | Test | Contract |
| --- | --- | --- |
| `scripts/core/game_state.gd` | `tests/unit/test_game_state.gd` | Damage is clamped to `[0, max_health]`; ammo and bounty never go negative; checkpoints are valid scene keys; `reset()` restores the initial snapshot and emits exactly one `state_reset` signal. |
| `scripts/core/scene_route.gd` | `tests/unit/test_scene_route.gd` | Every key resolves to a packed scene path; `can_transition()` rejects self-transitions and illegal skips (e.g. trail → level 2 before Snek); payloads survive a round trip. |
| `scripts/core/encounter_rules.gd` | `tests/unit/test_encounter_rules.gd` | Zone → encounter table is deterministic for a given seed; Snek unlocks only after the three level-1 markers; spawn counts stay within zone caps. |
| `scripts/core/damage_math.gd` | `tests/unit/test_damage_math.gd` | Crit/resist ordering, minimum damage of 1, integer rounding, and head-shot multiplier are pure and deterministic. |

`make check-coverage` statically verifies that **every** public function and signal in `scripts/core/**/*.gd` is referenced by its matching GUT test file, then runs the GUT unit suite. A missing module test, missing function test, or failing assertion set is a hard failure. Scene glue, import code, and editor tools are covered by integration tests and smoke imports, not counted as unit coverage.

### 3.3 Collision layers

| Bit | Name | Used by |
| --- | --- | --- |
| 1 | `world` | Trail ground, cave walls, FPS level geometry |
| 2 | `player` | `CharacterBody2D` / `CharacterBody3D` |
| 3 | `enemy` | Monster bodies |
| 4 | `player_hitbox` | Bullets, melee swings (mask: `enemy`) |
| 5 | `enemy_hitbox` | Claws, spit, Snek tail (mask: `player`) |
| 6 | `pickup` | Bounty, ammo, keys |
| 7 | `portal` | `Area2D` / `Area3D` interior markers |
| 8 | `decal_target` | Surfaces accepting `DrawableTexture2D` marks |

---

## 4. Scene graph

### 4.1 Project tree

```text
SkullyGulch/
├── project.godot
├── Makefile
├── docs/
│   └── design.md                 # this document
├── assets/
│   ├── sprites/
│   │   ├── manifest.json         # asset IDs, paths, role, dimensions
│   │   ├── characters/skully_gulch.png
│   │   ├── enemies/{dust_devil,grave_hound,cactus_goolem,gilded_vulture}.png
│   │   └── boss/snek.png
│   ├── audio/
│   └── fonts/
├── resources/
│   ├── actors/                   # EnemyData, PlayerData (.tres)
│   ├── weapons/                  # WeaponData (.tres)
│   ├── levels/                   # LevelData, ZoneData, EncounterTable (.tres)
│   └── ui/                       # Theme resources
├── scenes/
│   ├── boot/boot.tscn
│   ├── trail/trail_root.tscn
│   ├── trail/segments/           # segment_01 .. segment_06, snek_approach
│   ├── interiors/                # mine_shaft.tscn, mission_house.tscn, snek_lair.tscn
│   ├── actors/                   # player_2d, player_3d, each monster, snek
│   ├── fx/                       # muzzle_flash, hit_spark, sand_burst, decal_painter
│   └── ui/                       # hud, title, pause, boss_bar
├── scripts/
│   ├── autoload/
│   ├── core/                     # pure, unit-tested logic
│   ├── actors/
│   ├── components/
│   ├── fx/
│   ├── tools/                    # editor-only validation, @tool
│   ├── generate_sprites.py       # deterministic PNG sprite renderer
│   ├── check_assets.py
│   ├── check_coverage.py
│   └── check_deadcode.py
├── shaders/
│   ├── sand_conic.gdshader
│   ├── heat_haze.gdshader
│   └── emissive_flash.gdshader
└── tests/
    ├── unit/                     # GUT tests mirroring scripts/core
    ├── integration/              # scene load / transition / save tests
    ├── python/                   # tests for verification scripts and sprite generator
    └── gut_orphan_guard.gd
```

### 4.2 Boot and transition flow

```text
Boot (boot.tscn)
 └─ Main (Node)
     ├─ TransitionLayer (CanvasLayer, offset-transform fade bars)
     ├─ WorldHost (Node)          ← SceneDirector swaps children here
     │   └─ TrailRoot | MineShaft | MissionHouse | SnekLair
     └─ HUD (CanvasLayer)
         ├─ HealthBar
         ├─ AmmoCounter
         ├─ BountyTicker
         └─ BossBar (visible only in boss scenes)
```

`WorldHost` is never freed. `SceneDirector` frees exactly one child and adds the next packed scene in a `call_deferred` step, so `Camera2D`/`Camera3D` ownership and audio buses switch cleanly.

```mermaid
stateDiagram-v2
    [*] --> Boot
    Boot --> Trail: resources loaded + save restored
    Trail --> Interior: portal Area2D entered
    Interior --> Trail: exit Area3D entered / room cleared
    Trail --> SnekApproach: 3 markers collected
    SnekApproach --> SnekLair: burrow dive trigger
    SnekLair --> Level2: Snek defeated
    Interior --> Pause: pause action
    Trail --> Pause: pause action
    Pause --> Trail: resume
    Pause --> Interior: resume
```

---

## 5. Gameplay systems

### 5.1 The crawl lens (2D)

- `TrailRoot` contains six horizontally chained `TrailSegment` scenes plus the `SnekApproach` segment. Each segment is ~2,400 px wide and owns three depth lanes separated by 96 px on Y.
- `Player2D` is a `CharacterBody2D` with a capsule hitbox. Horizontal input moves along X; `lane_up`/`lane_down` tween between discrete lane Y targets. One-way `CollisionShape2D` ledges use 4.7's arbitrary direction property for rock shelves.
- `Camera2D` follows X with a dead zone and smoothing; Y is clamped to the current lane band so the view never bobs vertically during lane changes.
- Isometric readability comes from art direction, not from a rotated camera: sprites are painted in three-quarter view, props use diagonal base shadows, and `YSort` handles occlusion. Parallax layers offset on both X and Y to sell depth.
- Wandering monsters use `NavigationAgent2D` on lane-constrained `NavigationRegion2D`s and switch to a direct chase when the player enters their detection `Area2D`.

### 5.2 The interior lens (3D FPS)

- Each interior is a self-contained `.tscn` with a `CharacterBody3D` player rig, `Camera3D`, a hitscan weapon controller, and `AreaLight3D` fixtures behind Gothic windows.
- Weapons share `WeaponData` resources with the 2D lens: damage, fire rate, spread, magazine size, and ammo type are identical. Only the hit test differs (`PhysicsDirectSpaceState3D` ray vs. 2D `Area2D` bullet).
- `SceneDirector` returns the player to the exact trail coordinate stored in the transition payload. Ammo and health changes persist via `GameState`.
- Interiors are short (60–120 seconds): a key, a trap, a bounty, then the exit. They are palate cleansers, not a second game.

### 5.3 Combat and components

```text
Actor (CharacterBody2D | CharacterBody3D)
 ├─ HealthComponent        (Resource-backed; emits damaged / died)
 ├─ MotionComponent        (speed, acceleration, lane or nav movement)
 ├─ HitboxComponent        (Area2D/Area3D, layer 4 or 5)
 ├─ HurtboxComponent       (Area2D/Area3D, watches opposite hitbox layer)
 ├─ LootComponent          (drops bounty/ammo from a Resource table)
 ├─ AnimationTree          (state-driven; transitions await signals via tween_await)
 └─ Brain                  (StateMachine: Idle → Patrol → Alert → Attack → Flee/Death)
```

Damage is pure math (`damage_math.gd`): `raw * stance_multiplier`, then crit, then flat armor, then resistance percentage, clamped to a minimum of 1. The same function runs in both lenses, which is why it is unit tested exhaustively.

### 5.4 State machines

Each monster's `StateMachine` is a `Node` with `State` resources. States are small, testable classes with `enter()`, `physics_update(delta)`, and `exit()`. Transitions are data-driven from `EnemyData`. No `match` chains with gameplay rules inside the actor script.

---

## 6. Level 1 content

### 6.1 Progression

| Segment | Biome / set piece | Encounter | Reward |
| --- | --- | --- | --- |
| 1 | Sun-bleached mesa trail | Tutorial: 2 Dust Devils | 6 bounty, 4 rounds |
| 2 | Railcut and broken trestle | Grave Hounds ×3 | 10 bounty, key to mine |
| 3 | Abandoned silver mine (FPS) | Mine guard automaton + trap corridor | Iron key marker |
| 4 | Cactus graveyard | Cactus Golems ×2 + Gilded Vulture flyby | 14 bounty, ammo |
| 5 | Gothic mission house (FPS) | Candle-lit nave ambush | Brass key marker |
| 6 | Sinkhole approach | Mixed patrol + Snek tail teaser | Third marker |
| Boss | Snek arena → sinkhole cavern (FPS finale) | **Snek** | Level 2 gate |

Three markers (iron, brass, and bone) open the boss gate. `EncounterRules` owns this gate; the level scene never hard-codes `if marker_count == 3`.

### 6.2 Wandering monsters (realistic sprite assets)

All are specified as isolated, transparent, painterly-realistic character sprites in three-quarter isometric view, with the same upper-left key light and dusty palette as Skully. Canonical generation prompts and target paths live in `assets/sprites/manifest.json`. Because the image provider rejected the paid raster request, the committed PNGs are deterministic stand-ins produced by `scripts/generate_sprites.py` (`make sprites`): layered vector shapes with noise, upper-left shading, correct 1024×1024 alpha-matted output, and readable silhouettes for every cast member. They are intentionally marked `status: "generated"` in the manifest and remain the visual brief for a future painted final pass. Import settings: **Lossless** compression, filter **Linear**, mipmaps off for 2D, `2D Pixel Snap` off (these are painted, not pixel, sprites).

| ID | Name | Sprite file | Silhouette / readable tell | Behaviour |
| --- | --- | --- | --- | --- |
| `player.skully` | Skully Gulch | `characters/skully_gulch.png` | Wide-brim hat, duster coat, sheriff star, ivory skull | Player; revolver + quick-draw dodge |
| `enemy.dust_devil` | Dust Devil | `enemies/dust_devil.png` | Conical spinning sand body with exposed bone shards | Spirals toward player, drifts with wind lanes, low HP |
| `enemy.grave_hound` | Grave Hound | `enemies/grave_hound.png` | Low, long skeletal hound with rusted collar | Fast lane-changer; lunges telegraphed by a forward crouch |
| `enemy.cactus_goolem` | Cactus Golem | `enemies/cactus_goolem.png` | Tall saguaro torso, thorn shoulders, iron coffin plate | Slow armored bruiser; rooted spike volley |
| `enemy.gilded_vulture` | Gilded Vulture | `enemies/gilded_vulture.png` | Angular feathered wings, gilded Victorian mask | Airborne harasser; dives, then circles |
| `boss.snek` | Snek | `boss/snek.png` | Colossal coiled serpent, dust-worn scales, broken sheriff badges embedded in hide | Multi-phase boss; see 6.4 |

Art direction note: "realistic" here means believable materials, anatomy, and wear — high-resolution hand-painted raster sprites, not 3D renders or low-res pixel art. Each source image is specified as a single centered pose with generous padding; runtime uses `Sprite2D`/`AnimatedSprite2D` frames sliced from these references during production. Once rendered, the PNGs become the canonical source art and the visual style anchor for animation frames. Until then, the manifest prompts are the authoritative brief.

### 6.3 Snek arena flow

1. **Approach (2D):** Snek's coils rise across three lanes. Players read lane-based tail sweeps and shoot scale weak points.
2. **Burrow trigger:** When Snek hits 60% HP it dives into the sinkhole; `SceneDirector` transitions to `SnekLair` (FPS).
3. **Lair (FPS):** Snek's body forms the room architecture. `AreaLight3D` stained-glass shafts reveal glowing weak points; shots use the same `WeaponData` and `damage_math.gd`.
4. **Final phase:** At 25% HP the cavern collapses; `Tween.tween_await()` waits for `snek_phase_changed` before the ceiling falls, and `DrawableTexture2D` paints dust and oil onto the floor.
5. **Victory:** Snek collapses, the bone-key marker is awarded, `GameState` persists the unlock, and Level 2 loads.

### 6.4 Boss state contract

| Phase | HP band | Attack set | Test hook |
| --- | --- | --- | --- |
| Coil | 100–60% | Lane sweep, spit volley | `test_snek_phase_coil` |
| Burrow | transition | Invulnerable dive, scene swap | `test_snek_phase_burrow` |
| Lair | 60–25% | Weak-point exposure, tail slam | `test_snek_phase_lair` |
| Collapse | 25–0% | Falling debris, enrage | `test_snek_phase_collapse` |

Phase thresholds live in `resources/levels/snek.tres`; `tests/unit/test_encounter_rules.gd` asserts the thresholds are strictly decreasing and that each phase maps to exactly one scene key.

---

## 7. Art, audio, and UI pipelines

### 7.1 Sprite pipeline

1. `make sprites` runs `scripts/generate_sprites.py`, a dependency-free Python renderer that reads `assets/sprites/manifest.json` and writes 1024×1024 RGBA PNGs for the full Level 1 cast. `make sprites-force` deterministically rebuilds all six files.
2. `assets/sprites/manifest.json` records `id`, `path`, `role`, `expected_width`, `expected_height`, `requires_alpha`, `status`, and the canonical art prompt for each asset. Generated files are committed so the project imports without a generation step.
3. `make check-assets` runs `scripts/check_assets.py`: verifies every manifest entry exists, is a PNG with alpha (color type 4/6 or `tRNS`), meets 512 px minimum dimensions, and is not suspiciously empty (< 20 KB).
4. Animators replace the generated stand-ins with painted frames or convert them into atlas sheets using Aseprite; sheets keep the same palette and light direction. Atlas regions are imported as `AtlasTexture` and used with `AnimatedSprite2D`.
5. `TextureRect` nine-patches use Godot 4.7's `AtlasTexture` tiling support for UI frames.

### 7.2 Shaders and FX

- `shaders/sand_conic.gdshader` uses conic gradient falloff for dune shading and the Snek arena halo.
- `shaders/heat_haze.gdshader` is a full-screen compositor effect on Forward+/Mobile only; Compatibility gets a cheap `CanvasItem` distortion.
- `shaders/emissive_flash.gdshader` defines HDR-valued muzzle flashes (`color > 1.0`) so glow reads correctly on HDR displays and rolls off gracefully in SDR.
- Decals are drawn into `DrawableTexture2D` and cleared per segment on unload.

### 7.3 Audio

Three buses (`Music`, `SFX`, `Ambience`) with reverb send for interiors. `AudioDirector` cross-fades trail music into a low drone on FPS entry and into the Snek leitmotif at the boss gate. All SFX are one-shots through a small pool of `AudioStreamPlayer2D`/`3D` nodes to avoid allocation spikes.

### 7.4 UI and accessibility

- HUD lives in one `CanvasLayer`; offset transforms animate hits and counters without container layout fights.
- Boss health bar is a dedicated `Control` using a `GradientTexture2D` conic fill.
- Menus expose screen-reader landmarks (title, settings, credits) and respect `Control.focus_mode`.
- Touch builds show a `VirtualJoystick` plus fire/draw buttons; device IDs from `InputEvent` prevent touch and gamepad events from double-triggering actions.

---

## 8. Testing strategy — 100% unit coverage

### 8.1 Tooling

- **GUT 9.7.1** is installed into `addons/gut/` by `make deps` and runs all GDScript tests headlessly.
- **Python `unittest`** covers the verification scripts invoked by the Makefile and the deterministic sprite generator.
- `scripts/check_coverage.py` is the enforcement gate. It:
  1. Enumerates every `.gd` file in `scripts/core/`.
  2. Extracts public `func` names and `signal` names.
  3. Requires a matching `tests/unit/test_<module>.gd`.
  4. Requires each public function and signal to be referenced by that test.
  5. Fails with an explicit list of gaps if anything is missing.

Because every production rule lives in `scripts/core/`, passing the gate means **100% of unit-testable logic is covered by a corresponding unit test**. View/scene glue is validated by `tests/integration/` smoke tests that load every `.tscn` headlessly and assert zero orphan nodes.

### 8.2 Test layout

```text
tests/
├── unit/
│   ├── test_game_state.gd
│   ├── test_scene_route.gd
│   ├── test_encounter_rules.gd
│   └── test_damage_math.gd
├── integration/
│   └── test_scene_smoke.gd       # loads boot, trail, interiors, boss scenes
├── python/
│   └── test_verification_scripts.py
└── gut_orphan_guard.gd
```

### 8.3 Definition of done for any new core module

1. Add the module under `scripts/core/` with typed API and documented signals.
2. Add `tests/unit/test_<module>.gd` in the same commit.
3. Cover happy path, boundary values, invalid input, and signal emission.
4. Run `make check` locally; it must pass lint, asset validation, coverage, Python tests, and the full GUT suite with zero orphans.
5. Only then wire the module into a scene.

---

## 9. Build and verification (Makefile contract)

The Makefile is project-specific and exposes:

| Target group | Targets |
| --- | --- |
| Verify | `check`, `ci`, `check-godot`, `check-assets`, `check-coverage`, `check-orphans`, `lint`, `deadcode` |
| Setup | `deps`, `deps-python`, `sprites`, `sprites-force`, `import`, `templates` |
| Develop | `run`, `editor` |
| Test | `test`, `test-unit`, `test-python`, `test-integration` |
| Build | `build`, `build-web`, `build-linux`, `build-windows`, `build-macos`, `build-all` |
| Clean | `clean`, `clean-all` |

`make check` is the single local/CI gate. It verifies Godot 4.7.2, lints GDScript and Python, scans for dead code, validates sprite assets, enforces 100% core unit coverage, runs Python tests, and finally runs the orphan-guarded GUT suite. Export presets are named exactly `Web`, `Linux`, `Windows Desktop`, and `macOS`; binaries are named `SkullyGulch*`.

---

## 10. Risks and open decisions

| Risk | Mitigation |
| --- | --- |
| Two render pipelines double the art workload | Interiors are small, modular, and reuse `WeaponData`, `HealthComponent`, and HUD. Only lighting and hit tests differ. |
| HDR looks different on SDR/web | Emissive-only flash shader plus explicit SDR tone curve; verified in `build-web` smoke test. |
| "100% coverage" becomes a vanity metric | Gate is limited to deterministic core logic; integration tests cover scene wiring; no coverage credit for empty tests. |
| Realistic sprites clash with performance | Lossless imports at 512–1024 px, atlas packing for animation frames, decals via one `DrawableTexture2D` per segment. |
| Scene swaps drop state | `GameState` is an autoload; `SceneDirector` serializes transition payloads and restores player position explicitly. |
| Snek finale too long | Phase thresholds are `Resource`-tuned; integration test asserts the full fight fits under 4 minutes in the reference run. |

---

## 11. References

- Godot 4.7 release notes: <https://godotengine.org/releases/4.7/>
- Godot 4.7.2 maintenance release: <https://godotengine.org/article/maintenance-release-godot-4-7-2/>
- 4.7 class docs (Compositor, DrawableTexture2D, AreaLight3D, CollisionShape2D, Control offset transforms): <https://docs.godotengine.org/en/4.7/>
- GUT 9.7.x: <https://gut.readthedocs.io/>
