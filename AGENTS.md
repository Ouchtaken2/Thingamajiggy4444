# Agent handoff â€” Frickbear's 3 native iOS port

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
- GitHub CLI is installed at `C:\Program Files\GitHub CLI\gh.exe` and is
  authenticated as `Ouchtaken2`. It may not be on the current shell PATH;
  `Scripts/github-auth.ps1` resolves the executable and token.
- `git` is still not on PATH. Use `Scripts/push-to-github.ps1` (Git Data API)
  instead of a local git repository.
- Xcode is not available locally. Swift is compile-checked by GitHub Actions on
  `macos-latest`.
- The repo is public:
  `https://github.com/Ouchtaken2/Thingamajiggy4444`
- Workflow is **manual dispatch only** (`workflow_dispatch`), not push-triggered.
  Use `Scripts/build-ipa.ps1` for dispatch, polling, and artifact download.
- Push/build auth prefers the existing `gh auth login` session. An explicit
  `$env:FB_GH_TOKEN` override still works for CI or recovery.
- Never commit tokens or paste them into chat. If a token is exposed, treat it
  as compromised and revoke it.

## 3. Current state (last successful build)

At handoff:

- Last code commit built: `01efaebdf1` (Fazsweeper endless token reward fix)
- Latest repo commit may be a docs-only commit after that.
- Successful workflow run: `47751399777`
- Artifact: `Frickbears3Native-IPA`
- Artifact page:
  `https://github.com/Ouchtaken2/Thingamajiggy4444/actions/runs/47751399777/artifacts/16029179301`
- Local IPA:
  `C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\build\artifact\Frickbears3Native.ipa`
- Local IPA size: `136,479,461` bytes (unsigned).
- IPA is unsigned and needs Sideloadly.
- Progress: **~82%** (48/55 tracked PORT_PLAN items Done; 1 Active, 6 Pending, 0 Blocked; 72/145 animatronic IDs have behavior, Helpy timing-only; remaining 73 data-table entries audited as boss/shopkeeper/story/data-only, not normal office AI).
- Durable roadmap: `PORT_PLAN.md`
- Append-only build history: `BUILD_LOG.md`
- Repeatable commands: `/continue`, `/build`, `/handoff`





### Latest code batch (Fazsweeper endless token reward fix)

- `FredsweeperScene.swift`: use `FBNight.mode("Endless")` for Endless token payout (20 tokens, 30 TokensPerMinigame) per 2.2.3 Fazsweep win branch.

Build result: run `47751399777` on commit `01efaebdf1` **succeeded**; artifact `16029179301`, IPA `136,479,461` bytes unsigned.

### Latest code batch (Fredsweeper audio and win reward cues)

- `FredsweeperScene.swift`: added reveal/flag/mine SFX (`sfxBitCrunch`/`sfxBitPlace`/`sfxBitExplosion`), win token award + hi-score update + `sfxBitBoost` (2.2.3 `oMinigame_FreddyFazsweep_Draw_0`, simplified).

Build result: run `47750643885` on commit `1167e5fb8e` **succeeded**; artifact `16029779219`, IPA `136,479,440` bytes unsigned.

### Latest code batch (Circus Sorter grab sound cue)

- `CircusSorterScene.swift`: play `sfxBitPlace` when a baby is grabbed (2.2.3 `oMinigame_CircusSorter_Draw_0` grab branch).

Build result: run `47749980179` on commit `b3ed80ff33` **succeeded**; artifact `16029537721`, IPA `136,479,002` bytes unsigned.

### Latest code batch (Puppet Patrol suspend flashlight reset)

- `PuppetPatrolScene.swift`: clear `flashlightHeld` on suspend (simplified lifecycle hygiene).

Build result: run `47747639665` on commit `479a6917f4` **succeeded**; artifact `16028772766`, IPA `136,478,970` bytes unsigned.

### Latest code batch (Fredsweeper flag mode toggle input)

- `FredsweeperScene.swift`: secondary/extra toggles flag mode only (no accidental flag placement on toggle); removed extra from no-op case (simplified input fix).

Build result: run `47746934775` on commit `0e8967a5a8` **succeeded**; artifact `16028317697`, IPA `136,478,970` bytes unsigned.

### Latest code batch (Scott's Slots payout tally sound)

- `ScottsSlotsScene.swift`: play `sfxTally` on each token payout tick (2.2.3 `oMinigame_ScottsSlots_Draw_0` payout loop, simplified).

Build result: run `47746413163` on commit `6940543183` **succeeded**; artifact `16028571390`, IPA `136,478,963` bytes unsigned.

### Latest code batch (Endo Chase pause-toggle input clear)

- `EndoChaseScene.swift`: clear direction latches when menu pause is toggled on to prevent stale movement after pause (2.2.3 input-state hygiene, simplified).

Build result: run `47739758434` on commit `19e7744039` **succeeded**; artifact `16024788935`, IPA `136,478,859` bytes unsigned.

### Latest code batch (Scott's Slots button controls)

- `ScottsSlotsScene.swift`: added primary/secondary/left/right button mappings for bet/spin actions (2.2.3 mouse-first minigame, native accessibility simplification).

Build result: run `47739418814` on commit `0f6153c046` **succeeded**; artifact `16025004663`, IPA `136,478,859` bytes unsigned.

### Latest code batch (Minigame button-hold toggle fix)

- `ChicasFeedingFrenzyScene.swift`: action buttons toggle mouth hold (no-release controls) and removed forced clear that broke button input.
- `TipsyTapperScene.swift`: action buttons toggle pour state (simplified, avoids stuck pour on button press).

Build result: run `47739128398` on commit `4ab7539919` **succeeded**; artifact `16025251952`, IPA `136,478,676` bytes unsigned.

### Latest code batch (Minigame suspend state reset)

- `HarePairsScene.swift`: pause on suspend.
- `MangleTangleManiaScene.swift`: clear queued controls on suspend (simplified lifecycle hygiene).

Build result: run `47738272261` on commit `aa2bf6f2ce` **succeeded**; artifact `16023914220`, IPA `136,478,658` bytes unsigned.

### Latest code batch (Endo Chase touch release steering reset)

- `EndoChaseScene.swift`: clear direction latches on pointer release/cancel to prevent stuck touch steering (2.2.3 touch control semantics, simplified).

Build result: run `47737989874` on commit `910c407f98` **succeeded**; artifact `16024347629`, IPA `136,478,658` bytes unsigned.

### Latest code batch (Minigame suspend input reset)

- `ChicasFeedingFrenzyScene.swift`: pause/clear pointer+mouth-hold state on suspend.
- `CircusSorterScene.swift`: pause/clear pointer/grab state on suspend (simplified lifecycle hygiene).

Build result: run `47737679174` on commit `8fe380175d` **succeeded**; artifact `16023783348`, IPA `136,478,702` bytes unsigned.

### Latest code batch (Circus Sorter drag-grab handling)

- `CircusSorterScene.swift`: allow grab while pointer is held over a baby (not only initial began frame), improving touch drag pickup (2.2.3 `oMinigame_CircusSorter_*`, simplified).

Build result: run `47737213841` on commit `292ac2ae9e` **succeeded**; artifact `16024537758`, IPA `136,478,702` bytes unsigned.

### Latest code batch (Minigame pause/input consistency)

- `AirAdventureScene.swift`, `ChicasFeedingFrenzyScene.swift`, `PiratePlunderScene.swift`: common action/pointer inputs unpause consistently; paused taps no longer consume gameplay actions (2.2.3 minigame input semantics, simplified).

Build result: run `47736893818` on commit `7b1d542359` **succeeded**; artifact `16024257656`, IPA `136,478,726` bytes unsigned.

### Latest code batch (Hare Pairs / Puppet Patrol pause-input consistency)

- `HarePairsScene.swift`: common action buttons unpause; pointer tap unpauses when paused instead of consuming action.
- `PuppetPatrolScene.swift`: common action buttons unpause; secondary toggles flashlight only when active (unpauses when paused); pointer tap unpauses when paused (simplified minigame input consistency).

Build result: run `47735428300` on commit `fb1148ccd3` **succeeded**; artifact `16023029144`, IPA `136,478,652` bytes unsigned.

### Latest code batch (Minigame input accessibility)

- `CircusSorterScene.swift`: unpause on common action buttons (not only pointer).
- `MusicManiacScene.swift`: accept alternate action buttons as beat-hit input (2.2.3 minigame input semantics, simplified).

Build result: run `47734996329` on commit `d196a3ae43` **succeeded**; artifact `16023153363`, IPA `136,478,579` bytes unsigned.

### Latest code batch (Endo Chase freeze-frame death reset)

- `EndoChaseScene.swift`: continue death/win timer progression during freeze frames so round reset resolves (2.2.3 `oEndoChase_Player_Step_0`/`oMinigame_EndoChase` freeze behavior, simplified).

Build result: run `47734484911` on commit `57e1dbb653` **succeeded**; artifact `16022444377`, IPA `136,478,610` bytes unsigned.

### Latest code batch (DoofPix mark mode toggle)

- `DoofPixScene.swift`: secondary action toggles persistent mark mode for touch play (mark/unmark without one-shot consume), primary returns to chisel mode; small MARK HUD indicator (2.2.3 `oMinigame_DoofPix_Draw_0` input, simplified).

Build result: run `47730549738` on commit `ded5ba7499` **succeeded**; artifact `16021747246`, IPA `136,478,525` bytes unsigned.

### Latest code batch (Endo Chase input reset hardening)

- `EndoChaseScene.swift`: clear direction latches on initialize/suspend and clear speed on death (2.2.3 `oMinigame_EndoChase_*` state reset, simplified).

Build result: run `47730136005` on commit `2c595f4629` **succeeded**; artifact `16020948493`, IPA `136,478,343` bytes unsigned.

### Latest code batch (Endo Chase touch and direction controls)

- `EndoChaseScene.swift`: direction latches now clear opposite axis on press and pointer drag/began steers relative to player (2.2.3 `oMinigame_EndoChase_*` input semantics, simplified).

Build result: run `47729701302` on commit `9e508ecc09` **succeeded**; artifact `16021252761`, IPA `136,478,367` bytes unsigned.

### Latest code batch (Midnight Motorist button hold controls)

- `MidnightMotoristScene.swift`: button brake/accel latch as hold (instead of clearing after a frame when no pointer hold), pointer hold still works; neutral `up` clears button hold (2.2.3 `oMinigame_MidnightMotorist_*` input semantics, simplified).

Build result: run `47727553669` on commit `5675dd0f77` **succeeded**; artifact `16020132430`, IPA `136,478,242` bytes unsigned.

### Latest code batch (DoofPix pointer interpolation/drag fidelity)

- `DoofPixScene.swift`: moved interpolation/interaction into `update()` (4px/step toward pointer, drag across tiles), removed duplicate draw-time stepping/timer/points mutation; kept mark-consume behavior (2.2.3 `oMinigame_DoofPix_Draw_0`, simplified).

Build result: run `47727153232` on commit `8f36ca7a9c` **succeeded**; artifact `16020490884`, IPA `136,478,104` bytes unsigned.

### Latest code batch (Trash Stacker touch/DAS controls)

- `TrashStackerScene.swift`: pointer hold-to-move/soft-drop support (updates on move, persists while held) so DAS/ARR works on touch; tap zones kept for rotate/hold/hard drop; held state cleared on release/suspend/reset (2.2.3 `oMinigame_TrashStacker_Step_0` input semantics, simplified).

Build result: run `47726518606` on commit `2b1fffe394` **succeeded**; artifact `16019148714`, IPA `136,478,189` bytes unsigned.

### Latest code batch (Vent squeak audio cues + ingest fix)

- `FBVentManager.swift`: default vent entry/leave squeaks when no character-specific voice (`sfxVentSqueak`/`sfxVentSqueak2`, 2.2.3 `oVentParent_Create_0`/`oVentParent_Step_0`, simplified).
- Added/converted squeak CAFs and fixed missing `sfxJackie_Pull` entry in `Scripts/ingest-umt.ps1` (247 sounds total).

Build result: run `47720168669` on commit `b0654dba68` **succeeded**; artifact `16016654925`, IPA `136,477,947` bytes unsigned.

### Latest code batch (Jackie pull and impact audio cues)

- `FBJackieManager.swift`: pull loop while cranking, stop on release/defeat/reset, impact cue on defeat (2.2.3 `oJackie_Draw_77`/`oJackie_Step_0`, simplified; no gain/pitch ramp). Added/converted/registered `sfxJackie_Pull` (247 sounds total).

Build result: run `47719589919` on commit `5e9973dfb7` **succeeded**; artifact `16016856268`, IPA `136,487,057` bytes unsigned.

### Latest code batch (Helpy and Jackie popup audio cues)

- `FBCircusAIManager.swift`: Helpy popup trigger plays `sfxWindowNotif` (2.2.3 `oHelpy_Step_0`, simplified timing-only hook).
- `FBJackieManager.swift`: Jackie appear plays `sfxJackie_Popup` (2.2.3 `oJackie_Step_0`, simplified).
- Added/converted/registered `sfxWindowNotif`, `sfxJackie_Popup` (246 sounds total).

Build result: run `47718871653` on commit `2037e4b49c` **succeeded**; artifact `16015484477`, IPA `136,121,025` bytes unsigned.

### Latest code batch (Captain Cobalt puppet screech audio cues)

- `FBCaptainCobaltManager.swift`: start `sfxFreddleScreech` loop on puppet spawn, stop on no puppets/reset/jumpscare/AI-off (2.2.3 `oCaptainCobalt_Puppet_Step_0` `SOUND_Screech`, simplified). Added/converted/registered `sfxFreddleScreech` (244 sounds total).

Build result: run `47718227708` on commit `ef5df07d0d` **succeeded**; artifact `16016735543`, IPA `135,797,867` bytes unsigned.

### Latest code batch (Withered Foxy window audio cues)

- `FBWindowManager.swift`: screech loop on window claim, scare+ambience loop on pop-in, stop on defeat/reset (2.2.3 `oWitheredFoxy_Draw_0`, simplified; no flash gain ramp). Added/converted/registered `sfxWindowAmbience`, `sfxFreddleScreech_Foxy` (243 sounds total).

Build result: run `47717857837` on commit `4578ea78a2` **succeeded**; artifact `16016088770`, IPA `135,015,566` bytes unsigned.

### Latest code batch (Office nose honk audio cue)

- `FBOfficeScene.swift`: poster nose-honk tap cue (2.2.3 `oWall`/`oNoseHonkHitbox`, simplified). Added/converted/registered `sfxNoseHonk` (241 sounds total).

Build result: run `47717193392` on commit `9cc618f1d1` **succeeded**; artifact `16015427532`, IPA `132,255,332` bytes unsigned.

### Latest code batch (Forced monitor-down audio cue)

- `FBOfficeScene.swift`: play `sfxMonitor` when `forceMonitorDown()` actually closes the monitor (2.2.3 monitor toggle cue, simplified). Fix: initial build `47715297821` (`0534d3c8c9`) failed due to a bad splice leaving orphaned lines; fixed in `dac4606fcd`.

Build result: run `47715484348` on commit `dac4606fcd` **succeeded**; artifact `16015227700`, IPA `132,228,687` bytes unsigned.

### Latest code batch (Salvage boss minigame audio polish)

- `FBBossMinigames.swift`: Salvage camera-switch `sfxCamSwitch`, mask toggle `sfxMaskOn`/`sfxMaskOff`, and win/fail cues `sfxBitBoost`/`sfxError`; Nightmare win/fail cues `sfxBitBoost`/`sfxError` (2.2.3 boss minigame/office cue refs, simplified). No new assets.

Build result: run `47714973522` on commit `01721bc887` **succeeded**; artifact `16014911561`, IPA `132,228,636` bytes unsigned.

### Latest code batch (Boss minigame audio cues)

- `FBBossMinigames.swift`: Happiest Day collect/win cues (`sfxBitCollect`/`sfxBitBoost`), Salvage hit/mask-block/fail cues (`sfxMetalImpact`/`sfxBump`/`sfxError`), Nightmare microgame success/fail cues (`sfxBitCollect`/`sfxBitFail`) (2.2.3 boss minigame SFX refs, simplified). No new assets.

Build result: run `47714456694` on commit `1cba497192` **succeeded**; artifact `16014713135`, IPA `132,228,659` bytes unsigned.

### Latest code batch (Office power-out flashlight audio cleanup)

- `FBOfficeScene.swift`: force flashlight off on power out and play `sfxFlashlightOff` (2.2.3 office power-out/flashlight cue, simplified). No new assets.

Build result: run `47713658316` on commit `fedd2c1151` **succeeded**; artifact `16014291814`, IPA `132,228,539` bytes unsigned.

### Latest code batch (Circus Sorter audio cues)

- `CircusSorterScene.swift`: `sfxBitPlace` on correct sort, `sfxBitExplosion` on wrong sort/timeout (2.2.3 `oMinigame_CircusSorter_Draw_0`, simplified mapping). No new assets.

Build result: run `47713398958` on commit `91b42e61e5` **succeeded**; artifact `16014302461`, IPA `132,228,504` bytes unsigned.

### Latest code batch (Cupcake Clicker and Music Maniac audio cues)

- `CupcakeClickerScene.swift`: `sfxBitCrunch` on click, `sfxBitExplosion` on meter fill (2.2.3 `oMinigame_CupcakeClicker_Draw_0`).
- `MusicManiacScene.swift`: `sfxBitCrunch` on beat hit input (2.2.3 `oMinigame_MusicManiac_Draw_0`, simplified). No new assets.

Build result: run `47712943054` on commit `7decd7ea1e` **succeeded**; artifact `16014153493`, IPA `132,228,584` bytes unsigned.

### Latest code batch (Office power-out audio cleanup cues)

- `FBOfficeScene.swift`: play `sfxDoor` on power out and stop Hudson low-power warning loop on power out (2.2.3 `oCamera_Step_0` power-out/door cues, simplified). No new assets.

Build result: run `47711073074` on commit `61bf7b4f40` **succeeded**; artifact `16013571539`, IPA `132,228,614` bytes unsigned.

### Latest code batch (Office ambient warning/clock audio cues)

- `FBOfficeScene.swift`: low-power Hudson warning loop (power <= 20%, simplified) + periodic clock tick every 5 in-game seconds (2.2.3 `oCamera_Step_0`, simplified). Fix: initial build `47710491747` failed on `state.gameOver` (local `gameOver`); fixed in `bbe9668c42`.
- Added/converted/registered `sfxHudsonWarning`, `sfxClockTicking` (240 sounds total).

Build result: run `47710688010` on commit `bbe9668c42` **succeeded**; artifact `16012944175`, IPA `132,228,619` bytes unsigned.

### Latest code batch (Menu/transition scene audio cues)

- `FBTitleScene.swift`, `FBIntroScene.swift`, `FBNightIntroScene.swift`, `FBNightClearScene.swift`, `FBGameOverScene.swift`: wired existing `sfxCamSwitch`/`sfxClick` for menu move/confirm/skip actions (2.2.3 title/menu/game-over UI cue pattern, simplified). No new assets.

Build result: run `47709871160` on commit `14ea362b7b` **succeeded**; artifact `16012189845`, IPA `132,084,288` bytes unsigned.

### Latest code batch (FiveGroupManager audio cues)

- `FBFiveGroupManager.swift`: Mimic move on suit shuffle + garble loop while active/stop on jumpscare (2.2.3 `oMimic_Step_0`); SleepyMoon fail+glitch+laugh on minigame disable (2.2.3 `oSleepyMoon_Draw_0`, simplified timing); Vlad&Clara TV switch+static on activation (2.2.3 `oVladClara_Step_0`, simplified; voicelines omitted). SunMoon/VIP left unwired (no concrete hook in simplified native behavior).
- Added/converted/registered `sfxMimicMove`, `sfxMimicGarble`, `sfxMinigameStartup`, `sfxMoonLaugh`, `sfxTV_SwitchOn`, `sfxTV_Static` (238 sounds total).

Build result: run `47709222565` on commit `7f9cff749b` **succeeded**; artifact `16012342377`, IPA `132,083,412` bytes unsigned.

### Latest code batch (Fredbear boss attack audio cues)

- `FBBossFredbearManager.swift`: window-attack static loop start/stop, non-final flash `sfxIgnitedFreddy_Hit1` + final repel `sfxIgnitedFreddy_Hit2`, claw door `sfxFredbearDoor` on spawn/stop on resolve (2.2.3 `oFredbearAttack_BackWindow_*/Claw_*`, simplified; no gain ramp/voicelines).
- Added/converted/registered `sfxPhonyBoss_WindowStatic`, `sfxFredbearDoor` (232 sounds total).

Build result: run `47708322140` on commit `0529d32adb` **succeeded**; artifact `16011982774`, IPA `130,588,300` bytes unsigned.

### Latest code batch (Phone Guy audio cues)

- `FBOfficeCharacterManager.swift`: ring on call start, click+stop-ring on mute, pickup on natural call end (2.2.3 `oPhoneGuy_Step_0/Draw_77`, simplified; call voice/music ducking not ported).
- Added/converted/registered `sfxPhonePickup` (230 sounds total).

Build result: run `47707469416` on commit `188db3bf86` **succeeded**; artifact `16011921083`, IPA `126,739,112` bytes unsigned.
### Latest code batch (Archie and Blank audio cues)

- `FBArchieManager.swift`: panel open/close/select + correct/win/fail cues (2.2.3 `oArchie_*`).
- `FBBlankManager.swift`: paper open/close + submit quality cues (2.2.3 `oBlank_*`, simplified).
- Added/converted/registered `sfxPaperFlip` (229 sounds total).

Build result: run `47688724138` on commit `0df0085f23` **succeeded**; artifact `16003829627`, IPA `126,668,518` bytes unsigned.

### Latest code batch (Endo Chase minigame)

- Added `App/Minigames/EndoChaseScene.swift` (2.2.3 `oMinigame_EndoChase_*`, `oEndoChase_Player/Enemy/Pellet/BonusCupcake/Hitbox`, minigame id 15): 19x21 maze extracted from `sEndoChase_MazeHitbox` frames, player movement, pellets/power pellets, 4 enemies with scatter/chase targeting, vulnerable/eaten/ghost-house cooldown, bonus cupcake, freeze frames, score/tokens/hi-score, win/reset/pause.
- Wired menu: `FBIntroScene` Endo Chase entry + `GameViewController` case 16 (office moved to case 17); added `sfxChildrenCheering` to ingest/manifest (24 sounds total).
- Simplifications: shape-based rendering (no 235 EndoChase sprites ingested), simplified enemy pathing/collision vs GML, no moon/trophy/carnie hooks, no minigame-window mouse gating.

Build result: run `47263446428` on commit `77913fed52` **succeeded**; artifact `15808161404`, IPA `19,199,326` bytes unsigned.

### Latest code batch (Trash Stacker minigame)

- Added `App/Minigames/TrashStackerScene.swift` (2.2.3 `oMinigame_TrashStacker_Create_0/Step_0/Draw_0/Other_10.gml`, minigame id 14): 10x40 board, 7-bag, SRS/180 kicks, hold, DAS/ARR/SDF, lock delay/resets, hard drop, T-spin/immobile spin detection, line clear scoring/attack/token/level/B2B/combo/all-clear, pause/death/reset.
- Wired menu: `FBIntroScene` Trash Stacker entry + `GameViewController` case 15 (office moved to case 16); added `sTrashStacker_Blocks` (8 frames) to ingest/manifest and `sfxBitCollect` to ingest/manifest (23 sounds total).
- Build fix: first build `47259196467` (`cb532cfdf0`) failed on `FBAudio.playSFX` no `volume` arg and `FBAssets.frame` missing `set:` label; fixed in `3a01c4fd44`.
- Simplifications: no minigame-window mouse gating (always active), touch/action mapping simplified (overlay tap-only; no held DAS on overlay buttons), moon/trophy/carnie hooks not ported.

Build result: run `47259939314` on commit `3a01c4fd44` **succeeded**; artifact `15805164125`, IPA `18,907,398` bytes unsigned.

### Latest code batch (DoofPix minigame)

- Added `App/Minigames/DoofPixScene.swift` (2.2.3 `oMinigame_DoofPix_Create_0.gml` / `Draw_0.gml`, minigame id 13): 10x10 picross; first click reveals row+column for free; left click chisels (wrong -> marked+penalty/freeze), right click marks/unmarks; solved awards `PointsLeft` tokens and hi-score; timer and visual points.
- Extracted 50 puzzle answer grids from 2.2.2 `sDoofPix_Puzzles_*.png` flat sprite exports (10x10, some sprites smaller padded to 10x10) and embedded as static puzzle data; no curated DoofPix sprite assets required.
- Wired menu: `FBIntroScene` DoofPix entry + `GameViewController` case 14 (office moved to case 15); added `sfxBitPunish`/`sfxTick` to ingest/manifest (22 sounds total).
- Build fix: first build `47255868587` (`fd72b9af70`) failed on `FBRenderer.stroke` wrong signature and `drawSolution` missing `context`; fixed in `8adb31fd89`.
- Simplifications: sDoofPix sprites not in curated manifest (placeholder shapes/colors/text), pointer interpolation approximated, right-click consume-once simplified, moon/trophy hooks not ported.

Build result: run `47256888769` on commit `8adb31fd89` **succeeded**; artifact `15805280613`, IPA `18,861,848` bytes unsigned.

### Latest code batch (Midnight Motorist minigame)

- Added `App/Minigames/MidnightMotoristScene.swift` (2.2.3 `oMinigame_MidnightMotorist_*`, `oMM_Car_*`): pointer-follow steering, brake/accelerate hold, lap scoring/combos, crash slowdown/reset, top/bottom lane car spawns, pause (minigame id 12).
- Wired menu: `FBIntroScene` Midnight Motorist entry + `GameViewController` case (office moved to case 14); added `sfxBitMotor` to ingest/manifest (20 sounds total); added minimal `FBAudio` looped-SFX/rate support.
- Simplifications: sMM sprites not in curated manifest (placeholder shapes/colors); button brake/accel latches clear each frame without pointer hold; moon/trophy hooks not ported.

Build result: run `47254180596` on commit `e104db2af2` **succeeded**; IPA `18,774,412` bytes unsigned.

### Latest code batch (Data-table jumpscare wiring + audit)

Small coherence batch for remaining data-table entries:

- Added jumpscareSet/manifest/ingest aliases for **Salvage (120, `sJumpscare_Salvage`)** and **Endo Chaser (154, `sJumpscare_EndoChaser`)** so data-table IDs resolve through `FBOfficeScene` without placeholder fallthrough to core jumpscares.
- Audited remaining ~52 behavior-unported entries: most are boss/shopkeeper/story/data-only (no normal office AI). PORT_PLAN next-batch text updated to reflect case-by-case feasibility/reclassification.

Build result: pending dispatch.

### Latest code batch (Felix + Phone Guy - simplified office characters)

`FBOfficeCharacterManager` ports two remaining data-table characters, simplified:

- **Felix (119, `oShaderTest` data / Endless debt challenge, 2.2.3 `AnimatronicData`/upgrade hooks)**: 6AM token-debt jumpscare hook. If Felix AI level is active and `state.tokens < 0` at 6AM, triggers jumpscare (`jumpFelix`/`sJumpscare_FelixTheShark`, placeholder until curated sprites are ingested). Full Endless/upgrade debt system is not ported.
- **Phone Guy (128, 2.2.3 `oPhoneGuy_*`)**: simplified nightly call indicator/mute state. Audio/subtitles are not wired; office HUD shows a `MUTE CALL` button while the call window is active (boss modes suppress). No jumpscare.

Wired into `FBOfficeScene`: configure/update, 6AM hook, HUD mute button/tap, jumpscareSet case 119. Manifest/ingest alias added for `jumpFelix`.

Build result: pending dispatch.

### Latest code batch (Fredbear boss attack - simplified)

`FBBossFredbearManager` ports the Fredbear boss attack (126 Psycho Foe Fredbear,
127 Phony Boss, 2.2.3 `oFredbear_*`, `oFredbearAttack_Claw_*`,
`oFredbearAttack_BackWindow_*`), simplified for native boss route 4 (`BossMode 3`):

- **Psycho Foe Fredbear (126) / Phony Boss (127)**: idle/windup attack cycle on boss
  route 4; chooses doorway claw or back-window attack when window is free. Claw books
  a free doorway and requires the matching door closed before kill timer; back-window
  books `windowOccupant` and requires flashlight aim flashes before kill timer. On kill
  triggers jumpscare through `FBOfficeScene.jumpscareSet` (`jumpFredbear`/`jumpPhonyBoss`,
  placeholder until curated sprites are ingested). No 3D rig, no audio, no full WarioWare
  microgame sequence; simplified office threat layer.

Build result: pending dispatch.

### Latest code batch (Happy Frog math tablet - simplified)

`FBHappyFrogManager` ports Happy Frog (59, 2.2.3 `oHappyFrog_*`, `oHappyFrogTablet_*`),
simplified math tablet; solve before kill timer; wrong submit reduces time; no 3D/audio.
**In progress? No.** Built successfully `47011703154`; Happy Frog removed from schedule-only list.

### Latest code batch (Schedule-only batch of 5 - Deedee + Rainbow + Ennard + HappyFrog + Orville)

`FBScheduleOnlyGroupManager` adds schedule-driven simplified animatronics
(2.2.3 source `oDeedee_*`, `oChicasMagicRainbow_*`, `oEnnard_*`, `oHappyFrog_*`,
`oOrville_*`): **Deedee 51**, **Chica's Magic Rainbow 52**, **Ennard 53**,
**Happy Frog 59**, **Orville 62**. Reads `FBNightSchedule`; no audio/3D rig; no full
mechanics yet. Build result: run `47009251524` on `5a7ca6e713` **succeeded**; IPA `3,561,529`.

### Latest code batch (Batch of 5 - Sun&Moon + VIP + Mimic + SleepyMoon + Vlad&Clara)

`FBFiveGroupManager` adds a combined **5-animatronic** batch (2.2.3 GML source
`oSunMoon_*`, `oVIP_*`, `oMimic_*`, `oSleepyMoon_*`, `oVladClara_*`), simplified:

- **Sun & Moon (70)**: simplified sun/moon alternation; no native blinds system.
- **Very Informative Pig (72)**: hourly token quota; `RealQuota`, `jumpscare_at_6AM`.
- **The Mimic (73)**: suit/camera shuffle + kill timer + lives; simplified no Data Diver UI.
- **Sleepy Moon (78)**: `moon_gain`, moon meter, disabled minigames; simplified no minigame integration.
- **Vlad & Clara (83)**: simplified active state; no native TV interruption.

Build result: run `47007305066` on commit `7196fb5207` **succeeded**; IPA `3,561,023` bytes unsigned.

### Latest code batch (Turnaround threats - Blank + Archie)

Combined two-group batch:

- `FBBlankManager` ports Blank (80, 2.2.3 `oBlank_*`, `oBlank_PaperStack_*`),
  simplified turnaround drawing pages; finish pages before 6AM; unrated at 6AM ->
  jumpscare. `jumpscare_at_6AM` wired.
- `FBArchieManager` ports Archie (81, 2.2.3 `oArchie_*`, `oArchie_Machine_*`),
  simplified Freddy-or-Not console; hidden answer, limited guesses; unsolved at 6AM ->
  jumpscare. `jumpscare_at_6AM` wired. No full gender/color/mechanics grid UI.

Build result: run `47005992121` on commit `7f3fc06ea0` **succeeded**; IPA `3,556,328` bytes unsigned.

### Latest code batch (Office crank threat - Jackie)

`FBJackieManager` ports Jackie (74, 2.2.3 GML `oJackie_*`), simplified for native:

- **Jackie (74)**: office crank threat; active kill timer, cranking slows it; repeated
  clockwise crank lowers Jackie/reduces progress; enough progress defeats her. No 3D
  sprites, no audio, no circular mouse drag/window reset; tap CRANK.

Build result: run `47003580071` on commit `899945a2e8` **succeeded**; IPA `3,544,581` bytes unsigned.

### Latest code batch (Camera ball threat - Spring-Bonnie)

`FBSpringBonnieManager` ports Spring-Bonnie (86, 2.2.3 GML `oSpringBonnie_*`,
`oSpringBonnie_Ball_*`), simplified for native:

- **Spring-Bonnie (86)**: camera collectible balls; collect to build `Ballz`, turn around
  and throw to lower aggro before kill timer. No 3D body/arm rig, no audio.

Build result: run `47002201231` on commit `0d653a180e` **succeeded**; IPA `3,542,022` bytes unsigned.

### Latest code batch (Window pizza threat - Glamrock Chica)

`FBGlamrockChicaManager` ports Glamrock Chica (69, 2.2.3 GML `oGlamrockChica_*`),
simplified for native:

- **Glamrock Chica (69)**: window occupant; requests random toppings. Turn around,
  assemble matching pizza (simplified tap topping + submit; no drag); correct -> satisfied
  leave, wrong -> jumpscare; kill timer -> jumpscare. No 3D pizza/audio.

Build result: run `47000338409` on commit `8f26e5e2b5` **succeeded**; IPA `3,537,263` bytes unsigned.

### Latest code batch (Turnaround task threat - Scraptrap)

`FBScraptrapManager` ports Scraptrap (63, 2.2.3 GML `oScraptrap_*`, `oControlPanel_*`),
simplified for native:

- **Scraptrap (63)**: back-office task panel; generated short/medium/long tasks. Finish
  all tasks before kill timer reaches night end; otherwise jumpscare. Simplified
  turnaround panel; tap to open/close and tap task to start; no 3D tablet slide/audio.

Build result: run `46999233306` on commit `77384090af` **succeeded**; IPA `3,531,277` bytes unsigned.

### Latest code batch (Doorway puppet threat - Captain Cobalt)

`FBCaptainCobaltManager` ports Captain Cobalt (76, 2.2.3 GML `oCaptainCobalt_*`,
`oCaptainCobalt_Puppet_*`), simplified for native:

- **Captain Cobalt (76)**: countdown spawns simplified puppet pirates at office doorways.
  Puppets build kill timer unless blocked by closed matching door. Flashlight (monitor
  down, aimed) stuns/flashes puppets; unblocked kill timer reaching zero -> jumpscare.
  No 3D rig, no audio, no secret puppet variants.

Build result: run `46994984792` on commit `0ff8de2ac7` **succeeded**; IPA `3,525,757` bytes unsigned.

### Latest code batch (Hallway/cam threat - The Reagent)

`FBReagentManager` ports The Reagent (84, 2.2.3 GML `oReagent_*`, `oWetFloorBot_*`),
simplified for native:

- **The Reagent (84)**: starts in Dining Room; when active, moves toward a hallway
  side. Camera rendering on CAM 2 (dining) or hallway CAM 4/5. Simplified WetFloorBot:
  tap-to-toggle left/right wet floor; correct side blocks approach, otherwise open
  matching door at kill time -> jumpscare. No 3D drag/audio fuzz.

Build result: run `46992545079` on commit `fc6be9d513` **succeeded**; IPA `3,520,733` bytes unsigned.

### Latest code batch (Doorway threat - Glamrock Freddy)

`FBGlamrockFreddyManager` ports Glamrock Freddy (66, 2.2.3 GML `oGlamrockFreddy_*`),
simplified for native:

- **Glamrock Freddy (66)**: approaches an available doorway, leans in with quips
  (timed simplification), then leaves if not interrupted. Closing the door on him while
  leaning in triggers a slam/Gregory jumpscare after a short delay; door is forced
  open/blocked during the hit state. Simplified: no 3D body rig or voice audio.

Build result: run `46987568885` on `1f81d6ad5e` was cancelled (infrastructure, no steps); re-dispatched same commit, run `46990096138` **succeeded**; IPA `3,517,689` bytes unsigned.

### Latest code batch (Office corner threat - Bon)

`FBBonManager` ports Bon (82, 2.2.3 GML `oBon_*`, `oBonZapper_*`), simplified for native:

- **Bon (82)**: aggro builds on a randomized schedule; at full activation he waits briefly then jumpscares. The back-office controlled-shock button (turnaround view) resets aggro before activation, or delays the active jumpscare. Zap lives are limited by night speedup. Bon is drawn as a simplified left-corner office placeholder with aggro bar; full 3D puppet rig is not ported.

Build result: run `46981124378` on commit `611155c128` **succeeded**; IPA `3,514,665` bytes unsigned.

### Latest code batch (Overlay threat - Freddy Frostbear)

`FBOverlayThreatManager` now includes Freddy Frostbear (65, 2.2.3 GML
`oFreddyFrostbear_*`), simplified for native:

- **Freddy Frostbear (65)**: periodic wind storms push the pointer/flashlight aim in a
  rotating direction and lower office temperature; snowflake particles are drawn as a
  screen overlay. No jumpscare (GML has none). Cursor push is applied to `lastPointer`
  and `flashlightAimX` instead of `display_mouse_set`.

Build result: run `46976417674` failed on `bee58855d2` (`lerp` missing in `FBOverlayThreatManager`); fixed in `8fbd03803d`, run `46978482249` **succeeded**; IPA `3,511,423` bytes unsigned.

### Latest code batch (Screen overlay threats - White Tiger, Doofas, Endoplush)

`FBOverlayThreatManager` ports three screen-overlay threats (2.2.3 GML
`oWhiteTiger_*`, `oDoofas_*`, `oEndoplush_*`), simplified for native:

- **White Tiger (77)**: timed screen-edge visual overlay (head/limbs) based on night
  progress; avoidance/visual annoyance, no jumpscare.
- **Doofas (79)**: cursor-following overlay that spawns popsicle/coin pickups; missed
  popsicles drain power, coin contact grants a token. Uses last pointer position.
- **Endoplush (90)**: cursor-chasing overlay; contact drains power with burnout/cooldown
  timing. Uses last pointer position.

Build result: run `46811035609` on commit `b5cb43a302` **succeeded**; IPA `3,508,725` bytes unsigned.

### Latest code batch (Hallway/door pressure - Big Top, Ralph)

`FBHallwayManager` ports two pressure threats (2.2.3 GML `oBigTop_*`, `oRalph_*`),
simplified for native:

- **Big Top (75)**: doorway pry state machine; occupies an available door side,
  escalates to attack, and must be pushed back by pressing the door button on that
  side before kill timer expires. Simplified visuals/timing.
- **Ralph (88)**: camera-path progression; watching his current camera freezes
  progress, reaching right door with door open triggers jumpscare, otherwise loops
  back. Simplified camera map/radar presentation.

Build result: run `46809794350` on commit `b335fcd7e9` **succeeded**; IPA `3,501,170` bytes unsigned.

### Latest code batch (Extra window threats - Roxy, Monty)

`FBExtraWindowManager` ports two window-occupant animatronics (2.2.3 GML
`oRoxy_*`, `oMonty_*`), simplified for native:

- **Roxy (67)**: window stare mechanic; satisfaction rises while looked at in office
  center view, rage rises when ignored/camera up; satisfied retreat or rage jumpscare.
  Uses `windowOccupant` slot and `flashlightAimX` center approximation.
- **Monty (68)**: window pose cycle; vulnerable pose requires flashlight to stun/retreat,
  missed vulnerable poses lead to jumpscare. Simplified pose timing/visuals.

Build result: run `46808822527` on commit `0471cc2931` **succeeded**; IPA `3,496,345` bytes unsigned.

### Latest code batch (Popup threats - Dreadbear, LolzHax)

`FBPopupThreatManager` ports two schedule-driven popup/window threats (2.2.3 GML
`oDreadbear_*`, `oLolzHax_*`), simplified for native:

- **Dreadbear (38)**: window-occupant state machine; when active, shows desired candy
  (left/right) and two candy bowls. Correct bowl clears the encounter; wrong bowl or
  patience timeout triggers jumpscare. Full IK arm rig is not rendered (simplified overlay).
- **LolzHax (39)**: delayed summon popup with 3 random inactive-character choices and
  10s auto-pick fallback; selection activates the chosen ID at LolzHax AI level. AI 21
  challenge path simplified to periodic summons.

Build result: run `46807745509` on commit `69d8f00347` **succeeded**; IPA `3,492,002` bytes unsigned.

### Latest code batch (Special threats - Lolbit, Nightmare Mangle, Yenndo, Bonnet)

`FBSpecialThreatManager` ports four animatronics (2.2.3 GML `oLolbit_*`,
`oNightmareMangle_*`, `oYenndo_*`, `oBonnet_*`):

- **Lolbit (25, schedule)**: schedule-tracked active state only; shop price modifier
  not wired because native shop is not ported.
- **Nightmare Mangle (49)**: vent-path progress toward jumpscare; audio lure sentinel
  (87,87) pushes progress back and disables lure on contact. Simplified NM lure button
  in camera HUD.
- **Yenndo (54)**: appears on camera-facing/monitor-flip transitions, timer to jumpscare
  unless player turns back or mask is used; cooldown applied on escape. Camera-facing
  approximated from `turnedAround`.
- **Bonnet (55)**: timed popup; grab/drag/throw pointer interaction; thrown offscreen
  clears attack timer. Drawn as simplified overlay/placeholder.

Build result: run `46805288277` on commit `f5ae330ca8` **succeeded**; IPA `3,483,144` bytes unsigned.

### Latest code batch (Schedule passive/overlay AI - Chipper, Rodney)

Extended `FBScheduleObjectiveManager` with two more FBNightSchedule IDs (2.2.3 GML
`oChipper_*`, `oRodney_*`):

- **Chipper (42)**: 6AM jumpscare hook wired (`jumpscare_at_6AM` if Lumber exists and
  not purchased). Native shop is not ported, so no Lumber object is spawned and the
  hook does not fire by default; state is ready for future shop wiring.
- **Rodney (46)**: passive office overlay state machine ported (movement/bounce/blink/
  quip-timer) without audio/subtitles; simplified draw layer uses placeholder sprite
  sets. No jumpscare.

Build result: run `46803037395` on commit `0373bc75a1` **succeeded**; IPA `3,477,957` bytes unsigned.

### Latest code batch (Schedule objective AI - Toy Freddy, Circus Baby, Malhare)

`FBScheduleObjectiveManager` ports three FBNightSchedule-driven objective actors
from the 2.2.3 GML (`oToyFreddy_*`, `oBaby_*`, `oBidybab_*`, `oMalhare_*`,
`get_toyfreddy_scores`):

- **Toy Freddy (6)**: compares `global.HiScores` against GML `get_toyfreddy_scores(AI)`
  targets each frame; timer-based minigames (0,4,7) use the `target > hi` rule,
  others `target < hi`. Beating the objective deactivates him; at AI 21 it rushes
  the clock toward 6 AM. If still active at 6 AM, `jumpscare_at_6AM()` fires.
- **Circus Baby (26)**: spawns `AI` Bidybabs across 8 cameras (4 slots each) on
  first active update; clicking a camera with a Bidybab removes one. Any remaining
  Bidybabs at 6 AM trigger `jumpscare_at_6AM()`.
- **Malhare (37)**: flip cap `ceil((35-round(AI/2))/NightSpeedup)`; monitor-up
  edge decrements `FlipsLeft`. At 0 with camera down, `disable_camera` equivalent
  forces monitor down. AI 21 caps to 1 flip and grants the GML camera-up power
  refund.
- Office wiring: 6AM objective check before night clear, cam-up hook, cam-up disable,
  Bidybab camera click, and CAM 7/flip HUD overlays. `FBGameState.hiScores` added
  (per-run `global.HiScores` defaults).

Build result: run `46801832986` on commit `ef12dd311b` **succeeded**; IPA `3,475,938` bytes unsigned.

### Latest code batch (Music Maniac finish rules)

`MusicManiacScene` now finishes the Carnie rhythm minigame rules ported from the
Hotfix 2.2.3 GML (`oCarnieMinigame_*`, `oMinigame_MusicManiac_*`,
`get_carnie_scores`) in the freshly decompiled source:

- Beat clock at `BPM = 150`; `CurrentBeat = TrackPos * (BPM / 60)`; notes scroll via
  `NoteOffset = (CurrentBeat - floor(CurrentBeat)) * 32`.
- Player presses set `BeatOffset = abs(CurrentBeat - floor(CurrentBeat) - 0.5)`; on-beat
  presses score toward `TargetScore`.
- The `oCarnieMinigame_Step_0.gml` win branch (score >= target) latches `targetHit` and
  pays the token prize through the shared token counter; `TimeLimit` expiry latches
  `minigameFailed`.
- HUD draws score-vs-target, timer, and fail state.

Build result: first dispatch for this batch (`46797344271`) failed on real compile
errors â€” `MusicManiacScene.score` was `Int` vs `targetScore` `Double`, and the Cupcake
Clicker had a missing `setHiScoreOverall` helper (signature added; first attempt used a
wrong argument label). Fix batch (`9ffc34057a`) re-dispatched one build
(`46798616402`) which **succeeded**; IPA `3,468,014` bytes unsigned.

### Latest code batch (FNAF-2 office group)

`FBWitheredAIManager` ports Toy Chica (8) with her cupcake, Withered Freddy (10),
Withered Bonnie (11), Shadow Freddy (17) and RWQFSFASXC (18). Toy Chica places a
cupcake on one of five office sight lines while the monitor is up; it must be
clicked before `15 - AI/2` seconds run out, and the mask slows the timer for
left-wall cupcakes. Withered Freddy walks the back wall, reverses when a closed
door or another doorway occupant blocks him, and builds a kill timer at an open
door. Withered Bonnie appears in the office with the monitor down and must be
covered by the mask until his 4 s stare ends; the office forces the monitor back
down while he is present. Shadow Freddy runs a one-shot power-out illusion that
lightens/flickers the office and blocks Withered Bonnie from entering. RWQFSFASXC
fades in and must be burned with the flashlight aimed at the left of the office
before Anger reaches 1. All five read `FBNightSchedule`, and kills route through
the office `jumpscareSet`. Body/jumpscare sprites and manifest aliases were added
for the group. The first dispatch built green (`36f6673a8f`).

Implemented layers:

| Area | State |
| --- | --- |
| XcodeGen + GitHub Actions IPA build | Ready |
| 60 Hz fixed-step loop, scene/action architecture | Ready |
| Save/load, settings, input bindings | Ported from `SaveData.gml` / `ControlsScript.gml` |
| Minigame registry | Ported from `MinigameData.gml` |
| Freddy / Golden Fazsweep board logic | Ported from GML semantics |
| Cupcake Clicker, Music Maniac | Minigame logics ported from GML semantics |
| Office loop (doors, monitor, power, temperature, clock) | `FBOfficeScene` |
| Camera feeds/radar/navigation | 8 feeds from `sCameraViews` |
| Persistent diagnostic log + in-game viewer | Added â€” âš™ â†’ Error Log |
| Animatronic data table | 145 entries from `AnimatronicData.gml` |
| Core animatronic AI | Freddy, Bonnie, Chica, Foxy, Golden Freddy |
| Vent animatronic AI | Toy Bonnie, Withered Chica, BB, JJ, Mr. Hippo, Lefty, Pigpatch, Nedd Bear |
| Window/flashlight wave | Endoskeleton, Withered Foxy, Jack-O-Bonnie |
| Nightly `ai_set` schedule | `FBNightSchedule` â€” nights 1â€“6, shared by all AI managers |
| Night 6 / boss route selection | `FBBossRoute` â€” routes 2/3/4, drain/brightness/frozen clock |
| Camera-puzzle AI | Ported â€” Mangle, Springtrap, Marionette, Music Man, Phantoms via `FBCameraManager` |
| Native mod support | Added â€” `FBModManager`, Mods UI, `config.sfb3` subset; built in `151587de6b` |
| Boss minigames (Happiest Day, Salvage, Fredbear) | Done â€” native scenes + office launch in `e40583b53f` |
| Other ~60 animatronics | Data-table only; behavior pending |
| Extended camera AI (35, 43, 45, 56, 71) | Done â€” `FBExtendedAIManager` in `5f94f21bc0` |
| Doorway/office illusion AI (34, 36) | Done â€” `FBRemainingAIManager` in `6a596604fa` |
| Window threat AI (44, 48, 58) | Done â€” `FBWindowThreatManager` in `235a6b9028` |
| Funtime/Ballora AI (27, 28, 29) + Helpy (30) timing | Done â€” `FBCircusAIManager` in `4e4af8a055` |
| Nightmare AI (21, 22, 23, 24) | Done â€” `FBNightmareAIManager` in `edf49912f1` |
| FNAF-2 office AI (8, 10, 11, 17, 18) | Done â€” `FBWitheredAIManager` in `36f6673a8f` |
| Schedule objective AI (6, 26, 37) | Done â€” `FBScheduleObjectiveManager` Toy Freddy, Circus Baby/Bidybabs, Malhare |
| Popup threats (38, 39) | Done â€” `FBPopupThreatManager` Dreadbear, LolzHax (simplified) |
| Extra window threats (67, 68) | Done â€” `FBExtraWindowManager` Roxy, Monty (simplified) |
| Hallway/door pressure (75, 88) | Done â€” `FBHallwayManager` Big Top, Ralph (simplified) |
| Screen overlay threats (65, 77, 79, 90) | Done â€” `FBOverlayThreatManager` Freddy Frostbear, White Tiger, Doofas, Endoplush (simplified) |
| Office corner threat (82) | Done â€” `FBBonManager` Bon aggro/shock reset (simplified) |
| Doorway threat (66) | Done â€” `FBGlamrockFreddyManager` Glamrock Freddy lean/slam (simplified) |
| Hallway/cam threat (84) | Done â€” `FBReagentManager` The Reagent + simplified WetFloorBot (simplified) |
| Doorway puppet threat (76) | Done â€” `FBCaptainCobaltManager` Captain Cobalt + flashlight stun (simplified) |
| Turnaround task threat (63) | Done â€” `FBScraptrapManager` Scraptrap task panel (simplified) |
| Window pizza threat (69) | Done â€” `FBGlamrockChicaManager` Glamrock Chica pizza (simplified) |
| Camera ball threat (86) | Done â€” `FBSpringBonnieManager` Spring-Bonnie balls (simplified) |
| Office crank threat (74) | Done â€” `FBJackieManager` Jackie crank (simplified) |
| Turnaround drawing threat (80) | Done â€” `FBBlankManager` Blank pages (simplified) |
| Deduction threat (81) | Done â€” `FBArchieManager` Archie Freddy-or-Not (simplified) |
| Room flow / night clear | Done â€” title, night intro, office night end, clear/game over in `e43b33c97e` |
| Audio | 247 curated sounds converted/registered; `FBAudio` + jumpscare scream mapping/wiring (incl. phantom 19), office fan/error/powerdown/window scare cues, Golden Freddy giggle, phantom monitor scare cue, Music Man cue/scratch/chuckle audio, Springtrap move, Mangle garble, camera-button click/zap/heater cues, cam switch, 6AM night-clear stopAll, core Freddy/Bonnie/Chica/Foxy move/block/growl/run cues, vent/window-threat cues, Toy Chica/Withered Freddy/Withered Bonnie cues, Plushtrap/Nightmarionne/Nightmare BB nightmare cues, Molten Freddy/Twisted Wolf/Jack-O-Chica/Funtime Freddy cues, Ballora/Funtime Foxy cues, Mr Hugs/Candy cues, Nightmare Bonnie/Foxy cues, vent animatronic voice cues, Scrap Baby/Popgoes/Sparky/MXES cues, Frostbear wind/Electrobab cues, Coffee/Foxy.EXE/DJ Music Man/Security/Animdude cues, Bonnet/Deedee/Orville/Dreadbear/Nightmare Chica/Shadow Freddy/Toy Freddy+Bidybab/Happy Frog/Doofas+Endoplush/Toy Chica cupcake+Ballora click/Nightmare Mangle/Grimm Foxy/RWQFSFASXC/Roxy+Monty/Big Top+Ralph/Glamrock Freddy+Chica/SpringBonnie+Reagent/Scraptrap+Captain Cobalt/Ignited Freddy+Trash Gang/Bon/Jackie/CMR+Ennard/Archie+Blank cues, minigame sfx; broader event coverage pending |

## 4. Repository layout

```text
project.yml                         XcodeGen spec; bundle version 2.2.2
PORT_PLAN.md                        Dependency-ordered queue and milestones
BUILD_LOG.md                        Append-only build history
.opencode/commands/                 /continue, /build, /handoff prompts
.github/workflows/build-ipa.yml     Manual unsigned IPA build
App/AppDelegate.swift               App entry
App/GameViewController.swift        Host, scene switching, save on resign
App/Info.plist                      UIRequiresFullScreen = YES
App/Engine/
  FBGameLoop.swift                  CADisplayLink, fixed 1/60 s steps
  FBScene.swift                     Scene protocol + FBAction
  FBRenderer.swift                  Pixel-oriented CGContext helpers
  FBAssets.swift                    manifest loader, placeholder frames, mod overrides
  FBSettings.swift                  Debug overlay toggles
  FBLog.swift                       Persistent info/warn/error + crash handler
  FBSaveData.swift                  Codable save models
  FBGameState.swift                 Live global.* runtime state
  FBMinigameData.swift              Minigame registry
  FBAnimatronicData.swift           145 animatronic entries (generated)
  FBNightSchedule.swift             Shared nightly ai_set table (nights 1â€“6)
  FBBossRoute.swift                 Night 6 / Custom route selection + rules
  FBAIManager.swift                 Core 5 animatronic state machines
  FBVentManager.swift               Shared 8-character oVentParent state machine
  FBWindowManager.swift             Window/doorway flashlight wave
  FBCameraManager.swift             Five camera-puzzle actors
  FBExtendedAIManager.swift         Scrap Baby, Sparky, Popgoes, Electrobab, M.X.E.S.
  FBRemainingAIManager.swift        Molten Freddy, Twisted Wolf
  FBWindowThreatManager.swift       Candy, Jack-O-Chica, Mr Hugs
  FBCircusAIManager.swift           Funtime Freddy, Funtime Foxy, Ballora, Helpy
  FBNightmareAIManager.swift        Plushtrap, Nightmare Fredbear, Nightmare BB, Nightmarionne
  FBWitheredAIManager.swift         Toy Chica + cupcake, Withered Freddy/Bonnie, Shadow Freddy, RWQ
  FBScheduleObjectiveManager.swift  Toy Freddy, Circus Baby/Bidybabs, Malhare, Chipper, Rodney
  FBSpecialThreatManager.swift      Lolbit, Nightmare Mangle, Yenndo, Bonnet
  FBPopupThreatManager.swift        Dreadbear, LolzHax
  FBExtraWindowManager.swift        Roxy, Monty
  FBHallwayManager.swift            Big Top, Ralph
  FBOverlayThreatManager.swift      Freddy Frostbear, White Tiger, Doofas, Endoplush
  FBBonManager.swift                Bon
  FBGlamrockFreddyManager.swift     Glamrock Freddy
  FBReagentManager.swift            The Reagent + WetFloorBot
  FBCaptainCobaltManager.swift      Captain Cobalt
  FBScraptrapManager.swift          Scraptrap
  FBGlamrockChicaManager.swift      Glamrock Chica
  FBSpringBonnieManager.swift       Spring-Bonnie
  FBJackieManager.swift             Jackie
  FBBlankManager.swift              Blank
  FBArchieManager.swift             Archie
  FBFiveGroupManager.swift          Sun&Moon, VIP, Mimic, SleepyMoon, Vlad&Clara
  FBScheduleOnlyGroupManager.swift  Rainbow, Ennard
  FBDeedeeManager.swift             Deedee
  FBOrvilleManager.swift            Orville
  FBHappyFrogManager.swift          Happy Frog
  FBMicMinigameThreatManager.swift Coffee, Animdude, Security, DJ Music Man, Foxy.EXE
  FBNightmareVariantManager.swift Nightmare finale, Nightmare Freddy/Bonnie/Chica/Foxy
  FBBossFredbearManager.swift     Fredbear boss attack (126/127, boss route 4, simplified)
  FBOfficeCharacterManager.swift  Felix (119) 6AM debt hook + Phone Guy (128) mute indicator (simplified)
  FBModManager.swift                Native mod scan, state and asset overrides
App/Scenes/
  FBIntroScene.swift                Menu
  FBOfficeScene.swift               Night loop + cameras + AI integration
App/Minigames/                      Fredsweeper, Cupcake, Music Maniac slices
App/UI/TouchOverlayView.swift       On-screen action buttons
App/UI/FBErrorLogViewController.swift  In-game log viewer
App/UI/FBModManagerViewController.swift  In-game mod list and toggles
Assets/manifest.json                Curated runtime asset index
Assets/Mods/                        Optional bundled mod slot (README only now)
Assets/Sprites/                     Curated PNG frames actually bundled
Assets/Sounds/                      OGG sources; no manifest sounds until converted
Scripts/
  export-port-assets.ps1            UMT CLI export recipe
  ingest-umt.ps1                    Copies curated frames + writes manifest
  ingest-mods.ps1                   Imports FB3-style mod zips/folders into Assets/Mods
  reformat-gml.ps1                  Generates GML_REPORT.md for reading
  github-auth.ps1                   Resolves gh path and existing login
  push-to-github.ps1                REST API tree/commit/push helper
  build-ipa.ps1                     Dispatch, poll, download one batch build
CREDITS.md                          Attribution and personal-use note
README.md                           User-facing status
AGENTS.md                           This file
```

`Assets/GML/` contains 3,391 copied GML files for local reference but is
**excluded from GitHub pushes** by `Scripts/push-to-github.ps1`. Do not remove
that exclusion or the push will upload thousands of blobs.

## 5. Source-of-truth GML export

Local export roots (source of truth):

```text
C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.2
C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.3
```

`frickbears3-4ld-v2.2.3` is the current source of truth for porting: it is the
freshly decompiled Hotfix 2.2.3 (`data.win` + `Export_Code`, exported 2026-12-01
via UndertaleModTool CLI `ExportAllCode.csx`; 3,391 GML files landed in
`Export_Code`). Port the 2.2.3 hotfix fixes from here. `frickbears3-4ld-v2.2.2`
remains the pre-hotfix baseline. Sprites/sounds exporters have not yet been run
for 2.2.3 (no `Open AI stuff` folder yet).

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
Export_Code/gml_Object_oMangle_Create_0.gml
Export_Code/gml_Object_oMangle_Step_0.gml
Export_Code/gml_Object_oPhantoms_Create_0.gml
Export_Code/gml_Object_oPhantoms_Step_0.gml
Export_Code/gml_Object_oMarionette_Create_0.gml
Export_Code/gml_Object_oMarionette_Step_0.gml
Export_Code/gml_Object_oMusicMan_Create_0.gml
Export_Code/gml_Object_oMusicMan_Step_0.gml
Export_Code/gml_Object_oSpringtrap_Create_0.gml
Export_Code/gml_Object_oSpringtrap_Step_0.gml
Export_Code/gml_Object_oCamButtonSpecial_Step_0.gml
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

For the `frickbears3-4ld-v2.2.3` decompile, the same `Export_Code` count (3,391
files) applies under `frickbears3-4ld-v2.2.3`; the texture/sprite/sound exporters
have not been run against 2.2.3 yet, so `Open AI stuff` is still 2.2.2-only.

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

`Scripts/push-to-github.ps1` uses the authenticated GitHub CLI session
automatically. It creates blobs, a tree, a commit, and moves
`refs/heads/main`; no local git repository is needed. `$env:FB_GH_TOKEN` is an
optional override for CI or recovery.

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\Scripts\push-to-github.ps1' `
  -SourceDir 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native' `
  -CommitMessage 'Describe the change'
```

Do not paste tokens into chat or put them in source control.

### 6.4 Build one batch

Run this after a coherent code batch, not after every small edit:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& 'C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\Scripts\build-ipa.ps1'
```

The script dispatches `build-ipa.yml`, waits for the run whose `headSha` matches
the current branch head, verifies success, and copies the IPA to
`build\artifact\Frickbears3Native.ipa`.

If the build fails, inspect the failed log:

```powershell
gh run view <run id> --repo Ouchtaken2/Thingamajiggy4444 --log-failed
```

Look for the first `error:` in the build steps.

### 6.5 Build and device-test policy

- Run one CI build per coherent code batch.
- Device testing is **not** required per batch. Sideload at the milestone gates
  listed in `PORT_PLAN.md`, or when touching input, rendering, audio, launch, or
  save migration.
- Do not build docs-only commits.
- Append every dispatched build to `BUILD_LOG.md`.
- A batch is not finished until `PORT_PLAN.md`, `AGENTS.md`, and `BUILD_LOG.md`
  are updated.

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
  the viewer with âš™ â†’ Error Log, or a two-finger double-tap if the overlay is
  hidden. `UIFileSharingEnabled` also exposes the file through the Files app.
  Use `FBLog.caught(error, context:)` for caught errors. Missing sprite frames
  now emit one `WARN` per logical key when the placeholder is first used.
- `FBLog.installCrashHandlers()` is called at app launch. It records uncaught
  NSExceptions before chaining to any previous handler.
- `FBAIManager` simulates only animatronic IDs `0â€“4`. All 145 entries exist in
  `FBAnimatronicData.swift`, but the rest need behavior objects.
- `FBNightSchedule.table` is the shared `ai_set` source from
  `oCamera_Step_1`, keyed `[night][wholeHour][animatronicID]`. All three AI
  managers read it; do not re-add private per-manager tables.
- GML `ai_set` only fires when the ID is in `global.AllTimeSalvages`, or on
  Custom/Endless. The native port treats every ID as salvaged, which is why the
  managers still merge the generic `ScheduleType == 0` ramp.
- `get_time()` is `floor(global.Timer + TimeOffset) / 60`, so the GML triggers
  land on exact seconds (30 s, 50 s, 60 s, â€¦). The native managers apply the
  whole hour bucket when `Int(timer / 60)` changes; sub-hour triggers are
  folded into their hour.
- `oCamera_Step_1` exits immediately when `BossMode != 0`, so normal animatronic
  AI never activates during a boss route. `FBOfficeScene` skips the three AI
  managers when `boss.isBossNight`.
- `FBBossRoute.resolve` maps `Route 2 â†’ BossMode 1` (Happiest Day),
  `3 â†’ BossMode 2` (Salvage), `4 â†’ BossMode 3` (Fredbear), and only on Night 6
  or Custom. Route 0/1 are normal office nights.
- `FBBossRoute.resolve` resolves `global.NightSpeedup` from the night:
  Endless â†’ 3, Custom â†’ `FBGameState.shared.nightSpeedup` (duration-scaled, set
  from the Custom Night duration selector), numbered/Fredbear handled
  separately. `FBBossRoute.nightLength` is `360 - (360 / nightSpeedup)`, and
  `FBOfficeScene` seeds `timer` and `state.progressToMake` from it.
- BossMode 1/2 freeze `global.Timer`/`global.Progress`; BossMode 3 advances the
  clock and uses `DrainRate = 2`. `state.drainRate` is the live value.
- BossMode 1 forces `global.BaseBrightness = 0.8` (0.5 once
  `global.BossPhase > 1`), disables doors/fan, and swaps the tablet for the
  handheld monitor. The boss minigame scenes themselves are not ported yet.
- `FBGameState.route` is persisted as `_Route`; boss route selection reads it at
  office init. There is no route-picker UI yet.
- `sCameraViews_0â€¦7` map to the native zero-based camera array.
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

Camera-puzzle notes:

- `FBCameraManager` is the **fifth** AI manager. IDs are Mangle 9, Marionette 16,
  Phantoms 19, Springtrap 20, Music Man 31. Like the other managers it reads
  `FBNightSchedule`; never give it a private `ai_set` table. The office skips it
  on boss nights along with the other three managers.
- `FBGameState.savedCam` mirrors `global.SavedCam` and is **one-based**.
  `oCamButton_Step_0` writes the *newly selected* camera into it, and
  `oCamera_Step_0` restores it when the monitor goes down. `cycleCamera()` in
  the local office code updates it after changing `state.cam`; Mangle skips it
  when choosing a hiding spot.
- `FBCameraManager.marionetteCamera` is `5` because GML CAM 6 is native index 5.
  The `FBCamera` enum names at indices 5/6 are swapped relative to the GML feed
  order, so do not use `.kitchen` for the music-box reset button.
- Phantom `currentCams` is indexed by **one-based camera number**; the value is
  a phantom id in `0...6` (`0` = none). The jumpscare sheet packs six triples
  into 18 frames, so the index is `phantomID * 3 + animationFrame`.
- Music Man AI `21` is the mute sentinel; the actor stays idle. Audio is not
  wired yet, so cues are visual only. Music Man never jumpscares.
- `FBOfficeScene` now has a `gameOver` latch: the first jumpscare freezes the
  office and shows a game-over panel until the host menu opens a fresh Night
  Shift scene. This replaces a restarted jumpscare animation.
- `Scripts/push-to-github.ps1` uploads **every file** under `-SourceDir`. For a
  docs-only push, point `-SourceDir` at a temp folder containing only the docs
  you want to change; the Git Data `base_tree` keeps all other repo files.
- Do not name a local `FBCamera` value `camera` inside `FBOfficeScene`; it
  shadows the `FBCameraManager` property and failed CI once. Use `feed` for the
  camera feed enum.

Funtime/Ballora notes:

- `FBCircusAIManager` runs Funtime Freddy 27, Funtime Foxy 28, Ballora 29 and
  Helpy 30. It books `state.doorOccupant` for Funtime Freddy, so do not let
  another manager occupy the same side at the same time.
- Funtime Freddy's GML waits in *frame* units (`Frame += 1/60` per step); the
  native port advances `frame` by `dt` in seconds instead, so thresholds are
  divided by 60. Do not mix the two units in a later edit.
- Funtime Foxy's `Showtime` is compared against `global.Timer` seconds; native
  code uses `state.progress`. The block requires the **right** door (`doors[1]`)
  and `delay_showtime` rounds to 15 s with a 405 s ceiling, matching GML.
- Ballora's `SliceLocations` is indexed by **one-based** GML camera number
  (`1...8`, index 0 unused). `clickBallora(gmlCam:)` expects `state.cam + 1`.
  Four slices spawn at once; clearing all four stops the warning and timer.
- Helpy (30) only has cadence parity; there is no native pop-up window system
  yet, so no UI effect is expected. Helpy never jumpscares.
- No jump-scare key exists for Helpy; `jumpscareSet` only maps 27/28/29.

Nightmare notes:

- `FBNightmareAIManager` runs Plushtrap 21, Nightmare Fredbear 22, Nightmare BB 23
  and Nightmarionne 24. It reads `FBNightSchedule` like every other manager and
  routes kills through the office `jumpscareSet`.
- Plushtrap's `mode` is `Wait`, `WaitForFlip`, `Window`, `Door` or `KILL`. He
  only commits after a monitor flip; while in `Door` he is scared by a
  flashlight aim with `400 < abs(flashX) < 620` and a sign matching
  `-side`. A wrong-side flash or the wrong door state starts `KILL`. The draw
  layer scales the 1440-wide GML projection by `640 / 1440`.
- Nightmare Fredbear has a single `level`; `fredbearJawLevel` is
  `pow(level, 1.5)` and the jaw overlay is drawn over the active camera feed.
  Office temperature is the input, so do not add a private temperature copy.
- Nightmare BB stores a **one-based** GML camera in `camera` and
  `previousCamera`. `clickNightmareBB(gmlCam:)` expects `state.cam + 1`. He
  spawns on a camera change while the monitor is up, starts with ten clicks,
  and the office only forwards clicks inside the monitor zone; the GML hit box
  is `mouse_in_zone(240, 32, 400, 300)`.
- Nightmarionne picks `side` (`-1`/`1`) at reset, descends while the player
  looks toward that side with the cameras down, and jumpscares once
  `aggro > 1`. `headState` 0 is the visible face, 1 the hidden face; the native
  draw layer uses index 2 when `lookedAt`.
- `jumpscareSet` maps 21 `jumpPlushtrap`, 22 `jumpNightmareFredbear`,
  23 `jumpNightmareBB`, 24 `jumpNightmarionne`.
- Plushtrap and Nightmarionne draw in the office layer; Nightmare BB draws on
  his stored camera feed and gets a `radarNightmareBB` radar icon.

FNAF-2 office group notes:

- `FBWitheredAIManager` runs Toy Chica 8, Withered Freddy 10, Withered Bonnie 11,
  Shadow Freddy 17 and RWQFSFASXC 18. It reads `FBNightSchedule` and routes kills
  through the office `jumpscareSet` (`8/10/11/18`; Shadow Freddy has no
  jumpscare). The office skips it on boss nights with every other AI manager.
- Withered Freddy's `Autoblock` uses `doorway_available()` with its default
  `arg1 = true`, so a closed door is **not** an autoblock: closed doors flip
  direction, reset `Frame = -580`, set `Delay = 60` and award a token. Only
  another doorway occupant produces the 30-frame autoblock and skips the token.
  Do not simplify this to `closed || occupant`.
- Freddy walks `frame -580 â†’ 460` at `lerp(0.5, 1.5, ai/20)` per 1/60 s and kills
  after `lerp(180, 90, ai/20)` frames at an open, unoccupied door. Draw X is
  `1344 + Direction * Frame / 2`; `FBRenderer` mirrors the limb sprites for the
  left walk.
- Toy Chica's five cupcake X values come from `oWall_Create_0`
  `ToyChica_CupcakePositions` (`10, 93, 723, 1100, 1402`) plus the `+576` spawn
  offset. `CupX < 1088` is the left wall, `> 1600` the right wall; only
  cupcakes with `1344 - x > 300` get the mask timer bonus.
- A cupcake is only clearable while `mode == "Wait"`; clicking starts the
  30-frame fade-out (`image_alpha = 2`). The GML kill check is
  `ceil(DeathTimer) == 0`, and the timer drains twice as fast with the monitor
  up.
- `FBOfficeScene` passes `nightmarionneSide` and `mrHippoInOffice` into the
  manager so `oToyChica_Step_0` can reroll occupied cupcake slots. The side
  comes from `nightmares.nightmarionne`, Mr Hippo from
  `vents.actors[32]?.mode == "Office"`. ID 82's avoidance loop is not ported
  because ID 82 has no native actor.
- Withered Bonnie's `Attack` lasts 4 s only while the monitor is down. Exposure
  accrues one frame per step when neither the mask nor the monitor is up, and
  the jump fires if it exceeds `lerp(120, 60, ai/20)`. The manager calls
  `onCameraBlocked` every frame the monitor is open, standing in for
  `disable_camera(1/30)`.
- Shadow Freddy is a one-shot actor: `oShadowFreddy_CleanUp_0` destroys it after
  the power-out, so `finished` latches for the night. While `PowerOut`,
  `shadowLightOverride` replaces the office's private brightness; do not add a
  second brightness field.
- RWQ's flash test is `abs((1344 + state.flashlightAimX) - 1100) < 256` with the
  monitor down and not turned around. `Anger` starts at `-0.5`, drains by
  `FlashlightPower / 180` per frame while flashed, and rises by
  `((1 + AI/10) / 3) * (1 + max(0, temperature/20)) / 1200`; at `>= 1` it
  jumpscares.
- `FBRenderer.draw(_:in:alpha:flippedHorizontally:context:)` mirrors Withered
  Freddy's limbs. `FBWitheredAIManager.Part` rects are native 640Ã—360 logical
  coordinates using the 832-origin projection
  (`(gmlX - 832) * 640/1024`), not the older `640/1440` scale.

### Latest code batch (Custom/Endless night scaling)

`FBBossRoute.resolve` now resolves `global.NightSpeedup` from the night being
played: Endless nights use 3, Custom nights read the duration-scaled value from
`FBGameState.shared.nightSpeedup`, and numbered nights use 1 (unless the
Fredbear boss route forces 3). `FBBossRoute.nightLength` is
`360 - (360 / nightSpeedup)`, and `FBOfficeScene` seeds the office timer and
`state.progressToMake` from it, so scaled nights end at the right wall clock.

`FBGameViewController` gained `startCustomNight()` (`global.Night = "Custom"`,
`NightSpeedup = 6 / duration`, default duration â†’ 6 min) and
`startEndlessNight()` (`global.Night = "Endless"`, `NightSpeedup = 3`), both
handing off to the night intro. The title scene now lists `Custom Night` and
`Endless Night` entries that drive those handlers.

Night-clear progression in `FBGameViewController.nightCleared` was re-keyed off
`FBNight`: story nights advance `.number(n) â†’ .number(n + 1)` and finalise past
night 6; `Endless` and `Custom` stay in mode nights (rounds / challenge repeats).
Boss route content and custom-night challenge AI overrides remain pending.

Native mod notes:

- `FBModManager.shared` scans `Assets/Mods` in the bundle and
  `Documents/FB3Mods` in the Files app. It creates the Documents root on scan.
  User-installed mods stay outside the signed IPA.
- `config.sfb3` may contain JavaScript-style comments; `stripJSONComments()`
  handles them. `folder`, `thumbnail` and `requiredFiles` are read. A scalar
  string in `requiredFiles` is accepted as a one-item array.
- `fb3-native.json` is the explicit mapping layer. Keys are `sprite:<set>`,
  `sprite:<set>:<frame>`, `room:<id>` or `sound:<id>`; unprefixed keys are
  sprite sets. Values are paths relative to the mod folder, and an array maps
  successive frames. Earlier mods in the priority list win.
- Heuristic skin overrides only cover native sprite sets listed in
  `FBModManager.nativeSetsByAnimatronicID`. Folder prefixes are one-based GML
  IDs, so `55_Bear5_Updated` targets zero-based ID 54. Yenndo has no native AI
  or sprite set yet, so explicit mappings to existing sets (for example
  `tiles`) are required for that sample to change rendering.
- `data.win`, `.xdelta` and `Audiogroup*.dat` are detected and reported, never
  executed. OGG files are kept as references; iOS needs CAF/M4A for playback.
- Mod state lives in `Documents/fb3-mods.json`. Toggling or reordering calls
  `FBAssets.shared.clearCache()`; `FBAssets.frame()` checks overrides before
  the bundled manifest and falls back to the pink placeholder if a mapping is
  wrong.
- Do not use `guard` as a Swift enum case either (`FBModKind.customGuard` is the
  safe name). The first mod build failed on `case guard`.
- Keep `.ps1` files ASCII or write them with a UTF-8 BOM. Windows PowerShell 5.1
  read the em dash in `ingest-mods.ps1` as ANSI, which produced a smart quote
  and broke parsing; it is now a plain hyphen.

## 8. Recommended next work queue

`PORT_PLAN.md` is the authoritative, dependency-ordered queue. The current next
batch is:

1. **Audio event wiring (Phase 5)**: expand `FBAudio` coverage to office/minigame/boss
   events using converted manifest sounds; convert/register additional curated sounds
   from export as needed.
2. **Minigame/boss fidelity (Phase 4 follow-up)**: normal registry minigames 0-15 are now native; Foxy.EXE (666) remains special office-threat case. Next: improve fidelity where GML evidence is clear (Endo Chase sprites/enemy AI, Trash Stacker touch/DAS, DoofPix sprite art, etc.) or move to audio/boss polish.
3. **Boss/minigame fidelity**: refine Happiest Day, Salvage, Nightmare and
   simplified animatronic behaviors where GML evidence is clear.
4. **Custom-night challenge/content**: wire challenge AI overrides and missing content.
5. **Device validation**: only at the milestone gates in `PORT_PLAN.md`.

## 9. Verification checklist for each batch

- [ ] Swift source added/changed with GML source noted in a comment.
- [ ] Curated assets added to `Scripts/ingest-umt.ps1` and re-ingested.
- [ ] `Assets/manifest.json` contains the new logical keys.
- [ ] `Scripts/push-to-github.ps1` still excludes `Assets/GML`, `build`, and
      `Payload`, and still includes `Assets/Sprites`.
- [ ] Push creates a new commit on `main`.
- [ ] One workflow build is dispatched for the code batch and reaches
      **completed / success**.
- [ ] Artifact downloaded and IPA size is plausible.
- [ ] `PORT_PLAN.md`, `AGENTS.md`, and `BUILD_LOG.md` are updated.
- [ ] `README.md` status table updated if a layer moved from pending to done.
- [ ] Device testing was not requested unless this batch crossed a milestone
      gate or touched input, rendering, audio, launch, or save migration.
- [ ] Any exposed token is revoked, not reused.
- [ ] Docs-only commits did not trigger a build.

## 10. 2.2.3 hotfix changelog assessment (game update 2.2.2 -> 2.2.3)

- Hotfix 2.2.3 (GAMEPLAY): right-TV camera feed bug; window blinds hitbox shrink;
  Foxy anticheese token bug; Mangle instant jumpscare on AI jump-in;
  Ennard static cue; Bonnet/Happy Frog layering; Dreadbear bowl gating;
  Helpy popup priority; Mimic static; DJ Music Man music softlock;
  Foxy.EXE softlocks/shop replacement; Ralph layering; minigame camera font;
  Endo Chase reset payout; 4LD shop crash; Ultra Picker; animatronic-selection
  crash; Upgrade Cadet dialogue; Nightmare jumpscare crash; Salvage sprite phase;
  Foxy.EXE theme loop disable; typos; Foxy.EXE easter egg.
- Hotfix 2.2.3 (MODDING): custom-guard receive dialogue; Tipsy Tapper patron order;
  developer skin-reset feature; MXES/Monty/Blank custom jumpscare crashes;
  Scraptrap short tasks + computer-screen sprites; Glamrock Chica toppings;
  Happy Frog `voc_solved` rename; Blank template fix; modded gallery skip bug;
  Vlad & Clara TV animations in gallery.

Assessment: fixes inside already-ported office/camera layers (TV feed effect,
window blinds hitbox, layering, Dreadbear bowl gating, Mangle jumpscare) could
in principle ship as a small patch batch, but any real code change still requires
one full CI IPA rebuild by project policy; fixes in unported systems (audio, Foxy.EXE,
Endo Chase, custom-guard dialogue, mod gallery) are out of scope until those layers
land.

With the Hotfix 2.2.3 decompile now complete (`C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.3`,
`Export_Code` with 3,391 GML files exported 2026-12-01 via UndertaleModTool CLI),
the ported-layer hotfix fixes can be implemented directly against the 2.2.3 source.

### Latest code batch (Custom-night content AI - minigames + Nightmare)

`FBMicMinigameThreatManager` ports five custom-night office minigame threats from
the 2.2.3 export:

- **Coffee (40, `oCoffee_*`)**: pong math tablet. Pointer moves the paddle; a missed
  ball drains office power (`state.drainPower(100)` -> -999 sentinel).
- **Animdude (41, `oAnimdude_*`)**: simplified platformer window; tap to jump over
  scrolling obstacles; lost lives end in a jumpscare.
- **Security (50, `oSecurity_*`)**: simplified RPG mini battle (FIGHT/HEAL commands,
  enemy attack timer, death -> jumpscare).
- **DJ Music Man (87, `oDJMusicMan_*`)**: simplified rhythm door sequence; score ->
  token prize; failure counter -> jumpscare.
- **Foxy.EXE (89, `oFoxyEXE_*`)**: glitch-screen fake anomalies; aggro rises at 3
  live fakes, kill at aggro >= 1.

`FBNightmareVariantManager` ports the Nightmare finale and FNAF-4 office variants
from the 2.2.3 export (boss route / roster only):

- **Nightmare (121)**: temperature-overflow finale; temperature >= 40 -> jumpscare.
- **Nightmare Freddy (122)**: Freddle latch timer; flashlight aim window kills it.
- **Nightmare Bonnie (123)**: hallway descent; flashlight aimed at the commit side
  before the kill timer repels or jumpscares.
- **Nightmare Chica (124)**: window head-turn mask cue; accumulate while turned and
  mask down, jump after the timeout.
- **Nightmare Foxy (125)**: countdown -> mask or jumpscare.

`FBOfficeScene` wires both managers: tap routing (`handleTap`) for minigame overlays,
draw layers (`drawMinigameThreats`, `drawNightmareVariants`), and `jumpscareSet` cases
for IDs 41/50/87/89/121/122/123/124/125. All of these are simplified: no 3D rig, no
audio, no full minigame fidelity; the next batches should refine them before device
testing.

Build fix round for this batch: the first dispatch (`47188878027`) failed on real
compile errors in `FBOfficeScene` - `UIColor(white.withAlphaComponent(...))` (undefined
`white`), unlabelled `CGRect(x:y:640,360)` calls, a stray `CGFloat(...)` argument in the
Security enemy bar, and a missing `nightmareFreddyActive()` manager method (real API:
`nightmareFreddyFlashActive()`). Fix commit `840c2a0b90` resolved those; the retry
dispatched before that fix landed (`47190542505`) re-failed on the same errors; fix round 2
(`9bc49805cf`) removed the remaining invalid `UIColor(turn ? ...)` initializer. Final
green build: run `47198498235`, commit `9bc49805cf`, artifact `15771761598`, IPA
`3,598,013` bytes unsigned. A retry dispatched afterwards failed on macOS runner infra
("job was not acquired by Runner of type hosted") before compiling; the green run above is
the authoritative build for this batch.







