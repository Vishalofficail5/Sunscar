# Sunscar Windows x64 release

Built with official Godot 4.5.1 stable Windows x64 export templates via
`scripts/build.ps1`. Output: `dist/Sunscar-Windows-x64.zip` (53.6 MiB,
SHA-256 `6083C785135C88B8156DE69531EABE6650D2BB54F8255C472DE2709FFABF870B`).

## Scope

Linear 11-boss run with 10 environment-themed 2D paths and 10 path enemy
variants. Boss selection, World Map and camp remain hidden during the live
linear run; Loadout remains accessible on the menu with 5 weapons including
**Ashen Greatsword**. User-supplied art replaces ruins blocks, cracked wall,
spiked rocks and the camp backdrop. Linear route and shrine checkpoints persist
across sessions in `user://sunscar_route.json`.

Remaining placeholders (procedural audio, 5 biome backgrounds, 7 derived boss
sheets, waterfall/shrine/gate drawings) are tracked in `SPEC.md` and
`assets/manifest.json`. Keep `Sunscar.exe` beside `Sunscar.pck`.

## Verification

Benchmark in Godot GL Compatibility on Intel HD Graphics 4400 at 1280×720
(`tests/profile_720.gd`, 60 warm-up + 240 sampled frames, scripted inputs):

| Scene | Average FPS | 95th percentile frame time | Godot static memory at end |
| --- | ---: | ---: | ---: |
| The Sun Eater | 59.8 | 17.84 ms | 64.0 MiB |
| Sunscar Pass (cached) | 57.2 | 21.66 ms | 67.3 MiB |
| Twin-Horn Matriarch | 59.8 | 17.02 ms | 68.2 MiB |

`Sunscar Pass` improved from 30.8 FPS (p95 41.01 ms) after caching path layers
and edge props in `visuals/pass.gd`. All 50 offline test steps,
`export-release`, `windows-boot` (`SUNSCAR_BOOT_OK`) and unpacked ZIP hash
checks passed. Other PCs, long sessions, audio quality, visual inspection of
the new art, manual difficulty and physical 1080p fullscreen remain UNVERIFIED.
