# Bundled mod slot

This folder is packaged into the IPA. Extracted Simple FB3 Manager-style mods
can be placed here before a build:

```text
Assets/Mods/skins/<NN_Name>/...
Assets/Mods/offices/<OfficeName>/...
Assets/Mods/addons/<GuardName>/...
```

Each mod may include a `config.sfb3` file:

```json
{
  "folder": "skins",
  "thumbnail": "sprites/icon.png",
  "requiredFiles": ["data.txt", "sprites/icon.png"],
  "enabledByDefault": false
}
```

For explicit native asset mappings, add `fb3-native.json` beside it:

```json
{
  "targetId": 55,
  "replace": {
    "jumpYenndo": "sprites/jumpscare_body.png",
    "sound:sfxBitCrunch": "sounds/bitcrunch.caf"
  }
}
```

Keys may be `sprite:<set>` or `sprite:<set>:<frame>`, `room:<id>` or
`sound:<id>`. Unprefixed keys are treated as sprite sets. Earlier mods in the
in-game priority list win when two mods override the same key.

Scripts/ingest-mods.ps1 can import a zip or folder into this layout.
data.win, xdelta and Audiogroup*.dat patches are not applied: the native port
has no GameMaker runtime to patch. OGG files are kept for reference but iOS
cannot decode them; convert to CAF/M4A for future audio wiring.
