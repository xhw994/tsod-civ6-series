<#
.SYNOPSIS
    Install the skills under skills/ into an agent tool's user skills folder.

.DESCRIPTION
    Each folder under skills/ is one skill. By default they are linked with directory junctions
    (edits in this repo take effect at once); -Copy copies them instead (for handing to someone else).
    The default target is Claude Code's user folder; use -SkillDir for another tool or location.
    The skill builds on the civ6-modding suite, which has its own install.ps1; install both into
    the same folder so the skills can find each other by name.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install.ps1
    powershell -ExecutionPolicy Bypass -File install.ps1 -Copy
    powershell -ExecutionPolicy Bypass -File install.ps1 -SkillDir $HOME\agent\skills
    powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall
#>
param(
    [switch]$Copy,
    [switch]$Uninstall,
    [string]$SkillDir = (Join-Path $HOME '.claude\skills')
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Skills = @(Get-ChildItem (Join-Path $Root 'skills') -Directory)

function Remove-Target([string]$Path) {
    if (-not (Test-Path $Path)) { return $false }
    $item = Get-Item $Path -Force
    # A junction must be removed with Directory.Delete; Remove-Item -Recurse would delete the source files.
    if ($item.LinkType) { [System.IO.Directory]::Delete($Path, $false) }
    else { Remove-Item $Path -Recurse -Force }
    return $true
}

if ($Uninstall) {
    foreach ($d in $Skills) {
        if (Remove-Target (Join-Path $SkillDir $d.Name)) { Write-Host "  removed $($d.Name)" }
    }
    Write-Host "Done. The repo itself is untouched." -ForegroundColor Green
    exit 0
}

New-Item -ItemType Directory -Path $SkillDir -Force | Out-Null
foreach ($d in $Skills) {
    $dest = Join-Path $SkillDir $d.Name
    Remove-Target $dest | Out-Null
    if ($Copy) { Copy-Item $d.FullName $dest -Recurse -Force; $how = 'copy' }
    else { New-Item -ItemType Junction -Path $dest -Target $d.FullName | Out-Null; $how = 'link' }
    Write-Host "  [$how] $($d.Name) -> $dest"
}

if (-not (Test-Path (Join-Path $SkillDir 'civ6-modding'))) {
    Write-Host "`nciv6-modding is not in $SkillDir. Install the civ6-modding suite there too." -ForegroundColor Yellow
}
Write-Host "`nUninstall: powershell -ExecutionPolicy Bypass -File install.ps1 -Uninstall"
