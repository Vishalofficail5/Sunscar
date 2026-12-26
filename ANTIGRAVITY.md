# Sunscar handoff for Antigravity

Open the existing GAME 2 project. Read AGENTS.md and the current section of SPEC.md first. Keep the project in Godot 4.5.1 stable, GDScript, GL Compatibility, entirely 2D. Make small targeted edits, keep replies short, run relevant tests and update SPEC.md. No new AI art.

## What changed

The first playtest covered The Sun Eater, one path and Twin-Horn Matriarch. After M14 the user requested all four mini-bosses first, then six main bosses and the finale. This supersedes the two-boss version and the branching map in the original design. Boss selection stays removed. Camp and World Map are hidden in the live campaign. Boss health, speed, poise and damage were raised and attack recovery shortened.

Dusk Talon always opens a new run. The screenshot showing FIRST FLIGHT is its first phase. Defeat it to reach Rib Narrows. Dying there in the opening fight restarts Dusk Talon. A later death returns to the preceding path's shrine if touched, otherwise its entrance. Progress through this linear route lives in memory. Closing the game starts the next session at Dusk Talon even though profile and settings files exist. Persisting the linear checkpoint across launches is a possible future request, not implemented. Do not reintroduce selection.

## Current order

Start with Dusk Talon. Each row below leads from the previous fight to the next one. The five small enemies on each path are separate from the named bosses.

| Path | Small enemy | Pattern | Next boss |
| --- | --- | --- | --- |
| Rib Narrows | Ribclaw | Pounce then gore | Bone Bellower |
| Reef Run | Reef Spitter | Ranged spit then close strike | Brineback |
| Kiln Steps | Kiln Ram | Long straight charge | Kilnfang |
| Horn Divide | Horn Guard | Armored gore then rush | Twin-Horn Matriarch |
| Mire Channel | Mire Lurker | Burrow, erupt, close strike | Mire Leviathan |
| Ember Ridge | Ember Kite | High leap then quick low leap | Cinderwing |
| Spore Trail | Sporeback | Two shots then eruption | Blight Stalker |
| Storm Spine | Storm Fang | Fast rush then leap | Skybreaker Titan |
| Sunscar Dunes | Suncrest | Armored sweep then heavy landing | The Sun Eater |
| Starless Rift | Rift Stalker | Erupt, charge, leap | Void Regent |

Each path has its own bends, widths, landmarks, enemy positions and boss gate. Travel right. Small enemies patrol, chase, damage the hunter and die in 2–3 direct hits. Each drops one healing material, capped at three. H while idle spends one and restores 35% max HP after 48 ticks (0.8 s). Incoming damage still applies. A midpoint waterfall restores 50% once per attempt. Death resets enemies, waterfall and materials. Health and materials carry forward on success.

WASD moves, mouse aims, left click attacks, right click spins, Space dodges, Q locks, Tab cycles, F1 pauses for settings. Use the waterfall and heal before the gate on harder paths.

## Assets and code

The supplied screenshots guided the oblique 2D camera, coastlines and scenery. The named assets/new/ folder and path_ref.png were missing. Existing sprites are reused with palette and silhouette details. Shrine, gate and waterfall are drawn in code. Preserve the original PNGs. If replacement sheets arrive, match filenames, slice frames, remove plain backgrounds, fit sizes and hitboxes, retain and list missing frames.

- data/stages.json holds route order, hard-mode factors, path layouts, healing and enemy patterns. Existing boss files and data/hunt.json supply base stats.
- combat.gd drives live transitions. simulation/stages.gd handles route state and bounds. simulation/hunt.gd handles combat and healing. simulation/ecology.gd and predator.gd handle groups, drops and attacks.
- visuals/pass.gd draws paths. visuals/pack.gd draws enemy variants. environment.gd handles camera and depth. hud.gd shows healing and results.
- Keep simulation at 60 Hz with seeded randomness. Keep launch, smoke and save compatibility intact.

## Build and verification

Double-click Play-Sunscar.cmd locally. Run pwsh -File scripts/test.ps1 -Offline for the suite. tests/stages_test.gd covers progression, attack patterns, drops, healing and retries. A separate scripted playthrough cleared all 11 bosses and 10 paths using the waterfall and healing. Manual difficulty remains unverified.

Use pwsh -File scripts/preview.ps1 to rebuild the Windows preview. Extract dist/Sunscar-Preview-Windows-x64.zip and keep Sunscar.exe beside Sunscar.pck. The preview uses the full engine binary. The standard scripts/build.ps1 export still needs both Windows x64 templates. The previous download was blocked by network restrictions. M14 measured 59.8 FPS at 720p on Intel HD 4400 before these expanded paths and enemies. Current performance is unverified.
