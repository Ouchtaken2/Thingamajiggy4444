# Pushes the prepared project to GitHub using the Git Data API.
# No local git repository is required.
#
# Auth is resolved by Scripts/github-auth.ps1:
#   1. $env:FB_GH_TOKEN, if set
#   2. the existing `gh auth login` session
#
#   gh auth login
#   .\Scripts\push-to-github.ps1

param(
    [string]$Owner = "Ouchtaken2",
    [string]$Repo = "Thingamajiggy4444",
    [string]$Branch = "main",
    [string]$SourceDir,
    [string]$CommitMessage = "Native 2.2.2 port scaffold"
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "github-auth.ps1")
$token = Get-FBGhToken
if (-not $SourceDir) {
    $SourceDir = Split-Path -Parent $PSScriptRoot
}

$headers = @{
    Authorization        = "Bearer $token"
    "User-Agent"         = "fb3-native-push"
    Accept               = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}
$base = "https://api.github.com/repos/$Owner/$Repo"

function Invoke-Api {
    param(
        [string]$Method,
        [string]$Path,
        [object]$Body
    )
    $uri = "$base$Path"
    $params = @{ Method = $Method; Uri = $uri; Headers = $headers }
    if ($null -ne $Body) {
        $params.ContentType = "application/json"
        $params.Body = ($Body | ConvertTo-Json -Depth 30 -Compress)
    }
    $maxAttempts = 6
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        try {
            return Invoke-RestMethod @params
        } catch {
            $status = $null
            try { $status = [int]$_.Exception.Response.StatusCode } catch {}
            $retryable = $status -eq 403 -or $status -eq 429 -or $status -eq 502 -or $status -eq 503
            if (-not $retryable -or $attempt -eq $maxAttempts) { throw }
            $delay = [Math]::Min(60, [Math]::Pow(2, $attempt))
            Write-Host "  API $status on $Path; retrying in ${delay}s ($attempt/$maxAttempts)..."
            Start-Sleep -Seconds $delay
        }
    }
}

$repoInfo = Invoke-Api -Method Get -Path ""
$defaultBranch = $repoInfo.default_branch
if ($Branch -ne $defaultBranch) {
    Write-Host "Note: repo default branch is '$defaultBranch'; pushing to '$Branch' instead."
}

# Collect source files. Keep this list explicit so we never upload the large
# UMT dump or generated build output.
# Exclude the bulk UMT reference dump (3391 GML files) and build output, but
# KEEP Assets/Sprites: those are the curated frames the IPA actually bundles.
$excludeDirs = @(".git", "build", "Payload", "Export_Code", "Export_Rooms", "GML")
$files = @()
Get-ChildItem -LiteralPath $SourceDir -Recurse -File | ForEach-Object {
    $relative = $_.FullName.Substring($SourceDir.Length).TrimStart("\", "/")
    $parts = $relative -split "[\\/]"
    if ($parts | Where-Object { $excludeDirs -contains $_ }) { return }
    if ($relative -match "\.log$|GML_REPORT\.md$") { return }
    $files += [pscustomobject]@{ Full = $_.FullName; Path = ($relative -replace "\\", "/") }
}

Write-Host "Pushing $($files.Count) files..."

$treeEntries = @()
foreach ($file in $files) {
    $bytes = [IO.File]::ReadAllBytes($file.Full)
    $blob = Invoke-Api -Method Post -Path "/git/blobs" -Body @{
        content  = [Convert]::ToBase64String($bytes)
        encoding = "base64"
    }
    $treeEntries += @{
        path = $file.Path
        mode = "100644"
        type = "blob"
        sha  = $blob.sha
    }
    Write-Host "  blob $($file.Path)"
    Start-Sleep -Milliseconds 75
}

$parentSha = $null
try {
    $ref = Invoke-Api -Method Get -Path "/git/ref/heads/$Branch"
    $parentSha = $ref.object.sha
    Write-Host "Using parent commit $parentSha"
}
catch {
    Write-Host "No existing '$Branch' ref; creating initial commit."
}

$treeArgs = @{ tree = $treeEntries }
if ($parentSha) { $treeArgs.base_tree = $parentSha }
$tree = Invoke-Api -Method Post -Path "/git/trees" -Body $treeArgs

$commitArgs = @{
    message = $CommitMessage
    tree    = $tree.sha
}
if ($parentSha) { $commitArgs.parents = @($parentSha) }
$commit = Invoke-Api -Method Post -Path "/git/commits" -Body $commitArgs

if ($parentSha) {
    Invoke-Api -Method Patch -Path "/git/refs/heads/$Branch" -Body @{ sha = $commit.sha; force = $false } | Out-Null
}
else {
    Invoke-Api -Method Post -Path "/git/refs" -Body @{
        ref = "refs/heads/$Branch"
        sha = $commit.sha
    } | Out-Null
}

Write-Host "Pushed commit $($commit.sha.Substring(0, 10)) to $Owner/$Repo ($Branch)."
Write-Host "Repo URL: https://github.com/$Owner/$Repo"
