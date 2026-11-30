# Dispatches the manual IPA workflow, waits for the newest run for the current
# branch head, then downloads the artifact into build/artifact.
#
# Auth is resolved by Scripts/github-auth.ps1:
#   1. $env:FB_GH_TOKEN, if set
#   2. the existing `gh auth login` session
#
# Usage:
#   .\Scripts\build-ipa.ps1
#   .\Scripts\build-ipa.ps1 -TimeoutMinutes 45

param(
    [string]$Owner = "Ouchtaken2",
    [string]$Repo = "Thingamajiggy4444",
    [string]$Branch = "main",
    [string]$Workflow = "build-ipa.yml",
    [string]$ArtifactName = "Frickbears3Native-IPA",
    [string]$OutputDir,
    [int]$TimeoutMinutes = 30
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "github-auth.ps1")

$gh = Get-FBGhPath
$repo = "$Owner/$Repo"
if (-not $OutputDir) {
    $OutputDir = Join-Path (Split-Path -Parent $PSScriptRoot) "build\artifact"
}

$headSha = (& $gh api "repos/$repo/commits/$Branch" --jq ".sha").Trim()
if (-not $headSha) {
    throw "Could not resolve $repo@$Branch."
}

Write-Host "Dispatching $Workflow for $repo@$($headSha.Substring(0,10))..."
& $gh workflow run $Workflow --repo $repo --ref $Branch
if ($LASTEXITCODE -ne 0) { throw "Workflow dispatch failed." }

$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
$run = $null
while ((Get-Date) -lt $deadline -and -not $run) {
    Start-Sleep -Seconds 5
    $runs = (& $gh run list --repo $repo --workflow $Workflow --branch $Branch `
        --limit 25 --json databaseId,status,conclusion,headSha | ConvertFrom-Json)
    $run = $runs |
        Where-Object { $_.headSha -eq $headSha } |
        Sort-Object databaseId -Descending |
        Select-Object -First 1
}

if (-not $run) {
    throw "No workflow run appeared for $($headSha.Substring(0,10)) within $TimeoutMinutes minutes."
}

$runId = $run.databaseId
$runUrl = "https://github.com/$repo/actions/runs/$runId"
Write-Host "Run ${runId}: $runUrl"

$lastStatus = ""
while ($run.status -ne "completed") {
    if ((Get-Date) -gt $deadline) {
        throw "Build $runId did not finish within $TimeoutMinutes minutes. See $runUrl"
    }
    Start-Sleep -Seconds 10
    $run = (& $gh run view $runId --repo $repo `
        --json databaseId,status,conclusion | ConvertFrom-Json)
    if ($run.status -ne $lastStatus) {
        Write-Host "  $($run.status)"
        $lastStatus = $run.status
    }
}

if ($run.conclusion -ne "success") {
    throw "Build $runId finished with '$($run.conclusion)'. See $runUrl"
}

$tempDir = Join-Path $env:TEMP "fb3-ipa-$runId"
if (Test-Path -LiteralPath $tempDir) {
    Remove-Item -LiteralPath $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

Write-Host "Downloading $ArtifactName..."
& $gh run download $runId --repo $repo --name $ArtifactName --dir $tempDir
if ($LASTEXITCODE -ne 0) { throw "Artifact download failed for run $runId." }

$ipa = Get-ChildItem -LiteralPath $tempDir -Filter *.ipa -File -Recurse |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1
if (-not $ipa) { throw "The downloaded artifact did not contain an IPA." }

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$destination = Join-Path $OutputDir "Frickbears3Native.ipa"
Copy-Item -LiteralPath $ipa.FullName -Destination $destination -Force
Remove-Item -LiteralPath $tempDir -Recurse -Force

Write-Host "Build succeeded: $runUrl"
Write-Host "IPA: $destination ($((Get-Item -LiteralPath $destination).Length) bytes)"
