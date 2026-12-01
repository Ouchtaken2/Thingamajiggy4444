# Port plan — Frickbear's 3 native iOS port (2.2.2)

This is the durable, dependency-ordered queue. `AGENTS.md` is the working
handoff and gotcha list; this file is the roadmap.

Status values: `Done`, `Active`, `Pending`, `Blocked`.

## Current milestone

**Finish the core night loop.** The office, cameras, five core AI characters,
the vent group, the window/flashlight wave, and the Night 6/boss route
selection are ported and built. The camera-puzzle group is **written locally but
not pushed and not built**; landing it is the immediate next step. After that,
the milestone continues with boss minigame content and the room flow that
connects the existing scenes.

## Batch policy

- Implement one coherent batch before running a build.
- Run one GitHub Actions build per code batch, not after every small edit.
- Device testing is optional per batch. Sideload only at the milestone gates
  below, or when a change touches touch input, rendering, audio, launch, or
  save migration.
- Docs-only commits do not need a build.
- Every code batch ends with `AGENTS.md`, this file, and `BUILD_LOG.md` updated.

## Milestone test gates

- [ ] Night 6 / boss routes + camera-puzzle group + room flow are implemented.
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
| Night intro / 6 AM / game-over transitions | Pending | Room flow prerequisite |
| Shared hourly `ai_set` scheduler | Done | `FBNightSchedule`, `oCamera_Step_1` |
| Night 6 and boss routes | Done | `FBBossRoute` selection, drain, frozen clock built in `40229843fc`; minigame content is Phase 3/next batch |
| Custom/endless night scaling | Pending | After story-night routes |
| Remaining animatronic behaviors | Pending | ~129 data-table entries |

## Phase 2 — Camera-puzzle and remaining AI

| Item | Status | Notes |
| --- | --- | --- |
| Mangle | Active | Local `FBCameraManager` code; unpushed/unbuilt |
| Springtrap | Active | Local camera route + kill state; unpushed/unbuilt |
| Marionette | Active | Local music box + CAM 6 reset button; unpushed/unbuilt |
| Music Man | Active | Local visual head/cue only; audio pending, unpushed/unbuilt |
| Phantom group | Active | Local multi-camera aggro/jumpscare; unpushed/unbuilt |
| Shared scheduler for non-vent, non-window actors | Done | `FBNightSchedule` reused by all five managers |

## Phase 3 — Rooms and flow

| Item | Status | Notes |
| --- | --- | --- |
| Title / intro room flow | Pending | Existing intro scene is a slice |
| Night intro sequence | Pending | GML room/object sequencing |
| Office scene transitions | Pending | Night start, power-out, jumpscare, 6 AM |
| Night-clear and progression screens | Pending | Save data already exists |
| Boss/custom-night room flow | Pending | Depends on Night 6 routes |
| Room backgrounds | Blocked | Requires UMT GUI `ExportAllRoomsToPNG.csx` |

## Phase 4 — Minigames

| Item | Status | Notes |
| --- | --- | --- |
| Freddy / Golden Fazsweep board | Done | GML semantics ported |
| Cupcake Clicker | Active | Visual slice exists; finish rules |
| Music Maniac | Active | Visual slice exists; finish rules |
| Remaining minigame gameplay | Pending | Registry is already ported |

## Phase 5 — Audio

| Item | Status | Notes |
| --- | --- | --- |
| OGG source export | Done | Curated files are present |
| OGG → CAF/M4A conversion | Blocked | Needs `ffmpeg` installed |
| Manifest sound registration | Pending | `sounds` map stays empty until conversion |
| Audio event wiring | Pending | Depends on converted assets |

## Phase 6 — Device validation and release

| Item | Status | Notes |
| --- | --- | --- |
| Sideload first milestone IPA | Pending | After Night 6 + camera AI + room flow |
| Touch layout on real devices | Pending | Check safe areas and landscape |
| Performance and memory pass | Pending | Long night + cameras + effects |
| Save migration and resume | Pending | Existing save model |
| Release-candidate IPA | Pending | Final artifact and credits check |

## Next batch

1. Land the already-written camera-puzzle code: push one code commit, run one
   `Scripts/build-ipa.ps1` build, fix any Swift errors, and mark the Phase 2
   rows Done only after the run succeeds.
2. Port the Night 6/boss minigame content: `oHappiestDayDrawer`, `oSalvage`,
   and `oFredbearManager`.
3. Connect title → night intro → office → 6 AM/game over → menu.
4. Convert audio and register sounds in the manifest.
5. Sideload the milestone IPA and work through the device checklist.
