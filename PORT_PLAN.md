# Port plan — Frickbear's 3 native iOS port (2.2.2 + Hotfix 2.2.3 source)

This is the durable, dependency-ordered queue. `AGENTS.md` is the working
handoff and gotcha list; this file is the roadmap.

Status values: `Done`, `Active`, `Pending`, `Blocked`.

## Current milestone

**Finish the core night loop.** The office, cameras, five core AI characters,
the vent group, the window/flashlight wave, Night 6/boss route selection, and
the camera-puzzle group are all ported and built (`52ab7fdd10`). A native mod
layer is also built (`151587de6b`). Boss route minigame content is now built
(`e40583b53f`: Happiest Day, Salvage and Nightmare scenes). Native room flow
is now built (`e43b33c97e`: title, night intro, office night end, clear/game
over and progression). A first extended camera-AI group is now built
(`5f94f21bc0`: Scrap Baby, Sparky, Popgoes, Electrobab, M.X.E.S.), followed by
a doorway/office-illusion group (`6a596604fa`: Molten Freddy, Twisted Wolf), and a
window-threat group (`235a6b9028`: Candy, Jack-O-Chica, Mr Hugs), and a
Funtime/Ballora group (`4e4af8a055`: Funtime Freddy, Funtime Foxy, Ballora, plus
Helpy timing), a Nightmare group (`edf49912f1`: Plushtrap, Nightmare Fredbear,
Nightmare BB, Nightmarionne), and a FNAF-2 office group (`36f6673a8f`: Toy Chica
+ cupcake, Withered Freddy, Withered Bonnie, Shadow Freddy, RWQFSFASXC). The
milestone continues with the remaining animatronic behaviors and audio.

The source of truth for porting is now the Hotfix 2.2.3 decompile
(`C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.3`, `Export_Code` with 3,391 GML
files exported 2026-12-01 via UndertaleModTool CLI); hotfix fixes are ported from
there, with the 2.2.2 decompile kept as the pre-hotfix baseline.

## Batch policy

- Implement one coherent batch before running a build.
- Run one GitHub Actions build per code batch, not after every small edit.
- Device testing is optional per batch. Sideload only at the milestone gates
  below, or when a change touches touch input, rendering, audio, launch, or
  save migration.
- Docs-only commits do not need a build.
- Every code batch ends with `AGENTS.md`, this file, and `BUILD_LOG.md` updated.

## Milestone test gates

- [x] Night 6 / boss routes + camera-puzzle group + room flow are implemented.
- [ ] Audio is converted and registered in `Assets/manifest.json`.
- [ ] A release-candidate IPA has been sideloaded and checked for touch layout,
      performance, audio, save/load, and night transitions.

## Phase 0 — Foundation

| Item | Status | Notes |
| --- | --- | --- |
| XcodeGen + manual GitHub Actions IPA workflow | Done | Unsigned IPA artifact |
| 60 Hz fixed-step loop and scene/action system | Done | `FBGameLoop`, `FBScene` |
| Pixel renderer and logical-resolution drawing | Done | `FBRenderer` |
| Curated asset ingestion and placeholder fallback | Done | `FBAssets`, `ingest-umt.ps1` |
| Touch overlay and input mappings | Done | `TouchOverlayView`, `FBAction` |
| Settings and persistent error log | Done | `FBSettings`, `FBLog`, in-game viewer |
| Save/load model | Done | `FBSaveData`, `SaveData.gml` semantics |
| Shared runtime state | Done | `FBGameState` |
| Animatronic data table | Done | 145 entries |
| Minigame registry | Done | 16 games + Foxy.EXE registry entries |

## Phase 1 — Office and night loop

| Item | Status | Notes |
| --- | --- | --- |
| Office loop: doors, monitor, fan, mask, flashlight, power, temperature, clock | Done | `FBOfficeScene` |
| Camera feeds, radar, and camera navigation | Done | 8 feeds |
| Core AI: Freddy, Bonnie, Chica, Foxy, Golden Freddy | Done | `FBAIManager` |
| Vent AI group | Done | 8 characters via `FBVentManager` |
| Window/flashlight wave | Done | Endoskeleton, Withered Foxy, Jack-O-Bonnie |
| Night intro / 6 AM / game-over transitions | Done | Native room flow in `e43b33c97e` |
| Shared hourly `ai_set` scheduler | Done | `FBNightSchedule`, `oCamera_Step_1` |
| Night 6 and boss routes | Done | `FBBossRoute` selection, drain, frozen clock built in `40229843fc`; minigame content built in `e40583b53f` |
| Custom/endless night scaling | Done | `FBBossRoute` nightSpeedup + nightLength, Custom/Endless title entry, night-clear progression; challenge content pending |
| Remaining animatronic behaviors | Active | 68 IDs (5, 6, 8, 10, 11, 13, 17, 18, 21, 22, 23, 24, 25, 26, 27, 28, 29, 34, 35, 36, 37, 38, 39, 42, 43, 44, 45, 46, 47, 48, 49, 51, 52, 53, 54, 55, 56, 57, 58, 59, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 88, 90, 118) ported across manager batches; Helpy (30) is timing-only; simplified incomplete where noted; ~56 entries remain behavior-unported. Latest batch adds Coffee (40), Animdude (41), Security (50), DJ Music Man (87) and Foxy.EXE (89) via `FBMicMinigameThreatManager`, plus the Nightmare finale (121), Nightmare Freddy (122), Nightmare Bonnie (123), Nightmare Chica (124) and Nightmare Foxy (125) via `FBNightmareVariantManager`; all simplified, no 3D rig/audio |

## Phase 2 — Camera-puzzle and remaining AI

| Item | Status | Notes |
| --- | --- | --- |
| Mangle | Done | Camera-view exposure, sticky note, radar; built in `52ab7fdd10` |
| Springtrap | Done | Five-stage camera route, flashlight retreat, kill state |
| Marionette | Done | Music box timer, warning blink, CAM 6 reset button |
| Music Man | Done | Visual head/cue state machine; audio still pending |
| Phantom group | Done | Multi-camera aggro, forced monitor-down, jumpscare |
| Nightmare group | Done | Plushtrap, Nightmare Fredbear, Nightmare BB, Nightmarionne; built in `edf49912f1` |
| FNAF-2 office group | Done | Toy Chica + cupcake, Withered Freddy, Withered Bonnie, Shadow Freddy, RWQFSFASXC; built in `36f6673a8f` |
| Shared scheduler for non-vent, non-window actors | Done | `FBNightSchedule` reused by all AI managers |

## Phase 3 — Rooms and flow

| Item | Status | Notes |
| --- | --- | --- |
| Title / intro room flow | Done | `FBTitleScene` in `e43b33c97e` |
| Night intro sequence | Done | `FBNightIntroScene` in `e43b33c97e` |
| Office scene transitions | Done | Night start, 6 AM, game over in `e43b33c97e` |
| Night-clear and progression screens | Done | `FBNightClearScene` in `e43b33c97e` |
| Boss/custom-night room flow | Done | Boss route uses office night end in `e43b33c97e` |
| Room backgrounds | Blocked | Requires UMT GUI `ExportAllRoomsToPNG.csx` |

## Phase 4 — Minigames

| Item | Status | Notes |
| --- | --- | --- |
| Freddy / Golden Fazsweep board | Done | GML semantics ported |
| Cupcake Clicker | Done (build pending runner) | GML rules ported: score, meter, token grant, rising cupcake, high scores |
| Music Maniac | Done | Carnie rhythm rules finished: beat clock, BeatOffset scoring, TimeLimit/TargetScore win-fail; token prize via shared counter |
| Boss minigames (Happiest Day, Salvage, Nightmare) | Done | Native scenes + office launch/phase plumbing in `e40583b53f` |
| Remaining minigame gameplay | Pending | Registry is already ported |

## Phase 5 — Audio

| Item | Status | Notes |
| --- | --- | --- |
| OGG source export | Done | Curated files are present |
| OGG → CAF/M4A conversion | Blocked | Needs `ffmpeg` installed |
| Manifest sound registration | Pending | `sounds` map stays empty until conversion |
| Audio event wiring | Pending | Depends on converted assets |

## Phase 6 — Native mod support

| Item | Status | Notes |
| --- | --- | --- |
| Discover bundled `Assets/Mods` and user `Documents/FB3Mods` roots | Done | `FBModManager`; built in `151587de6b` |
| `config.sfb3` / `fb3-native.json` parsing | Done | Comments, `folder`, `thumbnail`, `requiredFiles`, `replace` |
| Enable/disable and priority persistence | Done | `Documents/fb3-mods.json` |
| Sprite/room/sound asset overrides | Done | Hooked into `FBAssets`; cache invalidation included |
| In-game Mods screen | Done | ⚙ menu → Mods; metadata, warnings, reorder |
| Archive/folder import helper | Done | `Scripts/ingest-mods.ps1`; verified with Bear5 sample |
| GameMaker patch formats (`data.win`, xdelta, `Audiogroup*.dat`) | Rejected by design | Detected and reported, never executed |
| Full audio mod playback | Pending | Needs converted CAF/M4A and audio event wiring |

## Phase 7 — Device validation and release

| Item | Status | Notes |
| --- | --- | --- |
| Sideload first milestone IPA | Pending | After Night 6 + camera AI + room flow |
| Touch layout on real devices | Pending | Check safe areas and landscape |
| Performance and memory pass | Pending | Long night + cameras + effects |
| Save migration and resume | Pending | Existing save model |
| Release-candidate IPA | Pending | Final artifact and credits check |

## Next batch

1. Port the next remaining animatronic group from the data table using
   `FBNightSchedule` and `character_active`. Blank (80) + Archie (81) added as simplified
   turnaround drawing + Freddy-or-Not threats; continue with feasible remaining IDs with
   clear office/camera/vent/turnaround mechanics. Latest batch added the custom-night
   minigame group (Coffee 40, Animdude 41, Security 50, DJ Music Man 87, Foxy.EXE 89) and the
   Nightmare finale/variants (Nightmare 121, Freddy 122, Bonnie 123, Chica 124, Foxy 125);
   continue with the remaining ~59 behavior-unported table entries (boss scenes, shopkeepers,
   story characters).
2. Convert audio and register sounds in the manifest, then wire converted mod
   `sound:` overrides into the audio events.
3. Refine boss minigame fidelity against the GML routes (assets, scoring,
   phase transitions).
4. Custom/endless night scaling and route selection UI.
5. Sideload the milestone IPA and work through the device checklist, including
   the ⚙ → Mods screen and enable/disable flow.
