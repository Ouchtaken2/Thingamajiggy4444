# Imports Simple FB3 Manager-style mod archives/folders into Assets/Mods so the
# native IPA can bundle them. This does not patch data.win/xdelta: those formats
# require the GameMaker runtime and are reported and removed here.
#
#   .\Scripts\ingest-mods.ps1 -Package "C:\Downloads\55_bear5.zip"
#   .\Scripts\ingest-mods.ps1 -Package "C:\Downloads\extracted_mod_folder"

param(
    [Parameter(Mandatory = $true)]
    [string]$Package,
    [string]$Destination = "Assets/Mods"
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not [System.IO.Path]::IsPathRooted($Destination)) {
    $Destination = Join-Path $projectRoot $Destination
}
New-Item -ItemType Directory -Force -Path $Destination | Out-Null

function Strip-JsonComments {
    param([string]$Text)
    $withoutBlocks = [regex]::Replace($Text, '/\*[\s\S]*?\*/', '')
    return [regex]::Replace($withoutBlocks, '(?m)//.*$', '')
}

function Read-JsonObject {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try {
        $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
        $clean = Strip-JsonComments -Text $raw
        if ([string]::IsNullOrWhiteSpace($clean)) { return $null }
        return ($clean | ConvertFrom-Json)
    }
    catch {
        Write-Warning "Could not parse $Path - $($_.Exception.Message)"
        return $null
    }
}

function Get-Value {
    param($Object, [string]$Name)
    if ($null -eq $Object) { return $null }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Get-ModKind {
    param([string]$Folder)

    $config = Read-JsonObject -Path (Join-Path $Folder 'config.sfb3')
    $configured = [string](Get-Value -Object $config -Name 'folder')
    switch ($configured.ToLowerInvariant()) {
        'skin' { return 'skins' }
        'skins' { return 'skins' }
        'office' { return 'offices' }
        'offices' { return 'offices' }
        'addon' { return 'addons' }
        'addons' { return 'addons' }
        'guard' { return 'addons' }
        'guards' { return 'addons' }
        'security guards' { return 'addons' }
        'security_guards' { return 'addons' }
        'animatronic' { return 'animatronics' }
        'animatronics' { return 'animatronics' }
    }

    $leaf = Split-Path -Path $Folder -Leaf
    if ($leaf -match '^\d+_' -and (Test-Path -LiteralPath (Join-Path $Folder 'sprites'))) {
        return 'skins'
    }
    if ((Test-Path -LiteralPath (Join-Path $Folder 'properties.txt')) -or
        (Test-Path -LiteralPath (Join-Path $Folder 'extras_info.txt')) -or
        (Test-Path -LiteralPath (Join-Path $Folder 'portrait.png'))) {
        return 'addons'
    }
    if (Test-Path -LiteralPath (Join-Path $Folder 'data.txt')) {
        if ((Test-Path -LiteralPath (Join-Path $Folder 'icon.png')) -and
            -not (Test-Path -LiteralPath (Join-Path $Folder 'sprites'))) {
            return 'offices'
        }
        return 'skins'
    }
    return 'unsupported'
}

function Get-ModName {
    param([string]$Folder, [string]$Kind)

    $config = Read-JsonObject -Path (Join-Path $Folder 'config.sfb3')
    $configured = Get-Value -Object $config -Name 'name'
    if ($configured) { return [string]$configured }

    $dataFile = if ($Kind -eq 'addons') { 'properties.txt' } else { 'data.txt' }
    $data = Read-JsonObject -Path (Join-Path $Folder $dataFile)
    $fromData = Get-Value -Object $data -Name 'Name'
    if ($fromData) { return [string]$fromData }
    return Split-Path -Path $Folder -Leaf
}

$source = $Package
$staging = $null
$extension = [System.IO.Path]::GetExtension($Package).ToLowerInvariant()
if ($extension -eq '.zip') {
    if (-not (Test-Path -LiteralPath $Package)) { throw "Archive not found: $Package" }
    $staging = Join-Path ([System.IO.Path]::GetTempPath()) ("fb3mods-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $staging | Out-Null
    Expand-Archive -LiteralPath $Package -DestinationPath $staging -Force
    $source = $staging
}
elseif (-not (Test-Path -LiteralPath $Package -PathType Container)) {
    throw "Expected a .zip archive or extracted mod folder: $Package"
}

$candidates = @()
$sourceIsMod = (Test-Path -LiteralPath (Join-Path $source 'config.sfb3')) -or
    (Test-Path -LiteralPath (Join-Path $source 'data.txt')) -or
    (Test-Path -LiteralPath (Join-Path $source 'properties.txt'))
if ($sourceIsMod) {
    $candidates += $source
}
else {
    $candidates += @(Get-ChildItem -LiteralPath $source -Directory -Recurse | Where-Object {
        (Test-Path -LiteralPath (Join-Path $_.FullName 'config.sfb3')) -or
        (Test-Path -LiteralPath (Join-Path $_.FullName 'data.txt')) -or
        (Test-Path -LiteralPath (Join-Path $_.FullName 'properties.txt'))
    } | ForEach-Object { $_.FullName })
}

if ($candidates.Count -eq 0) {
    throw "No mod folders with config.sfb3, data.txt or properties.txt were found in $Package"
}

foreach ($candidate in $candidates) {
    $kind = Get-ModKind -Folder $candidate
    $name = Get-ModName -Folder $candidate -Kind $kind
    $leaf = Split-Path -Path $candidate -Leaf
    if ($leaf -notmatch '^\d+_') {
        $leaf = ($name -replace '[^\w\-. ]', '_').Trim()
        if ([string]::IsNullOrWhiteSpace($leaf)) { $leaf = 'mod' }
    }

    $kindRoot = Join-Path $Destination $kind
    $target = Join-Path $kindRoot $leaf
    if ([System.IO.Path]::GetFullPath($candidate) -eq [System.IO.Path]::GetFullPath($target)) {
        Write-Warning "Skipping ${candidate}: source and destination are the same folder."
        continue
    }
    New-Item -ItemType Directory -Force -Path $kindRoot | Out-Null
    if (Test-Path -LiteralPath $target) {
        Remove-Item -LiteralPath $target -Recurse -Force
    }
    Copy-Item -LiteralPath $candidate -Destination $target -Recurse -Force

    Get-ChildItem -LiteralPath $target -Recurse -File | Where-Object {
        $_.Name -ieq 'data.win' -or
        $_.Extension -ieq '.xdelta' -or
        $_.Name -like 'Audiogroup*.dat'
    } | ForEach-Object {
        Write-Warning "Ignoring GameMaker-only file: $($_.FullName)"
        Remove-Item -LiteralPath $_.FullName -Force
    }

    if (-not (Test-Path -LiteralPath (Join-Path $target 'config.sfb3'))) {
        $thumbnail = if (Test-Path -LiteralPath (Join-Path $target 'sprites/icon.png')) { 'sprites/icon.png' }
            elseif (Test-Path -LiteralPath (Join-Path $target 'icon.png')) { 'icon.png' }
            elseif (Test-Path -LiteralPath (Join-Path $target 'portrait.png')) { 'portrait.png' }
            else { '' }
        $required = if ($kind -eq 'addons') { @('properties.txt') } else { @('data.txt') }
        $config = [ordered]@{
            folder           = $kind
            name             = $name
            thumbnail        = $thumbnail
            requiredFiles    = $required
            enabledByDefault = $false
        }
        $config | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $target 'config.sfb3') -Encoding UTF8
    }

    $oggCount = @(Get-ChildItem -LiteralPath $target -Recurse -File -Filter '*.ogg').Count
    if ($oggCount -gt 0) {
        Write-Warning "$target has $oggCount OGG file(s); iOS cannot decode them until converted to CAF/M4A."
    }
    Write-Host "Imported $kind/$leaf -> $target"
}

if ($staging -and (Test-Path -LiteralPath $staging)) {
    Remove-Item -LiteralPath $staging -Recurse -Force
}
Write-Host "Mod import complete. Native manager scans $Destination at launch."
