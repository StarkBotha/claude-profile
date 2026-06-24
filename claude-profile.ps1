#!/usr/bin/env pwsh
# claude-profile.ps1 — switch between Claude Code accounts (Windows / PowerShell)
# Usage:
#   claude-profile save <name>    save current credentials as profile
#   claude-profile use <name>     switch to saved profile
#   claude-profile list           list saved profiles + active marker
#   claude-profile current        show active profile info
#   claude-profile delete <name>  delete a saved profile

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$Name
)

$ErrorActionPreference = 'Stop'

$Creds       = Join-Path $HOME '.claude\.credentials.json'
$ProfilesDir = Join-Path $HOME '.claude\profiles'

New-Item -ItemType Directory -Force -Path $ProfilesDir | Out-Null

function Get-FileSha256 {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

function Get-CurrentProfile {
    # Find which saved profile matches the live credentials file
    $currentSum = Get-FileSha256 $Creds
    if (-not $currentSum) { return '(unsaved)' }
    foreach ($f in Get-ChildItem -LiteralPath $ProfilesDir -Filter '*.json' -File -ErrorAction SilentlyContinue) {
        if ((Get-FileSha256 $f.FullName) -eq $currentSum) {
            return $f.BaseName
        }
    }
    return '(unsaved)'
}

function Show-ProfileInfo {
    param([string]$Path)
    try {
        $o = (Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json).claudeAiOauth
        $sub  = if ($o.subscriptionType) { $o.subscriptionType } else { 'unknown' }
        $tier = if ($o.rateLimitTier)    { $o.rateLimitTier }    else { 'unknown' }
        $exp  = if ($o.expiresAt) {
            ([DateTimeOffset]::FromUnixTimeMilliseconds([int64]$o.expiresAt)).LocalDateTime.ToString('yyyy-MM-dd HH:mm')
        } else { 'unknown' }
        Write-Host "  subscription=$sub  tier=$tier  expires=$exp"
    }
    catch {
        Write-Host "  (could not parse: $($_.Exception.Message))"
    }
}

# Lock down a file so only the current user can read it (mirrors chmod 600).
function Protect-File {
    param([string]$Path)
    try {
        $acl = Get-Acl -LiteralPath $Path
        $acl.SetAccessRuleProtection($true, $false)   # disable inheritance, drop inherited rules
        $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
        $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
            $me, 'FullControl', 'Allow')
        $acl.SetAccessRule($rule)
        Set-Acl -LiteralPath $Path -AclObject $acl
    }
    catch {
        # Non-fatal: file is still usable, just not locked down.
        Write-Warning "Could not tighten permissions on $Path : $($_.Exception.Message)"
    }
}

function Show-Help {
    Write-Host 'claude-profile — switch between Claude Code accounts'
    Write-Host ''
    Write-Host 'Commands:'
    Write-Host '  save <name>    save current credentials as named profile'
    Write-Host '  use  <name>    switch to saved profile'
    Write-Host '  list           list profiles (active marked with *)'
    Write-Host '  current        show active profile info'
    Write-Host '  delete <name>  delete a saved profile'
}

switch ($Command) {
    'save' {
        if (-not $Name) { Write-Host 'Usage: claude-profile save <name>'; exit 1 }
        if (-not (Test-Path -LiteralPath $Creds)) {
            Write-Host "No credentials file found at $Creds"
            exit 1
        }
        $target = Join-Path $ProfilesDir "$Name.json"
        Copy-Item -LiteralPath $Creds -Destination $target -Force
        Protect-File $target
        Write-Host "Saved current credentials as profile '$Name'"
        Show-ProfileInfo $target
    }

    'use' {
        if (-not $Name) { Write-Host 'Usage: claude-profile use <name>'; exit 1 }
        $target = Join-Path $ProfilesDir "$Name.json"
        if (-not (Test-Path -LiteralPath $target)) {
            Write-Host "Profile '$Name' not found. Available:"
            & $PSCommandPath list
            exit 1
        }
        Copy-Item -LiteralPath $target -Destination $Creds -Force
        Protect-File $Creds
        Write-Host "Switched to profile '$Name'"
        Show-ProfileInfo $Creds
        Write-Host 'Restart Claude Code for the new credentials to take effect.'
    }

    'list' {
        $active = Get-CurrentProfile
        $found = $false
        foreach ($f in Get-ChildItem -LiteralPath $ProfilesDir -Filter '*.json' -File -ErrorAction SilentlyContinue) {
            $found = $true
            if ($f.BaseName -eq $active) {
                '{0,-3}{1,-20} (active)' -f ' * ', $f.BaseName | Write-Host
            } else {
                '{0,-3}{1,-20}' -f '   ', $f.BaseName | Write-Host
            }
            Show-ProfileInfo $f.FullName
        }
        if (-not $found) {
            Write-Host 'No profiles saved yet. Run: claude-profile save <name>'
        }
        if ($active -eq '(unsaved)') {
            Write-Host ''
            Write-Host 'Current credentials not saved as any profile.'
        }
    }

    'current' {
        $active = Get-CurrentProfile
        Write-Host "Active profile: $active"
        Show-ProfileInfo $Creds
    }

    'delete' {
        if (-not $Name) { Write-Host 'Usage: claude-profile delete <name>'; exit 1 }
        $target = Join-Path $ProfilesDir "$Name.json"
        if (-not (Test-Path -LiteralPath $target)) {
            Write-Host "Profile '$Name' not found."
            exit 1
        }
        Remove-Item -LiteralPath $target -Force
        Write-Host "Deleted profile '$Name'"
    }

    default { Show-Help }
}
