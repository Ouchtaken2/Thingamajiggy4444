param(
  [int]$MaxIterations = 5,
  [switch]$AutoApprove,
  [string]$Model = "",
  [string]$Focus = ""
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $repo "build"
$stopFile = Join-Path $logDir "autopilot.stop"
$logFile = Join-Path $logDir "autopilot.log"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
if (Test-Path $stopFile) { Remove-Item -Force $stopFile }

function Write-Log([string]$msg) {
  $line = "[{0}] {1}" -f (Get-Date -Format o), $msg
  $line | Tee-Object -FilePath $logFile -Append
}

$opencode = Get-Command opencode -ErrorAction SilentlyContinue
if (-not $opencode) { throw "opencode CLI not found on PATH." }

$prompt = "/continue"
if ($Focus) { $prompt = "/continue $Focus" }

for ($i = 1; $i -le $MaxIterations; $i++) {
  if (Test-Path $stopFile) {
    Write-Log "Stop file detected: $stopFile"
    break
  }

  $headBefore = $null
  try {
    $headBefore = (& "C:\Program Files\GitHub CLI\gh.exe" api repos/Ouchtaken2/Thingamajiggy4444/commits/main --jq .sha 2>$null)
  } catch {}

  Write-Log "=== Iteration $i / $MaxIterations ==="
  Write-Log "Prompt: $prompt"

  $args = @("run", "--command", "continue")
  if ($Focus) { $args += $Focus }
  if ($AutoApprove) { $args += "--auto" }
  if ($Model) { $args += @("--model", $Model) }

  Write-Log "Command: opencode $($args -join ' ')"
  & opencode @args 2>&1 | Tee-Object -FilePath $logFile -Append
  $exit = $LASTEXITCODE
  Write-Log "opencode exit code: $exit"
  if ($exit -ne 0) {
    Write-Log "Stopping due to opencode failure."
    break
  }

  $headAfter = $null
  try {
    $headAfter = (& "C:\Program Files\GitHub CLI\gh.exe" api repos/Ouchtaken2/Thingamajiggy4444/commits/main --jq .sha 2>$null)
  } catch {}

  if ($headBefore -and $headAfter -and $headBefore -eq $headAfter) {
    Write-Log "No new commit on main; stopping to avoid a loop."
    break
  }

  $lastBuild = Get-Content (Join-Path $repo "BUILD_LOG.md") -Tail 1
  Write-Log "Latest BUILD_LOG: $lastBuild"
  if ($lastBuild -match '\|\s*failure\s*\|') {
    Write-Log "Latest build failed; stopping for review."
    break
  }

  Write-Log "Iteration $i complete. Sleeping 10s before next check."
  Start-Sleep -Seconds 10
}

Write-Log "Autopilot finished."
