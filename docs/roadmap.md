# Skully Gulch — Gap Analysis & Implementation Roadmap

This project is released under the [Unlicense](https://unlicense.org).

**Target Engine:** Godot 4.7.2 stable  
**Reference Specification:** [`docs/design.md`](design.md)  
**Latest Release:** `v0.3.0` (Phase 12)  
**Status:** Phases 0–12 complete (v0.3.0); **100% core unit & fuzz coverage** (27 `scripts/core/` modules + Python scripts), **0 orphans**, **26/26 sprites validated**, 185 GUT tests passing, and green local/GitHub Pages CI. Phase 12 closed the deep-audit gaps listed in §1.

---

## 1. Executive Summary

Skully Gulch is a complete 8-level campaign (Levels 1–8, Snek → Obsidian King) built on 27 pure `scripts/core/` rule modules at **100% public-API unit coverage**, a 185-test orphan-guarded GUT suite, 26 validated sprites, 3D FPS interior vignettes, and a GitHub Pages web pipeline. Phases 0–11 (below) shipped the architecture, combat loop, rendering/audio features, interiors, and content; Phase 12 (2026-12-31 deep audit) fixed what those phases left behind:

1. **Campaign chain bug** — `level_07` skipped straight to the menu, making Level 8 unreachable; BossData destinations for Hooch/Sunless Warden were stale and the HUD misnamed the Level 8 boss (Step 1).
2. **Passive bosses** — every boss authored attack damage/cooldown/range but never attacked; bosses now run telegraphed, phase-scaled, lane-gated strikes (Step 2).
3. **Dead feedback loops** — the boss HP bar never moved, the cylinder reload arc was frozen, and player damage/death reached neither HUD nor audio (Steps 3, 6, 7).
4. **Free, broken death** — checkpoints were never stamped, death healed for free with no penalty, and the shipped Skully (no HealthComponent in trail scenes) never respawned at all (Step 4).
5. **Unwired persistence & input** — `SaveManager` existed only in tests (no autosave/Continue), `aim_up` was read by no script, and `Player3D` ignored drunk/damage state (Steps 5, 8).
6. **Silent test-suite shrinkage** — two integration scripts had parse errors (bad GUT/AudioServer API names) and were silently ignored by GUT while `make check` stayed green; the Makefile test target now fails on any script-load error output, and `SwingDoorButton` (also unparseable) was repaired and screenshot-verified (post-Step-9 fix commit).

§§2–4 below are the historical Phase-0 baseline/audit retained for traceability; every row there was closed by Phases 0–12 (see the checked boxes in §5).

---

## 2. Current Baseline (What Is Working)

| Area | Status | Evidence |
| --- | --- | --- |
| Engine pinning & CI | Implemented | `project.godot` (`4.7`, `Forward Plus`), `Makefile` (`check-godot` enforces `4.7.2*`), `.github/workflows/publish-web.yml` |
| Pure core logic & unit tests | Implemented (100% API coverage) | 27 modules in `scripts/core/` mirrored by `tests/unit/test_*.gd` plus a seeded fuzz suite; `scripts/check_coverage.py` passes; 185 GUT tests total |
| Autoloads & Boot shell | Implemented | `EventBus`, `GameState`, `SceneDirector`; `scenes/boot/boot.tscn` hosts `WorldHost`, `TransitionLayer`, persistent `HUD` + `PausePanel` |
| Main Menu | Implemented | `scenes/ui/main_menu.tscn` + `scripts/ui/main_menu.gd` (Play, Game Keys, Story, Aboot, Exit, tumbleweeds, InfoPanel) |
| 2D Crawl Campaign | Implemented | 8 levels (`trail_01` 5 screens + Snek through `level_08` + Obsidian King), procedural `Road`, `SkyController`, `WeatherController`, `Macaroni`, `ZagreusCat`, ordnance, tequila/dodge systems; bosses fight back with telegraphed phase attacks |
| Asset pipeline | Implemented (stand-ins) | `scripts/generate_sprites.py` produces 26/26 validated 1024×1024 RGBA PNGs (`assets/sprites/manifest.json`); synthesized CC0 SFX/music WAVs via `scripts/generate_audio.py` |

---

## 3. Critical Bugs & Contract Violations (P0)

All five were fixed in Phase 0 (see §5 checkboxes) and are retained here as the historical record:

These defects existed in the shipped code at the time of the Phase-0 audit:

| ID | Location | Defect | Design Contract Violated |
| --- | --- | --- | --- |
| **BUG-1** | `scripts/core/scene_route.gd:25` vs `scenes/trail/segments/trail_01.tscn:298` | `trail_01` sets `TrailDirector.next_scene_key = "level_02"`, but `SceneRoute.ADJACENT[&"trail_01"]` only allows `[&"trail_02", &"main_menu"]`. Defeating Snek triggers a **rejected transition**, stranding the player in `trail_01`. | §4.2, §6.3, §6.4 |
| **BUG-2** | `scripts/core/game_state.gd:42` vs `hud.gd`, `revolver_component.gd`, `trail_director.gd`, `weapon_upgrade_controller.gd` | `GameState.reset()` emits `GameState.state_reset`, while gameplay/UI listeners connect to `EventBus.state_reset`, which is **never emitted** anywhere in runtime code. | §3.1, §5.10 |
| **BUG-3** | `scripts/world/day_cycle_controller.gd:72` | Calls `Time.get_datetime_dict_from_system(true)` (`utc = true`), reading UTC instead of the player's local clock. | §1.1, §5.3.2 |
| **BUG-4** | `scenes/trail/segments/trail_01.tscn:54` | `DayCycleController.progress_end_x = 4200.0`, while `trail_01` spans 5 screens (`gate_x = 6400.0`, Snek at `6680.0`). Sky progression caps out during Screen 4. | §5.3.2, §6.1 |
| **BUG-5** | `scripts/world/shooting_component.gd:42` | Passes raw `@export var damage` directly to `target.apply_damage()`, bypassing `DamageMath.resolve()` entirely. | §3.2, §5.3 |

---

## 4. Detailed Gap Analysis

> Historical Phase-0 audit. Every row was closed by Phases 0–11; Phase 12 (§5) then closed the 10 further gaps found in the 2026-12-31 re-audit.

### 4.1 Godot 4.7.2 Feature Adoption (§2.1, §2.2, §7.2, §7.4)

| Godot 4.7.2 Feature | Design Specification | Current State | Gap |
| --- | --- | --- | --- |
| **HDR Output** (`display_settings/hdr_output` / `hdr_2d`) | Forward+/Mobile HDR sun & muzzle flashes; Compatibility SDR fallback + tone curve | Not configured in `project.godot`; no `WorldEnvironment` / glow | Enable HDR output on supported renderers, add `WorldEnvironment`, and verify SDR Compatibility fallback |
| **`DrawableTexture2D`** | Persistent bullet holes, hoof scuffs, and Snek oil decals painted into trail textures, cleared on unload | Not used; `Ground` node in `trail_01.tscn` is empty | Implement `DecalLayer` using `DrawableTexture2D` on collision layer 8 (`decal_target`) |
| **`GradientTexture2D.FILL_CONIC`** | Radial sand shading, sunset halos, Snek arena heat-haze mask | `SkyController` draws 8 flat `draw_rect` bands + `draw_circle` | Replace/layer sky halos and arena shading with `GradientTexture2D` (`FILL_CONIC`) + `sand_conic.gdshader` |
| **`CollisionShape2D.one_way_collision_direction`** | Canyon rims, mine ledges, collapsed beams with arbitrary one-way angles | Not used; no environmental colliders exist | Add trail obstacles/ledges utilizing `one_way_collision_direction` |
| **`Control.offset_transform_*`** | HUD hit markers, bounty tickers, boss health bars animate without fighting `Container` layout | `HUD` has 4 static `Label`s only | Build animated HUD feedback widgets using `offset_transform_position` / `offset_transform_scale` tweens |
| **`Tween.tween_await()`** | Cutscenes & `AnimationTree` transitions wait on gameplay signals (`room_entered`, `snek_phase_changed`, `boss_ready`) | Not used; bosses pop in via `visible = true` | Orchestrate boss reveals, phase transitions, and interior entries with `Tween.tween_await()` |
| **`AreaLight3D`** | Rectangular lights in 3D FPS interiors (saloon windows, stained glass, mine shafts) | Interiors are empty `Node2D` stubs | Build 3D interior scenes (`Node3D`) lit by `AreaLight3D` fixtures |
| **`VirtualJoystick`** | Built-in touch controls for Web/Mobile builds | Not present | Add responsive touch control overlay with `VirtualJoystick` + Draw/Reload/Interact buttons |
| **`InputEvent.device` IDs / `InputRouter`** | Tag device IDs so touch, keyboard/mouse, and gamepad never collide | No `InputRouter`; input polled directly in actors/HUD | Introduce `InputRouter` to normalize device IDs and prevent double-triggering |
| **Screen-reader landmark navigation** | Menus & HUD expose accessibility landmarks and respect `Control.focus_mode` | No landmark metadata or explicit focus chains configured | Set Godot 4.7 accessibility landmarks, initial focus grabs, and keyboard/gamepad focus rings |
| **`AtlasTexture` UI tiling** | Nine-patch Gothic/Western UI frames | Plain `StyleBoxFlat` panels | Author brass/wood `AtlasTexture` frames with 4.7 tiling support |
| **Per-platform export template downloader** | CI downloads only the platform it exports | `Makefile` downloads full monolithic `.tpz` archive | Add platform-scoped template download support in `Makefile` / CI |

### 4.2 Architecture & Best-Practice Guardrails (§2.3, §3)

| Guardrail | Design Specification | Current State | Gap |
| --- | --- | --- | --- |
| **Resources for data** | `EnemyData`, `WeaponData`, `LootTable`, `RoomData` under `resources/*.tres` | `resources/` directory does not exist; stats are inline scene exports | Define typed `Resource` classes and `.tres` data files; refactor actors/weapons to consume them |
| **Component composition** | `HealthComponent`, `MotionComponent`, `HitboxComponent`, `HurtboxComponent`, `LootComponent`, `StateMachine`, `Actor2D`/`Actor3D` | Only `RevolverComponent` and `ShootingComponent` exist; `Wanderer`/`Boss` extend `Node2D` | Build full component suite and `Actor2D`/`Actor3D` base classes |
| **Scenes are prefabs** | Every actor, projectile, pickup, and UI widget is a standalone `.tscn` | Skully, Macaroni, enemies, bosses, tumbleweeds are duplicated inline in `trail_01.tscn` and `level_02.tscn` | Extract reusable prefabs under `scenes/actors/`, `scenes/pickups/`, `scenes/ui/` |
| **Physics discipline** | Hit detection via `Area2D` layers (bits 1–8), never manual distance loops | `project.godot` has no `[layer_names]`; `ShootingComponent` iterates `"shootable"` group by X offset; `Wanderer`/`Boss` lack `Area2D` | Name all 8 physics layers in `project.godot`; migrate combat hit detection to `Area2D` `HitboxComponent`/`HurtboxComponent` + lane gating |
| **Unique node names (`%Node`)** | Runtime lookups use `%NodeName`, no fragile relative `NodePath` chains | `NodePath("../DepthSorted/Skully")`, `NodePath("../../Camera2D")`, `get_node_or_null("TopBar/Stack/AmmoLabel")` | Mark key nodes `unique_name_in_owner = true` and migrate lookups to `%Name` |
| **Save/Load persistence** | `GameState` owns save/load JSON serialization | `serialize()` / `deserialize()` implemented in memory only; no file I/O or Continue button | Add `SaveManager` (`user://save.json`) with schema versioning and menu Continue/New Run flow |
| **InputMap completeness** | Named actions (`move_left`, `move_right`, `lane_up`, `lane_down`, `draw`, `reload`, `interact`, `pause`, `aim_up`) + gamepad | `aim_up` and gamepad bindings missing; `interact` (`E`) has no runtime consumer | Complete `InputMap` (including gamepad) and bind `interact` to portals, pickups, and markers |

### 4.3 Gameplay Systems & Content (§5, §6)

| System | Design Specification | Current State | Gap |
| --- | --- | --- | --- |
| **Enemy AI & Combat** | `StateMachine` (`Idle → Patrol → Alert → Attack → Flee/Death`); Sand Rat fast/weak, Sneklet telegraphed lunge, Grave Hound lane-changing lunge, Cactus Golem armored bruiser, Dust Devil spiral, Gilded Vulture airborne | `Wanderer` only runs a horizontal sine wave; deals zero damage; `dust_devil` and `gilded_vulture` unused | Implement `StateMachine` + per-archetype attack/movement states; wire `dust_devil` & `gilded_vulture` |
| **Player Survivability & Dodge** | Player health, damage intake, quick-draw dodge, checkpoint respawn / game over | Skully cannot take damage or die; `GameState.health` is never mutated in gameplay | Add `HurtboxComponent` + invulnerability frames, quick-draw dodge, death screen & checkpoint respawn |
| **Ammo Economy & Loot** | `LootComponent` drops bounty/ammo/health pickups from `Resource` tables | Zero ammo pickups in levels; 30 total rounds can soft-lock the player before Hooch | Add `Pickup` prefab (layer 6) + `LootComponent` drops on enemy death and roadside caches |
| **Boss Encounters** | Snek multi-phase (`coil` → `burrow` → `lair` → `collapse` via `EncounterRules`), emits `snek_phase_changed`, attacks; Hooch spectral mechanics; < 4 min fight SLA | `Boss` is a static sprite with HP; never attacks or changes phase | Implement multi-phase `Boss` state machines, attacks, arena hazards, and phase VFX/audio |
| **3D FPS Interiors** | `mine_shaft`, `mission_house`, `snek_lair` as compact 60–120s 3D FPS arenas (`CharacterBody3D`, `Camera3D`, 3D raycast hitscan, `AreaLight3D`, key/trap/bounty, exact trail return) | All 3 scenes are 3-line empty `Node2D` stubs; trail scenes do not implement `apply_transition_payload()` | Build 3D FPS player rig, shared weapon/damage bridge, 3 interior arenas, 2D portals (layer 7), and payload restoration |
| **Placeholder Trail Segments** | `trail_02..06.tscn`, `snek_approach.tscn` in `SceneRoute` | Empty 3-line `Node2D` stubs | Either author multi-segment progression with `iron`/`brass`/`bone` markers or consolidate `SceneRoute` cleanly to match the 2-level design |
| **HUD Completeness** | Ammo + 6-chamber cylinder visual + reload progress, Weapon, Level/Screen, Status, Health, Bounty, Boss HP bar, Hit markers, Dry-fire feedback | Text-only Ammo, Weapon, Level/Screen, Status + PausePanel | Add visual cylinder, reload bar, health bar, bounty counter, boss HP bar, hit marker, and sunrise/sunset toast |

### 4.4 Shaders, Art & Audio (§7)

| Pipeline | Design Specification | Current State | Gap |
| --- | --- | --- | --- |
| **Shaders (`shaders/`)** | `sand_conic.gdshader`, `heat_haze.gdshader` (Compositor + Compatibility fallback), `emissive_flash.gdshader` (HDR muzzle flash) | `shaders/` directory is completely empty | Author all 3 shaders + wire to Sky/Road, Weather/Camera, and Muzzle Flash |
| **Audio Architecture** | 3 buses (`Music`, `SFX`, `Ambience`) + interior reverb send; `AudioDirector` cross-fades + pooled `AudioStreamPlayer2D`/`3D`; dry-fire click, gunshots, impacts, ambience | No `default_bus_layout.tres`, no `AudioDirector`; only `sfx_macaroni_meow.wav` exists | Create bus layout, build `AudioDirector`, source/synthesize CC0 SFX & ambient/boss tracks |
| **Production Art & Animation** | Painted sprite sheets, `AtlasTexture` + `AnimatedSprite2D` + `AnimationTree`, diagonal isometric base shadows, 2D Scene Paint Mode props | 13 deterministic static stand-in PNGs (`status: "generated"`) | Add base shadow decals, animation state hooks, and replace stand-ins with painted sheets as art lands |

### 4.5 Verification & CI (§8, §9)

| Check | Current State | Gap |
| --- | --- | --- |
| Core unit test coverage | 100% across 14 modules (`check_coverage.py`) | Maintain 100% gate as every new `scripts/core/` module is added |
| Integration test depth | Covers scene smoke, menu, day cycle, basic systems | Missing end-to-end tests for Snek → Level 2 transition, player damage/respawn, 3D interior payload round-trip, and Snek < 4 min fight benchmark |
| Style linting in CI | `gdlint` and `markdownlint` are optional and skipped when absent | Install `gdtoolkit` and `markdownlint-cli` in CI (or dev container) so `make lint` is enforced |

---

## 5. Implementation Roadmap

Each phase ends with a green `make check` (0 orphans, 100% core unit coverage, asset checks, Python tests, GUT unit + integration suites).

### Phase 0 — Critical Bug Fixes & Contract Alignment

**Goal:** Make the existing two-level vertical slice bug-free and faithful to its core contracts.

- [x] **Fix `SceneRoute` transition graph** (`scripts/core/scene_route.gd`): permit `trail_01` → `level_02` (until multi-segment trail expansion in Phase 5) and add an integration test asserting defeating Snek transitions cleanly into `level_02`.
- [x] **Fix `state_reset` signal bridge** (`scripts/core/game_state.gd`): ensure `GameState.reset()` emits `EventBus.state_reset` (or wire `EventBus` forwarding) and add a regression test verifying `HUD`, `RevolverComponent`, and `WeaponUpgradeController` reset on Exit to Menu.
- [x] **Fix local clock & trail span** (`scripts/world/day_cycle_controller.gd`, `scenes/trail/segments/trail_01.tscn`): change `Time.get_datetime_dict_from_system(true)` → `false` and update `trail_01.tscn` `progress_end_x` to `6400.0`.
- [x] **Wire `DamageMath.resolve()`** into `scripts/world/shooting_component.gd` with stance/crit/armor/resist inputs.
- [x] **Configure `project.godot` physics layer names & input map**: declare 2D/3D layer names 1–8 (`world`, `player`, `enemy`, `player_hitbox`, `enemy_hitbox`, `pickup`, `portal`, `decal_target`) and add `aim_up` + gamepad bindings.

**Exit Criteria:** Full manual & automated playthrough from Main Menu → Trail 01 (5 screens) → Snek defeat → Level 2 (3 screens, rifle → Gatling) → Hooch defeat → Main Menu passes with zero warnings or rejected transitions.

---

### Phase 1 — Data-Driven Foundation & Component Architecture

**Goal:** Enforce the §2.3 best-practice guardrails ("Everything is data", "Scenes are prefabs", "Composition over inheritance", "Unique node names").

- [x] **Create typed `Resource` schemas** under `scripts/resources/` and data files under `resources/`:
  - `WeaponData` (`peacemaker.tres`, `repeater_rifle.tres`, `gatling.tres`)
  - `EnemyData` (`sand_rat.tres`, `sneklet.tres`, `grave_hound.tres`, `cactus_goolem.tres`, `dust_devil.tres`, `gilded_vulture.tres`)
  - `BossData` (`snek.tres`, `hooch.tres`)
  - `LootTable` (`level1_drops.tres`, `level2_drops.tres`, `boss_drops.tres`)
  - `RoomData` (`trail_01.tres`, `level_02.tres`, interior configs)
- [x] **Implement reusable actor components** under `scripts/components/`:
  - `HealthComponent` (Resource-backed, emits `damaged` / `died`)
  - `MotionComponent` (horizontal movement + smooth lane tweening)
  - `HitboxComponent` (`Area2D`, layer 4/5) & `HurtboxComponent` (`Area2D`, watches opposite layer + `DepthSort.can_interact_lanes()`)
  - `LootComponent` (deterministic seeded drops using a pure `scripts/core/loot_rules.gd` module)
  - `Actor2D` base script (`scripts/actors/actor_2d.gd`)
- [x] **Extract standalone `.tscn` prefabs** under `scenes/actors/` (`skully.tscn`, `macaroni.tscn`, `wanderer.tscn`, `boss.tscn`, `tumbleweed.tscn`) and `scenes/pickups/` (`ammo_pickup.tscn`, `bounty_pickup.tscn`, `health_pickup.tscn`).
- [x] **Migrate `ShootingComponent` to `Area2D` physics queries** (ray/shape cast against layer 3 `enemy` / `HurtboxComponent` + lane check) instead of iterating `"shootable"` group positions.
- [x] **Adopt `%UniqueName` lookups** across `hud.gd`, `main_menu.gd`, `trail_director.gd`, and `player_2d.gd`.
- [x] **Add `SaveManager`** (pure serialization/validation rules in `scripts/core/save_rules.gd` + file I/O wrapper writing `user://save.json`) and wire Continue / New Game on `MainMenu`.

**Exit Criteria:** Zero inline duplicated actors in level scenes; `make check` passes with 100% unit coverage on all new `scripts/core/` modules.

---

### Phase 2 — Full 2D Combat Loop, AI State Machines & Boss Choreography

**Goal:** Turn the shooting gallery into a complete, tense Western action loop with real stakes and Godot 4.7 physics/animation features.

- [x] **Build modular `StateMachine` + `State` resources** (`scripts/ai/state_machine.gd`, `scripts/ai/state.gd`).
- [x] **Implement distinct enemy behaviours** (§6.2):
  - Telegraph/attack AI, cooldowns, lane-gating, and lane-changing pursuit (`EnemyData.can_change_lanes`) wired into `wanderer.gd` and `.tres` archetypes (`sand_rat`, `sneklet`, `grave_hound`, `cactus_goolem`, `dust_devil`, `gilded_vulture`).
- [x] **Player vulnerability & respawn**:
  - Wired Skully's `HurtboxComponent` + `HealthComponent` invulnerability frames → `GameState.apply_damage()` and `respawn_at_checkpoint()`.
- [x] **Ammo & loot economy**: `LootComponent` + `Pickup` prefab (`scenes/pickups/pickup.tscn`, layer 6) with guaranteed low-ammo drops.
- [x] **Multi-phase Bosses + Godot 4.7 `Tween.tween_await()`**:
  - `boss.gd` drives Snek/Hooch phases via `EncounterRules.phase_for_hp_ratio()`, emits `EventBus.snek_phase_changed`, and choreographs phase transitions with `Tween.tween_await(EventBus.snek_phase_changed)`.
- [x] **Terrain ledges & obstacles with Godot 4.7 `CollisionShape2D.one_way_collision_direction`**: implemented `CanyonLedge` (`scripts/world/canyon_ledge.gd`).

**Exit Criteria:** Enemies attack and can defeat Skully; pickups replenish reserve rounds; Snek & Hooch run full multi-phase fights; integration test verifies reference Snek fight completes in under 4 minutes (§10).

---

### Phase 3 — Godot 4.7.2 Rendering, Shaders, Decals & Audio Pipeline

**Goal:** Deliver the "Grit meets gilt" visual identity and soundscape using Godot 4.7.2's rendering primitives.

- [x] **HDR Output & SDR Fallback**:
  - Enabled `display/window/hdr/request_hdr_output=true` and `rendering/viewport/hdr_2d=true` in `project.godot`, created `resources/environments/desert_hdr.tres`, and mounted `HdrController` (`scripts/world/hdr_controller.gd`) in `boot.tscn` with automatic Compatibility/Web SDR fallback.
- [x] **Persistent Trail Decals via Godot 4.7 `DrawableTexture2D`**:
  - Implemented `DecalLayer` (`scripts/world/decal_layer.gd`) stamping bullet craters, hoof scuffs, and Snek oil decals into a per-segment `DrawableTexture2D` and clearing on unload with zero orphans.
- [x] **Author Shaders in `shaders/`**:
  - `shaders/sand_conic.gdshader` paired with **`GradientTexture2D.FILL_CONIC`** (`SkyController.conic_halo_texture`).
  - `shaders/heat_haze.gdshader` screen-space distortion shader.
  - `shaders/emissive_flash.gdshader` HDR-valued muzzle flash (`color > 1.0`) with SDR fallback roll-off.
- [x] **Audio Architecture (§7.3)**:
  - Created `default_bus_layout.tres` (`Music`, `SFX`, `Ambience`, `InteriorReverb`) and `AudioDirector` (`scripts/world/audio_director.gd`) mounted in `boot.tscn` with pooled SFX players and music/reverb state routing.
- [x] **CC0 SFX Asset Pack**: synthesized 8 deterministic CC0 WAV one-shots via `scripts/generate_audio.py` (gunshots per tier, dry-fire click, reload clicks, hit impact, UI click), auto-loaded in `AudioDirector` and credited in `assets/audio/CREDITS.md`.

**Exit Criteria:** All 3 shaders compile cleanly in headless import and render on Forward+ and Compatibility (Web); decals paint and free without leaks; dry-fire click, gunshots, and music transitions work on all buses.

---

### Phase 4 — HUD Polish, Accessibility & Multi-Input (Touch / Gamepad)

**Goal:** Make UI tactile, accessible, and playable across desktop, gamepad, and mobile/web touch.

- [x] **HUD Feedback with Godot 4.7 `Control.offset_transform_*`**:
  - Added `HealthLabel`, `BountyLabel`, `BossHealthBar`, and `CylinderWidget` (6-chamber cylinder + reload arc) to `boot.tscn`, animated via `Control.offset_transform_enabled` / `offset_transform_scale`.
- [x] **Visual `AtlasTexture` UI Framing**: generated Gothic brass-and-wood nine-patch atlas (`assets/sprites/ui/hud_frame_atlas.png` + `resources/ui/hud_frame_atlas.tres`) with Godot 4.7 `AtlasTexture` `StyleBoxTexture` tiling wired into `boot.tscn` (`TopBar`, `PausePanel`) and `main_menu.tscn` (`InfoPanel`).
- [x] **Screen-Reader Accessibility & Focus Polish**:
  - Configured Godot 4.7 `accessibility_name` landmarks across `MainMenu`, `InfoPanel`, `HUD`, `PausePanel`, and `TouchControls`, plus initial focus grab on Play.
- [x] **`InputRouter` (`InputEvent.device`) & Godot 4.7 `VirtualJoystick`**:
  - Implemented `InputRouterRules` (100% unit-tested), `InputRouter` (`scripts/components/input_router.gd`), and `TouchControls` (`scripts/ui/touch_controls.gd`) with built-in `VirtualJoystick`, mounted in `boot.tscn`.

**Exit Criteria:** Full keyboard-only and gamepad-only menu/gameplay navigation; touch controls functional in Web export; zero container-layout jitter during HUD tweens.

---

### Phase 5 — 3D FPS Interior Vignettes & Trail Expansion

**Goal:** Deliver the signature "Two lenses, one lawman" pillar.

- [x] **3D FPS Player & Weapon Rig (`scripts/actors/player_3d.gd`)**:
  - `CharacterBody3D` + `Camera3D` + 3D `PhysicsDirectSpaceState3D.intersect_ray()` hitscan sharing `RevolverComponent`, `WeaponData`, `DamageMath`, and `GameState`.
- [x] **Build 3D Interior Scenes with Godot 4.7 `AreaLight3D`**:
  - Converted `scenes/interiors/{mine_shaft,mission_house,snek_lair}.tscn` into `Node3D` arenas driven by `InteriorArena` (`scripts/world/interior_arena.gd`) with `Player3D` and Godot 4.7 `AreaLight3D` fixtures.
- [x] **2D ↔ 3D Portal & Return Payload Loop**:
  - Implemented `Portal2D` (`scripts/world/portal_2d.gd`, layer 7 `portal`) + `InteriorArena.apply_transition_payload()` / `complete_and_exit()` awarding markers (`iron`, `brass`, `bone`) and bounty.
- [x] **3D Arena Level Dressing & Playable Trail Segments**:
  - Dressed `mine_shaft.tscn`, `mission_house.tscn`, and `snek_lair.tscn` with 3D floors and shootable `Target3D` guardians (`scripts/actors/target_3d.gd`).
  - Replaced all 6 placeholder trail segments (`trail_02..06.tscn`, `snek_approach.tscn`) with playable prefab-based trail scenes including `DecalLayer`, `CanyonLedge`, `Portal2D`, and `DustDevil` / `GildedVulture` encounters.

**Exit Criteria:** Seamless 2D Trail → 3D Interior → 2D Trail round-trip preserving health, reserve ammo, loaded chambers, bounty, markers, and exact trail coordinates; zero orphans in integration tests.

---

### Phase 6 — Production Art, CI Hardening & Multi-Platform Release

**Goal:** Transition from vertical-slice stand-ins to shippable quality across all four export targets.

- [x] **Diagonal Isometric Base Shadows**: implemented `BaseShadow` (`scripts/world/base_shadow.gd`) mounted on `scenes/actors/skully.tscn`.
- [x] **Web Export Smoke Verification**: added `scripts/check_web_export.py` (`make smoke-web`, unit-tested in `tests/python/test_check_web_export.py`) wired into `.github/workflows/publish-web.yml` to verify `gl_compatibility` SDR config and `coi-serviceworker.js` injection.
- [x] **Animation Rig & Static Props**: added `SpriteAnimator` (`scripts/actors/sprite_animator.gd`) and Scene Paint Mode prop prefabs (`scenes/props/cactus_prop.tscn`, `scenes/props/rubble_prop.tscn`) with `BaseShadow`.
- [x] **Release Packaging**: verified `make build-all` across all 4 targets (`Web`, `Linux`, `Windows Desktop`, `macOS`), published GitHub Releases `v0.1.0`, `v0.2.0`, `v0.2.1`, and `v0.2.2`, and enabled `markdownlint-cli` in `.github/workflows/publish-web.yml`.

### Phase 7 — Post-v0.1.0 Polish & Content Expansion (Shipped in v0.2.0 – v0.2.2)

**Goal:** Deliver a full 5-level open-desert campaign, multi-pose character/enemy/sidekick animations, tactile bullet flight, cowboy menu audio, and web polish.

- [x] **5-Level Campaign & 20-Asset Sprite Manifest (`v0.2.0`)**: added Levels 3–5 (`level_03.tscn` Iron Mesa → **Ironjaw**, `level_04.tscn` Brimstone Canyon → **El Vesper**, `level_05.tscn` Cathedral of Dust → **The Pale Marshal**) with themed monsters (`dust_devil`, `gilded_vulture`, `brimstone_scorpion`, `cinder_coyote`, `clockwork_bandit`, `ash_revenant`).
- [x] **Open Desert, True Horizon & Winding Asphalt Road (`v0.2.0` / `v0.2.1`)**: reduced world sprite scales, raised crisp desert horizon (`horizon_ratio = 0.34`) with distant mesas, aligned `Camera2D`, upgraded `Road` to winding weathered asphalt, and added sparse `DesertScenery` (saguaro cacti, bison skulls, stagecoach wreckages).
- [x] **Visible Flying Bullets (`v0.2.0`)**: implemented `Bullet2D` (`scripts/actors/bullet_2d.gd`) spawned on every shot with glowing brass slug, trail, and impact burst.
- [x] **Multi-Pose Character Animations (`v0.2.0` / `v0.2.2`)**:
  - Skully Gulch 4×4 sheet (`skully_gulch_sheet.png` + `SkullyAnimator`: `idle`, `walk`, `shoot`, `reload`).
  - Sneklet & Snek 4×3 diamondback sheets (`sneklet_sheet.png`, `snek_sheet.png` + `SnakeAnimator`: `slither` / `coil` / `burrow` / `strike`).
  - Macaroni 4×4 sheet (`macaroni_sheet.png` + `MacaroniAnimator`: `idle`, `trot`, `meow`, `pounce_eat`) plus mouse-eating mechanic (`macaroni.gd` pounces on nearby `enemy.sand_rat`).
- [x] **Main Menu Redesign, Cowboy Intro Music & `favicon.ico` (`v0.2.1` / `v0.2.2`)**:
  - Centered smaller Gothic serif menu buttons, unified **Aboot Skully Gulch 🥾💀**, live bottom version tag, bottom-right **Unlicense** logo & repo link, looping spaghetti-western `music_menu_cowboy.wav` on the `CanyonReverb` `Music` bus, and custom multi-size `assets/web/favicon.ico` + `app_icon.png`.
- [x] **Phase 8 — Arsenal Expansion, Levels 6–7, Tequila & Zagreus**:
  - Added Levels 6 & 7 (`level_06.tscn` Deadwood Quarry → **Big Red**, `level_07.tscn` The Crimson Terminus → **The Sunless Warden**) and expanded `assets/sprites/manifest.json` to 26 validated sprites.
  - Added **Weapon Switching** (`Tab`), **8-shot Double-Barrel Shotgun** (3-pellet spread + separate `shotgun_shells` ammo pool), **Sticks of Dynamite** (`G`, arcing fuse + multi-lane AoE blast), **Throwing Knives** (`F`, spinning silver blades), infinite-ammo **Bullwhip** (Level 2), and infinite-ammo **Big Bowie Knife** (Level 1 starting loadout alongside Peacemaker with **18 starting bullets**).
  - Added roadside and enemy-dropped **bullets**, **shotgun shells**, and **bottles of tequila** (heal +25 HP; 3+ bottles trigger **60 seconds of drunkenness** with walk sway and aim scatter).
  - Added **Zagreus**, the cute aflame cat who makes random trail appearances, leaves collectible **flaming cat turds** (craft 2 turds into 1 dynamite stick via `C`), and gets **mad** and hurls a flaming turd at Skully for damage if shot!
- [ ] **Optional Future Hand-Painted Art Pass**: replace `"status": "generated"` stand-ins in `assets/sprites/manifest.json` with commissioned hand-painted Aseprite sheets when desired.

### Phase 9 — Deep Gap Audit & Polish Plan (Post-Phase 8)

**Goal:** Close every gameplay, audio, UI, prefab-deduplication, and developer-tooling gap discovered in the post-Phase 8 codebase audit.

- [x] **Gap 1 — Roadside Pickups in Levels 2–5**: add bullets, shotgun shells, and tequila bottle `Pickup` nodes to `level_02.tscn`, `level_03.tscn`, `level_04.tscn`, and `level_05.tscn` (especially shells in Level 4 where the 8-shot Double-Barrel Shotgun unlocks).
- [x] **Gap 2 — Deduplicate Pickup Prefab**: consolidate `scenes/actors/pickup.tscn` into the canonical `scenes/pickups/pickup.tscn` across `trail_01.tscn`, `level_06.tscn`, and `level_07.tscn`, and remove the duplicate scene file.
- [x] **Gap 3 — Wire `sfx_tequila_gulp.wav` in `AudioDirector`**: emit `EventBus.tequila_drunk` when Skully drinks a bottle of tequila and connect `AudioDirector` to trigger `&"tequila_gulp"` so the synthesized WAV is played on every drink.
- [x] **Gap 4 — `CylinderWidget` Infinite-Ammo Mode**: connect `CylinderWidget` to `EventBus.weapon_tier_changed` so switching (`Tab`) to Big Bowie Knife or Bullwhip renders an `INF` steel-emblem state instead of stale bullet chambers.
- [x] **Gap 5 — Drunk Visual Wobble & Drunk Knife Scatter**: add a subtle tipsy sway/tint to `SkullyAnimator` while `GameState.is_drunk()` is true, and apply `TequilaRules` aim scatter/lane drift to `OrdnanceComponent.try_throw_knife()` so Skully cannot throw straight while drunk either.
- [x] **Gap 6 — `TouchControls` Action Buttons**: add compact on-screen touch buttons (`Draw`, `Reload`, `Switch`, `Dyn`, `Knife`) alongside `VirtualJoystick` in `scripts/ui/touch_controls.gd`.
- [x] **Gap 7 — Godot 4.7.2 IDE Language Server (LSP) Setup**: add `.vscode/settings.json` (pointing `godotTools.editorPath.godot4` to `/usr/local/bin/godot`, port `6005`, headless LSP), `.vscode/extensions.json` (`geequlim.godot-tools`), and a `make lsp` target in `Makefile`.

**Exit Criteria:** All 7 gaps closed with unit + integration test coverage, `make check` and `make lint-docs` green with 0 orphans and 100% core coverage.

### Phase 10 — Actual Bullet Ballistics, Level 8, Weapon Data & Local CI/CD Parity

**Goal:** Replace laser-like shot tracers with authentic metallic bullets, ejected brass shell casings, complete weapon `.tres` data, Level 8 finale, and full local CI/CD parity.

- [x] **Actual Bullet Projectiles & Shell Casings (`BulletRules`, `Bullet2D`, `ShellCasing2D`)**:
  - Added pure `scripts/core/bullet_rules.gd` (100% unit-tested in `tests/unit/test_bullet_rules.gd`) defining per-tier calibers, bullet lengths, radii, velocities, casing kinds, and muzzle flash radii.
  - Upgraded `Bullet2D` to render actual metallic ogive/spitzer brass/copper-jacketed slugs (with cannelure grooves, highlights, and supersonic air wake) or buckshot pellets + cardboard wad for the shotgun, with impact sparks.
  - Added `ShellCasing2D` (`scripts/actors/shell_casing_2d.gd`) ejecting spinning brass casings and red shotgun hulls from Skully's breech with gravity bounce.
  - Updated `ShootingComponent._draw()` to render a multi-ray muzzle flash and barrel smoke puff instead of a full-screen laser line.
- [x] **Complete Weapon `.tres` Data**: added `double_barrel_shotgun.tres`, `bullwhip.tres`, and `big_bowie_knife.tres` under `resources/weapons/`.
- [x] **Level 8 & Main Menu Polish**: added `level_08.tscn` (**The Obsidian King**, `boss.obsidian_king`, `music_level_08.wav`), `SwingDoorButton` beveled wood + brass hardware + corner scrollwork, and root `README.md`.
- [x] **100% Core Fuzz & Unit Coverage**: expanded `tests/unit/test_core_fuzz.gd` to fuzz-test `BulletRules`, `DynamiteRules`, `ThrowingKnifeRules`, `TequilaRules`, `ZagreusRules`, and `DailyHighScoreRules`.
- [x] **Local CI/CD Makefile Parity**: added `check-tools` and `ci-local` (`check-tools check build-web smoke-web`), and updated `lint-docs` to validate `README.md` alongside `docs/*.md`.

### Phase 11 — Quick-Draw Dodge, Floating Damage Popups & 3D Interior Weapon Parity

**Goal:** Deliver tactile combat juice, Skully's quick-draw dodge mechanic, and full weapon-tier parity inside 3D FPS interiors.

- [x] **Quick-Draw Dodge (`DodgeRules`, `Player2D`)**:
  - Added pure `scripts/core/dodge_rules.gd` (100% unit-tested in `tests/unit/test_dodge_rules.gd` and fuzzed in `tests/unit/test_core_fuzz.gd`).
  - Added `dodge` input action (`Shift` / Gamepad B) in `project.godot` and wired `Player2D.try_dodge()` with directional dash burst and invulnerability frames.
- [x] **Floating Damage Popups (`DamagePopup2D`)**:
  - Added `scripts/actors/damage_popup_2d.gd` spawned by `ShootingComponent._apply_hit()` so every landed shot displays a crisp floating Western damage readout.
- [x] **3D Interior Weapon Tier Parity (`Player3D`)**:
  - Connected `Player3D` to `EventBus.weapon_tier_changed` and added 3-ray shotgun spread + tier damage scaling so switching weapons works consistently in 3D interiors.

### Phase 12 — Deep-Audit Fixes: Campaign Chain, Boss Pressure, Persistence & Feedback (Post-Phase 11)

**Goal:** Close every load-bearing gap found by the 2026-12-31 deep audit of
gameplay, code, and docs (baseline: `make check` green, 156 tests). Each step
below lands as its own commit ending with a green `make check`; this section
was committed and pushed to `main` before any step was implemented.

| # | Audit evidence (file:line at audit time) |
| --- | --- |
| 1 | `scenes/trail/segments/level_07.tscn` sets `TrailDirector.next_scene_key = "main_menu"`, so defeating the Sunless Warden (reward level 8) skips Level 8 entirely; `resources/bosses/hooch.tres` and `sunless_warden.tres` also carry stale `next_scene_key = "main_menu"`; `scripts/ui/hud.gd` `_on_level_changed` has no Level 8 case, so Level 8 wrongly reads "SUNLESS WARDEN AWAITS" |
| 2 | `scripts/resources/boss_data.gd` exports `attack_damage` / `attack_cooldown` and every `resources/bosses/*.tres` authors them (16–38 dmg), but `scripts/actors/boss.gd` never attacks — bosses are target dummies that only change sprite phase |
| 3 | `scenes/boot/boot.tscn` mounts `BossHealthBar`, and `hud.gd` fills it on `boss_ready` and zeroes it on `boss_defeated`, but nothing ever updates its value on damage, so it sits at 100% for the whole fight |
| 4 | `GameState.set_checkpoint()` has no runtime caller (checkpoint is always `trail_01`); `Player2D.respawn_at_checkpoint()` heals to full for free — no bounty penalty, no death counter, boss keeps its damage; `serialize()` omits `deaths`/`tequila_drinks` entirely |
| 5 | `SaveManager` (`scripts/components/save_manager.gd`) is only ever exercised by `tests/integration/test_phase1_components.gd`: no autosave, no Continue flow, `MainMenu.play()` always calls `GameState.reset()`; `SceneRoute.ADJACENT["main_menu"]` only allows `trail_01`, so a saved Level 5+ checkpoint could not legally resume |
| 6 | `CylinderWidget` sets `reload_ratio = 0.15` on `revolver_reload_started` and never progresses it: `Revolver` emits `reload_progress` and `RevolverComponent` re-emits it, but no `EventBus` signal carries it and the widget never subscribes — the reload arc is frozen for the whole 1.6 s reload |
| 7 | `Player2D.player_damaged` / `player_died` have zero listeners anywhere: no HUD reaction and no audio cue when Skully is hurt or dies (enemies get hit sounds and damage popups; the player gets silence) |
| 8 | The `aim_up` action (Q / gamepad LB) is defined in `project.godot` but read by no script; `Player3D` never advances the drunk timer, applies no drunk aim scatter, and has no `apply_damage` path, so 3D interiors ignore the tequila and damage state that the 2D lens enforces |
| 9 | Audio buses exist (`Music`, `SFX`, `Ambience`, `InteriorReverb`) but there is no user-facing volume/mute control and nothing persisted — the pause panel is Resume / Exit / Quit only |
| 10 | Docs drift from the shipped game: roadmap §1–§2 still describe the pre-Phase 0 codebase as current; `docs/design.md` §4.1/§7.1 say 13 sprites and interiors are placeholders, §5.10 lists only 4 HUD labels, §8.2 omits most test files; `README.md` says "seven-level campaign" for an 8-level game; `CONTROLS_TEXT` omits the Phase 11 dodge action; `project.godot` still reports `0.2.2` |

- [x] **Step 1 — Fix the campaign chain (`level_07` → `level_08`)**: point
  `level_07.tscn`'s `TrailDirector.next_scene_key` at `level_08`; correct the
  stale `next_scene_key` values in `hooch.tres` (→ `level_03`) and
  `sunless_warden.tres` (→ `level_08`); give `HUD._on_level_changed` explicit
  Level 7/8 boss names; add `tests/integration/test_campaign_chain.gd`
  asserting the full legal chain `trail_01 → level_02 → … → level_08 →
  main_menu`, every boss reward level, and every HUD boss label.
- [x] **Step 2 — Bosses fight back**: add pure `scripts/core/boss_attack_rules.gd`
  (telegraph/cooldown/damage scaling per boss phase, 100% unit + fuzz
  coverage) and wire `Boss` to run a telegraphed, lane-gated attack cycle
  against the leader using its `BossData` attack stats, counterable by the
  quick-draw dodge i-frames.
- [x] **Step 3 — Live boss HP bar**: `HUD` subscribes to
  `EventBus.damage_dealt` (and phase changes) and drives `BossHealthBar`
  from the boss target's `hp_ratio()` for the whole fight.
- [x] **Step 4 — Death has teeth**: add pure `scripts/core/death_rules.gd`
  (bounty penalty), a `deaths` stat + `spend_bounty()` on `GameState`
  (serialized, backward-compatible), checkpoint stamping by `TrailDirector`
  on level entry, `Boss.reset_encounter()` + director re-reveal on player
  death, and the penalty applied in `Player2D.respawn_at_checkpoint()`.
- [x] **Step 5 — Save / Continue wired**: `boot.gd` owns a `SaveManager`
  that autosaves on boss defeat / level change; `MainMenu` gains a Continue
  button (disabled without a save) that loads and resumes at the saved
  checkpoint; Play (New Game) deletes the old save; `SceneRoute` allows
  `main_menu` → any campaign level so Continue is a legal transition.
- [x] **Step 6 — Reload arc animates**: add `EventBus.reload_progress`,
  forward it from `RevolverComponent`, and consume it in `CylinderWidget`
  so the cylinder reload arc tracks the committed 1.6 s reload.
- [x] **Step 7 — Player damage/death feedback**: add `EventBus.player_damaged`
  / `player_died`, emit them from `Player2D`, flash the HUD health readout
  and status on death, and play a pitched-down impact cue from
  `AudioDirector`.
- [x] **Step 8 — Input & interior parity**: wire `aim_up` in
  `ShootingComponent` to aim one lane up; make `Player3D` advance the drunk
  timer, scatter 3D shots while drunk (`TequilaRules`), and expose
  `apply_damage()` through `GameState`; document dodge + aim in
  `CONTROLS_TEXT`.
- [x] **Step 9 — Persisted sound settings**: add pure
  `scripts/core/settings_rules.gd` + `scripts/world/settings_store.gd`
  (`user://settings.json`, following the daily-scores store pattern), apply
  bus gain/mute in `AudioDirector`, and add a Sound toggle to the pause
  panel wired by `HUD`.
- [x] **Step 10 — Docs & release sync**: rewrite roadmap §1–§2 against the
  shipped game, fix the stale `design.md`/`README.md` claims listed in the
  audit table, bump `project.godot` to `0.3.0`, check every Phase 12 box,
  and deploy the web build to GitHub Pages (manual `publish-web` dispatch).

**Exit Criteria:** All 10 steps checked, `make check` green (100% core
coverage including the new modules, 0 orphans), `make build-web` +
`make smoke-web` pass, and the GitHub Pages deployment of the new `main`
succeeds.

---

## 6. Summary Priority Matrix

| Priority | Phase | Primary Impact |
| --- | --- | --- |
| **P0 (Now)** | Phase 0 | Unblocks Level 1 → Level 2 progression, fixes local clock, `EventBus` reset, and `DamageMath` |
| **P1 (Next)** | Phase 1 & Phase 2 | Establishes data-driven architecture, real combat/AI, ammo economy, multi-phase bosses, and `Tween.tween_await()` / `one_way_collision_direction` |
| **P2 (Polish)** | Phase 3 & Phase 4 | Adopts core Godot 4.7.2 visual/UI/input features (`DrawableTexture2D`, `FILL_CONIC`, HDR, `offset_transform_*`, `VirtualJoystick`, landmarks) + shaders & audio |
| **P3 (Expansion)** | Phase 5 | Delivers 3D FPS interior vignettes with `AreaLight3D` and resolves placeholder scenes |
| **P4 (Ship)** | Phase 6 | Final painted animations, strict CI linting, and 4-platform release packaging |
| **P0 (Done)** | Phase 12 Steps 1–2 | Un-skips Level 8 and makes bosses a real threat again |
| **P1 (Done)** | Phase 12 Steps 3–10 | Live boss bar/reload arc, death/checkpoint/save wiring, feedback, 3D parity, sound settings, docs sync (v0.3.0) |
