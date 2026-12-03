# Frickbear's 3 — native iOS port (2.2.2 + Hotfix 2.2.3 source)

A **native-first** iOS port. There is no WebKit view and no bundled web build:
scenes, input, game loop and rendering are Swift/UIKit, and art/audio come from
a curated slice of a GameMaker (UndertaleModTool) export.

> Personal, non-commercial use. See `CREDITS.md`.
>
> Continuing this port? Read `AGENTS.md` first — it contains the handoff
> instructions, build workflow, source paths and known gotchas.
>
> Roadmap: `PORT_PLAN.md` · build history: `BUILD_LOG.md`.
> Build once per coherent batch; device-test only at milestone gates.

## Status

| Area | State |
| --- | --- |
| XcodeGen + GitHub Actions IPA build | Ready — produces `Frickbears3Native-IPA` |
| 60 Hz fixed-step loop, scene/action architecture | Ready |
| Save/load model (`SaveData.gml`), settings, input bindings | Ported |
| Minigame registry (`MinigameData.gml`) | Ported — all 16 games + Foxy.EXE |
| Freddy / Golden Fazsweep board logic | Ported from GML semantics |
| Cupcake Clicker, Music Maniac | Done — GML logic ported (Cupcake rules `7b0213e343`; Music Maniac finish rules `9ffc34057a`) |
| Office loop (doors, monitor, power, temperature, clock) | Native slice in `FBOfficeScene` |
| Camera feeds, radar, camera navigation | Ported — 8 feeds from `sCameraViews` |
| Diagnostic log + in-game viewer | Added — ⚙ menu → Error Log; file in Documents |
| Native mod support | Added — ⚙ menu → Mods; `config.sfb3` skins/offices/addons + asset overrides; built in `151587de6b` |
| Animatronic data table (`AnimatronicData.gml`) | Ported — 145 entries |
| Core animatronic AI | Ported — Freddy, Bonnie, Chica, Foxy, Golden Freddy |
| Vent animatronic AI | Ported — Toy Bonnie, Withered Chica, BB, JJ, Mr. Hippo, Lefty, Pigpatch, Nedd Bear |
| Audio lure, heater, mask and tool-jam controls | Native office controls added |
| Window/flashlight wave | Ported — Endoskeleton, Withered Foxy, Jack-O-Bonnie |
| Camera-puzzle AI | Ported — Mangle, Springtrap, Marionette, Music Man, Phantoms |
| Nightly `ai_set` schedule (`oCamera_Step_1`) | Ported — nights 1–6, shared by all AI managers |
| Night 6 / boss route selection (`oCamera_Create_0`) | Ported — drain, brightness, frozen clock; boss minigames in `e40583b53f` |
| Custom / Endless night scaling (`oCamera_Create_0`) | Ported — `FBBossRoute` nightSpeedup/nightLength, Custom/Endless title entry in `f789b6c0c1` |
| Custom-night minigame threats + Nightmare finale/variants | Ported — Coffee 40, Animdude 41, Security 50, DJ Music Man 87, Foxy.EXE 89 (`FBMicMinigameThreatManager`); Nightmare 121, Freddy 122, Bonnie 123, Chica 124, Foxy 125 (`FBNightmareVariantManager`) - simplified |
| Extended camera AI | Ported — Scrap Baby, Sparky, Popgoes, Electrobab, M.X.E.S. in `5f94f21bc0` |
| Doorway/office illusion AI | Ported — Molten Freddy, Twisted Wolf in `6a596604fa` |
| Window threat AI | Ported - Candy, Jack-O-Chica, Mr Hugs in `235a6b9028` |
| Funtime/Ballora AI | Ported - Funtime Freddy, Funtime Foxy, Ballora, Helpy timing in `4e4af8a055` |
| Nightmare AI | Ported - Plushtrap, Nightmare Fredbear, Nightmare BB, Nightmarionne in `edf49912f1` |
| FNAF-2 office AI | Ported - Toy Chica + cupcake, Withered Freddy, Withered Bonnie, Shadow Freddy, RWQFSFASXC in `36f6673a8f` |
| Room flow / night progression | Ported — title, night intro, office night end, clear/game over in `e43b33c97e` |
| 2.2.2 art + audio ingestion | Curated sprites bundled; OGG→CAF still needs ffmpeg |
| Hotfix 2.2.3 source decompile | Added — `frickbears3-4ld-v2.2.3` `Export_Code` (3,391 GML files, decompiled 2026-12-01); hotfix fixes pending port |

Port order is dependency-first: save data → global state → input → data tables →
managers → office → AI → rooms → minigames. Missing frames fall back to
generated placeholders, so the app stays runnable while layers are added.

## Layout

```
App/Engine/     loop, scene protocol, asset loader, renderer, save/state/data
App/Minigames/  Swift ports of individual GameMaker objects
App/Scenes/     menu, office/night loop, future room scenes
App/UI/         on-screen action controls, error-log and mod-manager viewers
Assets/         curated runtime bundle + manifest.json + Assets/Mods slot
Scripts/        UMT/mod ingest, GML report, GitHub push/build helpers
.opencode/      project commands: /continue, /build, /handoff
PORT_PLAN.md    dependency-ordered roadmap and milestone gates
BUILD_LOG.md    append-only build history
```

The design deliberately avoids copying the earlier wrapper repos: those embed
the HTML5 build and synthesise keyboard events. Here, touches become `FBAction`
values and scenes draw into a `CGContext` at a fixed logical resolution.

## Getting the decompiled files to me

1. In UndertaleModTool, export from `data.win`:
   - **Code** → all GML events (`Export_Code/`)
   - **Sprites** → PNG frames (`Sprites/`)
   - **Sounds** → OGG (`SoundEffects/`)
   - **Rooms** → PNG previews (`Export_Rooms/`) if available
2. Point the ingest script at that folder:

   ```powershell
   .\Scripts\ingest-umt.ps1 -ExportRoot "C:\path\to\frickbears3-4ld-v2.2.2"
   .\Scripts\reformat-gml.ps1
   ```

3. Send me the resulting `Assets/GML/*.gml` files (or a zip of the export). I
   port each object/event into `App/Minigames/` and `App/Scenes/`.

`ffmpeg` on PATH converts OGG → CAF (SFX) and OGG → M4A (music) because iOS
cannot decode OGG natively. Without it, existing converted files are reused.

## Mods

The native port understands the useful data format from Simple FB3 Manager
(`config.sfb3`, `skins/`, `offices/`, `addons/`) without executing GameMaker
bytecode. Put extracted mods in `Documents/FB3Mods/` with the Files app, or add
them to `Assets/Mods/` before a build with:

```powershell
.\Scripts\ingest-mods.ps1 -Package "C:\Downloads\55_bear5.zip"
```

Open **⚙ → Mods** to enable/disable mods, change priority, inspect metadata and
see warnings. Enabled mods override native sprite-set keys declared in
`fb3-native.json` (or inferred from standard skin/office folder layouts).
`data.win`, xdelta and `Audiogroup*.dat` patches are detected and ignored: the
native app has no GameMaker runtime to patch. OGG audio is listed but needs
conversion to CAF/M4A before playback can be wired.

## Building the IPA (Windows, no Mac)

One-time setup:

```powershell
winget install --id GitHub.cli
gh auth login
```

Push one code batch, then build and download its IPA:

```powershell
.\Scripts\push-to-github.ps1 -CommitMessage "Describe the batch"
.\Scripts\build-ipa.ps1
```

`build-ipa.ps1` dispatches the workflow, waits for the run matching the current
branch head, and copies the IPA to `build\artifact\Frickbears3Native.ipa`.
You can also run the workflow manually from **Actions → Build Frickbear's 3
Native IPA → Run workflow**.

Sideload the IPA with Sideloadly using an app-specific Apple ID password. On the
iPhone: **Settings → General → VPN & Device Management → Trust**.

Free Apple signing is valid for 7 days; re-sign to refresh. A paid developer
account lasts a year.

If you have a Mac:

```bash
brew install xcodegen
xcodegen generate --spec project.yml
open Frickbears3Native.xcodeproj
```
