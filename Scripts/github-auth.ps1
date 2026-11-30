# GitHub CLI helpers for the Frickbear's 3 port scripts.
#
# Prefer an authenticated `gh` login so tokens never need to be pasted into
# chat. `FB_GH_TOKEN` remains available as an explicit override for CI or a
# one-off local run.

function Get-FBGhPath {
    $command = Get-Command gh -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }

    $candidates = @()
    if ($env:ProgramFiles) {
        $candidates += (Join-Path $env:ProgramFiles "GitHub CLI\gh.exe")
    }
    if (${env:ProgramFiles(x86)}) {
        $candidates += (Join-Path ${env:ProgramFiles(x86)} "GitHub CLI\gh.exe")
    }
    if ($env:LOCALAPPDATA) {
        $candidates += (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links\gh.exe")
    }

    foreach ($path in $candidates) {
        if (Test-Path -LiteralPath $path) { return $path }
    }

    throw "GitHub CLI not found. Install it with 'winget install --id GitHub.cli' and run 'gh auth login'."
}

function Get-FBGhToken {
    if ($env:FB_GH_TOKEN) { return $env:FB_GH_TOKEN.Trim() }

    $gh = Get-FBGhPath
    try {
        $token = (& $gh auth token 2>$null | Select-Object -First 1)
    } catch {
        $token = $null
    }

    if (-not $token) {
        throw "GitHub CLI is not authenticated. Run 'gh auth login' once, or set FB_GH_TOKEN."
    }
    return $token.Trim()
}
