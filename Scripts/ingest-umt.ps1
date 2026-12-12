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
    @{ Prefix = "sTrashStacker_Blocks_"; Dest = "Sprites\TrashStacker\sTrashStacker_Blocks"; Expected = 8 },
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
    @{ Prefix = "sCamButton_";        Dest = "Sprites\Office\sCamButton";              Expected = 2 },
    # Camera + core animatronic layer, driven by FBAIManager.
    @{ Prefix = "sCameraViews_";      Dest = "Sprites\Office\sCameraViews";            Expected = 8 },
    @{ Prefix = "sCameraUI_";         Dest = "Sprites\Office\sCameraUI";               Expected = 4 },
    @{ Prefix = "sCameras_Freddy_";   Dest = "Sprites\Animatronics\sCameras_Freddy";   Expected = 6 },
    @{ Prefix = "sCameras_Bonnie_";   Dest = "Sprites\Animatronics\sCameras_Bonnie";   Expected = 3 },
    @{ Prefix = "sCameras_Chica_";    Dest = "Sprites\Animatronics\sCameras_Chica";    Expected = 3 },
    @{ Prefix = "sCameras_Foxy_";     Dest = "Sprites\Animatronics\sCameras_Foxy";     Expected = 4 },
    @{ Prefix = "sCamRadarIcon_Freddy_"; Dest = "Sprites\Animatronics\sCamRadarIcon_Freddy"; Expected = 1 },
    @{ Prefix = "sCamRadarIcon_Bonnie_"; Dest = "Sprites\Animatronics\sCamRadarIcon_Bonnie"; Expected = 1 },
    @{ Prefix = "sCamRadarIcon_Chica_";  Dest = "Sprites\Animatronics\sCamRadarIcon_Chica";  Expected = 1 },
    @{ Prefix = "sCamRadarIcon_Foxy_";   Dest = "Sprites\Animatronics\sCamRadarIcon_Foxy";   Expected = 2 },
    @{ Prefix = "sJumpscare_Freddy_"; Dest = "Sprites\Animatronics\sJumpscare_Freddy"; Expected = 3 },
    @{ Prefix = "sJumpscare_Bonnie_"; Dest = "Sprites\Animatronics\sJumpscare_Bonnie"; Expected = 3 },
    @{ Prefix = "sJumpscare_Chica_";  Dest = "Sprites\Animatronics\sJumpscare_Chica";  Expected = 3 },
    @{ Prefix = "sJumpscare_Foxy_";   Dest = "Sprites\Animatronics\sJumpscare_Foxy";   Expected = 6 },
    # Vent group: one shared eye sprite (8 character indices) and jumpscares.
    @{ Prefix = "sVentEyes_";         Dest = "Sprites\Animatronics\sVentEyes";         Expected = 8 },
    @{ Prefix = "sJumpscare_ToyBonnie_";     Dest = "Sprites\Animatronics\sJumpscare_ToyBonnie";     Expected = 3 },
    @{ Prefix = "sJumpscare_WitheredChica_"; Dest = "Sprites\Animatronics\sJumpscare_WitheredChica"; Expected = 3 },
    @{ Prefix = "sJumpscare_BB_";            Dest = "Sprites\Animatronics\sJumpscare_BB";            Expected = 3 },
    @{ Prefix = "sJumpscare_Lefty_";         Dest = "Sprites\Animatronics\sJumpscare_Lefty";         Expected = 3 },
    @{ Prefix = "sJumpscare_Pigpatch_";      Dest = "Sprites\Animatronics\sJumpscare_Pigpatch";      Expected = 3 },
    @{ Prefix = "sJumpscare_NeddBear_";      Dest = "Sprites\Animatronics\sJumpscare_NeddBear";      Expected = 3 },
    # Window / flashlight wave: shared window actor plus doorway runner.
    @{ Prefix = "sEndoskeleton_";       Dest = "Sprites\Animatronics\sEndoskeleton";       Expected = 4 },
    @{ Prefix = "sWitheredFoxyHead_";   Dest = "Sprites\Animatronics\sWitheredFoxyHead";   Expected = 4 },
    @{ Prefix = "sWitheredFoxyBody_";   Dest = "Sprites\Animatronics\sWitheredFoxyBody";   Expected = 1 },
    @{ Prefix = "sWitheredFoxyArm_";    Dest = "Sprites\Animatronics\sWitheredFoxyArm";    Expected = 2 },
    @{ Prefix = "sJackOBonnie_Head_";   Dest = "Sprites\Animatronics\sJackOBonnie_Head";   Expected = 1 },
    @{ Prefix = "sJackOBonnie_Arm_";    Dest = "Sprites\Animatronics\sJackOBonnie_Arm";    Expected = 1 },
    @{ Prefix = "sJumpscare_Endoskeleton_";   Dest = "Sprites\Animatronics\sJumpscare_Endoskeleton";   Expected = 3 },
    @{ Prefix = "sJumpscare_WitheredFoxy_";   Dest = "Sprites\Animatronics\sJumpscare_WitheredFoxy";   Expected = 3 },
    @{ Prefix = "sJumpscare_JackOBonnie_";    Dest = "Sprites\Animatronics\sJumpscare_JackOBonnie";    Expected = 3 },
    # Camera-puzzle group: Mangle, Phantoms, Marionette, Music Man, Springtrap.
    @{ Prefix = "sCameras_Mangle_";         Dest = "Sprites\Animatronics\sCameras_Mangle";         Expected = 1 },
    @{ Prefix = "sMangleStickyNote_";       Dest = "Sprites\Animatronics\sMangleStickyNote";       Expected = 9 },
    @{ Prefix = "sCamRadarIcon_Mangle_";    Dest = "Sprites\Animatronics\sCamRadarIcon_Mangle";    Expected = 1 },
    @{ Prefix = "sJumpscare_Mangle_";       Dest = "Sprites\Animatronics\sJumpscare_Mangle";       Expected = 3 },
    @{ Prefix = "sCameras_Phantoms_";       Dest = "Sprites\Animatronics\sCameras_Phantoms";       Expected = 6 },
    @{ Prefix = "sCamRadarIcon_Phantoms_";  Dest = "Sprites\Animatronics\sCamRadarIcon_Phantoms";  Expected = 6 },
    @{ Prefix = "sJumpscare_Phantoms_";     Dest = "Sprites\Animatronics\sJumpscare_Phantoms";     Expected = 18 },
    @{ Prefix = "sCameras_Marionette_";     Dest = "Sprites\Animatronics\sCameras_Marionette";     Expected = 2 },
    @{ Prefix = "sMarionetteWarning_";      Dest = "Sprites\Animatronics\sMarionetteWarning";      Expected = 2 },
    @{ Prefix = "sCamRadarIcon_Marionette_";Dest = "Sprites\Animatronics\sCamRadarIcon_Marionette";Expected = 1 },
    @{ Prefix = "sJumpscare_Marionette_";   Dest = "Sprites\Animatronics\sJumpscare_Marionette";   Expected = 3 },
    @{ Prefix = "sCameras_Springtrap_";     Dest = "Sprites\Animatronics\sCameras_Springtrap";     Expected = 5 },
    @{ Prefix = "sCamRadarIcon_Springtrap_";Dest = "Sprites\Animatronics\sCamRadarIcon_Springtrap";Expected = 1 },
    @{ Prefix = "sJumpscare_Springtrap_";   Dest = "Sprites\Animatronics\sJumpscare_Springtrap";   Expected = 3 },
  @{ Prefix = "sJumpscare_ScrapBaby_";    Dest = "Sprites\Animatronics\sJumpscare_ScrapBaby";    Expected = 3 },
  @{ Prefix = "sJumpscare_Sparky_";      Dest = "Sprites\Animatronics\sJumpscare_Sparky";      Expected = 3 },
  @{ Prefix = "sJumpscare_Popgoes_";     Dest = "Sprites\Animatronics\sJumpscare_Popgoes";     Expected = 3 },
  @{ Prefix = "sJumpscare_MXES_";        Dest = "Sprites\Animatronics\sJumpscare_MXES";        Expected = 3 },
  @{ Prefix = "sJumpscare_MoltenFreddy_"; Dest = "Sprites\Animatronics\sJumpscare_MoltenFreddy"; Expected = 3 },
  @{ Prefix = "sJumpscare_TwistedWolf_";  Dest = "Sprites\Animatronics\sJumpscare_TwistedWolf";  Expected = 3 },
  @{ Prefix = "sJumpscare_Candy_";        Dest = "Sprites\Animatronics\sJumpscare_Candy";        Expected = 3 },
  @{ Prefix = "sJumpscare_JackOChica_";   Dest = "Sprites\Animatronics\sJumpscare_JackOChica";   Expected = 3 },
  @{ Prefix = "sJumpscare_FuntimeFreddy_"; Dest = "Sprites\Animatronics\sJumpscare_FuntimeFreddy"; Expected = 6 },
  @{ Prefix = "sJumpscare_FuntimeFoxy_";   Dest = "Sprites\Animatronics\sJumpscare_FuntimeFoxy";   Expected = 3 },
  @{ Prefix = "sJumpscare_Ballora_";       Dest = "Sprites\Animatronics\sJumpscare_Ballora";       Expected = 3 },
  @{ Prefix = "sJumpscare_MrHugs_";       Dest = "Sprites\Animatronics\sJumpscare_MrHugs";       Expected = 3 },
  # Nightmare group: Plushtrap, Nightmare Fredbear, Nightmare BB, Nightmarionne.
  @{ Prefix = "sPlushtrapHead_";           Dest = "Sprites\Animatronics\sPlushtrapHead";           Expected = 2 },
  @{ Prefix = "sPlushtrapEar_";            Dest = "Sprites\Animatronics\sPlushtrapEar";            Expected = 2 },
  @{ Prefix = "sJumpscare_Plushtrap_";     Dest = "Sprites\Animatronics\sJumpscare_Plushtrap";     Expected = 3 },
  @{ Prefix = "sFredbearJaw_";             Dest = "Sprites\Animatronics\sFredbearJaw";             Expected = 2 },
  @{ Prefix = "sJumpscare_NightmareFredbear_"; Dest = "Sprites\Animatronics\sJumpscare_NightmareFredbear"; Expected = 3 },
  @{ Prefix = "sCameras_NightmareBB_";     Dest = "Sprites\Animatronics\sCameras_NightmareBB";     Expected = 2 },
  @{ Prefix = "sCameras_NightmareBBEye_";  Dest = "Sprites\Animatronics\sCameras_NightmareBBEye";  Expected = 2 },
  @{ Prefix = "sCamRadarIcon_NightmareBB_";Dest = "Sprites\Animatronics\sCamRadarIcon_NightmareBB";Expected = 1 },
  @{ Prefix = "sJumpscare_NightmareBB_";   Dest = "Sprites\Animatronics\sJumpscare_NightmareBB";   Expected = 3 },
  @{ Prefix = "sNightmarionneHead_";       Dest = "Sprites\Animatronics\sNightmarionneHead";       Expected = 3 },
  @{ Prefix = "sNightmarionneTorso_";      Dest = "Sprites\Animatronics\sNightmarionneTorso";      Expected = 1 },
  @{ Prefix = "sNightmarionneArm_";        Dest = "Sprites\Animatronics\sNightmarionneArm";        Expected = 4 },
  @{ Prefix = "sJumpscare_Nightmarionne_"; Dest = "Sprites\Animatronics\sJumpscare_Nightmarionne"; Expected = 3 },
  # FNAF-2 office group: Toy Chica + cupcake, Withered Freddy, Withered Bonnie,
  # Fredbear boss attack (126/127) - simplified office boss threat.
  @{ Prefix = "sJumpscare_Fredbear_";    Dest = "Sprites\Animatronics\sJumpscare_Fredbear";    Expected = 3 },
  @{ Prefix = "sJumpscare_PhonyBoss_";  Dest = "Sprites\Animatronics\sJumpscare_PhonyBoss";  Expected = 3 },
  @{ Prefix = "sJumpscare_FelixTheShark_"; Dest = "Sprites\Animatronics\sJumpscare_FelixTheShark"; Expected = 3 },
  @{ Prefix = "sJumpscare_Salvage_";       Dest = "Sprites\Animatronics\sJumpscare_Salvage";       Expected = 3 },
  @{ Prefix = "sJumpscare_EndoChaser_";    Dest = "Sprites\Animatronics\sJumpscare_EndoChaser";    Expected = 3 },
  # Shadow Freddy and RWQFSFASXC.
  @{ Prefix = "sCupcake_";                 Dest = "Sprites\Animatronics\sCupcake";                 Expected = 3 },
  @{ Prefix = "sWitheredFreddy_Head_";     Dest = "Sprites\Animatronics\sWitheredFreddy_Head";     Expected = 1 },
  @{ Prefix = "sWitheredFreddy_Jaw_";      Dest = "Sprites\Animatronics\sWitheredFreddy_Jaw";      Expected = 1 },
  @{ Prefix = "sWitheredFreddy_Torso_";    Dest = "Sprites\Animatronics\sWitheredFreddy_Torso";    Expected = 1 },
  @{ Prefix = "sWitheredFreddy_ArmFront_"; Dest = "Sprites\Animatronics\sWitheredFreddy_ArmFront"; Expected = 1 },
  @{ Prefix = "sWitheredFreddy_ArmBack_";  Dest = "Sprites\Animatronics\sWitheredFreddy_ArmBack";  Expected = 1 },
  @{ Prefix = "sWitheredBonnieHead_";      Dest = "Sprites\Animatronics\sWitheredBonnieHead";      Expected = 1 },
  @{ Prefix = "sWitheredBonnieTorso_";     Dest = "Sprites\Animatronics\sWitheredBonnieTorso";     Expected = 1 },
  @{ Prefix = "sWitheredBonnieLegs_";      Dest = "Sprites\Animatronics\sWitheredBonnieLegs";      Expected = 1 },
  @{ Prefix = "sWitheredBonnieArm_";       Dest = "Sprites\Animatronics\sWitheredBonnieArm";       Expected = 1 },
  @{ Prefix = "sWitheredBonnieWires_";     Dest = "Sprites\Animatronics\sWitheredBonnieWires";     Expected = 1 },
  @{ Prefix = "sShadowFreddy_";            Dest = "Sprites\Animatronics\sShadowFreddy";            Expected = 1 },
  @{ Prefix = "sRWQOffice_";               Dest = "Sprites\Animatronics\sRWQOffice";               Expected = 2 },
  @{ Prefix = "sJumpscare_ToyChica_";      Dest = "Sprites\Animatronics\sJumpscare_ToyChica";      Expected = 3 },
  @{ Prefix = "sJumpscare_WitheredFreddy_";Dest = "Sprites\Animatronics\sJumpscare_WitheredFreddy";Expected = 3 },
  @{ Prefix = "sJumpscare_WitheredBonnie_";Dest = "Sprites\Animatronics\sJumpscare_WitheredBonnie";Expected = 3 },
  @{ Prefix = "sJumpscare_RWQFSFASXC_";    Dest = "Sprites\Animatronics\sJumpscare_RWQFSFASXC";    Expected = 3 },
    @{ Prefix = "sMusicManHead_";           Dest = "Sprites\Animatronics\sMusicManHead";           Expected = 1 }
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

    # Curated sound set: keep small and explicit. iOS cannot decode OGG natively,
    # so we convert to CAF (sfx) / M4A (music) when ffmpeg is available.
    $sfxNames = @(
        "sfxBitCrunch", "sfxBitExplosion", "sfxBitPlace", "sfxBitBoost", "sfxBitFail", "sfxTally", "sfxBitThud", "sfxBitDash", "sfxBitMotor", "sfxBitPunish", "sfxTick", "sfxBitCollect", "sfxChildrenCheering",
        "sfxMonitor", "sfxBump", "sfxError", "sfxNOTHING",
        "sfxMaskOn", "sfxMaskOff",
        "sfxFlashlightOn", "sfxFlashlightOff",
        "sfxDoor", "sfxFan", "sfxWindowScare", "sfxVentRumble",
        "sfxServo", "sfxMetalSlam", "sfxShortCircuit", "sfxFireImpact",
        "sfxJumpscareNormal", "sfxJumpscareHigh", "sfxJumpscare_Funny_Pingas", "sfxJumpscareLow", "sfxJumpscareLowest", "sfxJumpscareRetro", "sfxJumpscareDemonic", "sfxJumpscareSalvage", "sfxJumpscarePhony", "sfxJumpscareOrville", "sfxJumpscareEXE", "sfxJumpscarePhantom", "sfxFredbearGrowl2",
        "sfxPowerDown", "sfxGoldenFreddyGiggle",
        "sfxPhoneRing", "sfxSteps", "sfxGrowl", "sfxEndoCreak", "sfxFoxyRun", "sfxFreddyLaugh2", "sfxBlock", "sfxKnocking", "sfxDiscordPing", "sfxMoltenFreddyClatter", "sfxClatter", "sfxRecordScratch", "voc_MusicMan_Chuckle", "voc_ToyBonnie_OhSecurityGuy", "voc_BB_Hi", "voc_JJ_Hello",
        "voc_ToyBonnie_ISeeYou", "voc_ToyBonnie_ISpy", "voc_ToyBonnie_JustFreddy", "voc_ToyBonnie_FindYouEventually", "voc_ToyBonnie_TimeForThis", "voc_ToyBonnie_Shades1", "voc_ToyBonnie_Shades2",
        "voc_BB_Hello2", "voc_BB_Hello3", "voc_BB_BuhBye", "voc_BB_Laugh1", "voc_BB_Laugh2", "voc_BB_Laugh3", "voc_BB_Shades",
        "voc_JJ_HelloThere2", "voc_JJ_ByeBye1", "voc_JJ_ByeBye2", "voc_JJ_Shades1", "voc_JJ_Shades2", "voc_JJ_Oopsies",
        "voc_Lefty_Shhhhhhhhhh", "sfxVentSqueak2",
        "voc_WitheredChica_InHereSomewhere", "voc_WitheredChica_NeedAHug", "voc_WitheredChica_SqueezePastHere", "voc_WitheredChica_MySensors", "voc_WitheredChica_SeeingThings", "voc_WitheredChica_TheWind", "voc_WitheredChica_Shades", "voc_WitheredChica_BigButt",
        "voc_MrHippo_FakeDeathcoin", "voc_MrHippo_Ramble_Magic", "voc_MrHippo_Ramble_Monty", "voc_MrHippo_Ramble_Toys", "voc_MrHippo_Ramble_VideoGames",
        "sfxJackOBonnieRun",
        "sfxCartoonPop", "sfxMarioKick", "sfxMetalFootstep", "sfxWitheredFreddyBlocked", "sfxStareStatic",
        "sfxPlushtrapScrape", "voc_Plushtrap_ACK", "sfxNightmarionneAppear", "sfxNightmarionneGarble",
        "sfxBitKnockout", "sfxPlantFootstep", "sfxBurning",
        "sfxMinireena1", "sfxMinireena2", "sfxMinireena3", "sfxMinireena4", "sfxBalloraMusicBox", "sfxBalloraWarning", "sfxCartoonDing",
        "sfxMrHugsApproach", "sfxClockTickdown", "sfxNightmareBonnieRun",
        "sfxScrapBabyRun", "sfxPopgoesMove",
        "sfxSparkyCue", "sfxSparkyDie", "sfxMXES_Rise", "sfxMXES_Fall", "sfxMXES_Zap",
        "sfxFrostbearWind", "sfxSparkleImpact",
        "sfxCoffeeBounce", "sfxCoffeeWarning", "sfxFoxyEXECountdown", "sfxMalhareBlip", "sfxIgnitedFreddy_Static", "voc_FoxyEXE_Laugh",
        "sfxTaunt", "sfxBitBoost", "sfxBitExplosionAlt", "sfxBitJump", "sfxBitThud",
        "sfxPluck", "sfxSalvage_WireDrop", "sfxSalvage_WireShoot", "sfxWoodBreak",
        "sfxDeedee_Reel", "sfxDeedee_Splash",
        "sfxOrvilleAppears", "sfxSwoosh",
        "sfxEat",
        "sfxPowerOn", "voc_ShadowFreddy_Laugh",
        "sfxBaby",
        "sfxHappyFrogJingle", "sfxHappyFrog_Rumble",
        "sfxDoofas_Pop", "sfxDoofas_Collect",
        "sfxCupcakeBlink",
        "sfxBiteOf87", "sfxEnnardWarning",
        "sfxGrimmFoxyScreech",
        "sfxRWQ", "sfxRWQFade",
        "sfxRoxyCharge", "sfxRoxyAmbience", "sfxWhipCrack", "sfxRoxyComplete",
        "sfxMontyWoosh", "sfxMontyWhistle", "sfxMontyStun",
        "sfxBigTopMusicBox",
        "sfxRalphMoan_Far1", "sfxRalphMoan_Far2", "sfxRalphMoan_Close",
        "sfxMetalImpact", "sfxScoop", "sfxGlamrockFreddy_Footstep1", "sfxGlamrockFreddy_Footstep2",
        "sfxSpringBonnieAmbience", "sfxSpringBonnieHurt",
        "sfxReagentBubbling", "sfxReagentAppear", "sfxReagentLeave",
        "sfxControlPanel_Open", "sfxControlPanel_Select", "sfxControlPanel_TaskDone", "sfxControlPanel_Close",
        "sfxFreddleScare",
        "sfxIgnitedFreddy_Laugh", "sfxIgnitedFreddy_Hit2", "sfxIgnitedFreddy_Hit1",
        "sfxTrashGang_Clatter",
        "sfxBonClatter", "sfxBonJauntyTune", "sfxZap2",
        "sfxJackie_Released", "sfxJackie_Crank",
        "sfxMagicRainbow_Charge", "sfxSalvageGarble", "sfxVentSqueak",
        "sfxPaperFlip",
        "voc_FuntimeFreddy_Laugh1", "voc_FuntimeFreddy_CountTheWays", "voc_FuntimeFreddy_OverHere",
        "voc_FuntimeFreddy_BlowOutTheCandles", "voc_FuntimeFreddy_CheckThisOut", "voc_FuntimeFreddy_SeeSomethingCool",
        "voc_FuntimeFreddy_BigHug", "voc_FuntimeFreddy_HereICome", "voc_FuntimeFreddy_TakeItAway", "voc_FuntimeFreddy_ASurprise",
        "voc_FuntimeFreddy_Doh1", "voc_FuntimeFreddy_Doh2", "voc_FuntimeFreddy_ComeOn1", "voc_FuntimeFreddy_ComeOn2", "voc_FuntimeFreddy_Mumbling",
        "sfxCartoonHitSlip", "sfxPunch1", "sfxPunch2", "sfxPunch3",
        "voc_NightmareBB_Laugh1", "voc_NightmareBB_Laugh2", "voc_NightmareBB_Laugh3",
        "voc_NightmareBB_Hurt1", "voc_NightmareBB_Hurt2", "voc_NightmareBB_Hurt3", "voc_NightmareBB_Hurt4", "voc_NightmareBB_Hurt5",
        "voc_NightmareBB_Leave1", "voc_NightmareBB_Leave2", "voc_NightmareBB_Leave3",
        "sfxClick", "sfxZap", "sfxHeater", "sfxSpringtrapMove1", "sfxSpringtrapMove2", "sfxMangleGarble",
        "sfxCamSwitch", "sfx6AM"
    )
    foreach ($name in $sfxNames) {
        $ogg = Join-Path $srcSounds "$name.ogg"
        if (-not (Test-Path -LiteralPath $ogg)) { continue }
        Copy-Item -LiteralPath $ogg -Destination $sfxDest -Force
        $caf = Join-Path $sfxDest "$name.caf"
        if ($ffmpeg) {
            & $ffmpeg.Source -y -loglevel error -i $ogg -c:a pcm_s16le -ar 44100 $caf
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for $name" }
        }
        if (Test-Path -LiteralPath $caf) {
            $manifestSounds += [pscustomobject]@{ id = $name; path = "Sounds/$name.caf" }
        }
    }

    # Nightly Phone Guy calls. Convert to AAC/M4A to keep the curated bundle compact.
    $m4aSoundNames = @("vocPhoneGuy1", "vocPhoneGuy2", "vocPhoneGuy3", "vocPhoneGuy4", "vocPhoneGuy5", "vocPhoneGuy6", "voc_PhoneCallTutorial", "voc_PhoneCall_FrickRoll", "voc_PhoneCall_WithLyrics", "voc_PhonyCall", "voc_Michael_Call1")
    foreach ($name in $m4aSoundNames) {
        $ogg = Join-Path $srcSounds "$name.ogg"
        if (-not (Test-Path -LiteralPath $ogg)) { continue }
        Copy-Item -LiteralPath $ogg -Destination $sfxDest -Force
        $m4a = Join-Path $sfxDest "$name.m4a"
        if ($ffmpeg) {
            & $ffmpeg.Source -y -loglevel error -i $ogg -c:a aac -b:a 128k -ar 44100 $m4a
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for $name" }
        }
        if (Test-Path -LiteralPath $m4a) {
            $manifestSounds += [pscustomobject]@{ id = $name; path = "Sounds/$name.m4a" }
        }
    }

    $musicNames = @("mus_Carnie")
    foreach ($name in $musicNames) {
        $ogg = Join-Path $srcSounds "$name.ogg"
        if (-not (Test-Path -LiteralPath $ogg)) { continue }
        Copy-Item -LiteralPath $ogg -Destination $sfxDest -Force
        $m4a = Join-Path $sfxDest "$name.m4a"
        if ($ffmpeg) {
            & $ffmpeg.Source -y -loglevel error -i $ogg -c:a aac -b:a 128k -ar 44100 $m4a
            if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for $name" }
        }
        if (Test-Path -LiteralPath $m4a) {
            $manifestSounds += [pscustomobject]@{ id = $name; path = "Sounds/$name.m4a" }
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
    "trashBlocks" = "sTrashStacker_Blocks"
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
    "cameraView" = "sCameraViews"
    "cameraUI"   = "sCameraUI"
    "camFreddy"  = "sCameras_Freddy"
    "camBonnie"  = "sCameras_Bonnie"
    "camChica"   = "sCameras_Chica"
    "camFoxy"    = "sCameras_Foxy"
    "radarFreddy"= "sCamRadarIcon_Freddy"
    "radarBonnie"= "sCamRadarIcon_Bonnie"
    "radarChica" = "sCamRadarIcon_Chica"
    "radarFoxy"  = "sCamRadarIcon_Foxy"
    "jumpFreddy" = "sJumpscare_Freddy"
    "jumpBonnie" = "sJumpscare_Bonnie"
    "jumpChica"  = "sJumpscare_Chica"
    "jumpFoxy"   = "sJumpscare_Foxy"
    "ventEyes"   = "sVentEyes"
    "jumpToyBonnie"     = "sJumpscare_ToyBonnie"
    "jumpWitheredChica" = "sJumpscare_WitheredChica"
    "jumpBB"            = "sJumpscare_BB"
    "jumpLefty"         = "sJumpscare_Lefty"
    "jumpPigpatch"      = "sJumpscare_Pigpatch"
    "jumpNeddBear"      = "sJumpscare_NeddBear"
    "endoWindow"   = "sEndoskeleton"
    "foxyHead"     = "sWitheredFoxyHead"
    "foxyBody"     = "sWitheredFoxyBody"
    "foxyArm"      = "sWitheredFoxyArm"
    "jackHead"     = "sJackOBonnie_Head"
    "jackArm"      = "sJackOBonnie_Arm"
    "jumpEndo"          = "sJumpscare_Endoskeleton"
    "jumpWitheredFoxy"  = "sJumpscare_WitheredFoxy"
    "jumpJackOBonnie"   = "sJumpscare_JackOBonnie"
    "camMangle"         = "sCameras_Mangle"
    "stickyNote"        = "sMangleStickyNote"
    "radarMangle"       = "sCamRadarIcon_Mangle"
    "jumpMangle"        = "sJumpscare_Mangle"
    "camPhantoms"       = "sCameras_Phantoms"
    "radarPhantoms"     = "sCamRadarIcon_Phantoms"
    "jumpPhantoms"      = "sJumpscare_Phantoms"
    "camMarionette"     = "sCameras_Marionette"
    "marionetteWarning" = "sMarionetteWarning"
    "radarMarionette"   = "sCamRadarIcon_Marionette"
    "jumpMarionette"    = "sJumpscare_Marionette"
    "camSpringtrap"     = "sCameras_Springtrap"
    "radarSpringtrap"   = "sCamRadarIcon_Springtrap"
    "jumpSpringtrap"    = "sJumpscare_Springtrap"
    "jumpScrapBaby"     = "sJumpscare_ScrapBaby"
    "jumpSparky"        = "sJumpscare_Sparky"
    "jumpPopgoes"       = "sJumpscare_Popgoes"
    "jumpMXES"          = "sJumpscare_MXES"
    "jumpMoltenFreddy"  = "sJumpscare_MoltenFreddy"
    "jumpTwistedWolf"   = "sJumpscare_TwistedWolf"
    "jumpCandy"         = "sJumpscare_Candy"
    "jumpJackOChica"    = "sJumpscare_JackOChica"
    "jumpFuntimeFreddy" = "sJumpscare_FuntimeFreddy"
    "jumpFuntimeFoxy"   = "sJumpscare_FuntimeFoxy"
    "jumpBallora"       = "sJumpscare_Ballora"
    "jumpMrHugs"        = "sJumpscare_MrHugs"
    "musicManHead"      = "sMusicManHead"
    "plushtrapHead"     = "sPlushtrapHead"
    "plushtrapEar"      = "sPlushtrapEar"
    "jumpPlushtrap"     = "sJumpscare_Plushtrap"
    "fredbearJaw"       = "sFredbearJaw"
    "jumpNightmareFredbear" = "sJumpscare_NightmareFredbear"
    "jumpFredbear"      = "sJumpscare_Fredbear"
    "jumpPhonyBoss"     = "sJumpscare_PhonyBoss"
    "jumpFelix"         = "sJumpscare_FelixTheShark"
    "jumpSalvage"       = "sJumpscare_Salvage"
    "jumpEndoChaser"    = "sJumpscare_EndoChaser"
    "camNightmareBB"    = "sCameras_NightmareBB"
    "camNightmareBBEye" = "sCameras_NightmareBBEye"
    "radarNightmareBB"  = "sCamRadarIcon_NightmareBB"
    "jumpNightmareBB"   = "sJumpscare_NightmareBB"
    "nightmarionneHead" = "sNightmarionneHead"
    "nightmarionneBody" = "sNightmarionneTorso"
    "nightmarionneArm"  = "sNightmarionneArm"
    "jumpNightmarionne" = "sJumpscare_Nightmarionne"
    "officeCupcake"     = "sCupcake"
    "witheredFreddyHead"     = "sWitheredFreddy_Head"
    "witheredFreddyJaw"      = "sWitheredFreddy_Jaw"
    "witheredFreddyTorso"    = "sWitheredFreddy_Torso"
    "witheredFreddyArmFront" = "sWitheredFreddy_ArmFront"
    "witheredFreddyArmBack"  = "sWitheredFreddy_ArmBack"
    "witheredBonnieHead"     = "sWitheredBonnieHead"
    "witheredBonnieTorso"    = "sWitheredBonnieTorso"
    "witheredBonnieLegs"     = "sWitheredBonnieLegs"
    "witheredBonnieArm"      = "sWitheredBonnieArm"
    "witheredBonnieWires"    = "sWitheredBonnieWires"
    "shadowFreddy"      = "sShadowFreddy"
    "rwqOffice"         = "sRWQOffice"
    "jumpToyChica"      = "sJumpscare_ToyChica"
    "jumpWitheredFreddy" = "sJumpscare_WitheredFreddy"
    "jumpWitheredBonnie" = "sJumpscare_WitheredBonnie"
    "jumpRWQ"           = "sJumpscare_RWQFSFASXC"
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



