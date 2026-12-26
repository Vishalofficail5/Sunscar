# Sunscar status

## Polish, new sword, prop art & route persistence | Current

- Added **Ashen Greatsword** (`assets/sword.png`, `data/loadout.json`, distinct `swept` idle stance) and updated `ui/loadout.gd` to lay out 5 weapons cleanly.
- Replaced procedural art with user-supplied PNGs from `New Iteams`: `assets/ruin_block.png`, `assets/cracked_wall.png`, `assets/spike_rock.png`, and `assets/camp_bg.png`. Registered all 5 new assets in `assets/manifest.json` (59 total; `tests/visual_test.gd` updated).
- Optimized `visuals/pass.gd` by caching the coast polylines, textured terrain and edge props in a `2200×1200` `SubViewport` (rebuilt every 160 units). On Intel HD Graphics 4400 at 1280×720 (`tests/profile_720.gd`), `path` improved from **30.8 FPS (p95 41.01 ms)** to **57.2 FPS (p95 21.66 ms)**; `sun_eater` 59.8 FPS, `matriarch` 59.8 FPS.
- Added atomic cross-session persistence for the 11-boss linear route and shrine checkpoints (`user://sunscar_route.json` in `simulation/stages.gd`, wired in `combat.gd` for live sessions and tested in `tests/stages_test.gd`). Clearing Void Regent deletes the route file so the next launch starts at Dusk Talon.
- Tightened Skybreaker Titan's crown draw offset in `visuals/thunder.gd` (`Rect2(base-Vector2(106,128), Vector2(212,200))`) to prevent HUD overlap.
- All 50 offline test steps passed (including 59 assets, 5×4 loadout combinations, and route persistence). Official release export `dist/Sunscar-Windows-x64.zip` built via `scripts/build.ps1` (53.6 MiB, SHA-256 `6083C785135C88B8156DE69531EABE6650D2BB54F8255C472DE2709FFABF870B`, `export-release`, `windows-boot` and unpacked hash check passed). Manual playtest, visual inspection of new assets, audio mix, and physical 1080p fullscreen remain UNVERIFIED.

## Path enemy variants | Historical

ANTIGRAVITY.md summarizes the campaign, boss order and ten attack patterns.
Each destination now selects a runner in data/stages.json. Five foes share
that runner's appearance and independently rotate attacks after recovery.
Existing 2D atlas poses use tints and drawn crests, wings, fins or rings.
Spit shots expire by distance on paths so they work beyond arena coordinates.
The first fight is still Dusk Talon. The linear route has no cross-session save.

Native GL stages test passed. Each runner released its full pattern, hurt a
stationary player, survived one hit and dropped one material by the third.
The full scripted campaign cleared with healing and waterfalls before late
gates. Manual balance and current frame rate remain UNVERIFIED.

## Ten 2D paths

Offline suite passed. Extracted dist/Sunscar-Preview-Windows-x64.zip verified
with native GL boot. SHA-256
5F037477E03B3B93728C210050968ED0BF659BEC6C9611991D3676F22F6B2E25.

data/stages.json maps the next boss ID to a pass. Each has a distinct
centerline, changing width, encounter positions and edge scenery. The ground
mesh and collision limits share the same interpolated route. The projected
2D camera follows the hunter. Waterfalls and shrines reset between passes.

| Pass | Next boss | Environment |
| --- | --- | --- |
| Rib Narrows | Bone Bellower | Ribfall bone ridges |
| Reef Run | Brineback | Turquoise shallows and ruins |
| Kiln Steps | Kilnfang | Lava terraces |
| Horn Divide | Twin-Horn Matriarch | Paired horn ridges |
| Mire Channel | Mire Leviathan | Marsh and reeds |
| Ember Ridge | Cinderwing | Swept volcanic spires |
| Spore Trail | Blight Stalker | Overgrown ruins |
| Storm Spine | Skybreaker Titan | Lightning crags |
| Sunscar Dunes | The Sun Eater | Palm-fringed sand |
| Starless Rift | Void Regent | Violet orbital rings |

The supplied screenshots guided framing and terrain. Existing textures and
2D drawing use no new image assets. Shrine and gate remain stylized placeholders.
Native GL stages test passed for all ten passes including spawn bounds,
waterfall healing, shrine activation and gate transitions. A separate simulated
run cleared all eleven fights and traversed every pass. Manual play UNVERIFIED.

## Linear campaign | Historical

All 50 offline steps passed. The rebuilt dist/Sunscar-Preview-Windows-x64.zip
passed unpacked file verification and native GL boot. SHA-256
74075740E2145F38A2F966F79FBA23D2BEC378D2A8624F89B5D54025C76D3109.

Start enters Dusk Talon. All ten gaps use numbered passes with the same layout.
The four mini-bosses follow M11f through M11i. The six Apex fights use
data/camp.json rush order. Void Regent is the finale. The complete sequence
lives in data/stages.json. Boss selection, camp and World Map stay hidden.
Each new pass clears the previous checkpoint. Death returns to the current
pass shrine or entrance, except at Dusk Talon where the fight restarts.
Completing the finale returns to the menu and resets the sequence.

Native GL stage test passed. A separate scripted run with the default spear
crossed all ten gates and defeated all eleven bosses in sequence, using
healing during Kilnfang. Manual balance remains UNVERIFIED.

## M14 | Windows x64 portable preview (historical)

PASS. All 50 offline suite steps including import, stages, 25 save checks,
settings, layout, source and packed boot. ZIP SHA-256
83F21AC43680E36BF50BE99DB6A078515B99687E758FAD58079D86FE0FF2D91F.

Extract dist/Sunscar-Preview-Windows-x64.zip and run Sunscar.exe beside
Sunscar.pck. README.md and RELEASE.md are included. Rebuild on Windows with
the local editor after import using pwsh -File scripts/preview.ps1.
The ZIP uses the full 4.5.1 engine. All five extracted hashes matched.
The extracted executable reached SUNSCAR_BOOT_OK outside the repository
with native OpenGL at 1280×720. The offline Windows certificate store warning
did not prevent boot. Other hardware and long sessions remain UNVERIFIED.

The standard Windows Desktop export failed. Both windows_debug_x86_64.exe
and windows_release_x86_64.exe are absent under
.tools/editor_data/export_templates/4.5.1.stable/. Windows denied the
GitHub socket for SHA512-SUMS.txt. Run scripts/build.ps1 on a connected
worker or stage that checksum file and Godot_v4.5.1-stable_export_templates.tpz
in .tools and use -Offline. No template-based release ZIP was produced.

Cached the coast mesh inputs and palm placements in 80-unit camera steps.
tests/profile_720.gd measured 59.8 FPS before and after on Intel HD 4400.
Path p95 was 17.25 ms before and 17.08 ms after. This small difference
does not establish a speedup. Peak tracked static memory was 65.9 MiB.
Run with --resolution 1280x720 --script res://tests/profile_720.gd.

## Playtest | The Sun Eater → Sunscar Pass → Twin-Horn Matriarch (historical)

Play-Sunscar.cmd starts the 2D playtest. Start follows the fixed route. Map,
camp and boss selection are hidden. Move right to reach the gate. HP and
materials carry forward. Press H while idle for a vulnerable 48-tick heal.
The waterfall works once per attempt. Touch the shrine for a session checkpoint.
Death restores full HP, resets the path and clears materials. Boss 2 victory
ends the slice. Balance and route settings live in data/stages.json.

No assets/new/ or path_ref.png supplied locally. Kept existing hunter, boss,
Redcrest, palm and terrain art. Waterfall, shrine and gate use 2D placeholders.
Verified with tests/stages_test.gd, native GL path captures, scripted wins,
live scene transitions and the offline suite including packed boot.
Human difficulty and exact reference match UNVERIFIED.

## M13 | Presentation and accessibility (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. Press F1 or Pause
on the title screen or in combat. A hunt stops while Settings is open. Choose a tab
with 1-4, use Tab to move focus and arrows to adjust a value, or click. Choose Save
Settings or Apply and Resume to keep changes. Esc cancels a pending binding or
discards the draft. Select Reset Defaults twice and save to restore all four tabs.

- Access provides 50%, 75%, 90% and 100% speed. The fixed simulation clock advances
  less often at slower speeds. Combat windows and the hunt timer still use game ticks.
  Adjust shake and impact zoom together, reduce flashes, raise warning contrast or
  turn off attack labels. Diamonds indicate parries, circles mean reflect and
  chevrons call for movement. Training adds progress cues, prompts using current
  bindings and 1.3 seconds to read retry feedback (previously 0.8 seconds).
- Display offers three effect presets, VSync, 30/60/120 FPS caps, fullscreen and
  720p, 900p or 1080p window targets. Windowed mode fits smaller desktops. Lower
  presets trim decoration and particles while leaving danger zones visible.
- Sound has five sliders for master, music, combat, environment and menu effects.
  The double clack and hiss signal parry and reflect. Two low tones warn of an
  unblockable attack. Exploration and combat loops join the existing boss music.
- Controls remaps 14 actions with physical keys or mouse buttons 1, 2, 3, 8 and 9.
  Duplicate inputs are rejected. F1 and Pause are reserved. Combat, guide and
  practice labels follow the saved inputs. Target lock defaults to Q and pack
  cycling to Tab.

### Implementation

preferences.gd and ui/settings.gd use independent alternating options files
`user://sunscar_v1.options.0` and `user://sunscar_v1.options.1` with the same
validation and recovery scheme as the campaign. Copy both alongside progress.
ui/volume.gd drives live audio previews. audio.gd routes the mix. The ten new
procedural WAV files are temporary audio from scripts/generate_cues.gd. All three
supplied art sources are preserved. No replacement art was supplied for the
remaining placeholders recorded in prior milestones.

### Verification

- Run `pwsh -File scripts/test.ps1 -Offline` after setup. tests/options_test.gd
  exercises saved preferences, rebinding, pause, timing and sound bus state.
  tests/layout_test.gd checks label and choice geometry across 24 screen states,
  including remapped controls. The layout checks passed 354 assertions at each
  target resolution on Windows GL. The desktop display limited the native window
  size. The 1080p test uses a 1920x1080 GL SubViewport with the same logical
  canvas. Pass `-- --1080` for this mode. Use `-- --review` at 720p or
  `-- --1080 --review` for the two in-fight captures.
- Reviewed six 960x540 reductions under qa/. m13-menu.png, m13-access.png,
  m13-mix.png and m13-keys.png are from 1280x720. m13-fight.png and m13-boss.png
  are from 1920x1080. No clipping was seen in those captures. Other key combinations,
  all generated text, physical 1080p fullscreen, Linux and a listening review of
  the mix remain UNVERIFIED.
- tests/frame_probe.gd accepts --low and --medium after the argument separator.
  On Intel HD Graphics 4400 at 1280x720 the 420-frame Frillmaw fight averaged
  59.5 FPS on Low (17.19 ms p95, 41.3 ms peak) and 59.6 FPS on High (17.04 ms
  p95, 35.9 ms peak). Native GL with dummy audio. This sample does not measure
  sustained performance across packs or bosses. Broader balance remains UNVERIFIED.
- Windows release ZIP not built. Both Godot 4.5.1 Windows export templates are
  absent. With template access run `pwsh -File scripts/build.ps1` to produce
  dist/Sunscar-Windows-x64.zip.
- PASS. 2,352 offline checks with zero failures, including 43 settings checks.
  The suite resumed at motion-test after moving the effects preset assignment
  into environment.gd to keep pooled effects independent of the arena. Source
  boot, pack export (20,766,948 bytes), packed boot and Play-Sunscar.cmd --smoke
  passed with the known offline Windows certificate-store warning.

## M12 (historical) | Hunter’s Camp and progression

M12 introduced the camp and profile saves.

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. Press C on the main
menu for Hunter’s Camp. Use 1–6 for tabs, Tab or arrows to move, Enter to choose and Esc
to go back. The World Map keeps B for Build and V for Events.

- Clear a regular trail encounter or boss in 45 seconds or less to earn one wood, stone,
  amber and beast meat. Camp stock is separate from the trail wallet. Select the same
  upgrade twice to confirm. The Hut adds one starting amber per level, the Sharpening
  Obelisk adds two direct damage and the Spirit Totem gives ten starting Fury per room
  per level. Each has three levels. Two meat at the Cooking Spit buys +12% movement
  speed for the next normal trail. The meal locks in when the first room starts.
- Bestiary records met species and bosses with lore and patterns. The Trophy Wall
  counts boss kills outside practice. Parry Dojo repeats the bite timing on a totem.
  Spin as the ring closes, then counter. Select a met boss to practice any phase.
  The existing quick selection and phase shortcuts still work.
- Complete a World Map run to unlock Boss Rush. Six Apex bosses in sequence, full HP
  at each start. Use R after a victory for the next boss. This mode has no checkpoint
  and leaves the normal trail intact.
- Daily Hunt uses the UTC date (YYYYMMDD) as the seed, disables camp perks, Fallen
  Hunter carryover and adaptive openers, and makes both masks available. Choices,
  loadout and Vows are still yours. Confirm replacement of an active trail.
- Records shows the six highest local scores per table, retaining up to 30 best
  results by mode and seed. Toggle the translucent best-run ghost here. It interpolates
  positions sampled every six simulation ticks in matching rooms. Eight seed/mode
  recordings are kept. This ghost is visual only. Fallen Hunter remains a separate duel.
- Run Summary on the result screen or tab 6 shows the latest finished run. Time counts
  simulation ticks. Damage, best chain, perfect dodges, parries, counters, deflections,
  executions, bosses, rooms, relic history and score accumulate across the run.

### Persistence

- save_slot.gd writes alternating version 1 files `user://sunscar_v1.0` and
  `user://sunscar_v1.1` via temporary files. On this local Windows preview the profile
  lives in .tools/profile/Godot/app_userdata/Sunscar/. Keep both files when moving
  progress. Checksums and schema checks protect against accidental damage. Restore the
  latest valid generation, fall back to the older one, or start fresh if both fail.
  A detected newer format disables writing. The earlier style unlock file is still read.
- trail_save.gd rebuilds the map from the seed and restores RNG state, choices, HP,
  build, event ledger, prior tape and run history. Continue returns to the map.
  A fight interrupted by quitting starts over from the last map checkpoint. Finish
  edits and exit the Build or Events panel to checkpoint choices. One trail at a time.
- campaign.gd manages supplies, persistent masks, loadout, hidden unlock, boss memory,
  trophies and records. camp_flow.gd routes menus and Rush. simulation/journal.gd tracks
  totals. data/camp.json contains tuning, lore and relic flavor. No new external assets.
  Camp, trophy and totem drawings are code-built. Individual trophy sculptures remain
  placeholder art.

### Verification

- tests/save_test.gd recreates the game scene on an isolated profile. It tests missing
  data, exact checkpoint and loadout recovery, a truncated newest generation, an invalid
  draft index, two damaged slots, saving after recovery and future-version protection.
- tests/camp_test.gd exercises supply timing, spending, practice, actual parry input,
  daily replay, ghost movement, summary counters and the six-boss sequence. The scene
  test forces enemy defeats to exercise transitions. A full player-controlled Rush
  and extended progression balance remain UNVERIFIED.
- Native Windows GL reviewed at 960×540 in qa/m12.png, m12-guide.png, m12-dojo.png,
  m12-wall.png and m12-summary.png. Bestiary, wall and summary use staged examples.
  Linux rendering and larger-screen coverage remain UNVERIFIED.
- Windows ZIP BLOCKED. windows_debug_x86_64.exe and windows_release_x86_64.exe are
  missing under .tools/editor_data/export_templates/4.5.1.stable/. See M0 for staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.
- PASS. The offline suite recorded 1,955 checks, zero failures including 25 save and
  47 camp checks. Resumed at the affected tests after fixing result-button ordering
  and the supply label hiding the recovered relic. All 24 presentation checks passed
  again after both fixes. Source boot, pack export (19,583,852 bytes), packed boot and
  Play-Sunscar.cmd --smoke passed with the known offline certificate-store warning.

## M11j | Void Regent (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`.

- On the World Map press B before your first fight. Enable at least one Vow. Short Day
  was used for the scripted victory. Break a part of the Sun Eater with charged strikes
  and win the final trail fight. Quick fights and event ambushes do not count.
  Without a Vow or a fossil the usual ending remains.
- Press R for the map and enter Starless Oasis. It replaces the last node for this run.
  Points from both fights count. Health refills unless Blood Oath is active. The Bone
  Mask still caps HP at one. The Sun Eater wound does not transfer. Unlocking also adds
  the Regent to quick play and Boss Practice for the session, one Right from Frillmaw.
- Stand in the turquoise band when the gold timer fills. First Light holds steady.
  Redshift contracts at 69% HP. Totality expands at 36% HP. The arena shrinks twice.
  Binary Stars at two or more Vows reverses the band for a second pulse after 66 ticks.
  Each pulse holds its final radius for 18 ticks. Watch out for lightning and tar.
  Meet all pulses to deal 125 base damage and stun the Regent for 91 ticks. A timed
  dodge outside avoids damage without earning the stun.
- Two charged frontal hits break the Crown to weaken charges. One rear hit breaks
  the Comet to shorten sweeps. A charged flank hit breaks the Star to interrupt the
  band and replace future casts with Stardust. Drops are Ivory diadem, Comet barb and
  Astral shard. Six parries add False Dawn, two dodge-heavy wins add Long Arc and
  three losses suppress the adaptation.

### Acceptance

- data/void_regent.json and simulation/orbit.gd control the fight. visuals/sidereal.gd
  draws the gear, halo and band. Regenerate the temporary Redcrest atlas with
  scripts/forge_regent.gd and the eight-second umbra.wav with scripts/generate_cues.gd
  and `-- --umbra`. Reimport after either change.
- tests/regent_test.gd and tests/regent_scene.gd cover both endings, breaks, timing,
  Vows, practice, memory, sound and session unlock. Seed 8721 produced identical
  three-phase quick wins at tick 1029. Starting the last map stage with six recorded
  choices, the hunter won against the Sun Eater at tick 773 and the Regent at tick 934.
- Reviewed qa/m11j.png, qa/m11j-map.png, qa/m11j-band.png and qa/m11j-binary.png at
  960x540 with native Windows GL. The 420-frame 1280x720 probe `-- --apex --regent`
  averaged 59.6 FPS on Intel HD 4400 with median 16.73 ms, p95 17.05 ms and max 27.6 ms.
  Extended play, balance, live sound quality and Linux visuals remain UNVERIFIED.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe
  are missing in .tools/editor_data/export_templates/4.5.1.stable/. See M0 for staging
  or use `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,883 checks with zero failures,
  including 75 Regent logic checks and 29 scene checks. Import, source boot, test pack
  export (19,542,476 bytes), packed boot and `Play-Sunscar.cmd --smoke` passed.
  The known offline Windows certificate-store warning persists.

## M11i | Kilnfang (historical)

Completed the fourth biome mini-boss. The user requested M11i and M11j together.
Kilnfang passed the scripted fight before work on the hidden encounter.

### Play

From Frillmaw press Left ten times for Kilnfang, then choose Begin Hunt or Boss Practice.
On the trail, enter Glass Kiln in Cinder Steps with Up from the first path. Ash Roost is
two presses up. Winning awards one extra amber per fossil.

- Bait the moving mark under Kilnfang. Dash away when the ring turns red. A hit on
  Kilnfang deals 82 base damage and stuns it for 82 ticks. Overlapping marks hit once.
- At 68% and 34% HP, Smelting and White Heat shorten the fuse and shrink the arena.
  With at least two Vows, Double Forge leaves a mark behind and tracks you with a second.
- Charged hits from the front, rear and side break the Fang, Anvil and Core. They weaken
  rushes, weaken sweeps and replace marks with a single burst. The drops are Obsidian
  fang, Basalt knob and Ember heart. Six parries or two dodge-heavy wins change the opener.
  Three defeats suppress the extra move.

### Acceptance

- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,779 checks with zero failures,
  including 78 Kilnfang logic and 36 scene checks. The launcher, source boot, test pack
  export and packed boot passed. Seed 8721 won twice at tick 916 and on the trail at 914.
- data/kilnfang.json, simulation/brand.gd and visuals/basalt.gd implement the encounter.
  The temporary atlas uses Cinderjaw poses via scripts/forge_kiln.gd. Rebuild the temporary
  eight-second loop with scripts/generate_cues.gd and `-- --anvil`.
- tests/kiln_test.gd and tests/kiln_scene.gd cover quick and trail wins, timing, breaks,
  retries, Vow rules, music and practice. Reviewed qa/m11i.png and qa/m11i-lock.png
  at 960x540 on native Windows GL. The 420-frame 1280x720 fight probe with
  `-- --apex --kiln` averaged 59.7 FPS on Intel HD 4400 with 16.98 ms p95.

## M11h | Brineback (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
nine times and choose Begin Hunt or Boss Practice. In Tanglewater pick Salt Marsh. From the
first path press Up once for Salt Marsh or twice for Pearl Deep. Reed Delta and Drowned
Court remain available. A win advances to Cinder Steps with one extra amber per broken part.

- Low Tide. Brineback charges your current surface. Move from water to dry land or from
  land to water before the timer around your feet fills. Avoid the red area. The check mark
  suggests a destination, but any spot on the uncharged surface works. A timed dodge avoids
  damage. A spin cannot block the shock.
- Leave Brineback on the charged side while you cross to cause 72 base damage and an
  80-tick stun. If both of you reach safety, neither takes damage.
- Rising Tide at 67% health expands pool radii from 153 to 173 and reduces the safe radius
  to 90%. Undercurrent at 35% expands pools to 192 with an 80% safe radius. At two or more
  Vows, Rip Current shrinks the radius to 74% and reverses the charge after the first shock.
  Cross back within 75 ticks. Both crossings and at least one backlash are needed for the stun.
  The guide favors spots away from active lightning. Check the separate lightning warning.
- Charge a side hit to break the shell, stop the current attack and replace later shocks
  with Brine Burst. Charged frontal and rear hits weaken charges and tail sweeps. Drops are
  Coral prong, Opal fin and Sea glass. Six parries or two dodge-heavy wins can alter the
  rematch opener. Three losses suppress the extra move.

### Acceptance

- data/brineback.json and simulation/shore.gd control the encounter. The renderer and
  simulation use Tanglewater's pool centers and radius. The guide was checked at 120
  positions per phase for the required surface and arena bounds. Automated checks cover
  walking both ways, dodge, spin, shell interruption, double strikes with lightning,
  defeat, practice, rematches, all four route labels, Pearl Deep access and rewards.
- Seed 8721 produced two identical three-phase quick wins at tick 823 and a World Map
  win at tick 817. The starter spear hunter finished each at 88 HP with a Coral prong.
  Attacks released in all three phases.
- Six native GL 960x540 captures reviewed. qa/m11h.png shows the intro before the last
  coral shading changes. m11h-wet.png and m11h-shore.png show marker clearance before
  and after refinement. m11h-branches.png shows the four routes. The staged tier-two
  frames m11h-rip.png and m11h-current.png show the added distance from lightning.
- Intel HD Graphics 4400, 1280x720, dummy audio. tests/frame_probe.gd with -- --apex --brine
  averaged 59.8 FPS in the menu and 57.6 FPS over 420 frames in phase three. Combat median
  16.77 ms, p95 23.46 ms, max 33.1 ms. The second 420-frame run averaged 59.7 FPS with
  median 16.73 ms, p95 17.32 ms and max 32.0 ms. Extended play, player enjoyment, live sound
  balance, animation quality and Linux rendering remain UNVERIFIED.
- Temporary art uses the supplied armored dinosaur. Regenerate with Godot --headless --path .
  --script res://scripts/forge_brine.gd. Rebuild the eight-second tideline.wav loop with
  --script res://scripts/generate_cues.gd -- --tideline and reimport. Both are registered
  in assets/manifest.json. Dedicated paintings and final audio remain pending.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,665 checks with zero failures,
  including 86 Brineback logic and 37 scene checks. Import, source boot, test pack export,
  packed boot and `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck
  is 18,241,628 bytes. The known offline Windows certificate-store warning persists.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are
  missing in .tools/editor_data/export_templates/4.5.1.stable/. See M0 for offline staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M11g | Bone Bellower (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
eight times and choose Begin Hunt or Boss Practice. On the World Map select Echo Vault in
Ribfall Gorge. From the first path press Up once for Echo Vault or twice for Drum Gate.
Both original hunts are still available. A win advances to Tanglewater with one bonus amber
per broken part.

- First Call. Wait inside the green opening until the red wave passes to stun Bone Bellower
  for 86 ticks. A timed dash through the red wave avoids damage without earning the stun.
  A spin cannot block the pulse. The wave locks its direction before the roar.
- Rumble starts at 68% HP with an 87% safe radius. Fault Line starts at 34% HP with a 75%
  safe radius. The opening narrows from 36 to 32 to 28 degrees. Faster waves leave less time
  to move. Stay clear of the rockfall outside the ring.
- With at least two Vows, Aftershock replaces Fault Line. The ring closes to 70%. The second
  roar takes aim again and gives 53 ticks of warning. Pass through both gaps to stun.
  The separate lightning hazard can still hit inside a gap.
- A charged flank hit breaks the drum, stops an active roar and replaces later roars with
  Pebble Burst. A charged front or rear hit weakens charges or tail attacks. Drops are
  Ivory crest, Hollow barb and Rib drum. Six parries can trigger a delayed opener and two
  dodge-heavy wins can trigger a wider sweep. Three losses suspend both changes.

### Acceptance

- data/bone_bellower.json, simulation/roar.gd and visuals/ivory.gd share the opening, pulse
  radius and timing. The map orders older boss gates first and gives four-route stages
  separate label hit areas. Matriarch stays at index 2 and Echo Vault is at index 3.
- Seed 8721 produced identical quick victories twice at tick 683 and a World Map victory at
  tick 684. Each starter spear run finished with 89 HP, an Ivory crest and an attack released
  in each phase. Tests include movement, gap boundaries, late dodge, spin, drum interruption,
  defeat, Vow tiers, both echo outcomes, practice, rematches, all four map labels and rewards.
- Six native GL 960x540 captures reviewed. The revised horn intro replaced qa/m11g.png.
  m11g-map.png shows all four choices. m11g-wave.png and m11g-gap.png show the guide before
  and after clipping. m11g-echo.png is a staged tier-two echo with lightning. The final green
  tint adjustment after those captures is UNVERIFIED by screenshot.
- Intel HD Graphics 4400 at 1280x720 with dummy audio. tests/frame_probe.gd with
  -- --apex --bellower averaged 59.9 FPS in the menu and 59.4 FPS over 420 phase-three frames.
  Combat median 16.00 ms, p95 29.82 ms, max 36.9 ms. A second 420-frame run averaged 59.9 FPS
  with median 16.00 ms, p95 18.28 ms and max 31.5 ms. Frame pacing varied. Extended play,
  player enjoyment, live audio balance, animation quality and Linux rendering remain UNVERIFIED.
- Temporary art uses the supplied Frillmaw poses. Regenerate with Godot --headless --path .
  --script res://scripts/forge_bellower.gd. Rebuild the eight-second bonebeat.wav loop with
  --script res://scripts/generate_cues.gd -- --bonebeat and reimport. Both are registered
  in assets/manifest.json. Dedicated paintings and final audio remain pending.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,542 checks with zero failures,
  including 84 Bellower logic and 37 scene checks. Import, source boot, test pack export,
  packed boot and `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck
  is 17,540,796 bytes. The known offline Windows certificate-store warning persists.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are
  missing in .tools/editor_data/export_templates/4.5.1.stable/. See M0 for offline staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M11f | Dusk Talon (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
seven times and choose Begin Hunt or Boss Practice. On the World Map pick Talon Roost in
Sunscar Oasis. Salt Flats and Venom Spring remain available. A win advances to Ribfall
Gorge with one bonus amber per fossil. The final visit to the Oasis still offers only the Sun Eater.

- First Flight. Gold arrows show the outward lane. Teal arrows point back to the launch site.
  Step out of the lane or right-click when SPIN NOW appears. Each pass can hit once.
  A reflected blade returns to the boss for 68 base damage and a 77-tick stun. A simultaneous
  poise break keeps the execution window and applies the reflected damage immediately.
- High Wind at 66% health speeds up the throw and shrinks the safe radius to 89%.
  Nightfall at 33% shrinks it to 77%. With at least two Vows the finale becomes Twin Moons,
  with a 71% safe radius and a second lane angled 29 degrees from the first. Reflecting either
  cancels the other. The pair shares a single hit per pass.
- Charge a side hit to break the disc, interrupt the throw and replace future throws with
  Sand Puff. Charged front and rear hits break the beak and fan and weaken charges and sweeps.
  The rare drops are Hooked beak, Dusk quill and Moon shard. Rematches can start with a
  feint after six parries or a wider sweep after two dodge-heavy wins. Three losses reset
  the opener until a win.

### Acceptance

- data/dusk_talon.json defines the encounter. simulation/moon_blade.gd fixes both endpoints
  at windup, clips the throw to the arena and tests each swept segment. visuals/crescent.gd
  reuses the same endpoints for the warning and a cached ornament for the projectile.
- The shared break test now repeats the hit before the boss turns to face the hunter so the
  duplicate-drop check actually hits the original part. Dusk checks cover both spin timings,
  dodge then return, cooldown, stagger, phase cancellation, fork collision, defeat, all Vow
  tiers, rematch memory, practice, music, the map, the finale and rewards.
- Seed 8721 repeated identical three-phase quick victories at tick 553 and a World Map win at
  tick 552. Each starter spear run finished with 100 HP and a Hooked beak, with attacks released
  in all three phases.
- Reviewed six Windows GL 960x540 captures. qa/m11f.png shows the intro, m11f-map.png the
  opening routes, m11f-spin.png the prompt and m11f-twin.png the staged tier-two finale.
  The last two images, m11f-return.png and m11f-reflect.png, show the lower flight height
  and added ground shadow. Twin Moons was not recaptured after the height adjustment.
- Intel HD Graphics 4400 at 1280x720 with dummy audio. tests/frame_probe.gd using
  -- --apex --dusk averaged 59.8 FPS in the menu and 59.8 FPS over 420 phase-three frames.
  Combat median 16.73 ms, p95 17.03 ms, max 21.4 ms. Extended play, human difficulty,
  live sound balance, animation quality and Linux rendering remain UNVERIFIED.
- Temporary art uses the supplied Redcrest poses. Regenerate with Godot --headless --path .
  --script res://scripts/forge_dusk.gd. Rebuild the temporary eight-second crosswind.wav
  loop with --script res://scripts/generate_cues.gd -- --crosswind and reimport.
  Both are registered in assets/manifest.json. Dedicated paintings and final audio are pending.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,421 checks with zero failures,
  including 90 Dusk logic and 32 scene checks. Import, source boot, test pack export,
  packed boot and `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck
  is 16,866,784 bytes. The known offline Windows certificate-store warning persists.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are
  missing in .tools/editor_data/export_templates/4.5.1.stable/. See M0 for offline staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M11e | Skybreaker Titan (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
six times, then choose Begin Hunt or Boss Practice. On the World Map take the optional Cloud
Altar branch in Stormpeak Crags. Thunder Den and Sky Teeth remain available. Victory advances
to the Sun Eater in Sunscar Oasis and adds one amber per broken part to the base reward.

- Thunderhead opens with Sky Strike. Get inside the blue lightning rune before the white arc
  fills and stay there until impact. The rune turns mint when occupied. A return deals 94 base
  damage and stuns the Titan for 84 ticks. A timed dodge elsewhere avoids the bolt without
  returning it. Orange warnings show separate storm hazards. Get clear of those.
- Skyfall starts at 70% health and the safe radius falls to 85%. Storm Eye begins at 36% with
  a 70% safe radius. The rune shrinks from 94 to 85 to 78 units as the phases advance.
- With two or more Vows, Chain Lightning replaces Storm Eye and closes the radius to 65%.
  Reach a second rune within 55 ticks. Each returned bolt deals damage. Return both to stun.
- A charged side hit breaks the coil, interrupts an active cast and replaces future rune attacks
  with a single spark. Two charged frontal hits weaken charges. One charged rear hit weakens
  sweeps. Six parries or two dodge-heavy wins change the rematch opener. Three defeats suppress it.

### Acceptance

- data/skybreaker_titan.json defines the fight. simulation/lightning_rod.gd selects a fixed point
  from 16 directions and handles the return, relay and stun. visuals/thunder.gd draws the same
  radius, timer and impact arc and caches removable ornaments. The HUD shows each relay step.
- Seed 8721 repeated a three-phase quick win twice at tick 1,007 with 65 HP and a Thunder tusk.
  The World Map win reached tick 1,092 with 65 HP, a Thunder tusk and a Fulminite spur.
  All used the starter spear and style and saw attacks release in every phase. Checks cover
  walking to a rune, dodge, interrupt, full and partial returns, storm wall, part drops, defeat,
  practice, Vows, rematches, music, target lock, the route and rewards.
- Reviewed six native GL captures at 960x540. The first intro exposed a script type error.
  Two later intro captures passed, with the revised image at qa/m11e.png. Compare m11e-rune.png
  and m11e-strike.png for the separate orange lightning warning. The last capture, m11e-relay.png,
  shows a staged tier-two bolt return and second rune after lowering the crown another 11 atlas
  pixels. The HUD can obscure its tips near the top of the arena. The final intro placement after
  this last adjustment is UNVERIFIED.
- Intel HD Graphics 4400 at 1280x720 with dummy audio. tests/frame_probe.gd with
  -- --apex --titan averaged 59.8 FPS in the menu and 58.3 FPS over 420 phase-three frames.
  Combat median 16.74 ms, p95 20.52 ms, max 32.7 ms. Extended play, real audio balance,
  animation quality, player enjoyment and Linux rendering remain UNVERIFIED.
- Temporary art derives from the supplied armored dinosaur. Regenerate via Godot --headless
  --path . --script res://scripts/forge_titan.gd. Rebuild the eight-second thunderhead.wav loop
  with --script res://scripts/generate_cues.gd -- --thunderhead and reimport. Both are listed
  in assets/manifest.json. Dedicated paintings and final audio remain pending.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,299 checks with zero failures,
  including 77 Titan logic and 31 scene checks. Import, source boot, test pack export,
  packed boot and `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck
  is 16,246,036 bytes. The known offline Windows certificate-store warning persists.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are
  absent under .tools/editor_data/export_templates/4.5.1.stable/. See M0 for offline staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M11d | Blight Stalker (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
five times, then choose Begin Hunt or Boss Practice. On the World Map enter Hush Grove, the
optional third path in Sunken Canopy. A win advances to Stormpeak Crags and adds one amber
per broken part to the base reward.

- Germination opens with Vine Snare. Leave the gold ring before the timer fills to stun the
  Stalker for 92 ticks. A dodge at impact avoids damage but only clearing the circle or
  breaking the pods stuns it. A hit slows walking to 55% for 110 ticks. Dashes still work.
- Overgrowth introduces Briar Coil. The purple fog closes to 86% of the arena at 69% health.
  Night Bloom begins at 35% health with a 71% safe radius. Tier two and above replace this
  finale with Twisted Roots. Escape both circles inside a 64% safe radius. Overlap hits once.
- Charged side hits break the spore pods and replace all three snares with a single burst.
  Two charged hits to the crown weaken rushes. One charged rear hit weakens tail sweeps.
  The first Vow changes the opener. Six parries cue a delayed rematch attack and two
  dodge-heavy wins can cue a wider sweep. Three losses suppress these memory changes.

### Acceptance

- data/blight_stalker.json defines the fight. simulation/snare.gd owns trap centers and timers.
  visuals/fungus.gd reads the same centers and caches three removable ornaments.
- Seed 8721 produced identical three-phase quick wins twice at tick 909. The World Map win
  finished at tick 899. Each scripted run used the starter spear and style, finished at 91 HP
  with a Thorn crown and saw an attack release in every phase. Checks also cover defeat,
  practice, slow duration, fog, pod interruption, all Vow tiers, memory, rewards and audio switching.
- Six native Windows GL 960x540 captures reviewed. The revised intro replaced qa/m11d.png.
  Compare m11d-snare.png and m11d-vine.png for the opening warning with target lock.
  Staged tier-two captures m11d-twins.png and m11d-roots.png show the change to gold borders
  drawn over both fills so they remain distinct from purple fog.
- Intel HD Graphics 4400 at 1280x720 with dummy audio. tests/frame_probe.gd with
  -- --apex --blight averaged 59.8 FPS in the menu and 58.4 FPS over 420 phase-three frames.
  Median 16.73 ms, p95 18.71 ms, max 31.7 ms. Extended play, human difficulty, live audio
  balance, animation quality and Linux rendering remain UNVERIFIED.
- Temporary art uses a recolored strip derived from the supplied dinosaur poses. Rebuild via
  Godot --headless --path . --script res://scripts/forge_blight.gd. Rebuild the temporary
  nightbloom.wav loop with --script res://scripts/generate_cues.gd -- --nightbloom and reimport.
  Both are registered in assets/manifest.json. Dedicated boss paintings remain pending.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,191 checks with zero failures,
  including 76 Blight logic and 30 scene checks. Import, source boot, test pack export,
  packed boot and `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck
  is 15,548,432 bytes. The known offline Windows certificate-store warning persists.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are
  absent under .tools/editor_data/export_templates/4.5.1.stable/. See M0 for offline staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M11c | Cinderwing (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
four times and choose Begin Hunt. Choose Boss Practice for a single starting phase. On the
World Map, select Ash Roost in Cinder Steps. The optional third branch preserves Basalt Run
and Split Caldera. A win advances to Sunken Canopy with one bonus amber per broken part.

- First Flight. The dashed lane marks the dive path and the circle marks the landing. Right-click
  as the boss lands to parry and prevent the fire. Moving clear avoids the landing but leaves
  a trail. It ignites after 22 ticks, lasts 123 ticks and deals 13 base damage at most once every
  36 ticks. Dodge across with Space or go around it. Attacks miss during the high part of a dive.
- Charge a flank hit to break the wing and replace future dives with a single spark. Two charged
  front hits break the crest and shorten the charge to a peck. One charged rear hit breaks the
  barb and shortens the sweep. Parts drop an Ember Vane, Cinder Crown and Glass Barb respectively.
- Molten Sky at 68% HP and Firestorm at 34% HP shorten the dive and raise the lava. The safe
  radius falls from 91% to 80% to 69%. The boss perimeter replaces the normal lava damage while
  vents stay active. Two vows replace Firestorm with Caldera, which adds a second fire trail
  across the landing and reduces the safe radius to 61%. Three vows add Inferno. Session memory
  adds a feint after six parries or a wide sweep after two dodge-focused wins. Three deaths
  suppress the extra opener until a win.

### Acceptance

- data/cinderwing.json defines the encounter. simulation/fire_trail.gd owns the predicted paths,
  ignition, damage and expiry. visuals/flight.gd draws the same segments and the animated wing
  pair, crest and tail barb. The pose and targeting brackets use the same lift calculation.
- PASS. Seed 8721 produced two identical quick wins through fixed-tick commands and a separate
  trail victory with the starting spear and style. The runs finished at tick 978 with 100 HP,
  a Cinder Crown and a Glass Barb. All three phases released attacks. Tests cover idle defeat,
  ground strikes missing the airborne boss, parrying, evading, active fire, damage cadence,
  phase changes, parts, lava, higher tiers, memory, practice, music switching and trail rewards.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 1,085 checks and zero failures, including
  90 Cinderwing logic and 30 interface checks. Import, source boot, pack export, packed boot
  and `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck is 14,850,768
  bytes. The known offline Windows certificate-store warning persists.
- Six 960x540 native GL captures reviewed. The first title capture exposed an audio teardown
  warning. Stopping the voices before quitting and recapturing qa/m11c.png passed. The other four
  images show the initial dive (m11c-dive.png), improved wing clearance and warning contrast
  (m11c-flight.png), and the Caldera trail before and after refinement (m11c-caldera.png and
  m11c-embers.png). Caldera was staged. Linux capture remains UNVERIFIED.
- Windows Intel HD Graphics 4400 at 1280x720 with dummy audio. tests/frame_probe.gd with
  -- --apex --wing averaged 59.8 FPS for menu and phase three. Combat sample of 420 frames,
  median 16.73 ms, p95 17.05 ms, max 18.5 ms. Extended play, real audio balance, animation
  quality and human difficulty remain UNVERIFIED.
- Pending visual assets include dedicated Cinderwing paintings. The current art uses the
  supplied raptor with code-drawn wing membranes and ornaments. The temporary ashfall.wav
  loop is registered in assets/manifest.json. Regenerate with Godot --headless --path .
  --script res://scripts/generate_cues.gd -- --ashfall and reimport.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are
  absent under .tools/editor_data/export_templates/4.5.1.stable/. See M0 for offline staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M11b | Mire Leviathan (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
three times and choose Begin Hunt. Boss Practice starts at any phase. On the World Map, select
Pearl Deep in Tanglewater after Ribfall Gorge. This third branch keeps Reed Delta and Drowned
Court available. A win advances to Cinder Steps and pays one extra amber per fossil.

- Shallows. The whirlpool locks onto your position and pulls you toward its center until the
  burst. Use Space to dash out. A charged side hit breaks the gills and replaces future whirlpools
  with a smaller ripple without pull. Break the fangs with two charged frontal hits to turn rushes
  into short snaps. A charged rear hit breaks the fluke and reduces sweep reach.
- Undertow at 69% HP. The lure turns gold and disables your most recently acquired combat relic
  until victory. Its direct damage upgrade and any dependent duo switch off with it. The route
  retains ownership. The result confirms recovery. Hawk Eye stays active on the map. In quick hunts
  and without a combat relic, the encounter lends Raptor Spur, which resets dodge on charged hits.
  The loan ends with the encounter. Later practice phases start with the relic already stolen.
- High Tide at 34% HP. Avoid five geysers, stay inside the shrinking refuge and allow for slower
  movement in the expanding rapids. Water radii grow from 153 to 185 to 213 ground units.
  Two vows change the final phase to Abyssal Tide, with a wider, stronger whirlpool and less
  safe ground. Three vows also add Foam Crown. Session memory adds a false rush after six parries
  or a broader sweep after two dodge-focused wins. Three deaths suppress extra openers.

### Acceptance

- data/leviathan.json defines the encounter, flood, memory, loan, attacks, break rewards and
  tier variant. simulation/relic_theft.gd manages combat-local effects. visuals/abyss.gd draws
  the fins, lure and vortex. The combat and drawing code share the same changing water radius.
- PASS. Two scripted quick hunts on seed 8721 produced identical traces. Both finished at tick
  1005 with 100 HP. A separate scripted Pearl Deep victory with the spear finished at tick 900
  with 91 HP and two fossils. All three phases released attacks in each win. The trail test
  recovered Tempest Spirit, reactivated Ash Lightning and advanced without duplicating any relic.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 965 checks and zero failures, including
  76 Leviathan logic and 26 scene checks. Import, source boot, pack export, packed boot and
  `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck is 14,481,208 bytes.
  The known offline Windows certificate-store warning persists.
- Reviewed six native 960x540 Windows OpenGL captures under qa/. m11b.png shows the title,
  m11b-menu.png the selector, m11b-map.png the branch, m11b-surge.png the whirlpool,
  m11b-theft.png the stolen relic and m11b-victory.png the scripted trail win. The preview size
  was then reduced to give the fluke clearance and a loan hint added. Their final pixel placement
  is UNVERIFIED. The boulder was moved away from spawn before the theft and victory captures.
- Intel HD Graphics 4400, 1280x720 native GL, dummy audio. tests/frame_probe.gd with -- --apex
  --mire averaged 59.8 FPS in the menu and 59.8 FPS across 420 phase-three frames. Median
  16.73 ms, p95 16.96 ms, maximum 17.6 ms. Longer sessions, real player difficulty and audio
  balance remain UNVERIFIED.
- Pending visual assets include dedicated Leviathan paintings. This version uses the supplied
  frilled beast poses with separate fins, gills, fluke and lure. The temporary undertow.wav loop
  is registered in assets/manifest.json. Regenerate with Godot --headless --path . --script
  res://scripts/generate_cues.gd -- --undertow and reimport.
- Windows ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe are missing
  under .tools/editor_data/export_templates/4.5.1.stable/. See M0 for staging. Run
  `pwsh -File scripts/build.ps1` on a connected worker for dist/Sunscar-Windows-x64.zip.

## M11a | Twin-Horn Matriarch (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. From Frillmaw press Left
twice, then choose Begin Hunt. Boss Practice starts any of the three phases with fresh parts.
On the World Map, clear Sunscar Oasis and select Drum Gate at the bottom of Ribfall Gorge.
This optional branch keeps Bone Bridge and Fang Pass available. Win to advance to Tanglewater,
keep the usual draft pick and earn one additional amber per broken part.

- First Call. Move off the marked charge line. When the two circles around the hunter meet,
  right-click to parry Drum Quake. A successful parry opens a counter. The shock hits through
  dodge immunity. A charged flank hit breaks the drum and replaces future quakes with a single
  avoidable falling stone. Two charged front hits break the tusks and turn rushes into shoves.
  One charged rear hit breaks the maul and shortens the sweep.
- Fault Line at 70% HP. The safe rim contracts and marked rocks fall. Move off marked circles.
  Last Stand at 35% HP contracts the rim again. Two or more vows change this phase to Aftershock,
  adding a delayed quake and a six-point cave-in. Wait through the first clack of a feint.
  The existing Sun Eater gains Black Corona under the same tier rule.
- Boss memory lasts for this session. Completed non-practice, non-event fights update a separate
  profile per boss with parries, dodge-focused wins, deaths and the most recent time per phase.
  Six parries against the Matriarch add a delayed first attack. Two dodge-focused victories add
  a wide sweep if the parry threshold is unmet. Three defeats by death suppress extra openers
  until the next win. The Sun Eater uses its own thresholds and moves. Saving belongs to M12.

### Acceptance

- data/matriarch.json defines the branch, art, attacks, phases, substitutions, fossils, memory
  thresholds and vow variant. simulation/apex.gd runs the shock. simulation/boss_memory.gd
  prepares rematches without changing the original encounter. visuals/jade.gd caches the gear.
- PASS. Two seed 8721 fights with fixed hunter inputs produced identical traces and released
  attacks in all three phases. Both ended at tick 933 with 100 HP, Ivory Fork and Maul Knot.
  Tests also cover a loss, all part changes, parry versus dodge, delayed hit timing, memory,
  practice, audio switching, route progression, rewards, all vow tiers and the result screen.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 863 checks and zero failures, including
  73 Matriarch logic and 25 scene checks. Import, source boot, test pack export, packed boot and
  `Play-Sunscar.cmd --smoke` passed. The test pack .tools/pack/Sunscar.pck is 14,113,088 bytes.
  The known offline Windows certificate-store warning persists.
- Reviewed six native Windows OpenGL captures at 960x540. An initial failed intro exposed a
  script type error. Corrected it and discarded that image. qa/m11a.png shows the corrected
  intro. m11a-selector.png, m11a-gate.png, m11a-quake.png and m11a-aftershock.png show
  selection, the new path, normal quake timing and the tier-two parry window. The final lock
  spacing appears in the Aftershock capture. The Linux capture path remains UNVERIFIED.
- Native Intel HD Graphics 4400 at 1280x720, dummy audio, tests/frame_probe.gd with -- --apex
  --gate. Menu 59.8 FPS. Phase three averaged 59.6 FPS over 420 frames with median 16.72 ms,
  p95 16.96 ms and maximum 26.0 ms. Long play, live audio balance, animation quality, human
  difficulty and fun remain UNVERIFIED.
- Pending visual assets include dedicated Matriarch paintings. The current encounter reuses
  the supplied horned beast with code-drawn headgear, drum and maul. The temporary footfall.wav
  layer is in assets/manifest.json. Regenerate only this track with Godot --headless --path .
  --script res://scripts/generate_cues.gd -- --footfall and then reimport.
- Windows release ZIP BLOCKED. Both windows_debug_x86_64.exe and windows_release_x86_64.exe
  are missing under .tools/editor_data/export_templates/4.5.1.stable/. See M0 for staging.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.

## M10 | Buildcraft (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. Select World Map and press B
or click Build. Use 1 to 5 for tabs, arrows to browse, Enter to select and Escape to return.
Select a relic twice to confirm it. Configure masks and vows before spending a turn.

- Relics. Choose one of three seeded cards at the start and after regular victories before
  the final stop. The pool contains 16 tagged relics including four biome spirits and two cursed
  idols. Unclaimed picks wait on the trail. The six draft slots exclude secret and event rewards.
- Ash Lightning. Ember and Tempest make a charged hit arc to nearby prey immediately. Tempest
  alone waits for every third strike. Mudslide Root combines Current and Granite to pin prey in
  dodge pools. Current alone slows them. Hollow Idol increases outgoing and incoming damage.
  Idol of Ash spends eight HP on a charged eruption and can kill the hunter.
- Anvil. Upgrade for two amber per relic. Select two different upgraded relics to fuse them.
  Two fused draft relics share one slot. Both effects remain active. Fused items cannot be traded.
- Masks. A flawless regular win unlocks Bone Mask. Fight at one HP with double damage and two
  shield charges that recover one at a time every six seconds. Two parries or reflections in a
  hunt unlock Hunter's Mask. It doubles parry time and counter damage but removes dodge immunity.
- Vows. Blood Oath disables healing and increases incoming enemy damage and score. Wild Pursuit
  speeds up enemies. Short Day reduces regular hunt time. Each active vow adds one tier in order.
  The Sun Eater gains Sun Lance, then the trail gains lightning or vents, then the boss gains
  Solar Crown. Phase-three variants and broader boss memory belong to M11.
- Fallen Hunter. Start a fresh trail after resolving a hunt with relics. Pick one item from the
  previous trail and defeat the hunter to reclaim it once without skipping a stage. The echo uses
  sampled movement and swing cues with Rival Hunter attacks. It approximates the previous fight.
  Echoes and mask unlocks last only until the game closes. Save persistence belongs to M12.

### Acceptance

- data/builds.json contains rule and card data. simulation/build.gd manages trail choices and
  simulation/powers.gd implements combat triggers. ui/builds.gd and ui/relic_card.gd draw the menu.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 765 checks, zero failures, including
  80 build checks and 19 build scene checks. Import, source and packed boots, pack export and
  `Play-Sunscar.cmd --smoke` passed. The known offline Windows certificate-store warning persists.
  The test pack .tools/pack/Sunscar.pck is 13,744,300 bytes.
- The fixed-tick tests compare each spirit alone against its pair, including damage to another
  target and pursuit halted by roots. They cover relic triggers, fusion, shield timing, parry,
  healing restrictions, tier stacking and a scripted ghost victory. UI checks cover mouse and
  keyboard use through draft, anvil, route restart and duel entry.
- Reviewed six native GL 960x540 screenshots under qa/. m10.png, m10-vows.png and m10-anvil.png
  show the early card layouts. m10-map.png, m10-fight.png and m10-ghost.png show the trail, shield,
  dodge pool and echo. Final wording changes on the cards and mask tab appearance are UNVERIFIED.
- Native Intel HD Graphics 4400, 1280x720, dummy audio, frame_probe.gd with -- --world --sling --builds.
  Six relics on the Sunken Canopy route averaged 56.9 FPS over 420 combat frames, median 16.76 ms,
  p95 26.13 ms, max 33.4 ms. The menu averaged 59.8 FPS. Occasional long frames remain.
  Longer sessions, human difficulty, fun, input latency and audio balance remain UNVERIFIED.
- Pending visual assets include temporary code-drawn glyphs, pool and root markers and a tinted
  Rival Hunter for the echo. Existing atmosphere, cast and sound files are reused.
- Windows ZIP BLOCKED. Godot 4.5.1.stable windows_release_x86_64.exe and windows_debug_x86_64.exe
  are missing. Run `pwsh -File scripts/build.ps1` on a connected worker to produce
  dist/Sunscar-Windows-x64.zip. See M0 for offline provisioning.

## M9 | Room events (historical)

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. Select World Map. Click Events or
press V before entering a regular hunt. Left and Right change rooms. Click an option or focus it
and press Enter. T cycles the relic for upgrades and trades. Confirm commits the choice. Escape
cancels or goes back. The standard hunt remains available. Moving on skips any unvisited rooms.

| Stop | Optional rooms and rules |
| --- | --- |
| Sunscar Oasis | Sacred Bonfire. Stay inside the contracting circle for 18 seconds and protect its center from three attackers. Six seconds of cumulative exposure or intrusion extinguish the fire. |
| Ribfall Gorge | Stampede Canyon. Survive six warned crossings over 15 seconds. Blood Orchard offers amber at an HP cost or healing with Blood Debt. |
| Tanglewater | Shrine Trials. Defeat Redcrest in 15 seconds, reflect two venom shots in 25 seconds or defeat Stonehorn without damage in 30 seconds. Choose one. Success grants Legendary Dawn Fang for 12 extra direct strike damage. |
| Cinder Steps | Ambush. Deal 450 damage within 35 seconds to drive the Sun Eater off and start the eclipse at 1800 of 2250 HP. Bone Carver sells an upgrade, a curse purge, meat or a shortcut that skips three hunts and costs 20 HP plus currency. |
| Sunken Canopy | Campfire. Heal 25 HP, upgrade a held relic once or trade a relic for healing and Blood Debt. |
| Stormpeak Crags | Last Offering. Pay teeth for health, take a curse for points or sacrifice a relic for more points. |

Regular victories grant two amber and one tooth. Blood Debt increases direct strike damage by 15%
and incoming damage by 35%. Dawn Fang upgrades add 8 damage. Storm Tooth upgrades add 20 arc
damage. Hawk Eye upgrades reveal another region. Each committed room consumes a turn and moves the
wandering elite. A surviving failed trial spends the room without awarding its prize. Death or
confirmed retreat ends the trail. Starting a new run resets event effects and resources.

### Acceptance

- data/events.json defines eligibility, costs, effects, event timing, encounters and rewards.
  simulation/events.gd owns the ledger. simulation/challenge.gd resolves combat goals and collision.
  ui/events.gd handles choices. visuals/events.gd draws the fire and crossing herds.
- Scripted combat used fixed-tick player commands. Both runs of each challenge matched. Tests also
  cover rejected purchases, side effects, duplicate prevention, upgrades, failed goals, the final
  boss wound, pausing, confirmation, mouse and keyboard navigation, and new-run reset.
- PASS. `pwsh -File scripts/test.ps1 -Offline` recorded 666 checks, zero failures. These include
  101 event logic checks and 19 event UI checks. Import, source and packed boots, pack export and
  `Play-Sunscar.cmd --smoke` passed. The known Windows certificate-store warning persists.
  The test pack .tools/pack/Sunscar.pck is 13,708,288 bytes.
- Native GL review used six 960x540 captures under qa/. The map, carver, bonfire, lane warning,
  moving herd and Apex ambush were inspected. Final lane edges and arrow batching were exercised in
  the renderer after the capture limit. Their final pixel appearance remains UNVERIFIED.
- Windows native GL on Intel HD 4400 at 1280x720 with dummy audio and -- --canyon in frame_probe.gd.
  Across 420 fight frames the mean improved from 57.2 FPS to 59.8 FPS after batching. Final p95 was
  17.90 ms, max 20.0 ms. Other events and longer play remain UNVERIFIED for performance.
- Existing supplied character variants, generated biome placeholders and temporary audio cues are
  reused. No new external art or audio. Human difficulty, fun and audio balance remain UNVERIFIED.
- Windows ZIP still BLOCKED. Both Windows export templates for Godot 4.5.1 are missing.
  Run `pwsh -File scripts/build.ps1` with network access for dist/Sunscar-Windows-x64.zip.
  The local launcher uses the portable editor. See M0 for offline provisioning.

## M8 | World expansion (historical)

M8 implemented. M9 supersedes this checkpoint.

### Play

Double-click Play-Sunscar.cmd or run `pwsh -File scripts/run.ps1`. Pick Loadout, then World Map.
Arrows or a mouse click select a branch. Enter or Enter Hunt commits. Tab reaches the other buttons.
Esc pauses a hunt. Esc again resumes. Retreat requires confirmation. Select World Map after a win,
or press R on the results screen. On the map, R retries the seed and N starts another seed.
The menu retains the trail during this session. Quitting clears it. Quick hunts still use Begin Hunt.

| Region | Terrain and encounters |
| --- | --- |
| Sunscar Oasis | Noon. Two opening routes. Tar slows and burns nearby enemies when ignited by a staff firestone. |
| Ribfall Gorge | A narrower arena with pouncers and spitters. Charge a boulder or hanging fang to make it fall. Leave its circle before impact. |
| Tanglewater | Rapids slow grounded movement. Dunefins emerge in shallow water. Storm Tooth arcs between wet enemies. |
| Cinder Steps | Sunset. Avoid the lava rim and timed vents. Armored Cinderjaws resist lava. |
| Sunken Canopy | Dusk. Poison spore bursts, trap shrine and water. |
| Stormpeak Crags | Twilight. Explosive elite dens. Lure a lightning strike onto enemies and leave the locked circle. |
| Eclipse | Return to Sunscar for the existing Sun Eater. This is the interim finale pending the M11 bosses. |

Health and cumulative score carry across fights. The red exclamation marks a moving Wayfarer.
Clearing a node reveals the next branches. Entering an optional room costs a turn and moves the elite.
A charged strike or firestone at the cracked wall unlocks the Hidden Vault. Hawk Eye reveals one
extra region. Clearing without losing HP unlocks the Relic Chamber and Storm Tooth. Healing after
a wound does not count. These are single-claim map rooms with illustrated pickup screens. Entering
the next fight skips unclaimed rooms. These two effects support M8. General buildcraft remains M10.

### Acceptance

- data/world.json owns the seven stops, spawns, colors, relics, traps and hazard rules. simulation/route.gd
  advances the seeded trail. simulation/terrain.gd resolves the footprints displayed by visuals/regions.gd.
- Seed 8721. Two identical scripted spear and Sunfang runs cleared six regions plus the three-phase Apex.
  They ended with 12,447 points. Each fight used player commands, carried HP and normal execution healing.
- PASS. The offline suite (`pwsh -File scripts/test.ps1 -Offline`) recorded 546 checks with zero
  failures. Includes 59 world, 24 trail scene, two traversal and seven additional art checks.
  One shutdown ObjectDB warning stopped the first invocation after scene assertions. Added the same
  190 ms audio teardown wait as the Apex test. Reran that scene and the remaining suite commands
  successfully. Import, source boot, pack export, packed boot and Play-Sunscar.cmd --smoke passed.
  The known Windows certificate-store diagnostic persists. Test pack .tools/pack/Sunscar.pck is
  13,679,996 bytes.
- Native GL on Intel HD 4400 at 1280x720, dummy audio. tests/frame_probe.gd with -- --world --sling
  averaged 7.1 FPS before caching stationary scenery, then 57.6 FPS, then 59.6 FPS with batched motes
  and cached props. Final sample 420 combat frames, median 16.72 ms, p95 16.92 ms, max 32.1 ms.
  Long sessions, other machines, balance, combat feel and audio quality remain UNVERIFIED.
- Six native 960x540 captures reviewed. qa/m8.png shows a staged mid-run map. The remaining five show
  one fight per new biome. Visual changes after capture include label spacing, palette adjustments,
  submerged fin ripples and scenery caching. Final pixel appearance after these changes is UNVERIFIED.
- Windows ZIP BLOCKED. Godot 4.5.1 Windows debug and release templates are still missing.
  Run `pwsh -File scripts/build.ps1` on a connected worker for dist/Sunscar-Windows-x64.zip.
  The local launcher works with the bundled editor. See M0 for offline provisioning.

### Pending Visual Assets

The new ribfall.png, tangle.png, cinder.png, canopy.png and stormpeak.png are generated environment
placeholders derived from the supplied Sunscar texture with terrain-specific features drawn in game.
Run Godot --headless --path . --script res://scripts/forge_regions.gd then import. All five PNGs
are tracked in assets/manifest.json. No new external artwork, enemy sheets or sound cues.
Final painted backdrops and dedicated pickup-room art are pending.

## M7 | Predator ecology (historical)

M7 implemented. M8 supersedes this checkpoint.

### Play

Double-click Play-Sunscar.cmd or use `pwsh -File scripts/run.ps1`. From Frillmaw, press Right four,
five or six times and choose Begin Hunt. Q toggles lock. Tab locks the next exposed living enemy.
The lock follows a thrown spear into a victim and cannot transfer during a pin, carry, counter or execution.
Escape returns to the menu during group hunts. Retry clears combat state.

| Hunt | What to watch for |
| --- | --- |
| Bone Stampede | Sidestep Cinderjaw to bait one hit per charge on a grazer or another species. A hit wakes the grazer. Leave the Dunefin's locked circle during its 62-tick dive and punish its recovery. |
| Redcrest Pack | Flankers space out their pounces. Kill the Alpha to scatter survivors for 100 movement ticks. Wounds and twin-blade bleeds leave trails that draw nearby scavengers into a frenzy. Reflect Frillmaw's spit. |
| Blood Trial | Standalone late encounter until the map exists. Fast, armored and explosive flags apply independently. Survive the 60-tick blast countdown before claiming victory. Late elites and the final Sun Eater phase guard a fourth identical strike for up to 80 ticks. Switching moves breaks the guard. Practice is exempt. |

Blood Trial uses a seeded 35% invasion roll at encounter creation. The first trial in a session rolls
an invasion after 300 simulation ticks if enemies remain. Subsequent trials advance the seed. Wait out
the violet parry, watch the dodge and interrupt or avoid the Rival Hunter's three-strike combo.
This tests late-game behavior inside a selectable encounter. Campaign progression remains pending.

### Implementation and acceptance

- data/ecology.json defines the rooms, new species, flags, scent, adaptation and invasion settings.
  simulation/ecology.gd coordinates the actors. simulation/predator.gd resolves their attacks.
  Bleed, armor break, burn cooldown, poise and wall slams track individual victims.
- visuals/pack.gd uses the existing cast and rival sheets, procedural fins and palette variants, plus
  existing temporary sound cues. No additional source art, audio or biome. The camera stays wide for warnings.
- PASS. `pwsh -File scripts/test.ps1 -Offline` ran 454 checks with zero failures. Includes 53 ecology,
  27 group scene and two new art checks. Two identical staff runs won at tick 450 with 31 HP and 2171 points.
  Source boot, pack export, packed boot and `Play-Sunscar.cmd --smoke` passed. The host root-store warning persists.
- Visual review used six 960x540 native GL captures under qa/. m7.png and m7-hunt.png show the selector
  and pack. Earlier eruption and trial captures informed label and overlap adjustments. Final crowded
  overlaps, all transitions, audio, player feel and balance remain UNVERIFIED.
- Windows Intel HD 4400 probe at 1280x720 with dummy audio and -- --pack --sling measured 59.8 FPS
  over 420 combat frames, p95 17.07 ms. Other configurations and sustained performance remain UNVERIFIED.
- Test pack .tools/pack/Sunscar.pck is 8,229,036 bytes. Windows ZIP BLOCKED. Both 4.5.1 Windows
  export templates are missing. On a connected worker run `pwsh -File scripts/build.ps1` for
  dist/Sunscar-Windows-x64.zip. See M0 for offline provisioning.

## M6 | Weapons and hunting styles (historical)

M6 implemented. M7 supersedes this checkpoint.

### Play

Double-click Play-Sunscar.cmd. Choose Loadout, select a weapon and a hunting style, then Equip.
Use the mouse or arrows and Enter. Back or Esc cancels staged changes. Begin hunt and Boss practice
use that equipment. Retry keeps the pair and clears temporary effects. Training keeps its original spear rules.
Q locks onto a target. With the staff, free aim selects a ground point and Q aims at the current target
position on release. A moving enemy can leave the blast before it lands.

| Weapon | First hit / charge in ticks | Special mechanic |
| --- | --- | --- |
| Spear | 3 / 28 | T throws to pin. Dash over the weapon to retrieve it. |
| Obsidian Club | 9 / 38 | Charged area slam, high poise damage and permanent guard break for this encounter. |
| Flint Twin-Blades | 2 / 19 | Up to five bleed stacks. Dodging resets the spin cooldown. |
| Bone Sling-Staff | 6 / 32 | Those ticks mark launch. Impact follows 18 ticks later. Firestones ignite tar and hurt beasts in the blast. |

Sunfang sends a returning blade on charged attacks. Riptide leaves a delayed thrust at the dodge origin.
I chose a melee parry to unlock Stonehide and a hunt win for Emberbrand. Parrying with Stonehide halves
damage for 240 ticks. Emberbrand spins leave a burning trail and can light tar.
Only earned style flags persist in user://sunscar_styles.cfg. Practice and training grant no unlocks.
The selected pair lasts for the current session. Full progression and save recovery remain M12 work.

### Acceptance

| Check | Evidence |
| --- | --- |
| Mechanics | PASS. Distinct attack timing and audio, armor shatter, bleed cap and expiry, spin reset, delayed ground targeting, tar, four style effects and local unlock reload. Existing spear pin and retrieval tests passed. |
| UI and motion | PASS. Keyboard, mouse, cancel, retry, practice, tutorial isolation, 16 weapon/style pairs, stance endpoints and release events. All 34 loadout checks repeated on Windows native GL at 1280x720. |
| Offline suite | PASS. 372 checks, zero failures using pwsh -File scripts/test.ps1 -Offline. Previous 283 plus 55 kit and 34 loadout checks. Import, scene and pack boot and Play-Sunscar.cmd --smoke passed. The isolated Windows root-store diagnostic persists. |
| Rendering | Native 960x540 captures reviewed for the selector, club grip, twin stance and staff projectile. Corrected the club preview angle to clear the enemy. The supplied poses are reused with weapon-specific grips, lean, arcs and new art. Every motion transition, player feel, audio quality and balance remain UNVERIFIED. |
| Performance | Scripted 720p Sun Eater practice probe, Bone Sling-Staff and Sunfang, Intel HD 4400, dummy audio. Combat averaged 59.7 FPS over 420 frames, p95 17.38 ms. Append -- --apex --sling to the frame probe. Other kits and extended play UNVERIFIED for performance. |

Weapon and style data live in data/loadout.json. Spear timings remain in data/hunt.json.
Regenerate the new PNGs with Godot --headless --path . --script res://scripts/forge_gear.gd.
Regenerate temporary sounds with scripts/generate_cues.gd and reimport. The four new placeholder cues
are thrust.wav, crush.wav, slice.wav and lob.wav. The test pack .tools/pack/Sunscar.pck is 8,207,444 bytes.
Windows ZIP remains BLOCKED by missing export templates. See M0 for setup and pwsh -File scripts/build.ps1.
No M7 ecology or additional biome was added.

## M5 | The Sun Eater (historical)

M5 implemented. M6 supersedes this checkpoint. Sunscar review remains pending before work on other biomes.

### Play

Double-click Play-Sunscar.cmd. From the initial menu press Left once to select The Sun Eater.
Begin hunt plays the intro. Enter or left click skips it. Combat starts on movement or an action.
Boss practice opens a phase picker. R repeats the starting practice phase. Esc returns to the menu.
Practice uses real damage and a 120-second clock, with fresh parts and no persistent rewards.

The health bar marks the 68% and 34% transitions. The brackets under it indicate the part facing you.
Hold left click for at least 28 ticks, then release in range. Two charged front hits break the crown,
replacing the rush with a short bite. One rear hit breaks the sickle tail and shortens the sweep.
One side hit breaks the mantle and reduces Sunburst from three strikes to one. Each break awards
one encounter-local fossil. Dodge out of the marked spots. The final Black Sun has six independent
danger areas. Stay inside the shrinking ring during Afterglow and Eclipse. The perimeter burns after
44 ticks outside. A poise break opens a limited E finisher for up to 148 damage. Throws cannot pin an Apex.

### Acceptance

| Check | Evidence |
| --- | --- |
| Full win | PASS. Two identical runs from full health through all phases with seed 8721. The hunter won at tick 873 with 100 HP, a Sun horn and a Sickle spine. All three phases released attacks. This script uses fixed-tick inputs and exact timing. Human difficulty remains UNVERIFIED. |
| Parts and attacks | PASS. Charged hits in each zone, protection from ordinary strikes, replacement attack selection and windup, one drop per part, reset, stagger, limited finisher, phase protection, burn grace, locked flares, defeat and all practice starts. |
| Full offline suite | PASS. 283 checks with no failures. Combat 45, scene 22, presentation 15, motion 35, training 11, advanced combat 52, advanced scene 26, Apex logic 43 and Apex scene 34. Import, source launch, pack export, packed launch and Play-Sunscar.cmd --smoke passed. The known offline root-store diagnostic persists. |
| Graphical checks | PASS. The 34 Apex scene checks also ran on Windows native OpenGL. Reviewed the selector, intro and Eclipse at 960x540. The first rim fill failed triangulation. Splitting the band fixed it, verified in qa/m5-final.png. Live player input feel, audio quality and all animation transitions remain UNVERIFIED. |
| Performance | At 1280x720 on Intel HD 4400 the scripted phase-three rendering test with dummy audio averaged 59.8 FPS over 420 frames, p95 17.17 ms. Caching the gear, sun and warning textures cut the average draw count from 393 to 202. Repeat with Godot --path . --resolution 1280x720 --audio-driver Dummy --script res://tests/frame_probe.gd -- --apex. |

The encounter data is in data/sun_eater.json. The original raptor poses carry a separate solar disc,
crown, mantle and bladed tail rendered by visuals/eclipse.gd. Dedicated boss paintings are pending.
The new placeholder sounds eclipse.wav, roar.wav and shatter.wav are generated by scripts/generate_cues.gd.
The music loop and audio routing are tested. Per-boss memory rules are data only. Persistent adaptation
and Vow variants belong to M11, with saved progression in M12. No new biome or M6 systems were added.
The internal test pack is .tools/pack/Sunscar.pck (7,995,852 bytes). Windows ZIP remains BLOCKED
on missing export templates. Use pwsh -File scripts/build.ps1 on a connected worker as described in M0.

## M4 | Advanced combat in Sunscar Oasis (historical)

M4 implemented. M5 supersedes this checkpoint. User review of Sunscar is still required before any new biome.

### Play

Double-click Play-Sunscar.cmd. On the main menu use Left and Right or the arrow buttons under the
creatures, then choose Begin hunt. Retry preserves the opponent. Training still uses Frillmaw and M3 rules.
All four are individual encounters. The selector shows the opponent's counterplay.
Redcrest pounces at a fixed spot, Stonehorn guards a frontal arc and Cinderjaw charges a fixed lane.
The existing Frillmaw still bites and spits. The normal attack chain and Q aim toggle are unchanged.

- Drain poise through hits or parries. Move within reach and press E while staggered to execute.
  The attack protects the hunter and heals up to 14 HP at contact. Miss the window and poise resets.
- Charge a thrust to pierce frontal armor or strike from outside the shield arc. Use knockback to
  slam the opponent into the perimeter or a tar pit. Tar also slows hunter movement.
- Parry, evade or land counters to build Fury. F spends the full bar on 5.5 seconds of boosted damage.
- T winds up a heavy throw. Within 285 ground units of a wall the hit can pin the target.
  Left click alternates shove and kick while disarmed. Dash with Space over a loose spear to pick it up,
  or into the pinned beast for extra damage before it breaks free. Free aim and lock both work.

### Acceptance and limits

| Check | Evidence |
| --- | --- |
| Mechanics | PASS. Poise recovery, execution timing and protection, healing, Fury gain and expiry, frontal mitigation, armor piercing, environmental hits, throwing, unarmed attacks, pins, misses and retrieval. |
| Opponents | PASS. Each new attack hit a stationary hunter and missed a sidestep. All three scripted wins reproduced with matching traces. Frillmaw reflection and counter tests still pass. |
| Presentation | PASS for menu and input routing, warning states, persistent and bounded footprints, broken barricades, scar retention and reset. Reviewed six 960x540 native OpenGL frames in qa/ for selection, charge, pin, controls, armor and stagger. Full live animation, audio, feel and balance remain UNVERIFIED. |
| Regression | PASS. 205 checks, zero failures using pwsh -File scripts/test.ps1 -Offline. Combat 45, scene 22, presentation 15, motion 35, training 11, advanced logic 52, advanced scene 25. Source and packed startup and Play-Sunscar.cmd --smoke passed. The host root-store warning persists. |
| Rendering | Intel HD 4400 at 1280x720 using tests/frame_probe.gd with dummy audio. Final menu 59.8 FPS, scripted Frillmaw fight 59.5 FPS over 420 frames, p95 17.27 ms, max 42 ms. Cached pit and spike geometry reduced the earlier 406 draw calls to 191. Long sessions, other opponents' frame rates and other hardware UNVERIFIED. |

Rebuild the derived rival atlas using Godot --headless --path . --script res://scripts/prepare_oasis.gd -- --rivals
then reimport. It uses rows 0, 2 and 3 of the supplied beasts sheet. The five-row cast and originals are intact.
The new creatures reuse four painted poses each with mirroring and procedural motion. Bone spikes, tar,
footprints, fragments, scorch marks and warnings use procedural drawing. Existing temporary sounds remain.
At M4 there was no boss or new biome. The internal .tools/pack/Sunscar.pck is 7,873,112 bytes.
Standalone Windows ZIP remains BLOCKED on missing export templates. See M0 for build prerequisites.

## M3 playtest fixes (historical)

Double-click Play-Sunscar.cmd. During a hunt or lesson, Q toggles aim between the mouse and Frillmaw.
Teal brackets and a LOCKED label confirm tracking. Movement stays independent. A fresh hunt starts unlocked.
The flint spear uses pose-specific grips and finger overlays. Rebuild the weapon texture with Godot
`--headless --path . --script res://scripts/forge_spear.gd` and reimport. The supplied PNGs are unchanged.

On Windows the Intel HD Graphics 4400 now uses native OpenGL with the ANGLE fallback available.
The device list retains the other Godot 4.5.1 defaults. Refresh it when upgrading engines.
Dust and water use batched textures, health redraws only on changes, and rendering is capped at 60 FPS.
At 1280×720 on the HD 4400, menu and scripted combat improved from 5.4 and 3.1 FPS respectively
to 59.8 FPS each. Combat p95 frame time fell from 441.04 to 17.27 ms over 420 frames.
Reproduce with Godot `--path . --resolution 1280x720 --audio-driver Dummy --script res://tests/frame_probe.gd`.
This measures rendering with scripted inputs. Long sessions, live audio performance and other GPUs remain UNVERIFIED.

Offline suite passed 127 checks plus scene and pack boots. Motion, scene and layout checks passed again
after the last support-hand adjustment. Reviewed real Windows GL captures in qa/m3.png and qa/m3-lock.png
for the menu grip and locked idle stance. Full animation review remains UNVERIFIED.
M4 supersedes this checkpoint.

## M3 | Animation, combat feedback and training (historical)

Implementation and automated checks complete. Motion quality and visible foot placement remain UNVERIFIED.
M2 visual approval is still pending before any new biome.

### Play and review

Double-click Play-Sunscar.cmd in the project folder. Choose Training or go directly to Begin hunt.
Training covers movement, a three-hit finish, charged thrust, dodge, parry, counter, reflection and a firestone throw.
It uses the hunt's real timing, with no timeout or lethal damage. R repeats a lesson and Esc returns to the menu.
An expired counter goes back to the parry. The firestone is confined to practice and is not a general arena hazard.
The final button starts a fresh normal hunt. Movement, aiming, dodging and attacking retain the M1 bindings.

### Acceptance

| Item | Status |
| --- | --- |
| First-tick response | PASS in fixed-step tests. Movement, spear, spin and dodge update on the first eligible tick. Device-to-display latency is UNVERIFIED. |
| Buffer and cancels | PASS. One pending action lasts six simulation ticks. Hitstop preserves presses. A defense cancels a spear windup or recovery after contact. A dodge interrupts spin from tick 10 and spin can follow the protected portion of dodge. |
| Attack events | PASS. All three spear strikes, heavy, counter, spin, bite and spit have tested contact or release ticks. Damage is resolved by the simulation. |
| Motion | PASS for eight heading sectors, planted anchors between step changes, hitstop and defeat settling. No claim of visually perfect foot contact. |
| Effects | PASS for emission, persistence and bounded reuse. Pooled weapon trails, sparks, dust, shock rings, ground cracks and debris use no additional art files. |
| Training | PASS. Scripted completion of all eight lessons, a missed parry, retries, exit, counter continuity, firestone impact and clean handoff to a normal hunt. |
| Regression | PASS. 119 checks with zero failures in the full offline suite. 45 combat, 16 scene, 12 presentation, 35 motion and 11 training. |

Project import, source and packed startup, and Play-Sunscar.cmd --smoke passed. The internal PCK is 6,825,212 bytes.
No script errors or missing references were detected. The previously recorded host root-store diagnostic persists.
The M0 virtual-display and export template blockers remain. No screenshot or standalone Windows ZIP was produced.
Rendered transitions, visible foot sliding, facing readability, effects visibility, fun and audio are UNVERIFIED.
For review, try circling Frillmaw while aiming, chaining the third strike, and spinning just before a bite.
No further enemies, bosses, biomes or M4 mechanics have been added.

## M2 | Sunscar Oasis visual slice (historical)

Implementation and headless checks passed. Visual acceptance is PENDING USER REVIEW.
This checkpoint established the first arena. See M3 for the latest play and review instructions.

### Preview and review

Double-click Play-Sunscar.cmd in this working copy and select **Begin hunt**. Controls opens the bindings.
Use the mouse or arrow keys and Enter to activate menu choices. Esc returns from Controls or exits from the hunt.
The encounter begins on the first movement or combat input. The result offers Hunt again and Main menu.
For visual review, check legibility on the sand, stance and spear alignment, bite and spit warnings, depth at crossings,
and the UI near the arena edges at 1280x720 and 1920x1080. Report any clipping, unreadable moves or camera discomfort.

### Changes

- Retained the supplied painting and all original PNGs. The derived atlas contains 16 hunter poses and 4 Frillmaw poses.
- Added layered cast and contact shadows, water glints and ripple arcs, floating dust, sunlight and fading foreground palms.
- Added smooth camera anticipation, impact zoom, shake scaling, arena coverage constraints and inverse aim mapping.
- Added the illustrated main menu, controls page, portrait health bars, action badges, timer and results navigation.
- Shared the Theme across Control nodes. New visual settings are in data/oasis.json. No combat balance changes.
- All 10 assets are registered in assets/manifest.json. The raw sheets are retained as source material.
- Rebuild derived images with the console editor using `--headless --path . --script res://scripts/prepare_oasis.gd`, then import.

### Checks and limitations

`pwsh -File scripts/test.ps1 -Offline` passed with 45 combat, 16 scene and 12 presentation checks (73 total, zero failures).
The suite covered 1,024 combinations of boundary positions with shake, world-to-pointer round trips, depth reversal,
atlas gutters, asset registration, virtual label bounds, mouse and keyboard navigation, restart and return to menu.
Import, source startup, packaging and packed startup passed. Play-Sunscar.cmd --smoke reached SUNSCAR_BOOT_OK.
The 6,802,160-byte PCK is internal test data. A separate native Windows release is still BLOCKED on the M0 templates.
The restricted host's certificate-store diagnostic persists. No other engine errors or warnings in the final suite.
The M0 virtual-display block remains. No screenshots taken. Actual appearance, resolution-specific clipping,
animation quality, audio perception, frame rate and combat feel remain UNVERIFIED. No user approval inferred.

## M1 | Core combat prototype (historical)

M1 logic acceptance passed. See the M2 entry above for the new launch flow.

### Local preview

Double-click Play-Sunscar.cmd in this working copy after import, or use `pwsh -File scripts/run.ps1`.
The launcher depends on this project's existing .tools/ engine and imported assets. No installation is needed in this copy.
The timer waits for the first movement or action. Defeat Frillmaw within 75 seconds in Sunscar Oasis.
WASD moves, mouse aims, left click chains three spear attacks and holding for 28 ticks charges a stronger thrust on release.
Space dodges toward movement or aim. Right click spins, parries a bite or returns a spit projectile.
A clack warns of a locked bite circle, a hiss signals a shot along the marked line and a rising tone precedes impact or launch.
Left click on the COUNTER prompt while in reach. R repeats the seed after a result. Esc exits.
Change startup bindings in data/hunt.json. There is no settings screen yet.

### Acceptance and verification

| Check | Evidence |
| --- | --- |
| Fixed-tick combat | PASS. 45 logic checks and 11 scene checks, zero failures with `pwsh -File scripts/test.ps1 -Offline`. |
| Dodge and spin | PASS. Dodge protects ages 0–11, perfect at 0–5. Spin protects ages 0–8. Tests cover expiry and cooldown. |
| Reflection and counter | PASS. A returned projectile damages its source. The 52-tick counter window includes a tested final tick and rejects late attacks. |
| Spear | PASS. Three wind-ups, three recovery gates, sweep knockback, combo reset, facing and release on ticks 27 and 28. |
| Enemy and outcome | PASS. Locked warning boundary, movement, collision, scripted victory, defeat, timeout and replay checks. |
| Determinism | PASS. Identical per-frame traces with seed 8721 and identical commands. Seed 314 changed enemy timing. |
| Input integration | PASS. Injected Godot keyboard and mouse events, checked the HUD, projectile creation, result and reset. |
| Import, packaging and startup | PASS. Source and packed scene reached SUNSCAR_BOOT_OK. The M1 data pack is 5,267,212 bytes. Local launcher passed --smoke. |

The M0 Windows certificate-store diagnostic persists. No missing assets, script exceptions or leaked resources in the final suite.
Graphical launch, animation quality, audio perception, fun, balance, input feel and FPS remain UNVERIFIED.
The M0 capture blocker still applies. No screenshots taken. Native Windows release ZIP remains BLOCKED on templates.
The WAVs are procedural placeholders. Regenerate with the portable Godot console using
`--headless --path . --script res://scripts/generate_cues.gd`, then reimport.
The basic projection, frame selection, spear, hit feedback and HUD are prototype presentation.
M2 handles visual refinement. Full animation and buffering belong to M3. No later systems are claimed.

## M0 | Environment and build pipeline (historical)

The M0 implementation and local headless checks are complete. Release packaging and graphical validation are blocked.
The original M0 startup check has been superseded by the M1 encounter.

| Acceptance check | Result | Evidence or blocker |
| --- | --- | --- |
| Inspect project and resolve dependencies | VERIFIED | Preserved main.tscn and oasis.tscn. Supplied their four missing scripts as minimal launch scaffolding. |
| Save brief and working instructions | VERIFIED | DESIGN.md matches the attachment text and 21,629-byte length. AGENTS.md documents the workflow. |
| Pin portable editor | VERIFIED on Windows x64 | Existing 4.5.1.stable.official.f62fdbde1. Offline extraction exercised with the local archive and a local test checksum. |
| Fresh project import | VERIFIED | A clean copy imported all three PNGs and loaded both scenes without missing resources or script errors. |
| Headless startup | VERIFIED | Fixed 60 Hz startup completed, printed SUNSCAR_BOOT_OK and exited successfully. No FPS claim. |
| Export and load project data | VERIFIED | Windows Desktop preset produced a 5,229,340-byte Sunscar.pck. A separate Godot process loaded it with --main-pack and passed startup. |
| Configure native x64 export | VERIFIED | Godot recognized export_presets.cfg, Windows Desktop, external PCK and a release export attempt. |
| Native release and ZIP | BLOCKED | Godot exited 1. Both matching Windows templates are missing. No Windows game executable or ZIP was produced. |
| Online setup and Linux path | BLOCKED / UNVERIFIED | HTTPS connections to github.com and downloads.godotengine.org failed on this Windows host. No Linux runtime was available. |
| Virtual-display screenshot | BLOCKED | The single capture attempt stopped at the Linux/Xvfb prerequisite. No screenshot. Visuals UNVERIFIED. |
| CI fallback | UNVERIFIED | Workflow added. No Git remote configured and no hosted job run. Windows runtime and ZIP verification are pending. |

### Reproduce the checks

Run from the repository root in PowerShell 7. The existing Windows editor is usable offline.

- `pwsh -File scripts/setup.ps1 -EditorOnly -Offline` checks the local tool version.
- `pwsh -File scripts/test.ps1 -Offline` checks version, import, scene startup, pack export and packed startup.
- `pwsh -File scripts/run.ps1 -Smoke` runs only the headless launch check after import.
- `pwsh -File scripts/run.ps1` opens the current scene on a graphical machine. Esc closes it.
- `pwsh -File scripts/build.ps1` sets up the editor and templates, runs tests, exports, checks the files and packages them.
- `pwsh -File scripts/capture.ps1` requires Linux, Xvfb with xvfb-run, xauth and Mesa software GL.

The first import could not write the system editor cache. The portable marker now redirects editor data to .tools/editor_data/.
An early smoke test crashed when Godot could not create user://logs. Child processes now use an isolated writable profile.
Godot still reports "Failed to read the root certificate store." on this restricted Windows host.
The test runner surfaces this exact host diagnostic as a warning. All other Godot errors and warnings fail checks.
No certificate validation is disabled. The game uses no network services. Logs are in .tools/logs/.

### Unblock Windows export

A connected build worker needs PowerShell 7 and HTTPS access to the official Godot release and its GitHub asset redirects.
Run `pwsh -File scripts/build.ps1` on Windows x64 or dispatch **Build Windows** on GitHub Actions.
The workflow uses windows-latest, requires no project secrets and uploads the Sunscar-Windows-x64 artifact.
The intended ZIP is dist/Sunscar-Windows-x64.zip containing Sunscar.exe and Sunscar.pck together.
Windows builds check the exported executable headlessly and verify both files after extracting the ZIP.
A Linux cross-build cannot certify Windows launch. A graphical Windows playtest remains separate.

For an offline worker, stage these files from [Godot 4.5.1 stable](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable) under .tools/ before running `pwsh -File scripts/build.ps1 -Offline`.

- SHA512-SUMS.txt and Godot_v4.5.1-stable_export_templates.tpz
- Only if the editor is absent, Godot_v4.5.1-stable_win64.exe.zip or Godot_v4.5.1-stable_linux.x86_64.zip

Setup verifies release archives against the checksum list before extracting selected files.
Alternatively, pre-stage windows_release_x86_64.exe and windows_debug_x86_64.exe from that archive's templates/ directory
in .tools/editor_data/export_templates/4.5.1.stable/. This is sufficient with the existing editor.
The local .tools/pack/Sunscar.pck is a test artifact and cannot be launched alone.

## Pending visual assets

The supplied arena, hunter and beast sheets are in assets/ as sunscar.png, hunter.png and beasts.png.
The derived cast uses the original unarmed poses, mirrored where necessary. The spear and hand alignment are
code-drawn approximations. M3 adds directional poses, weapon trails, support-point correction and moving scarf and tail tips.
The hunter uses front and rear poses plus mirroring. Frillmaw uses one side-view row with mirroring, tilt and tint.
Eight aim headings do not imply eight unique painted views. Dedicated spear grips and additional creature views are pending.
The temporary projectile, impact flash and parry arcs are drawn in code. The menu uses the same supplied cast.
Typography uses Godot's built-in fallback font with custom weights and spacing. No external fonts were added.
Audio placeholders are assets/audio/clack.wav, hiss.wav and rise.wav. All three are flagged in the manifest.
No placeholder character or creature art was substituted. The painted arena and derived layers still need visual review.

## Remaining checkpoints

All unchecked work is **UNVERIFIED**. Combat feel requires the user's playtest. Full requirements live in DESIGN.md.

- [x] M1 Core combat. Pass deterministic timing, dodge, parry, reflection and counter tests.
- [x] M2 Sunscar implementation, placeholder inventory and headless checks.
- [ ] M2 user visual approval before work on other biomes.
- [x] M3 Motion, pooled effects, timing, cancels and interactive training.
- [ ] Visual playtest of planted feet and pose transitions. Hardware latency UNVERIFIED.
- [x] M4 Advanced combat. Mechanics, counterplay and three scripted victories passed.
- [x] M5 Sun Eater. Scripted win, part-dependent attacks and three practice starts verified.
- [x] M6 Weapons and styles. Timing, unique mechanics, unlocks and selection verified.
- [x] M7 Predator ecology. Test each behavior deterministically.
- [x] M8 World. Verify seeded traversal and every environmental combo.
- [x] M9 Events. Complete each event with scripted input.
- [x] M10 Buildcraft. Verified immediate lightning and movement-blocking roots against single spirits.
- [x] M11a Twin-Horn Matriarch. Repeated scripted victory, branch, memory and vow checks passed.
- [x] M11b Mire Leviathan. Quick and trail wins, relic recovery, rising water, memory and vows verified.
- [x] M11c Cinderwing. Quick and trail wins, dive parry, fire trails, lava, memory and vows verified.
- [x] M11d Blight Stalker. Quick and trail wins, snare, fog, memory, practice and Vow checks passed.
- [x] M11e Skybreaker Titan. Quick and trail wins, grounding, relay, Vows, practice and memory verified.
- [x] M11f Dusk Talon. Quick and trail wins, returning blades, fork, practice and memory verified.
- [x] M11g Bone Bellower. Quick and trail wins, shockwaves, echo, practice and four-route map verified.
- [x] M11h Brineback. Quick and trail wins, shore crossings, reversal, practice and four-route map verified.
- [x] M11i Kilnfang in Cinder Steps.
- [x] M11j Void Regent. Hidden route, scripted victory, practice, memory and Vows verified.
- [x] M11 Boss roster. Scripted victories completed in sequence.
- [x] M12 Meta progression. Persistent camp, replay modes, checkpoint and save recovery verified.
- [x] M13 Accessibility and presentation. Verify settings and both target resolutions.
- [x] M14 Portable preview verified. Standard export blocked as documented above.
