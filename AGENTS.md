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

- Last code commit built: `f764fa7b11` (Round 4 B5 timed `audio_group_set_gain`, `FBAudioGroupFade`, `durationMilliseconds`, `updateAudioGroupGains`, `SoundEffects`, `Music`, `JumpScreams`, `Voicelines_*`, `SOUND_*`, `set_audio_volumes`, `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_*`)
- Latest repo commit may be a docs-only commit after that.
- Successful workflow run: `48895055688`
- Artifact: `Frickbears3Native-IPA` (`16580261265`)
- Artifact page:
  `https://github.com/Ouchtaken2/Thingamajiggy4444/actions/runs/48895055688/artifacts/16580261265`
- Local IPA:
  `C:\Users\coolt\OneDrive\Documents\Default Project\Frickbears3Native\build\artifact\Frickbears3Native.ipa`
- Local IPA size: `250,969,339` bytes (unsigned).
- IPA is unsigned and needs Sideloadly.
- Progress: **~82%** (48/55 tracked PORT_PLAN items Done; 1 Active, 6 Pending, 0 Blocked; 72/145 animatronic IDs have behavior, Helpy timing-only; remaining 73 data-table entries audited as boss/shopkeeper/story/data-only, not normal office AI).
- Durable roadmap: `PORT_PLAN.md`
- Append-only build history: `BUILD_LOG.md`
- Repeatable commands: `/continue`, `/build`, `/handoff`

### Previous round - DJMM `oDJMusicMan` physical-hands + audio 5-batch

- **Batch 1 `oLaserDoor`.** `2bbc452e0d`, run `48452967422`, artifact `16358350500`, IPA `150,455,106`. `laserDoor`, `laserDoorTimer`, `YOffset=201`, `setDJMusicManLaserDoor`, `drawDJMusicManLaserDoor`; `Attacking` applies `oLaserDoor` before `Prying`. GML `oLaserDoor`, `oDJMusicMan_Step_0`. Laser visuals are native translucent shapes; original `oLaserDoor` sprite was not bundled.
- **Batch 2 `RhythmBar`.** `af0c4c45ef`, run `48453440589`, artifact `16356804010`, IPA `150,455,055`. `barOffset`, `showBar`; `barOffset += ((showBar ? 0 : -64) - barOffset)/5`; `SOUND_Win` `showBar=false`. GML `oDJMusicMan_RhythmBar_Draw_77`, `Step_1`. Original `sDJMM_NoteBar` / `sDJMM_Notes` rendering remains simplified.
- **Batch 3 `Remove` + `CleanUp`.** `293d3aee2d`, run `48454017335`, artifact `16357607575`, IPA `150,455,306`. `Remove` `prying=false`, `yOffset += ySpeed`, `ySpeed -= 1.25`, `size -= size/50`; replace `removeTimer=30`; `Remove` reached on `Completed`; check `!SOUND_BeatEnd`, `round(barOffset)==-64`, `BarOffset`; `cleanUpDJMusicManPhysicalHands`. GML `RhythmBar` `Completed`. `SOUND_BeatEnd`, `SOUND_Win`. GML `oDJMusicMan_RhythmBar_Step_1`, `oDJMusicMan_CleanUp_0`.
- **Batch 4 `HandL` + `HandR` + `Head`.** `ffdd186cb1`, run `48454490186`, artifact `16357069366`, IPA `150,455,032`. `djMusicManHand`, `djMusicManHead`; `image_index`, `image_angle`; flush native `x`,`y`, `handY`, `leftX`, `rightX`; `image_xscale`, `image_yscale`, `SOUND_*`. Original 3D `x`,`y`, sprite scaling, rendering/color/layer projection remains simplified; source `x`,`y`, `HandL`, `HandR`, `Head` checked. GML `oDJMusicMan_Step_0`, `oDJMusicMan_Head_Step_0`, `SurfaceHandling`.
- **Batch 5 `SOUND_*` + `reverb_sound` + `simple_sound`.** `3c87b2652b`, run `48456568417` success, artifact `16358902612`, IPA `150,457,875`. `FBAudio.playSFX` `pan`; `playSFXReverb` `reverbSize`, `reverbMix`, `reverbGain`, `AVAudioEngine`, `AVAudioPlayerNode`, `AVAudioUnitVarispeed`, `AVAudioUnitReverb`, `AVAudioUnitEQ`, `reverbEngines`, `stopAll`. `SOUND_Creak` `simple_sound` `rate`,`volume`; `SOUND_Appear`, `SOUND_Slam`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Win` `reverb_sound` `reverbGain`,`reverbSize`,`reverbMix`; `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`. `SOUND_BeatEnd` `volume=0.5`; `SOUND_BeatEnd`->`SOUND_Win`. Failed attempt `48456389018` `AVAudioUnitReverb.Preset`; fixed type `AVAudioUnitReverbPreset` in `3c87b2652b`. Simplified preset reverb, not GM `Reverb1`; `SOUND_Creak` `simple_sound` output gain `2` clamped; positional `arg1`,`arg2`,`pan` simplified. GML `reverb_sound`, `simple_sound`, `oDJMusicMan*`. No new sounds; 271 remain.
- **Still simplified / not added.** `KillTime`, `YStretchSpeed` unread; no per-instance `skin_sprite` deletion; shared `FBAssets` frames; `SavedMusicLevel`, `audio_sound_gain(global.Music)` gain fade, `reverb` bus reuse, reverb completion cleanup, `pan` positional mapping, `Completed` separate from `cleared`, `image_xscale`, `image_yscale`, original 3D projection. `oLaserDoor`, `RhythmBar`, `Remove`, `CleanUp`, `SOUND_*`, reverb/positional effects now partially wired, not full parity.

### Previous round - Core audio matching 5-batch

- **Batch 1 Freddy `SOUND_*`.** `d7bae3ff93`, run `48467341173`, artifact `16364279139`, IPA `150,458,012`. `SOUND_Laugh1`, `SOUND_Laugh2`, `sfxSteps`, `sfxBlock`, `sfxFreddyLaugh2`, `sfxFreddyLaugh1`. `sfxSteps` `.5`,`.5`,`1`; `SOUND_Laugh2` `sfxFreddyLaugh2` `volume=.8`; `sfxBlock`. `SOUND_Laugh1` not registered; `pan`, `arg1`,`arg2`, `priority`, `rate`, `offset` remain simplified. GML `oFreddy_Step_0`, `oFreddy_Create_0`, `SimpleScripts`. No new sounds.

- **Batch 2 Bonnie + Chica `SOUND_*`.** `0af0f488ed`, run `48468052273`, artifact `16364781357`, IPA `150,458,015`. Shared `updateWalker`. `SOUND_Steps`, `SOUND_Growl`, `sfxSteps`, `sfxBlock`, `sfxGrowl`, `Blocked`, `Kill`. `sfxSteps` `ShowStage=.5`, `DiningArea=.75`, `Hallway=1`; `sfxGrowl volume=1`; `sfxBlock volume=1`; `Blocked` + `Kill`. `SOUND_Growl` per-instance `Growl`, `audio_stop_sound`, `arg1`,`arg2`,`priority`,`pan`,`rate`,`offset`, `Side`, `SOUND_*` variants simplified. GML `oBonnie`, `oChica`, `SimpleScripts`. No new sounds. Invalid pre-CI `4f3c38f75e` superseded; not built.

- **Batch 3 Foxy `SOUND_*`.** `b61497370d`, run `48468628480`, artifact `16365621897`, IPA `150,458,018`. `updateFoxy`. `SOUND_Run`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_*`, `sfxFoxyRun`, `sfxBlock`. `SOUND_Run` `sfxFoxyRun volume=1.5`; `sfxBlock volume=1`. `sfxBlock`, `sfxFoxyRun` registered. `SOUND_Blocked` contents `voc_Foxy_Blocked1`,`voc_Foxy_Blocked3`; `SOUND_BlockedRare` `voc_Foxy_Blocked2`; `SOUND_Anticheese` `voc_Foxy_CamCheese`; none registered. `Phase`, `Mode`, `Side`, `Wait`, `Run`, `Blocked`, `Kill`, `FreezeFrames`, `CheeseConditions`, `Anticheese`, `PowerDrain`, `TimeSinceFlipped`, `oLaserDoor`, `oMarionette`. `arg1`,`arg2`,`priority`,`pan`,`rate`,`offset`, remaining `SOUND_*` simplified. GML `oFoxy_Step_0`, `oFoxy_Create_0`, `SimpleScripts`. No new sounds.

- **Batch 4 Office `sfxDoor`.** `4f521e85c3`, run `48469254188`, artifact `16363734050`, IPA `150,458,010`. `FBOfficeScene`. Left/right `oCamera_Step_0` `sfxDoor`. `rate` `1/1.1` `global.Doors[n]`, `pan -.4/+.4`, `volume=1`. `sfxDoor`, `sfxError`, `arg1`,`arg2`, `arg4`, `arg5`, `arg6`, `priority`, `offset`, `oLaserDoor`, `BossMode`, `Tools.Doors`, `DoorSpeed`, `Bounce`, `Side`. `sfxError` blocked paths already present. `powerdown`, `disable_doors`, `Lockdown`, power-out `sfxDoor`, remaining `simple_sound`, `reverb`, `pan`, `pitch`, `SOUND_*` simplified. GML `oCamera_Step_0`, `SimpleScripts`, `oDoor`. No new sounds.

- **Batch 5 Music Man `SoundLibrary`.** source `e52dc18062`, built `headSha=30a9b767f5`, run `48469917197`, artifact `16365723905`, IPA `150,457,970`. `FBCameraManager`. `oMusicMan_Create_0`, `oMusicMan_Step_0`, `SoundLibrary`, `add_sound`, `ChosenSound`, `AudioLength`, `AudioPitch`, `AudioGain`, `SoundMax`, `PlayingSound`, `SOUND_Fakeout`, `SOUND_Laugh`, `Chuckle`, `Silencer`. `Cue` `sound`,`length`,`rate`,`volume`; FBAudio `playSFX` `rate`,`volume`. `sfxPhoneRing`, `sfxSteps`, `sfxGrowl`, `sfxEndoCreak`, `sfxFoxyRun`, `sfxFreddyLaugh2`, `sfxGoldenFreddyGiggle`, `sfxBlock`, `sfxKnocking`, `sfxDiscordPing`, `voc_ToyBonnie_OhSecurityGuy`, `voc_BB_Hi`, `voc_JJ_Hello`, `sfxMoltenFreddyClatter`, `sfxClatter`, `sfxWindowScare`. `SOUND_*`, `sfxRecordScratch`, `audio_play_sound`, `audio_stop_sound`, `audio_is_playing`. `sfxFan`, `SOUND_Fakeout`, `UseCustomSounds`, `Silencer`, `AI==21`, per-instance `PlayingSound`, `HippoSound`, `pan`, `arg1`,`arg2`, `priority`, `offset`, `SavedMusicLevel`, `audio_sound_gain`, `Chuckle`, `HeadDown`, `HeadYSpeed`, `HeadYOffset`, music ducking, restoration, full parity simplified. No new sounds; count 271.

### Previous round - Per-instance audio + event matching 5-batch

- **Batch 1 per-instance `FBAudio`.** `9b746b9bd7`, run `48687472351`, artifact `16475886022`, IPA `150,458,200`. `sfxPlayers` keyed `UUID`; `sfxSoundIDs`. `playSFX` returns `UUID?`, `@discardableResult`. `stopSFX`, `stopSFXInstance`, `stopSFX` vs `stopSFXInstance`, `setSFXRate`, `isSFXPlaying`, `playLoopedSFX`, `stopAll`. `FBCameraManager.MusicMan.currentCueInstanceID` `PlayingSound`. Added `sfxFan`, `AudioPitch=.96`, `AudioGain=1`, `AudioLength=3`. `SOUND_Fakeout`, `SOUND_Laugh`, `Chuckle`, `Silencer`, `SOUND_*`. GML `oMusicMan`, `audio_play_sound`, `audio_stop_sound`. No new registered sounds; count 271.

- **Batch 2 `Chuckle`.** `7bc474f7d9`, run `48688322003`, artifact `16475162551`, IPA `150,457,804`. `FBAudio.isSFXPlayingInstance`. `MusicMan.chuckleInstanceID`. Replaces synthetic `chuckle`, `chucklePlaying`, `laughLength`; checks `audio_is_playing`. `Chuckle`, `SOUND_Laugh`, `HeadDown`, `HeadYSpeed`, `HeadYOffset`, `SOUND_*`. `MusicMan.laughSound`, `voc_MusicMan_Chuckle`. `SOUND_Laugh` base `Misc_Laugh` absent; `Misc` `voc_MusicMan_Chuckle`; `sfxNOTHING` unregistered. No new sounds.

- **Batch 3 `PlayingSound`.** `ec5933614c`, run `48689021576`, artifact `16475577762`, IPA `150,458,272`. `FBAudio.soundTrackPosition`. `soundTrackPosition(instanceID)`. `AudioLength`, `AudioPitch`, `AudioGain`, `ChosenSound`, `SoundLibrary`, `SOUND_*`. `cueLength`. Replace `cueElapsed` check. Match `audio_sound_get_track_position(PlayingSound)>AudioLength`. `PlayingSound`, `audio_stop_sound`, `audio_play_sound`, `SOUND_Laugh`, `Chuckle`, `sfxRecordScratch`. `cueElapsed` fallback. No new sounds.

- **Batch 4 `SavedMusicLevel`.** `eac027fe8f`, run `48689667711`, artifact `16475643188`, IPA `150,458,641`. `FBAudio`. `musicGain`, `currentMusicGain`, `setMusicGain`. `savedMusicGainForDJMM`. `saveAndDuckMusicForDJMM`, `restoreDJMusicManMusicGain`. `audio_sound_get_gain`, `audio_sound_gain`, `global.Music`, `Music`, `SavedMusicLevel`. `playMusic`. `FBMicMinigameThreatManager`. DJMM `Active`, `SOUND_Win`, `SOUND_BeatEnd`, `Remove`, `CleanUp`, `Completed`, `BarOffset`, `SOUND_*`. `oDJMusicMan_Alarm_0`, `oDJMusicMan_CleanUp_0`, `RhythmBar`. `audio_sound_gain(global.Music,0,1000)`, `audio_sound_gain(global.Music,SavedMusicLevel,2000)`, `audio_sound_gain(global.Music,SavedMusicLevel,1000)`. Simplified immediate fade; no timed `audio_sound_gain`; saved-level restoration. No new sounds.

- **Batch 5 `AI==21`.** `d202b13ae5`; source `176c32b9d1`, run `48690386676`, artifact `16475559032`, IPA `150,461,375`. `FBAudio`. `sfxBaseVolumes`. `SoundEffects`, `Voicelines_Ingame`, `Voicelines_Deathcoin`. `soundEffectsGain`, `voicelinesIngameGain`, `voicelinesDeathcoinGain`. `savedSoundEffectsGainForMusicMan`, `savedVoicelinesIngameGainForMusicMan`, `savedVoicelinesDeathcoinGainForMusicMan`. `setMusicManAudioMuted`, `applySFXGains`, `sfxOutputGain`. `FBCameraManager`. `musicManMuted`. `oMusicMan`, `oMusicMan_CleanUp`. `audio_group_set_gain`, `set_audio_volumes`. `SOUND_Fakeout`, `SOUND_Laugh`, `Chuckle`, `SOUND_*`, `PlayingSound`, `Silencer`, `SOUND_Creak`, `SOUND_Slam`. AI==21 silences `SoundEffects`, `Voicelines_Ingame`, `Voicelines_Deathcoin`; restore saved levels. `voc_`, `sfx`, `deathcoin`. Simplified `audio_group_set_gain`, no reverb, no Music, no timed `audio_group_set_gain`, saved current not `Settings`. `Silencer`, `SOUND_Fakeout`, `sfxJumpscare_Funny_Pingas`, `sfxNOTHING`. No new sounds.

### Previous round - FBAudio per-instance controls 5-batch

- **Batch 1 `soundLength`.** `709b85de42`, run `48693785888`, artifact `16476953521`, IPA `150,461,377`. `FBAudio.soundLength`, `AVAudioPlayer.duration`. GML `audio_sound_length`. `soundTrackPosition`, `audio_sound_get_track_position`, `PlayingSound`, `SOUND_*`. No new sounds.

- **Batch 2 `setSoundTrackPosition`.** `1b5f50483a`, run `48694769716`, artifact `16478414130`, IPA `150,461,376`. `FBAudio.setSoundTrackPosition`. `AVAudioPlayer.currentTime`. `seconds`. Clamp `[0,duration]`. GML `audio_sound_set_track_position`, `audio_sound_get_track_position`, `PlayingSound`, `SOUND_*`. `soundTrackPosition`, `soundLength`. No new sounds.

- **Batch 3 `sfxInstanceGain`.** `61a30b5aa4`, run `48695665659`, artifact `16479440618`, IPA `150,461,376`. `FBAudio.sfxInstanceGain`, `setSFXInstanceGain`. `sfxBaseVolumes`, `applySFXGains`, `sfxOutputGain`. `gain`. Clamp `[0,1]`. GML `audio_sound_gain`, `audio_sound_get_gain`, `PlayingSound`, `SOUND_*`. Immediate set + read. No timed per-instance `audio_sound_gain`. No new sounds.

- **Batch 4 `sfxInstanceRate`.** `f649d1707a`, run `48696246491`, artifact `16479441318`, IPA `150,461,374`. `FBAudio.sfxInstanceRate`, `setSFXInstanceRate`. `AVAudioPlayer.rate`. `rate`. Clamp `0.1...2.0`. GML `audio_sound_pitch`, `PlayingSound`, `SOUND_*`, `setSFXRate`. No new sounds.

- **Batch 5 `pauseSFXInstance`.** `e7b3b31a79`, run `48696794045`, artifact `16478964321`, IPA `150,461,376`. `FBAudio.pauseSFXInstance`, `resumeSFXInstance`. `AVAudioPlayer.pause`, `AVAudioPlayer.play`. `isSFXPlayingInstance`. `PlayingSound`, `HippoSound`, `SOUND_*`. GML `audio_pause_sound`, `audio_resume_sound`, `audio_is_playing`. `resumeSFXInstance` continues `currentTime`, not restart. Reverb `HippoSound`, `SOUND_BlockedDeathcoin`, `Funny`, `audio_sound_gain`, `SOUND_Monologue`. No new sounds.

### Previous round - Mr. Hippo `SOUND_BlockedDeathcoin`, `Funny`, `HippoSound`

- **`SOUND_BlockedDeathcoin`.** `07f3c0b947`, run `48886293648`, artifact `16574602455`, IPA `150,465,857`. `voc_MrHippo_FakeDeathcoin` was registered but previously unreferenced; now played. GML `oMrHippo`, `oVentParent`, `oShopItem_DeathCoin`. No new sounds; count 271.
- **Original event.** `ID==32`, `Mode=="InOffice"`, `Funny`, `Funny==1`, `Funny==2`, `Funny=0`. `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_*`, `HippoSound`. On `Funny==1`: `Funny=2`; `audio_sound_gain(HippoSound,0,0);`; `reverb_sound(SOUND_BlockedDeathcoin,0,0,false,1.75,1,0.1);`; `audio_pause_sound(HippoSound);`. On `Funny==2 && !audio_is_playing(SOUND_BlockedDeathcoin)`: `Funny=0`; `audio_resume_sound(HippoSound);`; `audio_sound_gain(HippoSound,1,1000);`. `audio_is_playing(HippoSound)`.
- **FBAudio.** `FBReverbInstance`, per-instance `reverbEngines`. `playSFXReverb` returns `UUID?`. `pauseSFXReverbInstance`, `resumeSFXReverbInstance`. `isSFXReverbPlayingInstance`, `isSFXReverbPlaying`, `sfxReverbInstanceGain`, `setSFXReverbInstanceGain`, `durationMilliseconds`. `updateReverbInstanceGains`, `applyReverbInstanceGain`, `stopSFXReverbInstance`, `stopAll`. `FBOfficeScene.update`. `reverbGain`, `reverbSize`, `reverbMix`, `reverb`, `Reverb1`, `Gain`. `audio_sound_gain`, `audio_sound_get_gain`, `audio_sound_gain` `1000`,`0`,`1`. 
- **FBVentManager.** `mrHippoID`, `soundBlockedDeathcoin`, `hippoSoundInstanceID`. `funny`. `stepInOffice`. `returnToVents`. `triggerMrHippoFakeDeathcoin`. Original `oShopItem_DeathCoin` `CurrentChar==32`, `CanKill=false`, `Funny=1`. 
- **Not added.** `sfxNOTHING`, `SOUND_Laugh`, `SOUND_Fakeout`, `SOUND_*`, `Silencer`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`. Full shop `DeathCoin`, `SOUND_BlockedDeathcoin`, `SOUND_*`, `reverb`, `pan`, `arg1`,`arg2`, full `Reverb1`, `set_audio_volumes`, original `audio_sound_gain`, `audio_pause_sound`, `audio_resume_sound`, `audio_is_playing`, `audio_stop_sound`, `audio_play_sound` call sites not added unless listed. 

### Previous round B1 - Mr. Hippo `SOUND_Monologue`

- **B1 `SOUND_Monologue`.** `59b84af814`, run `48890350392`, artifact `16575089480`, IPA `250,853,349`. Converted + registered `voc_MrHippo_Ramble_Magic`, `voc_MrHippo_Ramble_Monty`, `voc_MrHippo_Ramble_Toys`, `voc_MrHippo_Ramble_VideoGames`. `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_*`, `Funny`, `HippoSound`. `Misc_Ramble`, `get_misc_voicelines`, `SOUND_Monologue=skin_sound_generate_array`. `soundMonologue`, `choose_from_array`. `reverb_sound(...,500,0,false,3,.75,.1,2);`. `reverbGain=3`, `reverbSize=.75`, `reverbMix=.1`. `Mode`, `InOffice`, `ID==32`. No `arg1`,`arg2`, `arg7`, shared `AudioBus`, `AudioBusSPECIAL0..5`, `get_bus`, `Reverb1`, `Gain`. `Scripts/ingest-umt.ps1`. `Assets/manifest`, `Assets/Sounds`, `FBVentManager`. No full `set_audio_volumes`. No new app beyond sounds; total 275.

### Previous round B2 - Music Man `SOUND_Fakeout`

- **B2 `SOUND_Fakeout`.** `c393cc7`, built `6fd7d86875`, run `48891613706`, artifact `16578565824`, IPA `250,965,009`. `FBCameraManager`. `oMusicMan`. Converted + registered `sfxJumpscare_Funny_Pingas`. `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_*`, `Chuckle`, `ChosenSound`, `SoundLibrary`. `SOUND_Fakeout=[sfxJumpscare_Funny_Pingas];`. `MusicMan.soundFakeout`. `SOUND_Laugh`, `sfxNOTHING`, `Misc_Laugh`, `[sfxNOTHING];`. `Assets/manifest`, `Assets/Sounds`, `Scripts/ingest-umt.ps1`. Total 276. No `UseCustomSounds`, custom `SOUND_Fakeout`, `SOUND_Laugh`, `Silencer`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`. 

### Previous round B3 - Music Man `SOUND_Laugh`

- **B3 `SOUND_Laugh`.** `e37b2515f6`, run `48892625472`, artifact `16578807613`, IPA `250,965,501`. `FBCameraManager`. `oMusicMan`. Converted + registered `sfxNOTHING`. `SOUND_Laugh`, `SOUND_Fakeout`, `SOUND_*`, `Chuckle`, `ChosenSound`, `SoundLibrary`. `Misc_Laugh`, `[sfxNOTHING];`. `SOUND_Laugh`, `Chuckle`. `MusicMan.soundLaugh`, `choose_from_array`. `mm.chuckleInstanceID`. `audio_play_sound`, `audio_is_playing`, `audio_stop_sound`. `sfxRecordScratch`. `soundFakeout`, `sfxJumpscare_Funny_Pingas`. `Assets/manifest`, `Assets/Sounds`, `Scripts/ingest-umt.ps1`. Total 277. No `Silencer`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`. 

### Previous round B4 - `set_audio_volumes`, `audio_group_set_gain`

- **B4 `set_audio_volumes`.** `16217687af`, run `48894074312`, artifact `16578273561`, IPA `250,966,509`. `FBAudio`. `FBAudioGroup`. `soundEffectsGain`, `musicGain`, `jumpScreamsGain`. `voicelinesIngameGain`, `voicelinesDeathGain`, `voicelinesDeathcoinGain`, `voicelinesSelectionGain`. `setAudioGroupGain`. `setAudioVolumes`. `audio_group_set_gain`, `set_audio_volumes`. `FBGameState`, `FBRecordsSave`, `records`, `records.settings`, `global.Settings`, `Settings`, `Settings[2]`. `SoundEffects`, `Music`, `JumpScreams`, `Voicelines_Ingame`, `Voicelines_Death`, `Voicelines_Deathcoin`, `Voicelines_Selection`, `Voicelines_*`. `SOUND_*`. `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`. `sfxOutputGain`, `applySFXGains`, `musicPlayer`. `FBCameraManager`. `oMusicMan`, `oMusicMan_CleanUp`. `master`, `soundEffectsScale`, `musicScale`, `voicelinesScale`, `vocalDisableMode`. `Settings[2][0..5]`. `audio_group_set_gain(...,0);`. Simplified classification + `[0,1]`; no timed `audio_group_set_gain`. No new sounds; total 277.

### Latest code batch - timed `audio_group_set_gain`

- **B5 `audio_group_set_gain`.** `f764fa7b11`, run `48895055688`, artifact `16580261265`, IPA `250,969,339`. `FBAudio`. `FBAudioGroup`. `FBAudioGroupFade`. `audioGroupFades`. `audioGroupGain`. `applyAudioGroupGain`. `setAudioGroupGain(group,gain,durationMilliseconds=0)`. `updateAudioGroupGains`. `setAudioVolumes`. `FBOfficeScene`. `setMusicManAudioMuted`. `audio_group_set_gain`. `SoundEffects`, `Music`, `JumpScreams`, `Voicelines_Ingame`, `Voicelines_Death`, `Voicelines_Deathcoin`, `Voicelines_Selection`, `Voicelines_*`, `SOUND_*`. `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`. `durationMilliseconds`, `startGain`, `targetGain`, `elapsed`, `duration`. Linear `progress`. `[0,1]`. `AI==21`, `audio_group_set_gain(...,0);`, `set_audio_volumes`. `SavedMusicLevel`, `audio_sound_gain`, `FBGameState.Settings`. No new sounds; total 277.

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







