# Sunscar project guide

Read this file and SPEC.md first. Read only the relevant sections of DESIGN.md, the original brief.
Complete one authorized milestone per session, update SPEC.md, report in 15 lines or fewer and wait for "next".
M14 portable preview verified. Standard export still needs templates. Wait for the next request. F1 opens Settings and pauses hunts. Camp and World Map are hidden in the 11-boss run.
Do not rescan the repo, reprint source in chat or reread work you just wrote.
Prefer targeted patches and scripts under 250 lines. Stop after three fix-and-retry loops per failure.
Run relevant checks while editing and the full suite once per milestone. Report untested claims as UNVERIFIED.

## Layout and conventions

- Godot 4.5.1 stable, GDScript and GL Compatibility. Keep the original project name until directed otherwise.
- project.godot opens main.tscn. The Hunt root owns the Oasis instance, Sound node and HUD.
- combat.gd loads data and assets, maps actions, runs the fixed clock and routes input to simulation/hunt.gd.
- equipment.gd loads data/loadout.json and style unlocks. campaign.gd owns progress, camp_flow.gd and ui/camp.gd drive camp. save_slot.gd and trail_save.gd store profiles and checkpoints.
- simulation/kit.gd owns weapon and style effects. Hunt.spear is the active timing table. visuals/gear.gd draws equipment.
- scripts/forge_gear.gd builds club, twins and sling PNGs. scripts/forge_spear.gd builds the spear.
- simulation/commands.gd buffers actions in fixed ticks. simulation/training.gd and data/training.json define practice.
- visuals/motion.gd consumes simulation markers. visuals/impacts.gd pools effects and follows the same tick clock.
- data/world.json drives simulation/route.gd and terrain.gd. ui/world_map.gd shows paths. visuals/regions.gd caches scenery.
- simulation/ecology.gd uses data/ecology.json for groups, scent, morale, blasts and invasions. visuals/pack.gd draws the group.
- Hunt.foes holds all actors. Hunt.enemy is the focus outside individual hit and actor processing. Q locks and Tab cycles.
- simulation/predator.gd owns attack locks, shots, charges, pounces and gores. Hunt owns player actions and results.
- data/{sun_eater,matriarch,leviathan,cinderwing,blight_stalker,skybreaker_titan}.json define Apex fights. Mini-bosses use data/{dusk_talon,bone_bellower,brineback,kilnfang}.json and simulation/{moon_blade,roar,shore,brand}.gd. The hidden finale uses data/void_regent.json and simulation/orbit.gd. simulation/ has apex.gd, relic_theft.gd, fire_trail.gd, snare.gd, lightning_rod.gd and boss_memory.gd.
- visuals/eclipse.gd, jade.gd, abyss.gd, flight.gd, fungus.gd, thunder.gd, crescent.gd, ivory.gd, reef.gd, basalt.gd and sidereal.gd cache boss gear. ui/apex.gd draws the intro and phase bar. audio.gd fades the battle loop.
- simulation/advanced.gd owns Fury, poise damage, pinning and terrain hits. visuals/battlefield.gd batches scars and hazards.
- ui/quarry.gd selects an opponent. ui/advanced.gd presents abilities and status. Rival entries live in data/hunt.json.
- environment.gd projects the ground plane, orders actors by foot depth and draws the encounter and menu art.
- visuals/framing.gd handles camera constraints. visuals/atmosphere.gd handles pools, dust, light and fronds.
- hud.gd and ui/ own Control nodes and share assets/sunscar_theme.tres. data/oasis.json holds presentation settings.
- preferences.gd stores settings independently. ui/settings.gd and ui/volume.gd handle the overlay. Use -- --1080 in tests/layout_test.gd for the native GL 1080p viewport.
- audio.gd plays the temporary cues made by scripts/generate_cues.gd. Keep paths in assets/manifest.json.
- Keep the three supplied PNGs intact. Run scripts/prepare_oasis.gd via Godot --script to rebuild cast, palm and falloff.
- The cast atlas holds hunter rows 0-3 and Frillmaw in row 4. Pass -- --rivals to prepare_oasis.gd for rivals.png (poses 5-7).
- Commit .uid and .import sidecars. Keep asset metadata and tests/visual_test.gd in sync as assets change.
- Keep .tools/, .godot/ and dist/ out of Git. The repository is the project source of truth.
- Keep simulation independent of rendering, animation, audio, UI and saves. Use fixed ticks and seeded RNG.
- Prefer code-built scenes. Keep SUNSCAR_BOOT_OK and --smoke functional as the game grows.
- M1 configuration lives in data/hunt.json. Timing uses 60 Hz ticks except hitstop and the arena time limit in seconds.
- Add an enemy with a JSON entry for identity, art, stats, attacks, wind-ups and counterplay, plus a scripted test.
- Add a boss with one JSON file for phases, parts, arena changes, memory and reusable attacks. Test a full win.
- Add a weapon with timing, hit events, stance, sound and ability data. Test its unique mechanic.
- Add relic trigger, effect, tags, text and rarity to data/builds.json. Test interactions in simulation/build.gd and powers.gd. UI in ui/builds.gd.
- Add a biome with arena, palette, hazards and encounter data. Check readability and traversal.
- data/events.json defines eligibility, costs and choices. simulation/events.gd settles outcomes, challenge.gd runs timed goals. Test each event.
- Register art and sound in assets/manifest.json as introduced. Track placeholders in SPEC.md.

## Commands from the repository root

Use PowerShell 7 on Windows or Linux x86-64. The player should never need build tools.
- Setup with network access: `pwsh -File scripts/setup.ps1`. Use -EditorOnly for project tests without templates.
- Local Windows preview after import: double-click Play-Sunscar.cmd. Add --smoke for a headless boot.
- Headless suite: `pwsh -File scripts/test.ps1 -Offline`. Omit -Offline on fresh connected machines.
- Run after import: `pwsh -File scripts/run.ps1`. Append -Smoke for the headless boot check.
- Release export: `pwsh -File scripts/build.ps1`. Output is dist/Sunscar-Windows-x64.zip.
- Offline export: pre-stage the files in SPEC.md and append -Offline. No system-wide editor installation.
- CI fallback: .github/workflows/build-windows.yml on manual dispatch or pushes to main/master.
- Godot output is in .tools/logs/. The editor uses .tools/_sc_ and tests isolate user data in .tools/profile/.
- Windows native GL works with --resolution 960x540 -- --capture. No Xvfb or Linux here. Never capture via dummy rendering.
- On a Linux worker with Xvfb and Mesa, use `pwsh -File scripts/capture.ps1` after import. Review qa/m13-access.png first.
- If capture works, use at most six 960x540 screenshots per milestone under qa/. Otherwise mark visuals UNVERIFIED.
