# Turns a folder of UndertaleModTool .gml exports into a compact translation
# report. This does NOT compile GML; it gives the Swift port a checklist of
# functions, state variables and GameMaker builtins that need equivalents.
#
#   .\Scripts\reformat-gml.ps1 -GmlRoot "Assets\GML"

param(
    [string]$GmlRoot,
    [string]$Output
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not $GmlRoot) { $GmlRoot = Join-Path $projectRoot "Assets\GML" }
if (-not $Output) { $Output = Join-Path $projectRoot "GML_REPORT.md" }

if (-not (Test-Path -LiteralPath $GmlRoot)) {
    throw "No GML folder at $GmlRoot"
}

$files = @(Get-ChildItem -LiteralPath $GmlRoot -File -Filter "*.gml" | Sort-Object Name)
$lines = @()
$lines += "# GML translation report"
$lines += ""
$lines += "Generated from $GmlRoot"
$lines += ""
$lines += "## Files ($($files.Count))"
$lines += ""
foreach ($file in $files) { $lines += "- $($file.Name)" }

$builtins = @(
    "irandom", "irandom_range", "random", "random_range", "choose", "lengthdir_x", "lengthdir_y",
    "point_distance", "floor", "ceil", "round", "abs", "min", "max", "clamp", "lerp",
    "instance_exists", "instance_destroy", "instance_create_layer", "with", "draw_sprite",
    "draw_text", "draw_set_color", "audio_play_sound", "audio_sound_gain", "surface_create",
    "surface_set_target", "surface_reset_target", "draw_surface", "sprite_get_width",
    "sprite_get_height", "string", "real", "ds_grid", "ds_list", "ds_map"
)

$lines += ""
$lines += "## Functions"
$lines += ""
foreach ($file in $files) {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    $matches = [regex]::Matches($text, '(?m)^function\s+([A-Za-z_]\w*)\s*\(([^)]*)\)')
    if ($matches.Count -eq 0) { continue }
    $lines += "### $($file.Name)"
    $lines += ""
    foreach ($match in $matches) {
        $lines += "- ``$($match.Groups[1].Value)($($match.Groups[2].Value))``"
    }
    $lines += ""
}

$lines += "## GameMaker builtins to map"
$lines += ""
$allText = ($files | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
foreach ($builtin in $builtins) {
    $count = [regex]::Matches($allText, "\b$builtin\s*\(").Count
    if ($count -gt 0) { $lines += "- ``$builtin`` - $count call(s)" }
}

$lines += ""
$lines += "## Suggested Swift mapping"
$lines += ""
$lines += @"
| GML | Swift |
| --- | --- |
| ``irandom_range(a,b)`` | ``Int.random(in: a...b)`` |
| ``lengthdir_x(len,deg)`` | ``len * cos(deg * .pi / 180)`` |
| ``lengthdir_y(len,deg)`` | ``len * sin(deg * .pi / 180)`` |
| ``point_distance`` | ``hypot(dx, dy)`` |
| ``ds_grid`` | ``Array<Array<T>>`` or flat ``Array<T>`` with index helper |
| ``surface_*`` | ``CGContext`` / offscreen ``UIGraphicsImageRenderer`` |
| ``audio_play_sound`` | ``AVAudioPlayer`` pool in ``FBAudio`` |
"@

$lines | Set-Content -Path $Output -Encoding UTF8
Write-Host "Wrote $Output"
