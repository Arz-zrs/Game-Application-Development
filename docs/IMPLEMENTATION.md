# Tidy Trails - Programmer Implementation Guide

## Scope

This repository uses Godot 4.7 and the existing Maaack game-template integrations for:

- Main menu and options
- Pause menu
- Scene loading
- Save and level-state data
- Music and UI sound controllers
- Level and result windows

Implement Tidy Trails gameplay in project-owned folders. Do not modify third-party files under `addons/` unless a plugin integration requires a narrowly documented fix.

## Project Structure

```text
scenes/game/stages/         Reusable map-stage scenes
scenes/game/mini_games/     Five mini-game scenes
scripts/stage/              Stage runtime and bubble control
scripts/mini_games/         Mini-game-specific shared support
scripts/timers/             Countdown utilities
scripts/scoring/            Result and star calculation
resources/stages/           Editable stage/activity balancing
assets/placeholders/        Temporary programmer visuals
assets/art/                 Artist-delivered final visuals
assets/audio/               Music and sound-effect assets
tests/                      Focused automated and scene tests
```

The existing `scenes/game/levels/` files are level containers. Shared stage implementation should live in the new stage, mini-game, script, and resource folders to avoid duplicating gameplay into every level.

`level_0.tscn` is the separate tutorial entry and reuses Level 1's residential map and activities. Resetting game data sets Level 0 as the starting checkpoint. It is not part of the Level 1–3 star/unlock progression; Level 1 remains the first main stage.

## Temporary Art Rule

All programmer-created art is temporary placeholder art.

- Keep placeholder assets in `assets/placeholders/`.
- Keep artist-delivered assets in `assets/art/`.
- Use exported texture/resource properties so asset replacement does not require gameplay script changes.
- Do not implement final art assets or visual identity in programmer gameplay code.

## Agile Sprint Sequence

1. Prepare the template and project structure.
2. Build stage/activity resources, runtime state, timers, and scoring.
3. Build the reusable map stage, bubbles, popups, and Stage 1.
4. Implement Trash Collector and Waste Sorting.
5. Implement Drain Cleaner and River Cleaner.
6. Implement Save the Water and Stage 2/3.
7. Implement stage resolution, stars, balloons, and final results.
8. Integrate progression, UI, save data, asset handoff, audio hooks, and tests.
9. Run the complete playthrough and release validation.

## Baseline Values

These values are initial programmer defaults and must be moved into editable stage resources:

- Stage 1: 180 seconds
- Stage 2: 210 seconds
- Stage 3: 240 seconds
- Bubble interval: 12–18 seconds
- Bubble task duration: 35–50 seconds
- Mini-game duration: 30–45 seconds
- Waste Sorting errors: 3
- River Cleaner errors: 3
- GREAT: 100 points
- AWESOME: 150 points
- Star thresholds: 25%, 50%, and 75% of possible mini-game points
- A stage with zero stars is a loss; earning at least one star is a win.

## Artist Asset Integration

Artist-created final assets should replace programmer placeholders without changing gameplay scripts.

- Put temporary programmer placeholders in `assets/placeholders/`.
- Put artist-delivered assets in `assets/art/`.
- Use stable scene-node names and exported texture/resource properties.
- Keep star visuals as separate `Sprite2D` nodes at each stage button, not as text labels.
- Keep stage and mini-game action dimensions fixed until final art is delivered.
- Preserve the supplied mini-game backgrounds while adding their interactive art from `assets/art/Mini_Games/Asset/`.
- Reuse minigame SFX from `assets/audio/sfx/` through `scripts/mini_games/mini_game_audio.gd`; keep stage-wide audio cues separate.
- Stop River Cleaner water ambience when its minigame finishes or exits; keep result sounds as short one-shots.
- Trash Collector and Drain Cleaner choose a random spawn count from their exported minimum/maximum settings (8–14 and 8–24 by default).
- Drain Cleaner arranges clogs in up to eight centered columns sized to the drain channel. River Cleaner spawns trash across all three river lanes shown in its example art, with free horizontal collector movement and the bin above the return button.

## Asset Size and Resolution

Use the game's 1280 × 720 (16:9) canvas as the layout reference. Full-screen stage and mini-game backgrounds should be 1280 × 720 px.

- Isometric map grid: use a 128 × 64 px diamond as one ground tile (2:1 width-to-height), matching `assets/art/tile_original_size.png` and the shared Godot TileSet size.
- Larger ground shapes should use exact grid multiples (e.g. 256 × 128 px for 2 × 2 tiles). Props may extend beyond their ground footprint; keep the tile origin/pivot aligned to the bottom center so they sit correctly on the grid.
- Main stage scenes share the repeating ground layer in `scenes/game/stages/stage_ground.tscn`, using `resources/stages/stage_ground_tileset.tres`; it renders beneath the stage HUD and activity layer.
- Isometric ground tile assets should import at a 128 px size limit, producing a 128 × 64 px image from the 640 × 320 px `floor_base.png` and `road.png` sources. The four-way junction uses a 256 px limit and 256 × 128 px atlas region to span a 2 × 2 tile intersection. These are available in the shared TileSet as sources 15, 16, and 17; keep the original PNGs unchanged.
- Tall props should keep an atlas region large enough for the full imported sprite while retaining a 128 × 64 px logical map cell. `Building_6.png` is source 19 with a 128 × 80 px region; `Tree_1.png` is source 20 with a 128 × 97 px region. Their texture origins align the baked ground bases with their map cells.
- Stage 1 uses `floor_building.png` for sidewalks and `floor_grass.png` for park patches. Import their 256 × 128 px and 256 × 129 px sources at a 128 px limit so each displays as one 128 × 64 px tile. All building sprites use the same 128 px import limit, making them one tile wide while retaining their aspect ratios: the cafe, hospital, Buildings 3 and 6 import at 128 × 80 px; Building 4 at 128 × 74 px; Building 5 at 128 × 97 px. Their full-size atlas entries are sources 13, 14, 21, 22, 23, and 19 respectively; `Tree_1.png` is source 20. Building tiles render above ground tiles (z-index 1); Stage 1 HUD and tutorial overlays render above buildings (z-index 2), and active mini-games render above the stage UI (z-index 3).
- Interactive items, props, and characters: provide transparent images sized to their intended on-screen bounds; use 128 × 128 px for assets displayed around 64 × 64 px.
- UI icons and stage bubbles: 64 × 64 px icons; 128 × 128 px bubbles.
- UI panels and buttons: provide 2× raster exports relative to their intended on-screen size, or vector/SVG where practical.
- For pixel art, export at intended display resolution and use nearest-neighbor filtering. For non-pixel-art raster assets, provide 2× exports for sharp downscaling.

## Validation

Run the Sprint 8 checks from the project root:

```powershell
& 'C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe' --headless --editor --quit --path .
& 'C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe' --headless --path . --script res://tests/sprint8_validation.gd
```
