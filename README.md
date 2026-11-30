# Frickbear's 3 — native iOS port (2.2.2)

A **native-first** iOS port. There is no WebKit view and no bundled web build:
scenes, input, game loop and rendering are Swift/UIKit, and art/audio come from
a curated slice of a GameMaker (UndertaleModTool) export.

> Personal, non-commercial use. See `CREDITS.md`.

## Status

| Area | State |
| --- | --- |
| XcodeGen + GitHub Actions IPA build | Ready |
| 60 Hz fixed-step loop, scene/action architecture | Ready |
| Freddy / Golden Fazsweep board logic | Ported from GML semantics |
| Cupcake Clicker, Music Maniac slices | Visual scaffolding |
| Office, cameras, AI, save system | Waiting on 2.2.2 GML/assets |
| 2.2.2 art + audio ingestion | Script ready, dump pending |

Before real assets are ingested, missing frames fall back to generated
placeholders, so the app still builds and runs end to end.

## Layout

```
App/Engine/     loop, scene protocol, asset loader, renderer, settings, log
App/Minigames/  Swift ports of individual GameMaker objects
App/Scenes/     menu and future room scenes
App/UI/         on-screen action controls
Assets/         curated runtime bundle + manifest.json
Scripts/        UMT ingest + GML translation report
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

## Building the IPA (Windows, no Mac)

1. Create a **public** GitHub repo and upload this folder's contents (including
   the hidden `.github` directory).
2. **Actions → Build Frickbear's 3 Native IPA → Run workflow.**
3. Download the `Frickbears3Native-IPA` artifact, unzip, and sideload the IPA
   with Sideloadly using an app-specific Apple ID password.
4. On the iPhone: **Settings → General → VPN & Device Management → Trust**.

Free Apple signing is valid for 7 days; re-sign to refresh. A paid developer
account lasts a year.

If you have a Mac:

```bash
brew install xcodegen
xcodegen generate --spec project.yml
open Frickbears3Native.xcodeproj
```
