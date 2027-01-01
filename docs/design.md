# Skully Gulch — Design & Architecture

**Engine:** Godot 4.7.2 stable (GDScript, no GDExtension required)  
**Genre:** Isometric-styled side-crawl / light dungeon-crawler with first-person shooter vignettes  
**Setting:** Wild West frontier decayed into a Gothic-Victorian wasteland  
**Protagonist:** Skully Gulch, a skeleton sheriff delivering justice on both sides of the law  
**Sidekick:** **Macaroni**, a black tabby cat who trots the trail, meows, and pounces to eat nearby desert mice (`enemy.sand_rat`)  
**Signature mechanic:** Skully's **six-shooter**: six chambers, dry-fire lockout, visible flying brass bullets (`Bullet2D`), and timed reloads from reserve rounds  
**Weapon tiers:** Peacemaker pistol → repeater rifle → Gatling, locked until Level 2 is reached  
**Level 1 wanderers:** Small desert rodents and multi-pose diamondback **Sneklets**, plus harmless rolling tumbleweeds  
**Day cycle:** Sunrise and sunset are driven by the player's local clock and advanced by trail progress; a drawn sun/moon crosses a crisp desert horizon (`horizon_ratio = 0.34`) with distant mesa silhouettes  
**Weather:** Rain, lightning, and desert heat are seeded from the current day phase  
**Main menu:** Sunset desert title screen with centered Gothic serif buttons (**Play**, **Game Keys**, **Aboot Skully Gulch 🥾💀**, **Exit**), bottom version tag, bottom-right **Unlicense** logo/link, cowboy intro music with canyon reverb, and custom Skully `favicon.ico`  
**Level 1 finale:** Five cleared screens open the gate to **Snek**, a giant desert serpent  
**Level 2 finale:** Three cleared screens open the gate to **Hooch**, a giant ghost rat  
**Level 3 finale:** Three cleared screens across Iron Mesa open the gate to **Ironjaw**, a cursed clockwork locomotive steed  
**Level 4 finale:** Three cleared screens across Brimstone Canyon open the gate to **El Vesper**, a cathedral bell-wraith gunslinger  
**Level 5 finale:** Three cleared screens across the Cathedral of Dust open the gate to **The Pale Marshal**, a gilded skeleton warlord
**Level 6 finale:** Three cleared screens across Deadwood Quarry open the gate to **Big Red**, a crimson furnace bull-golem
**Level 7 finale:** Three cleared screens across the Crimson Terminus open the gate to **The Sunless Warden**, an eclipse-crowned arch-sentinel
**Level 8 finale:** Three cleared screens across the Obsidian Crown open the gate to **The Obsidian King**, completing the campaign

---

## 1. High concept

> A lawman made of bone rides the last stagecoach into a desert that forgot the sun, followed by a black tabby called Macaroni. He walks a narrow strip of wasteland in an isometric-looking side-crawl, clearing five screens of varmints to reach Snek, the giant desert serpent at the sinkhole. Beat him and a longer road opens with a repeater rifle, then a Gatling — and at its end waits Hooch, a giant ghost rat with cold green eyes. The revolver does the talking when it has rounds left.

### 1.1 Design pillars

| Pillar | Meaning in the game |
| --- | --- |
| **Sideways crawl, isometric soul** | Traversal is left-to-right along a horizontal "trail", but art, lighting, depth sorting, and encounter layouts are authored in a three-quarter isometric idiom. Three shallow depth lanes give players room to dodge without turning the game into a platformer. |
| **Two lenses, one lawman** | The outdoor crawl uses a 2D presentation; caves and buildings are compact 3D FPS arenas. Both lenses share the same player state, inventory, and damage model. |
| **Grit meets gilt** | Dust, sun-bleached bone, rusted iron, and revolver smoke collide with brass filigree, stained glass, candelabra light, and cathedral shadow. A spaghetti-western streak runs through it all, from Macaroni's bandana to the spurs embedded in Snek's hide. |
| **Six shots, then git** | The six-shooter is a resource, not a cooldown: chambers deplete, an empty gun clicks, and a reload takes 1.6 seconds of committed time. Reserve rounds and cover decide when to reload. |
| **Clear the road** | A screen only counts once every monster on it is down and Skully has ridden past its edge. Five clean screens open the Snek gate; three more open the way to Hooch. The HUD shows the count. |
| **Earn the bigger gun** | Level 1 is pistol-only. Winning the Snek fight unlocks Level 2 and the repeater rifle; clearing two more screens earns the Gatling. All tiers share one reserve of rounds. |
| **A sky with a clock** | The desert remembers the player's real local time. Riding east pushes the sun toward dawn or dusk, so the same trail can begin in morning light and end under a sunset sky — or start at dusk and roll into night before Snek. A sun or moon climbs and sets along a crisp horizon line. |
| **Weather with a mood** | Day phases choose a seeded variant: desert heat under the midday sun, passing rain at dawn or dusk, and cold lightning at night. Weather tints the scene and its drops, bolts, or heat waves animate over the world. |
| **Justice is a loop** | Read the threat → choose a lane → draw and fire → count your rounds → clear the screen → collect bounty → face the boss. Every encounter teaches the next. |
| **Everything is data** | Enemies, weapons, drops, and rooms are `Resource`s. Designers tune `.tres` files, not scripts. |

### 1.2 Core loop

```mermaid
flowchart LR
    A[Ride the center road] --> B{Monsters on this screen?}
    B -- Yes --> C[Lane-dodge + hitscan shots]
    C --> R{Chambers empty?}
    R -- Yes --> S[1.6s reload from reserve]
    S --> C
    R -- No --> B
    B -- No --> D[Ride past the screen edge]
    D --> E{Five screens cleared?}
    E -- No --> A
    E -- Yes --> F[Gate opens; Snek revealed]
    F --> G[Snek defeated: Level 2 + rifle]
    G --> H[Three screens: Gatling after two]
    H --> I[Hooch revealed and defeated]
    I --> J[Return to main menu]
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
| `EventBus` | `scripts/core/event_bus.gd` | Typed global signal hub for cross-cutting events only. Never stores state. | `damage_dealt`, `enemy_defeated`, `room_entered`, `snek_phase_changed`, `scene_transition_requested`, `state_reset`, `revolver_fired`, `revolver_dry_fired`, `revolver_reload_started`, `revolver_reload_finished`, `chambers_changed`, `macaroni_meowed`, `day_phase_changed`, `sun_event`, `screen_cleared`, `boss_ready`, `boss_defeated`, `weapon_tier_changed`, `weather_changed` |
| `GameState` | `scripts/core/game_state.gd` | Single source of truth for health, reserve ammo, bounties, markers, checkpoint, active level, and screens cleared in that level. Emits change signals; owns save/load serialization. Loaded chambers live in the revolver component, not here. | `apply_damage(amount)`, `add_ammo(count)`, `spend_ammo(count)`, `add_bounty(value)`, `set_checkpoint(key)`, `set_level(level)`, `note_screen_cleared()`, `serialize()`, `deserialize(data)`, `reset()` |
| `SceneDirector` | `scripts/core/scene_route.gd` (pure routing rules) + `scripts/autoload/scene_director.gd` (runtime node) | Maps logical scene keys to resource paths, enforces legal transitions, swaps the child of `WorldHost`, and emits `transition_finished`. | `request_transition(key, payload)`, `can_transition(from, to)`, `current_key` |

There are exactly three autoloads, and none declares a `class_name`. Gameplay rules stay in plain `RefCounted` classes under `scripts/core/` so they can be unit tested without a scene tree.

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
| `scripts/core/trail_progress.gd` | `tests/unit/test_trail_progress.gd` | One screen is one 1280 px viewport; screen bounds and the boss gate are derived from a pure formula; Level 1 needs five screens, Level 2 needs three; labels clamp to the last screen. |
| `scripts/core/weapon_upgrades.gd` | `tests/unit/test_weapon_upgrades.gd` | Pistol through all of Level 1; Level 2 entry grants the rifle and two cleared screens grant the Gatling. Names, fire intervals, and automatic-fire flags are clamped and deterministic. |
| `scripts/core/celestial.gd` | `tests/unit/test_celestial.gd` | The sun owns the sunrise→sunset arc and the moon owns the night arc; hour → body, horizontal progress, vertical height, and horizon visibility are pure. |
| `scripts/core/weather.gd` | `tests/unit/test_weather.gd` | A seed plus day phase selects heat, clear skies, rain, or lightning; intensity, HUD label, and overlay tint are pure and bounded. |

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
│   └── publish-web.yml       # manual-dispatch verify + export + deploy to GitHub Pages
├── project.godot
├── Makefile
├── docs/
│   ├── design.md                 # this document
│   └── roadmap.md                # gap analysis & phase roadmap (Phases 0–12)
├── assets/
│   ├── sprites/
│   │   ├── manifest.json         # 26 asset IDs, paths, roles, dimensions
│   │   ├── characters/, sidekicks/, enemies/, environment/, boss/
│   │   └── ui/                   # menu plate, boot icon, app icon, HUD atlas
│   ├── audio/                    # synthesized CC0 SFX + per-scene music WAVs
│   └── web/                      # favicon.ico for the web export
├── scenes/
│   ├── boot/boot.tscn            # Main, WorldHost, persistent HUD + pause panel
│   ├── ui/main_menu.tscn
│   ├── trail/segments/           # trail_01 + level_02..level_08 (8-level campaign)
│   │                             # + trail_02..06 / snek_approach side segments
│   ├── interiors/                # mine_shaft, mission_house, snek_lair (3D FPS)
│   ├── actors/                   # skully, macaroni, wanderer, boss, tumbleweed prefabs
│   ├── pickups/pickup.tscn
│   └── props/                    # cactus, rubble (Scene Paint Mode props)
├── resources/                    # typed .tres: weapons, enemies, bosses, loot, rooms, UI
├── shaders/                      # sand_conic, heat_haze, emissive_flash, menu_* (3D diorama)
├── scripts/
│   ├── boot.gd                   # owns SaveManager autosave-on-level-entry
│   ├── autoload/scene_director.gd
│   ├── core/                     # 27 pure rule modules (see §3.2), each unit-tested
│   ├── actors/                   # player_2d/3d, boss, wanderer, macaroni, zagreus, pools
│   ├── components/               # health, motion, hitbox/hurtbox, loot, revolver, ordnance, save
│   ├── ai/                       # StateMachine + State
│   ├── world/                    # road, shooting, trail_director, sky, weather, audio, decals
│   ├── ui/                       # main_menu, hud, cylinder widget, touch controls, swing doors
│   ├── resources/                # WeaponData, EnemyData, BossData, LootTable, RoomData
│   ├── generate_*.py             # deterministic sprite/audio/atlas generators
│   └── check_*.py                # asset/coverage/deadcode/web-export gates
└── tests/
    ├── unit/                     # 28 GUT files mirroring scripts/core (+ fuzz suite)
    ├── integration/              # 9 GUT files: smoke, gameplay, campaign chain, 4.7 features…
    ├── python/                   # tests for the verification/generator scripts
    └── gut_orphan_guard.gd
```

### 4.2 Boot and transition flow

```text
Boot (boot.tscn)
 └─ Main (Node, boot.gd)
     ├─ TransitionLayer (CanvasLayer)
     ├─ WorldHost (Node)          ← SceneDirector swaps children here
     │   └─ MainMenu → Trail01 | Level02
     └─ HUD (CanvasLayer, hud.gd) ← persists across scene swaps
         ├─ TopBar: AmmoLabel, WeaponLabel, ProgressLabel, StatusLabel
         └─ PausePanel: Resume, ExitToMenu, Quit
```

`WorldHost` is never freed. `SceneDirector` frees exactly one child and adds the next packed scene in a `call_deferred` step, so camera ownership and per-scene nodes switch cleanly. The HUD sits outside `WorldHost`, so its ammo, weapon, progress, and status readouts survive every transition. It is hidden on `boot`/`main_menu` and shown on gameplay keys.

```mermaid
stateDiagram-v2
    [*] --> Boot
    Boot --> MainMenu: resources loaded
    Boot --> Trail: direct launch smoke path
    MainMenu --> Trail: Play pressed
    Trail --> Pause: Esc
    Pause --> Trail: Resume
    Pause --> MainMenu: Exit to Menu (GameState.reset)
    Trail --> Level2: 5 screens cleared + Snek defeated
    Level2 --> Pause: Esc
    Level2 --> MainMenu: 3 screens cleared + Hooch defeated
```

---

## 5. Gameplay systems

### 5.1 The crawl lens (2D)

- Each playable level (`trail_01.tscn`, `level_02.tscn`..`level_05.tscn`) is an open desert stretch built from five (Level 1) or three (Levels 2–5) viewport-wide screens (1280 px each) with three depth lanes separated by 96 px on Y. All world sprites are authored at **half-scale** so the right-to-left desert vista feels wide and uncluttered.
- `Road` draws a **winding weathered desert asphalt highway** (`road_y_at(x)`) meandering gently across the open flats with gravel shoulders, tire-wear tracks, white edge lines, and yellow dashed centerlines.
- `DesertScenery` scatters sparse, uncluttered Western landmarks well outside the road margins and below the horizon: **saguaro cacti**, sun-bleached **bison skulls**, and rare **wreckages of old stagecoaches**, complemented by rolling **tumbleweeds**.
- `Player2D` is a `CharacterBody2D` driven by `SkullyAnimator` (`assets/sprites/characters/skully_gulch_sheet.png`, 4×4 sprite sheet), showing distinct **idle** (standing still), **walk** (striding), **shoot** (quick-draw + muzzle flash + recoil), and **reload** (open cylinder + brass cartridges) animations.
- `SnakeAnimator` drives multi-pose diamondback rattlesnake animations (`sneklet_sheet.png`: `slither` / `coil` / `strike`; `snek_sheet.png`: `coil` / `burrow` / `strike`), and `MacaroniAnimator` drives Macaroni's 4-state `macaroni_sheet.png` (`idle` / `trot` / `meow` / `pounce_eat`). When Macaroni gets close to a desert mouse (`enemy.sand_rat`) in an adjacent lane, Macaroni pounces and eats it.
- `Camera2D` follows X with smoothing; Y is clamped to the current lane band so the view never bobs vertically during lane changes.
- Isometric readability comes from art direction, not from a rotated camera: sprites are painted in three-quarter view, props use diagonal base shadows (`BaseShadow`), and `y_sort_enabled` on the shared `DepthSorted` parent handles occlusion. Every actor also refreshes `z_index = DepthSort.z_index_for_y(global_position.y)` each physics tick, so YSort, manual z-order, and hit tests all agree. Only actors in the same or adjacent lanes can interact (`DepthSort.can_interact_lanes()`), which keeps a sprite that *looks* behind another from hitting through it.
- Each level features its own themed wandering monsters and boss: Level 1 (Sand Rats + Sneklets → **Snek**), Level 2 (Grave Hounds + Cactus Golems → **Hooch**), Level 3 (Dust Devils + Gilded Vultures → **Ironjaw**), Level 4 (Brimstone Scorpions + Cinder Coyotes → **El Vesper**), and Level 5 (Clockwork Bandits + Ash Revenants → **The Pale Marshal**).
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

### 5.5 Road, screens, and the boss gate

`TrailDirector` is the runtime progression owner. It counts how many `screen_enemy` nodes remain on each screen, and a screen is cleared only when that count is zero **and** Skully has ridden past `screen_end_x(index)`. Each clear increments `GameState.cleared_in_level` and emits `EventBus.screen_cleared`; the HUD shows the running count.

- Level 1: five screens (to x = 6400), then the soft gate opens and Snek at x = 6680 becomes shootable.
- Level 2: three screens (to x = 3840), then Hooch at x = 4100 becomes shootable.
- Until all screens are cleared, `TrailDirector` clamps the rider to the gate so the boss cannot be skipped. `TrailProgress` owns the pure screen math; the scene only supplies node paths and authored counts.

### 5.6 Bullet flight & shooting

`ShootingComponent` listens to `EventBus.revolver_fired`, resolves the nearest lane-reachable target ahead of Skully via 2D physics raycasting + `DamageMath.resolve()`, renders a multi-ray muzzle flash and barrel smoke puff, ejects a spinning `ShellCasing2D` brass casing or shotgun hull, and spawns a visible `Bullet2D` projectile driven by `BulletRules` (metallic ogive/spitzer slugs with cannelure grooves and supersonic wake, or buckshot pellets + cardboard wad for the shotgun) with an impact spark burst. The revolver still owns chamber count, cadence, and reserve ammo.

### 5.7 Weapons, switching, ordnance, tequila & Zagreus

`WeaponUpgrades` is the pure unlock and switching rule; `RevolverComponent` handles weapon switching (`Tab` / `switch_weapon`), separate bullet and shotgun-shell reserve pools, and infinite-ammo melee strikes; `OrdnanceComponent` handles Dynamite (`G`), Throwing Knives (`F`), and Turd-to-Dynamite Crafting (`C`).

| Weapon / Item | Unlock / Supply | Capacity / Ammo | Mechanic |
| --- | --- | --- | --- |
| Peacemaker revolver | Start (Level 1) | 6 loaded + 12 reserve = **18 starting bullets** | Semi-auto; scavenge bullets along the trail |
| Big Bowie Knife | Start (Level 1) | **Infinite ammo** | Close-range heavy steel crescent slash (2× damage) |
| Bullwhip | Level 2 | **Infinite ammo** | Mid-range leather lash crack |
| Repeater Rifle | Level 2 | 6 chambers (bullets) | Automatic while held (`0.12 s`) |
| Gatling Gun | Level 2 (2 screens) | 6 chambers (bullets) | Rapid automatic while held (`0.055 s`) |
| Double-Barrel Shotgun | Level 4+ | **8 shots** (**separate `shotgun_shells` ammo**) | 3-pellet spread fan across lanes |
| Sticks of Dynamite (`G`) | Start 3 (max 6) + craftable | `GameState.dynamite` | Arcing throw, fuse countdown, multi-lane AoE blast |
| Throwing Knives (`F`) | Start 6 (max 12) | `GameState.knives` | Fast spinning silver blade with close-range bonus |
| Bottles of Tequila | Roadside & enemy pickups | `LootRules.KIND_TEQUILA` | Heals +25 HP, but **3+ bottles makes Skully drunk for 60 seconds** (`TequilaRules`: wandering walk sway + aim scatter so he cannot walk or shoot straight) |
| Zagreus (flaming cat) | Random trail appearances | `ZagreusCat` / `ZagreusRules` | Cute aflame cat who drops collectible **flaming cat turds** (2 turds craft 1 stick of dynamite via `C`); if shot, Zagreus gets **mad** and hurls a flaming turd at Skully for 15 HP damage |

### 5.8 Sky, horizon, and celestial bodies

`SkyController` draws behind the world on a negative `CanvasLayer`: a banded dusk-to-day gradient below a crisp horizon line at 62% of viewport height. `Celestial` decides which body is up — the sun from sunrise to sunset, the moon at night — and maps the hour to a left-to-right arc with a sine height. `DayCycleController` supplies the hour (local clock plus trail progress), so the sun physically rises and sets as the player rides and as the real clock moves. Stars appear at night.

### 5.9 Weather

`WeatherController` draws above the world and below the HUD. `Weather.weather_for(seed, phase)` picks heat under the midday sun, clear/rain at dawn or dusk, and rain/lightning at night. The variant controls an overlay tint plus falling drops, a periodic branching bolt, or shimmering heat lines. `EventBus.weather_changed` drives the HUD status label.

### 5.10 Persistent HUD and pause/exit

`HUD` lives in `boot.tscn`, outside `WorldHost`, so it survives every scene swap. It shows:

- **AMMO** — loaded chambers / reserve rounds (or `SHELLS x / y`, or `INF` for melee), updated on `chambers_changed` and `ammo_changed`, plus the `CylinderWidget` six-chamber visual whose reload arc tracks `EventBus.reload_progress`.
- **WEAPON** — the current `WeaponUpgrades.name_for(tier)` plus ordnance counts (`DYN`, `KNV`, `TURDS`, and a `[C]` craft hint).
- **LEVEL / SCREEN** — progress from `screen_cleared` and `GameState.level`.
- **STATUS** — day phase, weather label, and boss state (`<BOSS> AWAITS` per level, `BOSS AWAITS`, `BOSS DOWN`, or `SKULLY DOWN` after a death until the next screen clears).
- **HP / BOUNTY** — health readout (pulsed on `EventBus.player_damaged`) and bounty with the daily-best high score.
- **BossHealthBar** — a live bar driven by `EventBus.damage_dealt` boss `hp_ratio()` and pulsing on phase changes, visible only during a boss fight.

Esc toggles pause (`PROCESS_MODE_ALWAYS` keeps the HUD responsive while the tree is paused) and opens a panel with **Resume**, a persisted **Sound toggle** (`SOUND: ON/OFF`, applied by `AudioDirector` to every bus), **Exit to Menu**, and **Quit Game**. Exit to Menu clears the tree pause, calls `GameState.reset()`, and routes through `SceneDirector` to `main_menu`, so players can leave a run at any time.

- **AMMO** — loaded chambers / reserve rounds, updated on `chambers_changed` and `ammo_changed`.
- **WEAPON** — the current `WeaponUpgrades.name_for(tier)`.
- **LEVEL / SCREEN** — progress from `screen_cleared` and `GameState.level`.
- **STATUS** — day phase, weather label, and boss state (`SNEK AWAITS`, `BOSS AWAITS`, `BOSS DOWN`, `HOOCH AWAITS`).

Esc toggles pause (`PROCESS_MODE_ALWAYS` keeps the HUD responsive while the tree is paused) and opens a panel with **Resume**, **Exit to Menu**, and **Quit Game**. Exit to Menu clears the tree pause, calls `GameState.reset()`, and routes through `SceneDirector` to `main_menu`, so players can leave a run at any time.

### 5.11 Bosses

`Boss` is a shared `Node2D` shell configured by scene exports (`boss_id`, `display_name`, `max_health`, `reward_level`). It starts invisible, joins the `shootable` group, and only accepts damage after `TrailDirector` calls `reveal()`. On death it emits `boss_defeated`, awards bounty, advances `GameState` to the reward level, and frees itself. Snek (`reward_level = 2`) hands the player Level 2 and the rifle; the Obsidian King (`reward_level = 9`) completes the 8-level campaign and returns to the menu. Once revealed, a boss also fights back: `BossAttackRules` scales its `BossData` attack damage/cooldown by phase, telegraphs each strike (red flash), and only lands it if the player is still in range and an interactable lane — a quick-draw dodge negates it. Player death calls `Boss.reset_encounter()` (full HP/phase, hidden) and re-locks the TrailDirector gate until screens are re-cleared.

---

## 6. Level content

### 6.1 Progression

`trail_01.tscn` is one continuous road split into five authored screens. Each screen holds two lane-bound monsters; later screens hide their Sneklets until Skully reaches the activation point so they do not appear off-screen at the start.

| Screen | X range | Encounter | Gate rule |
| --- | --- | --- | --- |
| 1 | 0–1280 | Two Sand Rats, tumbleweeds rolling past | Both defeated and rider past x = 1280 |
| 2 | 1280–2560 | First Sneklet + Sand Rat (activate at x = 1300) | Both defeated and rider past x = 2560 |
| 3 | 2560–3840 | Sneklet + Sand Rat (activate at x = 2580) | Both defeated and rider past x = 3840 |
| 4 | 3840–5120 | Sneklet + Sand Rat (activate at x = 3860) | Both defeated and rider past x = 5120 |
| 5 | 5120–6400 | Sneklet + Sand Rat (activate at x = 5160) | Both defeated and rider past x = 6400 |
| Boss | 6400– | **Snek** at x = 6680, health 16 | Revealed by `TrailDirector` after screen 5 |

Tumbleweeds are placed along the road as harmless motion: they never enter an encounter table, never carry a hitbox, and never interrupt combat. Screen clears advance the local-clock sky by slices of the four-hour progress window, so an evening start can become dusk/night before the Snek arena.

There are no marker keys in the shipped trail: the boss gate is owned by `TrailProgress` / `TrailDirector` and opens on cleared screens, not on inventory flags. The marker API remains in `GameState` for later interior content.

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
| `boss.snek` | Snek | `boss/snek.png` | Colossal coiled serpent, dust-worn scales, broken sheriff badges embedded in hide | Level 1 boss; see 6.3 |
| `boss.hooch` | Hooch | `boss/hooch.png` | Enormous spectral rat, ragged ears, long naked tail, cold green glowing eyes and tattered shroud | Level 2 boss; see 6.5 |

Art direction note: "realistic" here means believable materials, anatomy, and wear — high-resolution hand-painted raster sprites, not 3D renders or low-res pixel art. Each source image is specified as a single centered pose with generous padding; runtime uses `Sprite2D`/`AnimatedSprite2D` frames sliced from these references during production. Once rendered, the PNGs become the canonical source art and the visual style anchor for animation frames. Until then, the manifest prompts are the authoritative brief.

### 6.3 Boss encounter flow

1. **Approach:** Skully rides the road and clears every screen enemy. `TrailDirector` holds him at the gate until the count reaches zero.
2. **Reveal:** `reveal()` makes the boss visible, sets its depth `z_index`, and emits `EventBus.boss_ready`. The HUD switches to `BOSS AWAITS`.
3. **Fight:** The boss joins the `shootable` group and accepts hits from the same hitscan component used on wanderers. Lane gating still applies.
4. **Victory:** At 0 HP the boss emits `defeated(boss_id)` and `EventBus.boss_defeated`, awards 50 bounty, advances `GameState.level` to `reward_level`, and frees itself. The HUD reads `BOSS DOWN`.
5. **Transition:** `TrailDirector` sends the player to `next_scene_key` through `SceneDirector`.

### 6.4 Boss contract

| Boss | Scene | Position | HP | Reward level | Next scene |
| --- | --- | --- | --- | --- | --- |
| Snek (`boss.snek`) | `trail_01.tscn` | x = 6680 | 16 | 2 | `level_02` |
| Hooch (`boss.hooch`) | `level_02.tscn` | x = 4100 | 24 | 3 | `level_03` |
| Ironjaw (`boss.ironjaw`) | `level_03.tscn` | x = 4100 | 32 | 4 | `level_04` |
| El Vesper (`boss.el_vesper`) | `level_04.tscn` | x = 4100 | 40 | 5 | `level_05` |
| The Pale Marshal (`boss.pale_marshal`) | `level_05.tscn` | x = 4100 | 52 | 6 | `level_06` |
| Big Red (`boss.big_red`) | `level_06.tscn` | x = 4100 | 64 | 7 | `level_07` |
| The Sunless Warden (`boss.sunless_warden`) | `level_07.tscn` | x = 4100 | 78 | 8 | `level_08` |
| The Obsidian King (`boss.obsidian_king`) | `level_08.tscn` | x = 4100 | 96 | 9 | `main_menu` |

`tests/integration/test_gameplay_systems.gd` and `tests/integration/test_new_weapons_and_levels.gd` assert that every level boss starts hidden and can be revealed, and that each boss carries the right reward and destination.

### 6.5 Levels 2–8: the Frontier Gauntlet

- **Level 2 (`level_02.tscn` — The Hooch Road):** 3 screens of Grave Hounds and Cactus Golems; unlocks the Bullwhip and Repeater Rifle on entry and the Gatling after two cleared screens; ends with **Hooch** (`boss.hooch`) → `level_03`.
- **Level 3 (`level_03.tscn` — Iron Mesa):** 3 screens of Dust Devils and Gilded Vultures; ends with **Ironjaw** (`boss.ironjaw`, cursed clockwork locomotive steed) → `level_04`.
- **Level 4 (`level_04.tscn` — Brimstone Canyon):** 3 screens of Brimstone Scorpions and Cinder Coyotes; unlocks the 8-shot **Double-Barrel Shotgun**; ends with **El Vesper** (`boss.el_vesper`, cathedral bell-wraith gunslinger) → `level_05`.
- **Level 5 (`level_05.tscn` — Cathedral of Dust):** 3 screens of Clockwork Bandits and Ash Revenants; ends with **The Pale Marshal** (`boss.pale_marshal`, gilded skeleton warlord) → `level_06`.
- **Level 6 (`level_06.tscn` — Deadwood Quarry):** 3 screens of Obsidian Rattlers and Lantern Jackals with roadside shells, bullets, and tequila; ends with **Big Red** (`boss.big_red`, crimson furnace bull-golem) → `level_07`.
- **Level 7 (`level_07.tscn` — The Crimson Terminus):** 3 screens of Phantom Outlaws and Brimstone Drakes; ends with **The Sunless Warden** (`boss.sunless_warden`, eclipse-crowned arch-sentinel) → `level_08`.
- **Level 8 (`level_08.tscn` — The Obsidian Crown):** 3 screens of Obsidian Rattlers and Lantern Jackals with roadside shells, bullets, and tequila; ends with **The Obsidian King** (`boss.obsidian_king`) → returns to `main_menu`, completing the 8-level campaign.

Interiors (`mine_shaft.tscn`, `mission_house.tscn`, `snek_lair.tscn`) are built 3D FPS vignettes (Player3D + AreaLight3D + Target3D guardians, entered via `Portal2D` from the side trail segments and exited with markers/bounty through the return payload); the side segments `trail_02..06.tscn` / `snek_approach.tscn` are playable prefab-based trails.

---

## 7. Art, audio, and UI pipelines

### 7.1 Sprite pipeline

1. `make sprites` runs `scripts/generate_sprites.py`, a dependency-free Python renderer that reads `assets/sprites/manifest.json` and writes 1024×1024 RGBA PNGs for the full cast. `make sprites-force` deterministically rebuilds all 26 manifest assets (the full cast, bosses, menu plate, icons, and HUD atlas).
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

- `scenes/ui/main_menu.tscn` is the boot destination: a full-bleed, center-cropped sunset desert plate (`ui.main_menu_background`) with saguaro cacti, small rolling tumbleweeds, and a cow skull half-buried in the sand. Centered Gothic serif buttons offer **Play**, **Game Keys** (all input actions, including R to reload), **Aboot Skully Gulch 🥾💀** (combined Story + 23skdu credits + `https://github.com/23skdu/SkullyGulch`), and **Exit**. A clear version readout (`VersionLabel`) sits at the bottom, and the **Unlicense** logo + link (`https://github.com/23skdu/SkullyGulch/blob/main/LICENSE`) sits on the bottom right. `IntroMusic` plays the looping spaghetti-western `music_menu_cowboy.wav` through the `Music` bus (`CanyonReverb`). A reusable `InfoPanel` (styled with Godot 4.7 `AtlasTexture` nine-patch tiling) shows copy with a Back button; `open_links = false` keeps automated tests from spawning a browser. Web exports embed `assets/web/favicon.ico` and `assets/sprites/ui/app_icon.png`.
- The play HUD is a persistent `CanvasLayer` in `boot.tscn` with four live labels (ammo, weapon, level/screen, phase/weather/boss status) and a pause panel with Resume, Exit to Menu, and Quit. Esc toggles pause; exiting resets `GameState` and routes to `main_menu`.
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
├── unit/                     # one test_<module>.gd per scripts/core module (27 modules)
│   ├── test_game_state.gd, test_scene_route.gd, test_event_bus.gd, test_revolver.gd
│   ├── test_damage_math.gd, test_encounter_rules.gd, test_depth_sort.gd, test_day_cycle.gd
│   ├── test_trail_progress.gd, test_weapon_upgrades.gd, test_celestial.gd, test_weather.gd
│   ├── test_macaroni_rules.gd, test_tumbleweed_rules.gd, test_loot_rules.gd, test_save_rules.gd
│   ├── test_input_router_rules.gd, test_daily_high_score_rules.gd, test_bullet_rules.gd
│   ├── test_dynamite_rules.gd, test_throwing_knife_rules.gd, test_tequila_rules.gd
│   ├── test_zagreus_rules.gd, test_dodge_rules.gd, test_boss_attack_rules.gd
│   ├── test_death_rules.gd, test_settings_rules.gd
│   └── test_core_fuzz.gd     # seeded property/fuzz invariants across all core modules
├── integration/              # 9 files / 185 tests total with unit (0 orphans asserted)
│   ├── test_scene_smoke.gd       # every routed scene loads
│   ├── test_campaign_chain.gd    # full 8-level chain, boss rewards, HUD boss names
│   ├── test_trail_gameplay.gd    # YSort, reload, Macaroni, tumbleweeds
│   ├── test_gameplay_systems.gd  # hitscan, tiers, screens, bosses, HUD/pause, death/respawn
│   ├── test_new_weapons_and_levels.gd  # switching, ordnance, tequila, Zagreus, L6–L8
│   ├── test_phase1_components.gd # resources, prefabs, components, save/load, boss phases
│   ├── test_godot_472_features.gd# state machines, ledges, decals, shaders, audio, interiors, settings
│   ├── test_day_cycle.gd         # local-clock tint and sunrise/sunset signals
│   └── test_main_menu.gd         # buttons, info panels, Continue/save flow, 3D diorama
├── python/                   # verification-script, generator, and web-export tests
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
| Verify | `check`, `ci`, `ci-local`, `check-godot`, `check-tools`, `check-assets`, `check-coverage`, `check-orphans`, `lint`, `deadcode` |
| Setup | `deps`, `deps-python`, `sprites`, `sprites-force`, `import`, `templates` |
| Develop | `run`, `editor`, `godot-lsp`, `lsp` |
| Test | `test`, `test-unit`, `test-python`, `test-integration` |
| Build | `build`, `build-web`, `build-linux`, `build-windows`, `build-macos`, `build-all`, `smoke-web`, `serve-web` |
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
