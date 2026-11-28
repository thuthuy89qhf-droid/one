param(
    [string]$Git = 'git.exe',
    [switch]$Once
)

$ErrorActionPreference = 'Stop'
$env:GIT_TERMINAL_PROMPT = '0'
$env:GCM_INTERACTIVE = 'Never'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)

$logPath = Join-Path $env:LOCALAPPDATA 'GitAutoPush-BaiGiang.log'

function Invoke-Git {
    $ErrorActionPreference = 'Continue'
    $output = & $Git @args 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "git $($args[0]) failed: $($output -join ' ')"
    }
    $output
}

function Sync-Project {
    if ((Invoke-Git branch --show-current) -ne 'main') {
        return
    }

    foreach ($operation in @('MERGE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD', 'rebase-merge', 'rebase-apply', 'sequencer', 'BISECT_START', 'index.lock')) {
        if (Test-Path -LiteralPath (Invoke-Git rev-parse --git-path $operation)) {
            return
        }
    }

    if (Invoke-Git status --porcelain --untracked-files=all) {
        Invoke-Git add -A
        if (Invoke-Git diff --cached --name-only) {
            Invoke-Git commit -m "Auto-save $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        }
    }

    if ((Invoke-Git rev-parse refs/heads/main) -ne (Invoke-Git rev-parse refs/remotes/origin/main)) {
        Invoke-Git push origin refs/heads/main:refs/heads/main
    }
}

do {
    try {
        $output = Sync-Project
        if ($output) {
            Add-Content -LiteralPath $logPath -Value "$(Get-Date -Format s) $($output -join ' ')"
        }
    } catch {
        Add-Content -LiteralPath $logPath -Value "$(Get-Date -Format s) $($_.Exception.Message)"
        if ($Once) {
            throw
        }
    }
    if (!$Once) {
        Start-Sleep -Seconds 15
    }
} until ($Once)
