# Ingests an UndertaleModTool export into the native app's Assets/ tree.
#
# The full ~1 GB dump stays on the PC. Only the frames/sounds/GML referenced
# here are copied into the bundle. This script is intentionally idempotent.
#
#   .\Scripts\ingest-umt.ps1 -ExportRoot "C:\path\to\frickbears3-4ld-v2.2.2"
#
# UndertaleModTool CLI export example:
#   UndertaleModCli data.win -o <ExportRoot> --export-code
#   UndertaleModCli data.win -o <ExportRoot> --export-sprites --export-sounds

param(
    [Parameter(Mandatory = $true)]
    [string]$ExportRoot,
    [string]$SpritesSubdir = "Open AI stuff\Sprites",
    [string]$SoundsSubdir = "Open AI stuff\SoundEffects",
    [string]$CodeSubdir = "Export_Code",
    [string]$RoomsSubdir = "Export_Rooms",
    [switch]$SkipAudio
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$assetsRoot = Join-Path $projectRoot "Assets"

$srcSprites = Join-Path $ExportRoot $SpritesSubdir
$srcSounds = Join-Path $ExportRoot $SoundsSubdir
$srcCode = Join-Path $ExportRoot $CodeSubdir
$srcRooms = Join-Path $ExportRoot $RoomsSubdir

foreach ($required in @($srcSprites, $srcSounds)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Expected export folder not found: $required"
    }
}

function Copy-FrameSet {
    param(
        [string]$Prefix,
        [string]$Destination,
        [int]$Expected
    )

    $nested = Join-Path $srcSprites $Prefix.TrimEnd("_")
    if (Test-Path -LiteralPath $nested) {
        $files = @(Get-ChildItem -LiteralPath $nested -File -Filter "*.png")
    }
    else {
        $files = @(Get-ChildItem -LiteralPath $srcSprites -File -Filter "$Prefix*.png")
    }

    if ($files.Count -lt $Expected) {
        Write-Warning "Expected $Expected frames for $Prefix but found $($files.Count); using what exists."
    }
    if ($files.Count -eq 0) { return 0 }

    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    $files | Copy-Item -Destination $Destination -Force
    Write-Host "Sprites: $($files.Count) frames -> $Destination"
    return $files.Count
}

$sets = @(
    @{ Prefix = "sFFS_Tiles_";        Dest = "Sprites\Fredsweeper\sFFS_Tiles";         Expected = 17 },
    @{ Prefix = "sFFS_TilesSmall_";   Dest = "Sprites\Fredsweeper\sFFS_TilesSmall";    Expected = 15 },
    @{ Prefix = "sCC_Cupcake_";       Dest = "Sprites\CupcakeClicker\sCC_Cupcake";     Expected = 4 },
    @{ Prefix = "sMManiac_MusicMan_"; Dest = "Sprites\MusicManiac\sMManiac_MusicMan";  Expected = 6 },
    @{ Prefix = "sMManiac_Note_";     Dest = "Sprites\MusicManiac\sMManiac_Note";      Expected = 4 },
    # Office / night-loop layer. These are the frames FBOfficeScene draws:
    # static walls, the animated fan, door, monitor and camera buttons.
    @{ Prefix = "sOfficeDark_";       Dest = "Sprites\Office\sOfficeDark";             Expected = 1 },
    @{ Prefix = "sOfficeFan_";        Dest = "Sprites\Office\sOfficeFan";              Expected = 3 },
    @{ Prefix = "sOfficeUI_";         Dest = "Sprites\Office\sOfficeUI";               Expected = 1 },
    @{ Prefix = "sOfficeWallBack_";   Dest = "Sprites\Office\sOfficeWallBack";         Expected = 1 },
    @{ Prefix = "sOfficeWallBase_";   Dest = "Sprites\Office\sOfficeWallBase";         Expected = 1 },
    @{ Prefix = "sOfficeWallFront_";  Dest = "Sprites\Office\sOfficeWallFront";        Expected = 1 },
    @{ Prefix = "sOfficeWallLeft_";   Dest = "Sprites\Office\sOfficeWallLeft";         Expected = 1 },
    @{ Prefix = "sOfficeWallOutside_";Dest = "Sprites\Office\sOfficeWallOutside";      Expected = 3 },
    @{ Prefix = "sDoor_";             Dest = "Sprites\Office\sDoor";                   Expected = 1 },
    @{ Prefix = "sMonitorScreen_";    Dest = "Sprites\Office\sMonitorScreen";          Expected = 1 },
    @{ Prefix = "sCamButton_";        Dest = "Sprites\Office\sCamButton";              Expected = 2 }
)

$manifestSets = @()
foreach ($set in $sets) {
    $count = Copy-FrameSet -Prefix $set.Prefix -Destination (Join-Path $assetsRoot $set.Dest) -Expected $set.Expected
    if ($count -gt 0) {
        $manifestSets += [pscustomobject]@{
            folder = ($set.Dest -replace "\\", "/")
            prefix = $set.Prefix
            count  = $count
        }
    }
}

# GML is bundled read-only for reference while each script is translated to
# Swift. It is never executed by the app.
if (Test-Path -LiteralPath $srcCode) {
    $gmlDest = Join-Path $assetsRoot "GML"
    New-Item -ItemType Directory -Force -Path $gmlDest | Out-Null
    Get-ChildItem -LiteralPath $srcCode -File -Filter "*.gml" | Copy-Item -Destination $gmlDest -Force
    Write-Host "Code: copied $((Get-ChildItem -LiteralPath $gmlDest -File -Filter '*.gml').Count) GML files for reference"
}

$manifestSounds = @()
if (-not $SkipAudio) {
    $ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
    $sfxDest = Join-Path $assetsRoot "Sounds"
    New-Item -ItemType Directory -Force -Path $sfxDest | Out-Null

    foreach ($name in @("sfxBitCrunch", "sfxBitExplosion", "sfxBitPlace")) {
        $ogg = Join-Path $srcSounds "$name.ogg"
        if (-not (Test-Path -LiteralPath $ogg)) { continue }
        Copy-Item -LiteralPath $ogg -Destination $sfxDest -Force
        $caf = Join-Path $sfxDest "$name.caf"
        if ($ffmpeg) {
            & $ffmpeg.Source -y -loglevel error -i $ogg -c:a pcm_s16le -ar 44100 $caf
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for $name" }
        }
        # Only advertise a runtime file that actually exists. iOS cannot decode
        # OGG natively, so without ffmpeg the sound is omitted rather than
        # pointing at a missing CAF.
        if (Test-Path -LiteralPath $caf) {
            $manifestSounds += [pscustomobject]@{ id = $name; path = "Sounds/$name.caf" }
        }
    }

    $music = Join-Path $srcSounds "mus_Carnie.ogg"
    if (Test-Path -LiteralPath $music) {
        Copy-Item -LiteralPath $music -Destination $sfxDest -Force
        $m4a = Join-Path $sfxDest "mus_Carnie.m4a"
        if ($ffmpeg) {
            & $ffmpeg.Source -y -loglevel error -i $music -c:a aac -b:a 128k -ar 44100 $m4a
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for mus_Carnie" }
        }
        if (Test-Path -LiteralPath $m4a) {
            $manifestSounds += [pscustomobject]@{ id = "mus_Carnie"; path = "Sounds/mus_Carnie.m4a" }
        }
    }
}

$manifestRooms = @{}
foreach ($name in @("Office", "MinigameMap", "FredbearMinigames", "Fredbear_MonitorMinigame")) {
    $png = Join-Path $srcRooms "$name.png"
    if (Test-Path -LiteralPath $png) {
        $dest = Join-Path $assetsRoot "Rooms"
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        Copy-Item -LiteralPath $png -Destination $dest -Force
        $manifestRooms[$name] = "Rooms/$name.png"
    }
}

$soundMap = @{}
foreach ($sound in $manifestSounds) { $soundMap[$sound.id] = $sound.path }

$manifest = [ordered]@{
    schemaVersion = 2
    displayName   = "Frickbear's 3 native asset bundle"
    sourceBuild   = "Four Layers Down 2.2.2"
    rooms         = $manifestRooms
    spriteSets    = @{}
    sounds        = $soundMap
}
foreach ($set in $manifestSets) {
    $manifest.spriteSets[$set.prefix.TrimEnd("_")] = @{
        folder = $set.folder
        prefix = $set.prefix
        count  = $set.count
    }
}

# FBAssets looks up sets by logical id, not raw prefix.
$aliases = @{
    "tiles"      = "sFFS_Tiles"
    "tilesSmall" = "sFFS_TilesSmall"
    "cupcake"    = "sCC_Cupcake"
    "musicMan"   = "sMManiac_MusicMan"
    "note"       = "sMManiac_Note"
    "officeDark" = "sOfficeDark"
    "officeFan"  = "sOfficeFan"
    "officeUI"   = "sOfficeUI"
    "wallBack"   = "sOfficeWallBack"
    "wallBase"   = "sOfficeWallBase"
    "wallFront"  = "sOfficeWallFront"
    "wallLeft"   = "sOfficeWallLeft"
    "wallOutside"= "sOfficeWallOutside"
    "door"       = "sDoor"
    "monitor"    = "sMonitorScreen"
    "camButton"  = "sCamButton"
}
$resolved = @{}
foreach ($alias in $aliases.Keys) {
    if ($manifest.spriteSets.Contains($aliases[$alias])) {
        $resolved[$alias] = $manifest.spriteSets[$aliases[$alias]]
    }
}
$manifest.spriteSets = $resolved

$manifestPath = Join-Path $assetsRoot "manifest.json"
$manifest | ConvertTo-Json -Depth 6 | Set-Content -Path $manifestPath -Encoding UTF8
Write-Host "Wrote $manifestPath"
