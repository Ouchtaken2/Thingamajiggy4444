# Port plan â€” Frickbear's 3 native iOS port (2.2.2 + Hotfix 2.2.3 source)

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

Remaining feasible office-animatronic behaviors are now ported (72 behavior IDs;
Helpy timing-only). Remaining data-table entries have been audited as
boss/shopkeeper/story/data-only and are not part of normal office AI. The
milestone continues with audio conversion/wiring and remaining minigame/boss
fidelity.

Previously built batch: `3c87b2652b` (run `48456568417`, 2026-12-10) - Phase 5 DJMM `oDJMusicMan` physical-hands + `SOUND_*` audio 5-batch. B1 `oLaserDoor`, `2bbc452e0d`/`48452967422`, artifact `16358350500`, IPA `150,455,106`; `YOffset=201`, `setDJMusicManLaserDoor`, `drawDJMusicManLaserDoor`. B2 `RhythmBar`, `af0c4c45ef`/`48453440589`, artifact `16356804010`, IPA `150,455,055`; `barOffset`, `showBar`, `BarOffset`, `ShowBar`, `BarOffset += ((ShowBar ? 0 : -64) - BarOffset)/5`. B3 `Remove`, `CleanUp`, `293d3aee2d`/`48454017335`, artifact `16357607575`, IPA `150,455,306`; replace `removeTimer=30`; check `SOUND_BeatEnd`, `SOUND_Win`, `BarOffset`, `round(BarOffset)==-64`, `Completed` source; `SOUND_BeatEnd` + `SOUND_Win` staging. B4 `HandL`, `HandR`, `Head`, `x`, `y`, `image_xscale`, `image_yscale`, `image_angle`, `image_index`, `ffdd186cb1`/`48454490186`, artifact `16357069366`, IPA `150,455,032`; native `handY`, `leftX`, `rightX`, `headX`, `headY`, `headW`, `headH`, `HandColor`, `HandLayer` checked; original 3D `x`,`y`, sprite scaling, rendering/color/layer projection remains simplified. B5 `SOUND_*`, `reverb_sound`, `simple_sound`, `3c87b2652b`/`48456568417`, artifact `16358902612`, IPA `150,457,875`. `FBAudio.playSFX` `pan`; `playSFXReverb` `reverbSize`, `reverbMix`, `reverbGain`, `reverbEngines`, `AVAudioEngine`, `AVAudioPlayerNode`, `AVAudioUnitVarispeed`, `AVAudioUnitReverb`, `AVAudioUnitEQ`, `AVAudioUnitReverbPreset`; `stopAll`. `SOUND_Appear`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Win`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`. `SOUND_Appear` `reverbGain=2`, `reverbSize=1`, `reverbMix=.2`; `SOUND_Slam` `3,.5,.5`; `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Win` `2,.5,.25`; `SOUND_Creak` `simple_sound` activation `volume=2`, `priority=10`, `pitch=.75`; Lower `volume=.7`, `priority=20`, `pitch=.5`; native `rate`,`volume`,`pan`, no `priority`; activation output clamped; `SOUND_BeatEnd` `volume=.5`; `SOUND_BeatEnd`->`SOUND_Win`. B5 failed attempt `48456389018` `AVAudioUnitReverb.Preset`, fixed `3c87b2652b`. Sound count 271; `djMusicManHand` count 2; `djMusicManHead` count 5. `KillTime` unread; `YStretchSpeed` unread; no per-instance `skin_sprite` deletion; shared `FBAssets`. Remaining `Completed` separate from `cleared`, `pan`, reverb/positional `arg1`,`arg2`, `reverb` bus reuse, `reverb` completion cleanup, `SavedMusicLevel`, `audio_sound_gain(global.Music)`, `sDJMM_NoteBar`, `sDJMM_Notes`, `oLaserDoor` original sprite, `sDJMusicMan_Hand`, `sDJMusicMan_Head`, original `x`,`y`,`image_*`, full parity.

Latest built batch: `f764fa7b11` (run `48895055688`, 2026-12-11) - Phase 5 **Round 4 B5 `audio_group_set_gain`.** `FBAudio`. `FBAudioGroup`. `FBAudioGroupFade`. `audioGroupFades`. `audioGroupGain`. `applyAudioGroupGain`. `setAudioGroupGain(group,gain,durationMilliseconds=0);`. `updateAudioGroupGains`. `setAudioVolumes`. `FBOfficeScene`. `setMusicManAudioMuted`. `audio_group_set_gain`, `set_audio_volumes`. `SoundEffects`, `Music`, `JumpScreams`, `Voicelines_Ingame`, `Voicelines_Death`, `Voicelines_Deathcoin`, `Voicelines_Selection`, `Voicelines_*`, `SOUND_*`. `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`. `durationMilliseconds`, `startGain`, `targetGain`, `elapsed`, `duration`, `progress`. Linear `audio_group_set_gain(...,time);`. `[0,1]`. `AI==21`, `audio_group_set_gain(...,0);`. `SavedMusicLevel`, `audio_sound_gain`, `FBGameState.Settings`. No new sounds; count 277. Artifact `16580261265`, IPA `250,969,339`, unsigned.

Previously built batch: `16217687af` (run `48894074312`, 2026-12-11) - Phase 5 **Round 4 B4 `set_audio_volumes`.** `FBAudio`. `FBAudioGroup`. `soundEffectsGain`, `musicGain`, `jumpScreamsGain`. `voicelinesIngameGain`, `voicelinesDeathGain`, `voicelinesDeathcoinGain`, `voicelinesSelectionGain`. `setAudioGroupGain`, `audio_group_set_gain`. `setAudioVolumes`, `set_audio_volumes`. `FBGameState`, `FBRecordsSave`, `records`, `records.settings`. `global.Settings`, `Settings`, `Settings[2]`. `SoundEffects`, `Music`, `JumpScreams`, `Voicelines_Ingame`, `Voicelines_Death`, `Voicelines_Deathcoin`, `Voicelines_Selection`, `Voicelines_*`. `SOUND_*`. `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`. `sfxOutputGain`, `applySFXGains`, `musicPlayer`. `FBCameraManager`. `oMusicMan`, `oMusicMan_CleanUp`. `master`, `soundEffectsScale`, `musicScale`, `voicelinesScale`, `vocalDisableMode`. `Settings[2][0..5]`. `audio_group_set_gain(...,0);`. Simplified classification + `[0,1]`; no timed `audio_group_set_gain`. No new sounds; count 277. Artifact `16578273561`, IPA `250,966,509`, unsigned.

Previously built batch: `e37b2515f6` (run `48892625472`, 2026-12-11) - Phase 5 **Round 4 B3 `SOUND_Laugh`.** `FBCameraManager`. `oMusicMan`. `SOUND_Laugh`, `SOUND_Fakeout`, `SOUND_*`, `Chuckle`, `ChosenSound`, `SoundLibrary`. Converted + registered `sfxNOTHING`. `Misc_Laugh`, `[sfxNOTHING];`. `SOUND_Laugh`, `Chuckle`. `MusicMan.soundLaugh`, `choose_from_array`. `mm.chuckleInstanceID`. `audio_play_sound`, `audio_is_playing`, `audio_stop_sound`. `sfxRecordScratch`. `soundFakeout`, `sfxJumpscare_Funny_Pingas`. `Assets/manifest`, `Assets/Sounds`, `Scripts/ingest-umt.ps1`. No `Silencer`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`. Count 277. Artifact `16578807613`, IPA `250,965,501`, unsigned.

Previously built batch: `6fd7d86875` (run `48891613706`, 2026-12-11) - Phase 5 **Round 4 B2 `SOUND_Fakeout`.** source `c393cc7`. `FBCameraManager`. `oMusicMan`. `SOUND_Fakeout`, `SOUND_Laugh`, `SOUND_*`, `Chuckle`, `ChosenSound`, `SoundLibrary`. Converted + registered `sfxJumpscare_Funny_Pingas`. `SOUND_Fakeout=[sfxJumpscare_Funny_Pingas];`. `MusicMan.soundFakeout`. `SOUND_Laugh`, `sfxNOTHING`, `Misc_Laugh`, `[sfxNOTHING];`. `Assets/manifest`, `Assets/Sounds`, `Scripts/ingest-umt.ps1`. No `UseCustomSounds`, custom `SOUND_Fakeout`, `SOUND_Laugh`, `Silencer`, `SOUND_Creak`, `SOUND_Slam`, `SOUND_Cue`, `SOUND_NotePlace`, `SOUND_NotePlay`, `SOUND_Pass`, `SOUND_Fail`, `SOUND_Beat`, `SOUND_BeatEnd`, `SOUND_Win`, `SOUND_Appear`, `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_Run`, `SOUND_Steps`, `SOUND_Growl`, `SOUND_Laugh1`, `SOUND_Laugh2`, `SOUND_Move`, `SOUND_MoveClose`, `SOUND_Monologue`, `SOUND_BlockedDeathcoin`. Count 276. Artifact `16578565824`, IPA `250,965,009`, unsigned.

Previously built batch: `59b84af814` (run `48890350392`, 2026-12-11) - Phase 5 **Round 4 B1 `SOUND_Monologue`.** `FBVentManager`. `oMrHippo`, `oVentParent`. `SOUND_Monologue`, `SOUND_BlockedDeathcoin`, `SOUND_*`, `Funny`, `HippoSound`. `voc_MrHippo_Ramble_Magic`, `voc_MrHippo_Ramble_Monty`, `voc_MrHippo_Ramble_Toys`, `voc_MrHippo_Ramble_VideoGames`. `Misc_Ramble`, `get_misc_voicelines`. `SOUND_Monologue`. `soundMonologue`, `choose_from_array`. `reverb_sound(choose_from_array(SOUND_Monologue),500,0,false,3,0.75,0.1,2);`. `reverbGain=3`, `reverbSize=.75`, `reverbMix=.1`. No match `arg1`,`arg2`, `arg7`, shared `AudioBus`, `AudioBusSPECIAL0..5`, `get_bus`, `Reverb1`, `Gain`. `Assets/manifest`, `Assets/Sounds`, `Scripts/ingest-umt.ps1`. Count 275. Artifact `16575089480`, IPA `250,853,349`, unsigned.

Previously built batch: `07f3c0b947` (run `48886293648`, 2026-12-11) - Phase 5 **Mr. Hippo `SOUND_BlockedDeathcoin`.** `FBAudio`. `FBVentManager`. `FBOfficeScene`. `oMrHippo`, `oVentParent`, `oShopItem_DeathCoin`. `SOUND_BlockedDeathcoin`, `SOUND_*`, `Funny`, `HippoSound`. `voc_MrHippo_FakeDeathcoin`, previously registered + unreferenced. `ID==32`, `Mode=="InOffice"`, `Funny=1`, `Funny=2`, `Funny=0`. `reverb_sound(SOUND_BlockedDeathcoin,0,0,false,1.75,1,0.1);`. `audio_sound_gain(HippoSound,0,0);`, `audio_sound_gain(HippoSound,1,1000);`, `audio_pause_sound`, `audio_resume_sound`, `audio_is_playing`, `audio_sound_get_gain`, `audio_sound_gain`. `reverbGain`, `reverbSize`, `reverbMix`, `reverb`, `Reverb1`, `Gain`. `FBReverbInstance`, `playSFXReverb -> UUID?`, `pauseSFXReverbInstance`, `resumeSFXReverbInstance`, `isSFXReverbPlayingInstance`, `isSFXReverbPlaying`, `sfxReverbInstanceGain`, `setSFXReverbInstanceGain`, `updateReverbInstanceGains`, `stopSFXReverbInstance`, `stopAll`. `mrHippoID`, `soundBlockedDeathcoin`, `hippoSoundInstanceID`, `funny`. `triggerMrHippoFakeDeathcoin`. No `sfxNOTHING`, full shop `DeathCoin`, `SOUND_Laugh`, `Silencer`. Count 271 at this batch. Artifact `16574602455`, IPA `150,465,857`, unsigned.

Previously built batch: `e7b3b31a79` (run `48696794045`, 2026-12-10) - Phase 5 **Round 3 B5 `pauseSFXInstance`.** `FBAudio`. `pauseSFXInstance`, `resumeSFXInstance`. `AVAudioPlayer.pause`, `AVAudioPlayer.play`. `isSFXPlayingInstance`. `PlayingSound`, `HippoSound`, `SOUND_*`. GML `audio_pause_sound`, `audio_resume_sound`, `audio_is_playing`. `resumeSFXInstance` continues `currentTime`, not restart. Reverb `HippoSound`, `SOUND_BlockedDeathcoin`, `Funny`, `audio_sound_gain`, `SOUND_Monologue`. No new sounds; count 271. Artifact `16478964321`, IPA `150,461,376`, unsigned.

Previously built batch: `f649d1707a` (run `48696246491`, 2026-12-10) - Phase 5 **Round 3 B4 `sfxInstanceRate`.** `FBAudio`. `sfxInstanceRate`, `setSFXInstanceRate`. `AVAudioPlayer.rate`. `audio_sound_pitch`. `PlayingSound`, `SOUND_*`, `setSFXRate`. `rate`. Clamp `0.1...2.0`. No new sounds; count 271. Artifact `16479441318`, IPA `150,461,374`, unsigned.

Previously built batch: `61a30b5aa4` (run `48695665659`, 2026-12-10) - Phase 5 **Round 3 B3 `sfxInstanceGain`.** `FBAudio`. `sfxInstanceGain`, `setSFXInstanceGain`. `sfxBaseVolumes`, `applySFXGains`, `sfxOutputGain`. `audio_sound_gain`, `audio_sound_get_gain`. `PlayingSound`, `SOUND_*`. `gain`. Clamp `[0,1]`. Immediate `audio_sound_gain`; no timed per-instance `audio_sound_gain`. No new sounds; count 271. Artifact `16479440618`, IPA `150,461,376`, unsigned.

Previously built batch: `1b5f50483a` (run `48694769716`, 2026-12-10) - Phase 5 **Round 3 B2 `setSoundTrackPosition`.** `FBAudio`. `setSoundTrackPosition`, `AVAudioPlayer.currentTime`. `audio_sound_set_track_position`, `audio_sound_get_track_position`. `PlayingSound`, `SOUND_*`. `seconds`. Clamp `[0,duration]`. No new sounds; count 271. Artifact `16478414130`, IPA `150,461,376`, unsigned.

Previously built batch: `709b85de42` (run `48693785888`, 2026-12-10) - Phase 5 **Round 3 B1 `soundLength`.** `FBAudio`. `soundLength`, `AVAudioPlayer.duration`. `soundTrackPosition`, `audio_sound_get_track_position`. `audio_sound_length`, `PlayingSound`, `SOUND_*`. No new sounds; count 271. Artifact `16476953521`, IPA `150,461,377`, unsigned.

Previously built batch: `d202b13ae5` (run `48690386676`, 2026-12-10) - Phase 5 **Round 2 B5 `AI==21`.** source `176c32b9d1`. `FBAudio`. `sfxBaseVolumes`. `SoundEffects`, `Voicelines_Ingame`, `Voicelines_Deathcoin`. `soundEffectsGain`, `voicelinesIngameGain`, `voicelinesDeathcoinGain`. `savedSoundEffectsGainForMusicMan`, `savedVoicelinesIngameGainForMusicMan`, `savedVoicelinesDeathcoinGainForMusicMan`. `setMusicManAudioMuted`, `applySFXGains`, `sfxOutputGain`. `FBCameraManager`. `musicManMuted`. `oMusicMan_Step_0`, `oMusicMan_CleanUp_0`. `oMusicMan` `AI==21`; `audio_group_set_gain(SoundEffects,0,0)`, `audio_group_set_gain(Voicelines_Ingame,0,0)`, `audio_group_set_gain(Voicelines_Deathcoin,0,0); exit`. `audio_group_set_gain`, `set_audio_volumes`. `SOUND_Fakeout`, `SOUND_Laugh`, `Chuckle`, `SOUND_*`, `PlayingSound`, `Silencer`. Saved current `SoundEffects`, `Voicelines_Ingame`, `Voicelines_Deathcoin`; restoration. `voc_`, `sfx`, `deathcoin`. Simplified no timed `audio_group_set_gain`, no reverb, no Music, saved current not `Settings`, `Silencer`, `SOUND_Fakeout`, `sfxJumpscare_Funny_Pingas`, `sfxNOTHING`. No new sounds; count 271. Artifact `16475559032`, IPA `150,461,375`, unsigned.

Previously built batch: `eac027fe8f` (run `48689667711`, 2026-12-10) - Phase 5 **Round 2 B4 `SavedMusicLevel`.** `FBAudio`. `musicGain`, `currentMusicGain`, `setMusicGain`, `savedMusicGainForDJMM`. `saveAndDuckMusicForDJMM`, `restoreDJMusicManMusicGain`. `playMusic`. `FBMicMinigameThreatManager`. `oDJMusicMan_Alarm_0`, `oDJMusicMan_CleanUp_0`, `oDJMusicMan_RhythmBar_Step_1`. `audio_sound_get_gain`, `audio_sound_gain`, `global.Music`, `Music`, `SavedMusicLevel`. `SOUND_Win`, `SOUND_BeatEnd`, `Remove`, `CleanUp`, `Completed`, `BarOffset`, `SOUND_*`. `audio_sound_gain(global.Music,0,1000)`, `audio_sound_gain(global.Music,SavedMusicLevel,2000)`, `audio_sound_gain(global.Music,SavedMusicLevel,1000)`. Simplified immediate `audio_sound_gain`; no timed `1000`,`2000`; saved-level restoration. No new sounds; count 271. Artifact `16475643188`, IPA `150,458,641`, unsigned.

Previously built batch: `ec5933614c` (run `48689021576`, 2026-12-10) - Phase 5 **Round 2 B3 `PlayingSound`.** `FBAudio.soundTrackPosition`. `FBCameraManager`. `oMusicMan_Step_0`. `PlayingSound`, `AudioLength`, `AudioPitch`, `AudioGain`, `ChosenSound`, `SoundLibrary`, `SOUND_*`. `soundTrackPosition`. `cueLength`. Replace `cueElapsed`. Match `audio_sound_get_track_position(PlayingSound)>AudioLength`. `audio_stop_sound`, `audio_play_sound`. `SOUND_Laugh`, `Chuckle`, `sfxRecordScratch`. `cueElapsed` fallback. No new sounds; count 271. Artifact `16475577762`, IPA `150,458,272`, unsigned.

Previously built batch: `7bc474f7d9` (run `48688322003`, 2026-12-10) - Phase 5 **Round 2 B2 `Chuckle`.** `FBAudio.isSFXPlayingInstance`. `FBCameraManager`. `oMusicMan_Step_0`. `Chuckle`, `SOUND_Laugh`, `SOUND_*`, `HeadDown`, `HeadYSpeed`, `HeadYOffset`, `PlayingSound`, `audio_play_sound`, `audio_is_playing`, `audio_stop_sound`. `mm.chuckleInstanceID`. Replace synthetic `chuckle`, `chucklePlaying`, `laughLength`. Original `Chuckle=choose_from_array(SOUND_Laugh); audio_play_sound(Chuckle,...); if HeadDown && !audio_is_playing(Chuckle); HeadDown=false; HeadYSpeed=15`. `MusicMan.laughSound`, `voc_MusicMan_Chuckle`. `SOUND_Laugh` base `Misc_Laugh` absent; `Misc` `voc_MusicMan_Chuckle`; `sfxNOTHING` unregistered. No new sounds; count 271. Artifact `16475162551`, IPA `150,457,804`, unsigned.

Previously built batch: `9b746b9bd7` (run `48687472351`, 2026-12-10) - Phase 5 **Round 2 B1 per-instance `FBAudio`.** `FBAudio` `sfxPlayers` keyed `UUID`, `sfxSoundIDs`. `playSFX` `@discardableResult -> UUID?`. `stopSFX`, `stopSFXInstance`, `stopSFXInstance` per `PlayingSound`, `stopSFX` id-wide. `setSFXRate`, `isSFXPlaying`, `playLoopedSFX`, `stopAll`. `FBCameraManager` `MusicMan.currentCueInstanceID`, `ChosenSound`, `PlayingSound`, `audio_play_sound`, `audio_stop_sound`. `SOUND_*`. Added `sfxFan`, `AudioLength=3`, `AudioPitch=.96`, `AudioGain=1`. `SOUND_Fakeout`, `SOUND_Laugh`, `Chuckle`, `Silencer`, `SOUND_*`. No new registered sounds; count 271. Artifact `16475886022`, IPA `150,458,200`, unsigned.

Previously built batch: `30a9b767f5` (run `48469917197`, 2026-12-10) - Phase 5 **Music Man `SoundLibrary` matching**, B5 of Core audio matching 5-batch. source `e52dc18062`. `FBCameraManager`. `oMusicMan_Create_0`, `oMusicMan_Step_0`, `SimpleScripts`. `SoundLibrary`, `add_sound`, `ChosenSound`, `AudioLength`, `AudioPitch`, `AudioGain`, `SoundMax`, `PlayingSound`, `SOUND_Fakeout`, `SOUND_Laugh`, `Chuckle`, `Silencer`, `SOUND_*`. `Cue` `sound`,`length`,`rate`,`volume`; `FBAudio.playSFX` `rate`,`volume`. `sfxPhoneRing`, `sfxSteps`, `sfxGrowl`, `sfxEndoCreak`, `sfxFoxyRun`, `sfxFreddyLaugh2`, `sfxGoldenFreddyGiggle`, `sfxBlock`, `sfxKnocking`, `sfxDiscordPing`, `voc_ToyBonnie_OhSecurityGuy`, `voc_BB_Hi`, `voc_JJ_Hello`, `sfxMoltenFreddyClatter`, `sfxClatter`, `sfxWindowScare`. `sfxRecordScratch`, `audio_play_sound`, `audio_stop_sound`, `audio_is_playing`. `sfxFan`, `SOUND_Fakeout`, `UseCustomSounds`, `Silencer`, `AI==21`, per-instance `PlayingSound`, `pan`, `arg1`,`arg2`, `priority`, `offset`, `SavedMusicLevel`, `audio_sound_gain`, `Chuckle`, `Head`, `HeadDown`, `HeadYSpeed`, `HeadYOffset`, music ducking, restoration, `SOUND_*`, full parity simplified. No new sounds; count 271. Artifact `16365723905`, IPA `150,457,970`, unsigned.

Previously built batch: `4f521e85c3` (run `48469254188`, 2026-12-10) - Phase 5 **Office `sfxDoor` matching**, B4 of Core audio matching 5-batch. `FBOfficeScene`. `oCamera_Step_0`, `SimpleScripts`, `oDoor`. `sfxDoor`, `sfxError`, `SOUND_*`. Left/right `sfxDoor`. `rate=1/1.1` `global.Doors[n]`, `pan=-.4/+.4`, `volume=1`. Original `sfxDoor` `arg1`,`arg2`, `arg4`, `arg5`, `arg6`, `priority`, `offset`, `pan`, `pitch`. `sfxError` blocked paths already wired. `oLaserDoor`, `BossMode`, `Tools.Doors`, `DoorSpeed`, `Bounce`, `Side`, `powerdown`, `disable_doors`, `Lockdown`, power-out `sfxDoor`, `SimpleScripts`. Remaining `sfxDoor`, `reverb`, `simple_sound`, full `arg1`,`arg2`, `arg4`, `arg5`, `arg6`, `priority`, `pan`, `rate`, `offset`, `SOUND_*` simplified. No new sounds; count 271. Artifact `16363734050`, IPA `150,458,010`, unsigned.

Previously built batch: `b61497370d` (run `48468628480`, 2026-12-10) - Phase 5 **Foxy `SOUND_*` matching**, B3 of Core audio matching 5-batch. `updateFoxy`. `oFoxy_Step_0`, `oFoxy_Create_0`, `SimpleScripts`. `SOUND_Run`, `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, `SOUND_*`, `sfxFoxyRun`, `sfxBlock`. `SOUND_Run` `sfxFoxyRun volume=1.5`; `sfxBlock volume=1`. `Phase`, `Mode`, `Side`, `Wait`, `Run`, `Blocked`, `Kill`, `FreezeFrames`, `CheeseConditions`, `Anticheese`, `PowerDrain`, `TimeSinceFlipped`, `oLaserDoor`, `oMarionette`. `SOUND_Blocked`, `SOUND_BlockedRare`, `SOUND_Anticheese`, unregistered `voc_Foxy_*`, `pan`, `arg1`,`arg2`, `priority`, `rate`, `offset`, remaining `SOUND_*`, full `simple_sound`, `reverb_sound` matching simplified. No new sounds; count 271. Artifact `16365621897`, IPA `150,458,018`, unsigned.

Previously built batch: `0af0f488ed` (run `48468052273`, 2026-12-10) - Phase 5 **Bonnie + Chica `SOUND_*` matching**, B2 of Core audio matching 5-batch. Shared `updateWalker`. `oBonnie_Step_0`, `oBonnie_Create_0`, `oChica_Step_0`, `oChica_Create_0`, `SimpleScripts`. `SOUND_Steps`, `SOUND_Growl`, `sfxSteps`, `sfxBlock`, `sfxGrowl`. `sfxSteps` `ShowStage=.5`, `DiningArea=.75`, `Hallway=1`; `SOUND_Growl volume=1`; `sfxBlock` `Blocked` + `Kill`; `audio_stop_sound`, `Growl`. No new sounds; per-instance `Growl`, `pan`, `arg1`,`arg2`, `priority`, `rate`, `offset`, `Side`, remaining `SOUND_*` variants simplified. Artifact `16364781357`, IPA `150,458,015`, unsigned. Invalid pre-CI `4f3c38f75e` superseded; not built.

The source of truth for porting is now the Hotfix 2.2.3 decompile
(`C:\Users\coolt\Downloads\frickbears3-4ld-v2.2.3`, `Export_Code` with 3,391 GML
files exported 2026-12-01 via UndertaleModTool CLI); hotfix fixes are ported from
there, with the 2.2.2 decompile kept as the pre-hotfix baseline.

Previously built batch: `d7bae3ff93` (run `48467341173`, 2026-12-10) - Phase 5 **Freddy `SOUND_*` matching**, B1 of Core audio matching 5-batch. `oFreddy_Step_0`, `oFreddy_Create_0`, `SimpleScripts`; `SOUND_Laugh1`, `SOUND_Laugh2`, `sfxSteps`, `sfxBlock`, `sfxFreddyLaugh2`, `sfxFreddyLaugh1`. `sfxSteps` `ShowStage` `.5`, `DiningArea` `.5`, `Hallway` `1`; `SOUND_Laugh2` `sfxFreddyLaugh2` `volume=.8`; `sfxBlock`. `SOUND_Laugh1` not registered; no new sounds; `pan`, `arg1`,`arg2`, `priority`, `rate`, `offset`, `SOUND_Laugh1`, per-instance layering remain simplified. Artifact `16364279139`, IPA `150,458,012`, unsigned.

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
- [x] Curated audio converted and registered in `Assets/manifest.json`; broader wiring pending.
- [ ] A release-candidate IPA has been sideloaded and checked for touch layout,
      performance, audio, save/load, and night transitions.

## Phase 0 â€” Foundation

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

## Phase 1 â€” Office and night loop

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
| Remaining animatronic behaviors | Done | 72 IDs have behavior (Helpy 30 timing-only; many simplified). Audit complete: remaining entries are not normal office-AI animatronics - 120/126/127 boss/minigame-route handled separately; 129/130/131-143/159-168/171-179/201 shopkeeper/story/human/data-only; 154-158/169/170/200 story/ShaderTest/data-only with no dedicated office Step AI. Future work on these is case-by-case under boss/audio/story/shop systems, not this office-AI item. |

## Phase 2 â€” Camera-puzzle and remaining AI

| Item | Status | Notes |
| --- | --- | --- |
| Mangle | Done | Camera-view exposure, sticky note, radar; built in `52ab7fdd10` |
| Springtrap | Done | Five-stage camera route, flashlight retreat, kill state |
| Marionette | Done | Music box timer, warning blink, CAM 6 reset button |
| Music Man | Done | Visual head/cue state machine; `SoundLibrary` `AudioPitch`,`AudioGain`, `SOUND_*`, `sfxRecordScratch`, `Chuckle` matching partial; reverb/positional, `sfxFan`, `SOUND_Fakeout`, `Silencer`, `AI==21`, restoration pending |
| Phantom group | Done | Multi-camera aggro, forced monitor-down, jumpscare |
| Nightmare group | Done | Plushtrap, Nightmare Fredbear, Nightmare BB, Nightmarionne; built in `edf49912f1` |
| FNAF-2 office group | Done | Toy Chica + cupcake, Withered Freddy, Withered Bonnie, Shadow Freddy, RWQFSFASXC; built in `36f6673a8f` |
| Shared scheduler for non-vent, non-window actors | Done | `FBNightSchedule` reused by all AI managers |

## Phase 3 â€” Rooms and flow

| Item | Status | Notes |
| --- | --- | --- |
| Title / intro room flow | Done | `FBTitleScene` in `e43b33c97e` |
| Night intro sequence | Done | `FBNightIntroScene` in `e43b33c97e` |
| Office scene transitions | Done | Night start, 6 AM, game over in `e43b33c97e` |
| Night-clear and progression screens | Done | `FBNightClearScene` in `e43b33c97e` |
| Boss/custom-night room flow | Done | Boss route uses office night end in `e43b33c97e` |
| Room backgrounds | Blocked | Requires UMT GUI `ExportAllRoomsToPNG.csx` |

## Phase 4 â€” Minigames

| Item | Status | Notes |
| --- | --- | --- |
| Freddy / Golden Fazsweep board | Done | GML semantics ported |
| Cupcake Clicker | Done | GML rules ported: score, meter, token grant, rising cupcake, high scores |
| Music Maniac | Done | Carnie rhythm rules finished: beat clock, BeatOffset scoring, TimeLimit/TargetScore win-fail; token prize via shared counter |
| Boss minigames (Happiest Day, Salvage, Nightmare) | Done | Native scenes + office launch/phase plumbing in `e40583b53f` |
| Remaining minigame gameplay | Done | Normal registry minigames 0-15 implemented natively (Hare Pairs, Scott's Slots, Chomping With Chica, Circus Sorter, Air Adventure, Puppet Patrol, Pirate Plunder, Mangle Tangle Mania, Tipsy Tapper, Midnight Motorist, DoofPix, Trash Stacker, Endo Chase); Foxy.EXE (666) remains special office-threat case. `77913fed52`/`47263446428`. |

## Phase 5 â€” Audio

| Item | Status | Notes |
| --- | --- | --- |
| OGG source export | Done | Curated files are present |
| OGG -> CAF/M4A conversion | Done | ffmpeg installed; curated 14 sounds converted via `ingest-umt.ps1` (`cdb4e7ce04`) |
| Manifest sound registration | Done | 14 curated sounds registered in `Assets/manifest.json` |
| Audio event wiring | Active | `FBAudio` expanded: jumpscare scream mapping (`FBAudio.jumpscareSoundID`, 2.2.3 get_animatronic_scream, incl. phantom 19 -> `sfxJumpscarePhantom`) + office trigger wiring; power-down `sfxPowerDown`; Golden Freddy appear giggle; phantom scare monitor cue; Music Man cue/scratch/chuckle audio (2.2.3 oMusicMan, simplified); Mr. Hippo `SOUND_BlockedDeathcoin`, `Funny`, `HippoSound`, per-instance `audio_sound_gain`, `audio_pause_sound`, `audio_resume_sound`, `audio_is_playing`, `reverb_sound`, `triggerMrHippoFakeDeathcoin`, `voc_MrHippo_FakeDeathcoin` (2.2.3 oMrHippo/oVentParent/oShopItem_DeathCoin; `SOUND_Monologue` unregistered `voc_MrHippo_Ramble_*`, no full shop `DeathCoin`); Springtrap move SFX, Mangle garble loop, Marionette reset click, heater click/loop, controlled-shock click/zap/error (2.2.3 camera/special-button cues, simplified); camera-switch SFX + 6AM night-clear SFX/stopAll (2.2.3 oCamButton_Step_0/SimpleScripts night_clear); core Freddy/Bonnie/Chica/Foxy movement-block-growl/run cues; vent heater/movement/office-entry/leave cues + Endoskeleton/Withered Foxy/Jack-O-Bonnie window-threat cues; Toy Chica/Withered Freddy/Withered Bonnie office cues; Plushtrap/Nightmarionne/Nightmare BB nightmare cues; Molten Freddy/Twisted Wolf/Jack-O-Chica/Funtime Freddy office-threat cues; Ballora/Funtime Foxy cues; Mr Hugs/Candy cues; Nightmare Bonnie/Foxy cues; vent animatronic voice cues (Toy Bonnie/BB/JJ/Withered Chica/Lefty entry/leave/cool-glasses/in-office lines, simplified); Scrap Baby/Popgoes/Sparky/MXES cues; Frostbear wind + Electrobab powerout/solved cues; Coffee/Foxy.EXE/DJ Music Man/Security/Animdude minigame-threat cues; Bonnet/Deedee/Orville/Dreadbear/Nightmare Chica/Shadow Freddy/Toy Freddy+Bidybab/Happy Frog/Doofas+Endoplush/Toy Chica cupcake+Ballora click/Nightmare Mangle/Grimm Foxy/RWQFSFASXC/Roxy+Monty/Big Top+Ralph/Glamrock Freddy+Chica/SpringBonnie+Reagent/Scraptrap+Captain Cobalt/Ignited Freddy+Trash Gang/Bon/Jackie/CMR+Ennard/Archie+Blank/Phone Guy/Fredbear boss/FiveGroup (Mimic/SleepyMoon/Vlad&Clara) + menu/transition scene UI + office ambient Hudson/clock/power-out + Cupcake Clicker/Music Maniac/Circus Sorter + power-out flashlight cleanup + boss minigame cues (2.2.3 GML refs, simplified). 271 curated sounds registered. Broader event coverage still pending (`b0654dba68`/`47720168669`). Trash Stacker touch/DAS hold controls improved (`2b1fffe394`/`47726518606`); DoofPix pointer interpolation/drag (`8f36ca7a9c`/`47727153232`); Midnight Motorist button-hold (`5675dd0f77`/`47727553669`); Endo Chase touch/direction controls (`9e508ecc09`/`47729701302`) + input-reset hardening (`2c595f4629`/`47730136005`); DoofPix mark-mode toggle (`ded5ba7499`/`47730549738`); Endo Chase freeze/death reset fix (`57e1dbb653`/`47734484911`); Circus Sorter/Music Maniac input accessibility (`d196a3ae43`/`47734996329`); Hare Pairs/Puppet Patrol pause-input consistency (`fb1148ccd3`/`47735428300`); Air Adventure/Chica Feeding Frenzy/Pirate Plunder pause-input consistency (`7b1d542359`/`47736893818`); Circus Sorter drag-grab (`292ac2ae9e`/`47737213841`); minigame suspend input resets (`8fe380175d`/`47737679174`, `aa2bf6f2ce`/`47738272261`); Endo Chase touch-release steering reset (`910c407f98`/`47737989874`); button-hold toggle fix for Chica Feeding Frenzy/Tipsy Tapper (`4ab7539919`/`47739128398`); Scott's Slots button controls (`0f6153c046`/`47739418814`); Endo Chase pause-toggle input clear (`19e7744039`/`47739758434`); Scott's Slots payout tally SFX (`6940543183`/`47746413163`); Fredsweeper flag-mode toggle fix (`0e8967a5a8`/`47746934775`); Puppet Patrol suspend flashlight reset (`479a6917f4`/`47747639665`); Circus Sorter grab SFX (`b3ed80ff33`/`47749980179`); Fredsweeper reveal/flag/mine/win audio+reward (`1167e5fb8e`/`47750643885`, Endless payout fix `01efaebdf1`/`47751399777`). |

## Phase 6 â€” Native mod support

| Item | Status | Notes |
| --- | --- | --- |
| Discover bundled `Assets/Mods` and user `Documents/FB3Mods` roots | Done | `FBModManager`; built in `151587de6b` |
| `config.sfb3` / `fb3-native.json` parsing | Done | Comments, `folder`, `thumbnail`, `requiredFiles`, `replace` |
| Enable/disable and priority persistence | Done | `Documents/fb3-mods.json` |
| Sprite/room/sound asset overrides | Done | Hooked into `FBAssets`; cache invalidation included |
| In-game Mods screen | Done | âš™ menu â†’ Mods; metadata, warnings, reorder |
| Archive/folder import helper | Done | `Scripts/ingest-mods.ps1`; verified with Bear5 sample |
| GameMaker patch formats (`data.win`, xdelta, `Audiogroup*.dat`) | Rejected by design | Detected and reported, never executed |
| Full audio mod playback | Pending | Needs converted CAF/M4A and audio event wiring |

## Phase 7 â€” Device validation and release

| Item | Status | Notes |
| --- | --- | --- |
| Sideload first milestone IPA | Pending | After Night 6 + camera AI + room flow |
| Touch layout on real devices | Pending | Check safe areas and landscape |
| Performance and memory pass | Pending | Long night + cameras + effects |
| Save migration and resume | Pending | Existing save model |
| Release-candidate IPA | Pending | Final artifact and credits check |

## Next batch

1. **Audio event wiring (Phase 5)**: continue expanding `FBAudio` coverage with GML-evidenced cues using existing/convertible 2.2.2 sounds (vent/doorway/office-animatronic appear-movement cues beyond core 5, night-start/phone/call cues, game-over/menu cues, boss/minigame events where evidenced). Avoid guessing missing assets.
2. **Minigame/boss fidelity (Phase 4 follow-up)**: improve fidelity where GML evidence is clear (Endo Chase sprites/enemy AI, Trash Stacker touch/DAS, DoofPix sprite art, boss/minigame polish); Foxy.EXE 666 remains special office-threat case.
3. **Boss/minigame fidelity**: refine Happiest Day, Salvage, Nightmare and simplified animatronic behaviors where GML evidence is clear.
4. **Custom-night challenge/content**: wire challenge AI overrides and missing content.
5. **Device validation gates**: only at milestone gates or when touching input/rendering/audio/launch/save migration.



