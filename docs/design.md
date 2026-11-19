# Skully Gulch — Design & Architecture

**Engine:** Godot 4.7.2 stable (GDScript, no GDExtension required)  
**Genre:** Isometric-styled side-crawl / light dungeon-crawler with first-person shooter vignettes  
**Setting:** Wild West frontier decayed into a Gothic-Victorian wasteland  
**Protagonist:** Skully Gulch, a skeleton sheriff delivering justice on both sides of the law  
**Sidekick:** **Macaroni**, a black tabby cat who wanders the trail and meows  
**Signature mechanic:** Skully's **six-shooter**: six chambers, dry-fire lockout, and timed reloads from reserve rounds  
**Level 1 wanderers:** Small desert rodents and hatchling **Sneklets**, plus harmless rolling tumbleweeds  
**Day cycle:** Sunrise and sunset are driven by the player's local clock and advanced by trail progress  
**Main menu:** Sunset desert title screen with Controls, Story, About/GitHub, and Exit  
**Level 1 finale:** Boss fight against **Snek**, a giant desert serpent

---

## 1. High concept

> A lawman made of bone rides the last stagecoach into a desert that forgot the sun, followed by a black tabby called Macaroni. He walks a narrow strip of wasteland in an isometric-looking dungeon crawl, ducking into abandoned mines and iron-banded mission houses where the view snaps to first person and the revolver does the talking — when it has rounds left. At the end of the trail waits Snek.

### 1.1 Design pillars

| Pillar | Meaning in the game |
| --- | --- |
| **Sideways crawl, isometric soul** | Traversal is left-to-right along a horizontal "trail", but art, lighting, depth sorting, and encounter layouts are authored in a three-quarter isometric idiom. Three shallow depth lanes give players room to dodge without turning the game into a platformer. |
| **Two lenses, one lawman** | The outdoor crawl uses a 2D presentation; caves and buildings are compact 3D FPS arenas. Both lenses share the same player state, inventory, and damage model. |
| **Grit meets gilt** | Dust, sun-bleached bone, rusted iron, and revolver smoke collide with brass filigree, stained glass, candelabra light, and cathedral shadow. A spaghetti-western streak runs through it all, from Macaroni's bandana to the spurs embedded in Snek's hide. |
| **Six shots, then git** | The six-shooter is a resource, not a cooldown: chambers deplete, an empty gun clicks, and a reload takes 1.6 seconds of committed time. Reserve rounds and cover decide when to reload. |
| **A sky with a clock** | The desert remembers the player's real local time. Riding east pushes the sun toward dawn or dusk, so the same trail can begin in morning light and end under a sunset sky — or start at dusk and roll into night before Snek. |
| **Justice is a loop** | Read the threat → choose a lane → draw and fire → count your rounds → collect bounty → descend. Every encounter teaches the next. |
| **Everything is data** | Enemies, weapons, drops, and rooms are `Resource`s. Designers tune `.tres` files, not scripts. |

### 1.2 Core loop

```mermaid
flowchart LR
    A[Trail segment] --> B{Encounter trigger}
    B -- No --> C[Scavenge / bounty / lore]
    B -- Yes --> D[2D lane combat]
    D --> R{Chambers empty?}
    R -- Yes --> S[1.6s reload from reserve]
    S --> D
    R -- No --> E{Interior marker?}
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
| `EventBus` | `scripts/core/event_bus.gd` | Typed global signal hub for cross-cutting events only. Never stores state. | `damage_dealt`, `enemy_defeated`, `room_entered`, `snek_phase_changed`, `scene_transition_requested`, `revolver_fired`, `revolver_dry_fired`, `revolver_reload_started`, `revolver_reload_finished`, `macaroni_meowed`, `day_phase_changed`, `sun_event` |
| `GameState` | `scripts/core/game_state.gd` | Single source of truth for health, reserve ammo, bounties, inventory, checkpoint, and active level. Emits change signals; owns save/load serialization. Loaded chambers live in the revolver component, not here. | `apply_damage(amount)`, `add_ammo(count)`, `spend_ammo(count)`, `add_bounty(value)`, `set_checkpoint(key)`, `reset()` |
| `SceneDirector` | `scripts/core/scene_route.gd` (pure routing rules) + `scripts/autoload/scene_director.gd` (runtime node) | Maps logical scene keys to resource paths, enforces legal transitions, drives the fade overlay, and calls `change_scene_to_packed()` deferred. | `request_transition(key, payload)`, `can_transition(from, to)`, `current_key` |
| `AudioDirector` | `scripts/autoload/audio_director.gd` | Cross-fades music between trail/room/boss buses, one-shot SFX through pooled players. | `play_music(track)`, `play_sfx(id, position)` |
| `InputRouter` | `scripts/autoload/input_router.gd` | Normalizes keyboard/mouse/gamepad/touch into a `InputFrame` resource; respects `InputEvent.device`. | `sample()`, `set_context(CRAWL or FPS)` |

Autoloads are intentionally few. Gameplay rules stay in plain `RefCounted` classes under `scripts/core/` so they can be unit tested without a scene tree.

### 3.2 Core logic modules (100% unit-tested)

| Module | Test | Contract |
| --- | --- | --- |
| `scripts/core/game_state.gd` | `tests/unit/test_game_state.gd` | Damage is clamped to `[0, max_health]`; reserve ammo and bounty never go negative; checkpoints are valid scene keys; `reset()` restores the initial snapshot and emits exactly one `state_reset` signal. |
| `scripts/core/scene_route.gd` | `tests/unit/test_scene_route.gd` | Every key resolves to a packed scene path; `can_transition()` rejects self-transitions and illegal skips (e.g. trail → level 2 before Snek); payloads survive a round trip. |
| `scripts/core/encounter_rules.gd` | `tests/unit/test_encounter_rules.gd` | Zone → encounter table is deterministic for a given seed; level 1 only spawns rodents and Sneklets; Snek unlocks only after the three level-1 markers; spawn counts stay within zone caps. |
| `scripts/core/damage_math.gd` | `tests/unit/test_damage_math.gd` | Crit/resist ordering, minimum damage of 1, integer rounding, and head-shot multiplier are pure and deterministic. |
| `scripts/core/revolver.gd` | `tests/unit/test_revolver.gd` | Six chambers; firing an empty gun dry-fires instead of going negative; reload is timed, partial, reserve-clamped, and cancellable; every state change emits a signal. |
| `scripts/core/macaroni_rules.gd` | `tests/unit/test_macaroni_rules.gd` | Seeded wander targets stay on screen and near Skully; meow intervals are deterministic and bounded; movement steps respect delta and speed. |
| `scripts/core/depth_sort.gd` | `tests/unit/test_depth_sort.gd` | Lane ↔ Y mapping is bounded; `z_index_for_y()` agrees with YSort; only actors in adjacent lanes can interact; in-front checks follow screen depth. |
| `scripts/core/tumbleweed_rules.gd` | `tests/unit/test_tumbleweed_rules.gd` | Rolling wrap, spin, and bob are pure/deterministic; tumbleweeds are explicitly harmless. |
| `scripts/core/day_cycle.gd` | `tests/unit/test_day_cycle.gd` | Local hour wraps correctly; trail progress shifts the clock; dawn/day/dusk/night boundaries, sunrise/sunset transitions, color tints, labels, and sun height are pure. |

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

Tumbleweeds sit on layer 1 (`world`) with no hitbox and no mask: they roll through actors as pure scenery and can never deal or receive damage. Living actors are additionally gated by `DepthSort.can_interact_lanes()` so a hit cannot cross two lanes even if physics shapes overlap in screen space.

---

## 4. Scene graph

### 4.1 Project tree

```text
SkullyGulch/
├── .github/workflows/
│   └── publish-web.yml       # verify + export + deploy to GitHub Pages
├── project.godot
├── Makefile
├── docs/
│   └── design.md                 # this document
├── assets/
│   ├── sprites/
│   │   ├── manifest.json         # asset IDs, paths, role, dimensions
│   │   ├── characters/skully_gulch.png
│   │   ├── sidekicks/macaroni.png
│   │   ├── enemies/{sand_rat,sneklet,dust_devil,grave_hound,cactus_goolem,gilded_vulture}.png
│   │   ├── environment/tumbleweed.png
│   │   ├── ui/main_menu_background.png
│   │   ├── ui/aboot_boot.png
│   │   └── boss/snek.png
│   ├── audio/
│   │   ├── sfx_macaroni_meow.wav  # CC0 one-shot, see CREDITS.md
│   │   └── CREDITS.md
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
│   └── ui/                       # main_menu, hud, title, pause, boss_bar
├── scripts/
│   ├── autoload/
│   ├── core/                     # pure logic (incl. revolver, macaroni_rules, depth_sort, tumbleweed_rules, day_cycle)
│   ├── actors/                   # player_2d, macaroni, wanderer, tumbleweed
│   ├── components/               # revolver_component
│   ├── world/                    # day_cycle_controller (local clock -> tint)
│   ├── ui/                       # main_menu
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
     │   └─ MainMenu → TrailRoot | MineShaft | MissionHouse | SnekLair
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
    Boot --> MainMenu: resources loaded
    MainMenu --> Trail: Play pressed / save restored
    Boot --> Trail: direct launch smoke path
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
- Isometric readability comes from art direction, not from a rotated camera: sprites are painted in three-quarter view, props use diagonal base shadows, and `y_sort_enabled` on the shared `DepthSorted` parent handles occlusion. Every actor also refreshes `z_index = DepthSort.z_index_for_y(global_position.y)` each physics tick, so YSort, manual z-order, and hit tests all agree. Only actors in the same or adjacent lanes can interact (`DepthSort.can_interact_lanes()`), which keeps a sprite that *looks* behind another from hitting through it.
- Level 1 wandering monsters are small desert rodents (`enemy.sand_rat`) and hatchling Sneks (`enemy.sneklet`); both use `NavigationAgent2D` on lane-constrained `NavigationRegion2D`s and switch to a direct chase when the player enters their detection `Area2D`. Larger monsters in the manifest are reserved for later levels.
- Harmless tumbleweeds (`environment.tumbleweed`) roll across the view on deterministic wrap/spin/bob rules. They have no hurtbox, hitbox, or damage path — they only pass in front of or behind actors according to their Y.
- Macaroni follows Skully's rightward progress: seeded targets land near and slightly ahead of him, stay inside the visible band and within the three lanes, and `EventBus.macaroni_meowed` plays the recorded audio one-shot on a 7–11 second seeded cadence.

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

### 5.3.1 The six-shooter and reloading

Skully's `RevolverComponent` owns a pure `Revolver` rules object and bridges it to `GameState` reserve ammo, input, and `EventBus`:

- `fire_action` (`draw`: left mouse / Space) spends one chamber. The built-in sprite shows a six-chamber cylinder so the count reads visually.
- Six shots, then the gun **dry-fires**: `fire()` returns false and `EventBus.revolver_dry_fired` fires instead of silently doing nothing. No negative chamber counts.
- `reload_action` (`reload`: R) starts a **1.6 s committed reload**. The component advances the timer on the physics tick, emits progress for the HUD, and only at completion moves `min(missing, reserve)` rounds out of `GameState.ammo` via `spend_ammo()`. A reserve change mid-reload is respected.
- Reloads can be partial (a reserve of 3 tops up 3 of 6) and cancellable (`cancel_reload()`), which also re-enables firing. Firing during a reload is rejected.
- `EventBus.revolver_fired`, `revolver_reload_started`, and `revolver_reload_finished` drive muzzle flash, animation states, and the chamber HUD. The same component is reused in the 3D interiors, so ammo rules never diverge between lenses.

### 5.3.2 Sunrise, sunset, and the local clock

`DayCycle` keeps the rules pure while `DayCycleController` supplies the world context:

- The controller reads `Time.get_datetime_dict_from_system()` at scene start and every second. Injecting `use_local_time = false` plus `fixed_local_hour` makes tests deterministic.
- Skully's X position is normalized between `progress_start_x` and `progress_end_x`. Up to four in-game hours are added to the local clock across the Level 1 trail: `DayCycle.progressed_hour(local_hour, progress)`.
- `phase_for_hour()` divides the 24-hour clock into night, dawn, day, and dusk at fixed boundaries (dawn 05:00, sunrise 06:30, dusk 17:00, sunset 19:00). `transition_kind()` reports only true `sunrise` / `sunset` crossings, so a reload or lane change never spams the event.
- The controller writes `DayCycle.tint_for_phase(phase)` to a `CanvasModulate` and emits `EventBus.day_phase_changed` on every phase change plus `EventBus.sun_event` only at sunrise/sunset. Audio, HUD banners, and later 3D interiors can subscribe without knowing the clock math.
- The main menu deliberately shows the painted sunset plate at all local times; the dynamic sky begins when Play is pressed, so the title screen reads consistently while the game itself honors the player's real clock.

### 5.4 State machines

Each monster's `StateMachine` is a `Node` with `State` resources. States are small, testable classes with `enter()`, `physics_update(delta)`, and `exit()`. Transitions are data-driven from `EnemyData`. No `match` chains with gameplay rules inside the actor script.

---

## 6. Level 1 content

### 6.1 Progression

| Segment | Biome / set piece | Encounter | Reward |
| --- | --- | --- | --- |
| 1 | Sun-bleached mesa trail | Tutorial: 2–3 Sand Rats, tumbleweeds rolling past | 6 bounty, 4 rounds |
| 2 | Railcut and broken trestle | Sand Rats + first Sneklets | 10 bounty, key to mine |
| 3 | Abandoned silver mine (FPS) | Mine guard automaton + trap corridor | Iron key marker |
| 4 | Cactus graveyard | Sneklets ×2 + rodent burrows | 14 bounty, ammo |
| 5 | Gothic mission house (FPS) | Candle-lit nave ambush | Brass key marker |
| 6 | Sinkhole approach | Mixed rodent/Sneklet patrol + Snek tail teaser | Third marker |
| Boss | Snek arena → sinkhole cavern (FPS finale) | **Snek** | Level 2 gate |

Tumbleweeds are placed in every outdoor segment as harmless motion: they never enter an encounter table, never carry a hitbox, and never interrupt combat. Each segment also advances the local-clock sky by a slice of the four-hour progress window, so an evening start can become dusk/night before the Snek arena.

Three markers (iron, brass, and bone) open the boss gate. `EncounterRules` owns this gate; the level scene never hard-codes `if marker_count == 3`.

### 6.2 Wandering monsters (realistic sprite assets)

All are specified as isolated, transparent, painterly-realistic character sprites in three-quarter isometric view, with the same upper-left key light and dusty palette as Skully. Canonical generation prompts and target paths live in `assets/sprites/manifest.json`. Because the image provider rejected the paid raster request, the committed PNGs are deterministic stand-ins produced by `scripts/generate_sprites.py` (`make sprites`): layered vector shapes with noise, upper-left shading, correct 1024×1024 alpha-matted output, and readable silhouettes for every cast member. They are intentionally marked `status: "generated"` in the manifest and remain the visual brief for a future painted final pass. Import settings: **Lossless** compression, filter **Linear**, mipmaps off for 2D, `2D Pixel Snap` off (these are painted, not pixel, sprites).

| ID | Name | Sprite file | Silhouette / readable tell | Behaviour |
| --- | --- | --- | --- | --- |
| `player.skully` | Skully Gulch | `characters/skully_gulch.png` | Wide-brim hat, duster coat, sheriff star, ivory skull, six-chamber revolver | Player; six-shooter + quick-draw dodge |
| `sidekick.macaroni` | Macaroni | `sidekicks/macaroni.png` | Black tabby with faint stripes, amber eyes, red bandana | Wandering sidekick; meows on a seeded cadence |
| `enemy.sand_rat` | Sand Rat | `enemies/sand_rat.png` | Small sandy rodent, round ears, buck teeth, long pink tail | Level 1 rodent wanderer; fast, weak |
| `enemy.sneklet` | Sneklet | `enemies/sneklet.png` | Tiny coiled serpent with amber scales and a forked tongue | Level 1 hatchling boss; telegraphed lunge |
| `environment.tumbleweed` | Tumbleweed | `environment/tumbleweed.png` | Open lattice of dry ochre twigs | Harmless rolling scenery; no hitbox or damage |
| `enemy.dust_devil` | Dust Devil | `enemies/dust_devil.png` | Conical spinning sand body with exposed bone shards | Later levels; spirals toward player, low HP |
| `enemy.grave_hound` | Grave Hound | `enemies/grave_hound.png` | Low, long skeletal hound with rusted collar | Later levels; fast lane-changing lunges |
| `enemy.cactus_goolem` | Cactus Golem | `enemies/cactus_goolem.png` | Tall saguaro torso, thorn shoulders, iron coffin plate | Later levels; slow armored bruiser |
| `enemy.gilded_vulture` | Gilded Vulture | `enemies/gilded_vulture.png` | Angular feathered wings, gilded Victorian mask | Later levels; airborne harasser |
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

1. `make sprites` runs `scripts/generate_sprites.py`, a dependency-free Python renderer that reads `assets/sprites/manifest.json` and writes 1024×1024 RGBA PNGs for the full cast. `make sprites-force` deterministically rebuilds all twelve files (Skully, Macaroni, two Level 1 monsters, a tumbleweed, four later-level enemies, Snek, the sunset main-menu background plate, and the Aboot boot icon).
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

Three buses (`Music`, `SFX`, `Ambience`) with reverb send for interiors. `AudioDirector` cross-fades trail music into a low drone on FPS entry and into the Snek leitmotif at the boss gate. All SFX are one-shots through a small pool of `AudioStreamPlayer2D`/`3D` nodes to avoid allocation spikes. Macaroni's call is a real recorded one-shot (`assets/audio/sfx_macaroni_meow.wav`, CC0) played by the `MeowPlayer` child on `EventBus.macaroni_meowed`; there is no on-screen text bubble. A small seeded pitch shift keeps repeats from sounding cloned. Dry-fires get a distinct metallic click so an empty cylinder is audible. Source and license details live in `assets/audio/CREDITS.md`.

### 7.4 UI and accessibility

- `scenes/ui/main_menu.tscn` is the boot destination: a full-bleed, center-cropped sunset desert plate (`ui.main_menu_background`) with saguaro cacti, small rolling tumbleweeds, and a cow skull half-buried in the sand. Buttons offer **Play**, **Game Keys** (all input actions, including R to reload), **Story**, **Aboot** (a cowboy-boot icon; 23skdu + `https://github.com/23skdu/SkullyGulch`), and **Exit**. A reusable InfoPanel shows copy with a Back button; `open_links = false` keeps automated tests from spawning a browser.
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
│   ├── test_damage_math.gd
│   ├── test_event_bus.gd
│   ├── test_revolver.gd          # six-shot fire / dry-fire / timed reload
│   ├── test_macaroni_rules.gd    # seeded wander + meow cadence
│   ├── test_depth_sort.gd        # lanes, z-index, interaction gating
│   ├── test_tumbleweed_rules.gd  # harmless roll / wrap / spin
│   └── test_day_cycle.gd         # local clock + progress -> dawn/day/dusk/night
├── integration/
│   ├── test_scene_smoke.gd       # loads boot, main menu, trail, interiors, boss scenes
│   ├── test_trail_gameplay.gd    # YSort, reload, Macaroni, tumbleweed scene checks
│   ├── test_day_cycle.gd         # local-clock tint and sunrise/sunset signals
│   └── test_main_menu.gd         # buttons, info panels, GitHub link, sunset backdrop
├── python/
│   ├── test_verification_scripts.py
│   └── test_generate_sprites.py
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

### 9.1 GitHub Pages publishing

`.github/workflows/publish-web.yml` runs on every push to `main` and on manual dispatch:

1. Installs the pinned Godot **4.7.2-stable** Linux binary.
2. Runs `make check`, then `make build-web`. The Web preset forces the Compatibility renderer (`renderer/rendering_method.web = "gl_compatibility"`) so the game runs on WebGL2 rather than requiring WebGPU.
3. `make build-web` copies the pinned `coi-serviceworker.js` into the export and injects it into `index.html`, which restores `SharedArrayBuffer` support on GitHub Pages' header-restricted host. A `.nojekyll` marker prevents Jekyll from filtering export files.
4. Uploads `build/web/` as a Pages artifact and deploys it with the official Pages actions to <https://23skdu.github.io/SkullyGulch>.

The repository's **Settings → Pages → Build and deployment → Source** must be set to **GitHub Actions** once; the workflow supplies the `pages: write` and `id-token: write` permissions itself.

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
