# Agent handoff — Frickbear's 3 native iOS port

Read this before changing the project. This file exists so another AI/agent can
continue the port without needing the original conversation.

## 1. Objective and hard constraints

- Build a **native iOS IPA** port of **Frickbear's 3 version 2.2.2** from a
  decompiled GameMaker export.
- Native-first means **Swift/UIKit scenes, loop, input and rendering**.
  Do **not** convert this into a WebKit wrapper or bundle the 2.1.5 web build.
- User instruction: **"take a look but don't COPY everything."** Port semantics
  from GML into Swift; do not paste GML verbatim into the app or copy the old
  WebKit projects.
- Personal, non-commercial use only. Preserve `CREDITS.md`.
- Target device flow: unsigned IPA built in GitHub Actions, then sideloaded with
  Sideloadly.

## 2. Environment facts

- User is on Windows.
- `git` and `gh` are **not available** locally. Use the GitHub REST API via
  `Invoke-RestMethod` in PowerShell.
- Xcode is not available locally. Swift is compile-checked by GitHub Actions on
  `macos-latest`.
- The repo is public:
  `https://github.com/Ouchtaken2/Thingamajiggy4444`
- Workflow is **manual dispatch only** (`workflow_dispatch`), not push-triggered.
- A classic PAT with `public_repo` worked. A fine-grained token returned
  `403 Resource not accessible by personal access token`.
- Never commit tokens. Use `$env:FB_GH_TOKEN`. If a token was pasted into chat,
  treat it as exposed and advise the user to revoke it.

## 3. Current state (last successful build)

At handoff:

- Last code commit built: `9cc43ce8dc`
- Latest repo commit may be a docs-only commit after that.
- Successful workflow run: `46360039769`
- Artifact: `Frickbears3Native-IPA`
- Artifact page:
  `https://github.com/Ouchtaken2/Thingamajiggy4444/actions/runs/46360039769/artifacts/15349638560`
- Local IPA:
  `C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\build\artifact\Frickbears3Native.ipa`
- IPA is unsigned and needs Sideloadly.

Implemented layers:

| Area | State |
| --- | --- |
| XcodeGen + GitHub Actions IPA build | Ready |
| 60 Hz fixed-step loop, scene/action architecture | Ready |
| Save/load, settings, input bindings | Ported from `SaveData.gml` / `ControlsScript.gml` |
| Minigame registry | Ported from `MinigameData.gml` |
| Freddy / Golden Fazsweep board logic | Ported from GML semantics |
| Cupcake Clicker, Music Maniac | Visual slices |
| Office loop (doors, monitor, power, temperature, clock) | `FBOfficeScene` |
| Camera feeds/radar/navigation | 8 feeds from `sCameraViews` |
| Animatronic data table | 145 entries from `AnimatronicData.gml` |
| Core animatronic AI | Freddy, Bonnie, Chica, Foxy, Golden Freddy |
| Vent animatronic AI | Toy Bonnie, Withered Chica, BB, JJ, Mr. Hippo, Lefty, Pigpatch, Nedd Bear |
| Window/flashlight wave | Endoskeleton, Withered Foxy, Jack-O-Bonnie |
| Other ~129 animatronics | Data-table only; behavior pending |
| Room flow / night clear / bosses | Pending |
| Audio | OGG exported; iOS conversion needs `ffmpeg` |

## 4. Repository layout

```text
project.yml                         XcodeGen spec; bundle version 2.2.2
.github/workflows/build-ipa.yml     Manual unsigned IPA build
App/AppDelegate.swift               App entry
App/GameViewController.swift        Host, scene switching, save on resign
App/Info.plist                      UIRequiresFullScreen = YES
App/Engine/
  FBGameLoop.swift                  CADisplayLink, fixed 1/60 s steps
  FBScene.swift                     Scene protocol + FBAction
  FBRenderer.swift                  Pixel-oriented CGContext helpers
  FBAssets.swift                    manifest.json loader + placeholder frames
  FBSettings.swift                  Debug overlay toggles
  FBLog.swift                       Persistent info/warn/error + crash handler
  FBSaveData.swift                  Codable save models
  FBGameState.swift                 Live global.* runtime state
  FBMinigameData.swift              Minigame registry
  FBAnimatronicData.swift           145 animatronic entries (generated)
  FBAIManager.swift                 Core 5 animatronic state machines
  FBVentManager.swift               Shared 8-character oVentParent state machine
  FBWindowManager.swift             Window/doorway flashlight wave
App/Scenes/
  FBIntroScene.swift                Menu
  FBOfficeScene.swift               Night loop + cameras + AI integration
App/Minigames/                      Fredsweeper, Cupcake, Music Maniac slices
App/UI/TouchOverlayView.swift       On-screen action buttons
App/UI/FBErrorLogViewController.swift  In-game log viewer
Assets/manifest.json                Curated runtime asset index
Assets/Sprites/                     Curated PNG frames actually bundled
Assets/Sounds/                      OGG sources; no manifest sounds until converted
Scripts/
  export-port-assets.ps1            UMT CLI export recipe
  ingest-umt.ps1                    Copies curated frames + writes manifest
  reformat-gml.ps1                  Generates GML_REPORT.md for reading
  push-to-github.ps1                REST API tree/commit/push helper
CREDITS.md                          Attribution and personal-use note
README.md                           User-facing status
AGENTS.md                           This file
```

`Assets/GML/` contains 3,391 copied GML files for local reference but is
**excluded from GitHub pushes** by `Scripts/push-to-github.ps1`. Do not remove
that exclusion or the push will upload thousands of blobs.

## 5. Source-of-truth GML export

Local export root:

```text
C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.2
```

Important files:

```text
Export_Code/gml_GlobalScript_SaveData.gml
Export_Code/gml_GlobalScript_ControlsScript.gml
Export_Code/gml_GlobalScript_MinigameData.gml
Export_Code/gml_GlobalScript_AnimatronicData.gml
Export_Code/gml_GlobalScript_SimpleScripts.gml
Export_Code/gml_Object_oCamera_Create_0.gml
Export_Code/gml_Object_oCamera_Step_0.gml
Export_Code/gml_Object_oCamera_Step_1.gml
Export_Code/gml_Object_oCamButton_Draw_0.gml
Export_Code/gml_Object_oFreddy_Step_0.gml
Export_Code/gml_Object_oBonnie_Step_0.gml
Export_Code/gml_Object_oChica_Step_0.gml
Export_Code/gml_Object_oFoxy_Step_0.gml
Export_Code/gml_Object_oGoldenFreddy_Step_0.gml
```

UMT CLI location:

```text
C:\Users\coolt\AppData\Local\Temp\UTMT_CLI_v0.9.2.0-Windows
```

Export recipe used:

```text
ExportAllCode.csx
ExportAllEmbeddedTextures.csx
ExportAllTilesets.csx
ExportAllFonts.csx
ExportAllSprites.csx              (answer n,n when prompted)
ExportAllSounds.csx               (answer n,n when prompted)
ExportAllRoomsToPNG.csx           GUI only; CLI deadlocks; answer n,n
```

`Export_Code` has 3,391 GML files. `Open AI stuff/Sprites` has 6,669 PNGs.
`Open AI stuff/SoundEffects` has 2,266 OGGs. Only curated frames go into the
bundle.

## 6. Standard workflow on Windows

### 6.1 Re-ingest assets

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\Scripts\ingest-umt.ps1' `
  -ExportRoot 'C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.2' `
  -SkipAudio
```

Omit `-SkipAudio` only when `ffmpeg` is installed. iOS cannot decode OGG
natively; the manifest only lists sounds whose `.caf`/`.m4a` actually exists.

### 6.2 Refresh the readable GML report

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\Scripts\reformat-gml.ps1'
```

### 6.3 Push to GitHub

The push script uses `$env:FB_GH_TOKEN` and the REST API. It creates blobs, a
tree, a commit, and moves `refs/heads/main`.

```powershell
$env:FB_GH_TOKEN = '<PAT with public_repo>'
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\Scripts\push-to-github.ps1' `
  -SourceDir 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native' `
  -CommitMessage 'Describe the change'
```

Do not put the token in source control or in a committed file. After the push,
clear it from the shell.

### 6.4 Dispatch a build

```powershell
$tok = $env:FB_GH_TOKEN
$h = @{ Authorization = "Bearer $tok"; 'User-Agent' = 'fb3-native'; Accept = 'application/vnd.github+json' }
Invoke-RestMethod -Method Post `
  -Uri 'https://api.github.com/repos/Ouchtaken2/Thingamajiggy4444/actions/workflows/build-ipa.yml/dispatches' `
  -Headers $h -ContentType 'application/json' -Body '{"ref":"main"}' | Out-Null
```

Find the newest run and poll it:

```powershell
$r = Invoke-RestMethod -Uri 'https://api.github.com/repos/Ouchtaken2/Thingamajiggy4444/actions/runs?per_page=1' -Headers $h
Write-Host "$($r.workflow_runs[0].id) $($r.workflow_runs[0].status) $($r.workflow_runs[0].conclusion)"
```

If it fails, download logs:

```powershell
$id = '<run id>'
Invoke-WebRequest -Uri "https://api.github.com/repos/Ouchtaken2/Thingamajiggy4444/actions/runs/$id/logs" `
  -Headers $h -OutFile "$env:TEMP\fb_logs.zip" -UseBasicParsing
Expand-Archive "$env:TEMP\fb_logs.zip" "$env:TEMP\fb_logs" -Force
```

Look in `build/5_Build unsigned app.txt` for `error:`.

### 6.5 Download the artifact

```powershell
$artifacts = Invoke-RestMethod `
  -Uri 'https://api.github.com/repos/Ouchtaken2/Thingamajiggy4444/actions/runs/<run id>/artifacts' `
  -Headers $h
$a = $artifacts.artifacts | Where-Object name -eq 'Frickbears3Native-IPA' | Select-Object -First 1
Invoke-WebRequest -Uri "https://api.github.com/repos/Ouchtaken2/Thingamajiggy4444/actions/artifacts/$($a.id)/zip" `
  -Headers $h -OutFile 'build\artifact.zip' -UseBasicParsing
Expand-Archive 'build\artifact.zip' 'build\artifact' -Force
```

## 7. Important semantics and gotchas

- `FBGameLoop` passes a fixed `1/60` second step. GML frame counters can be
  ported as `actor.frame += 1` per `update` call.
- `FBGameState.cam` is **zero-based**. GML `global.Cam` is **one-based**. CAM 1
  is native index `0`.
- `FBGameState.guardID` maps to GML `_Guard`. Do not name a Swift property
  `guard`; it is a reserved keyword and broke an earlier build.
- `FBNight` accepts either a number or a string (`"Custom"`, `"Endless"`).
- Default `Settings[0]` keys:
  `[32,27,87,65,83,68,83,87,65,68,90,88,16,49,50,51,52,53,54,55,56,81,87,69,82,32,16]`
- `global.HiScores[7]` defaults to `1200`; `global.HiScoresOverall[7]` defaults
  to `360`.
- `FBGameState.drainPower()` clamps to `-999`, matching the GML power-down
  sentinel.
- `FBAssets.frame()` falls back to a pink placeholder if a frame is missing.
  A placeholder in the app means the manifest key or file path is wrong.
- `FBLog.error()` flushes synchronously to
  `Documents/frickbears3-native.log`; `info`/`warn` use the same file. Reach
  the viewer with ⚙ → Error Log, or a two-finger double-tap if the overlay is
  hidden. `UIFileSharingEnabled` also exposes the file through the Files app.
  Use `FBLog.caught(error, context:)` for caught errors. Missing sprite frames
  now emit one `WARN` per logical key when the placeholder is first used.
- `FBLog.installCrashHandlers()` is called at app launch. It records uncaught
  NSExceptions before chaining to any previous handler.
- `FBAIManager` simulates only animatronic IDs `0–4`. All 145 entries exist in
  `FBAnimatronicData.swift`, but the rest need behavior objects.
- `FBAIManager.schedule` is filtered to core IDs from `oCamera_Step_1` for
  nights 1–5. Night 6 boss/route logic is not ported.
- `sCameraViews_0…7` map to the native zero-based camera array.
- Foxy uses camera index `2` (Pirate Cove) and the **left** door (`doors[0]`).
- Bonnie approaches from the left; Chica from the right; Freddy picks a side
  randomly.
- Golden Freddy reacts on **monitor down**, not on a frame tick. `setCamUp()`
  in `FBOfficeScene` calls `ai.monitorDidChange()`.
- Foxy block power drain is accumulated in `ai.pendingPowerDrain` and consumed
  by `FBOfficeScene.update()`.
- `FBGameState.aiLevels` is the shared `global.AILevels` array. Both AI managers
  write their own IDs into it; do not give each manager a private copy.
- Vent characters are IDs `7, 12, 14, 15, 32, 33, 60, 61`. They all run the
  same `oVentParent` state machine, config-driven in `FBVentManager`.
- Lefty (33), Pigpatch (60) and Nedd Bear (61) have `FooledByMask = false`.
- The vent grid is 5 columns (`VentX -2...2`) by 3 rows (`VentY -1...1`);
  `VentY >= 2` means the character reached the office.
- BB disables the flashlight and JJ disables doors while `Mode == "InOffice"`;
  the timers live in `FBGameState.flashlightDisabled/doorsDisabled`.
- Pigpatch/Nedd Bear have no explicit story-night `ai_set` entries, so they use
  only the generic `ScheduleType == 0` ramp.
- Window/doorway slots are shared runtime state: `FBGameState.windowOccupant`
  is `-1` or one ID; `doorOccupant` has two entries (`-1` means free).
- Endoskeleton and Withered Foxy use `global.WindowOccupant`; Jack-O-Bonnie
  uses the doorway helpers instead. Do not let both systems book the same slot.
- `FBGameState.temperature` is the shared `global.Temperature`; Jack-O-Bonnie
  raises it when a closed door blocks him. Do not keep a private copy in
  `FBOfficeScene`.
- `FBGameState.flashlightAimX` is the projected offset from window centre
  `1344` used by every GML flashlight hit test. The native office maps logical
  X `0...640` onto `-640...640`.
- `oWitheredFoxy` logic lives in Draw in the GML export; `FBWindowManager`
  steps it from `FBOfficeScene.update()` instead.
- Audio conversion requires `ffmpeg`; without it `Assets/manifest.json` has an
  empty `sounds` map even though OGG files are present.
- `ExportAllRoomsToPNG.csx` deadlocks under the UMT CLI. Use the UMT GUI if room
  backgrounds are needed.
- The old `Thingamajiggy2222` is a WebKit wrapper and `Thingamajiggy3333` is a
  web build plus a small native demo. Use them only as a reference for build
  mechanics/GML semantics, never as the app architecture.

## 8. Recommended next work queue

Work dependency-first:

1. **Night 6 / boss routes** from `oCamera_Step_1` and `oCamera_Create_0`.
2. **Camera puzzle animatronics**: Mangle, Springtrap, Marionette, Music Man,
   Phantom group. Reuse `FBCamera` and `camera_viewed()` semantics.
3. **Room flow**: title → night intro → night → 6 AM/night clear → menu.
   Export room PNGs from the UMT GUI if backgrounds are required.
4. **Audio**: install `ffmpeg`, rerun `ingest-umt.ps1` without `-SkipAudio`,
   verify `manifest.json` lists `.caf`/`.m4a` paths.
5. **Device validation**: sideload the IPA, check touch zones on real screen
   sizes, then tune the 2D mapping of the GameMaker 3D office.

## 9. Verification checklist for every change

- [ ] Swift source added/changed with GML source noted in a comment.
- [ ] Curated assets added to `Scripts/ingest-umt.ps1` and re-ingested.
- [ ] `Assets/manifest.json` contains the new logical keys.
- [ ] `Scripts/push-to-github.ps1` still excludes `Assets/GML`, `build`, and
      `Payload`, and still includes `Assets/Sprites`.
- [ ] Push creates a new commit on `main`.
- [ ] Workflow dispatched manually and reaches **completed / success**.
- [ ] Artifact downloaded and IPA size is plausible.
- [ ] `README.md` status table updated if a layer moved from pending to done.
- [ ] Any exposed token is revoked, not reused.
