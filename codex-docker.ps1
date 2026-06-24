<#
.SYNOPSIS
  Run the Codex CLI inside a hardened Docker container for code reviews.

.DESCRIPTION
  The container is the isolation boundary. For reviews the target repo is
  bind-mounted READ-ONLY, capabilities are dropped, and privilege escalation
  is disabled. Your ChatGPT login is stored in the 'codex-home' named volume,
  so you log in once.

.EXAMPLE
  .\codex-docker.ps1 build
  .\codex-docker.ps1 login
  .\codex-docker.ps1 review C:\path\to\repo
  .\codex-docker.ps1 review C:\path\to\repo "Focus only on the auth module"
  .\codex-docker.ps1 shell  C:\path\to\repo
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('build', 'login', 'logout', 'review', 'shell')]
    [string]$Command = 'shell',

    [Parameter(Position = 1)]
    [string]$Path = (Get-Location).Path,

    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Rest
)

$ErrorActionPreference = 'Stop'

$Image      = 'codex-review:latest'
$AuthVolume = 'codex-home'
$ScriptDir  = Split-Path -Parent $MyInvocation.MyCommand.Path

# Shared hardening flags. Non-root is baked into the image.
$Hardening = @(
    '--cap-drop', 'ALL',
    '--security-opt', 'no-new-privileges'
)

function Resolve-RepoPath {
    param([string]$P)
    if (-not (Test-Path -LiteralPath $P)) {
        throw "Path not found: $P"
    }
    return (Resolve-Path -LiteralPath $P).Path
}

switch ($Command) {

    'build' {
        docker build -t $Image $ScriptDir
        break
    }

    'login' {
        # Publish the callback port (bound to localhost) for the ChatGPT flow.
        docker run --rm -it `
            @Hardening `
            -p '127.0.0.1:1455:1455' `
            -v "${AuthVolume}:/home/codex/.codex" `
            $Image login
        break
    }

    'logout' {
        docker run --rm -it `
            -v "${AuthVolume}:/home/codex/.codex" `
            $Image logout
        break
    }

    'review' {
        $repo = Resolve-RepoPath $Path
        # Read-only mount: the agent physically cannot alter your files.
        docker run --rm -it `
            @Hardening `
            -v "${AuthVolume}:/home/codex/.codex" `
            -v "${repo}:/workspace:ro" `
            $Image review @Rest
        break
    }

    'shell' {
        $repo = Resolve-RepoPath $Path
        # Read-write mount so you can let Codex apply fixes interactively.
        docker run --rm -it `
            @Hardening `
            -v "${AuthVolume}:/home/codex/.codex" `
            -v "${repo}:/workspace" `
            $Image shell
        break
    }
}
