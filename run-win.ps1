#Requires -Version 7.0
[CmdletBinding()]
param(
    [switch] $Plan
)

$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'This setup requires PowerShell 7 on Windows.' }

function Ensure-Directory([string] $Path) {
    [IO.Directory]::CreateDirectory($Path) | Out-Null
}

function Connect-ConfigFile([string] $Link, [string] $Source, [string] $Backup) {
    $existing = Get-Item -LiteralPath $Link -Force -ErrorAction SilentlyContinue
    if ($existing.LinkType -eq 'SymbolicLink') {
        $target = [IO.Path]::GetFullPath($existing.Target, (Split-Path -Parent $Link))
        if ($target -eq $Source) { return }
        # Relink files from the previous layout without replacing the original profile backup.
        $relative = [IO.Path]::GetRelativePath($windowsDir, $Source)
        $previous = Join-Path $PSScriptRoot 'windows' $relative
        if ($target -eq $previous) { $Backup = "$Link.pre-dot-config" }
    }
    if ($existing.PSIsContainer) { throw "Expected a file at $Link." }
    if ($existing -and (Get-Item -LiteralPath $Backup -Force -ErrorAction SilentlyContinue)) {
        throw "Both $Link and $Backup exist. Keep the one you want before retrying."
    }

    Ensure-Directory (Split-Path -Parent $Link)
    $temporaryLink = "$Link.$([guid]::NewGuid()).tmp"
    New-Item -ItemType SymbolicLink -Path $temporaryLink -Target $Source | Out-Null
    $saved = $false
    try {
        if ($existing) {
            Move-Item -LiteralPath $Link -Destination $Backup
            $saved = $true
            Write-Host "Preserved $Link at $Backup"
        }
        Move-Item -LiteralPath $temporaryLink -Destination $Link
    } catch {
        if ($saved -and -not (Get-Item -LiteralPath $Link -Force -ErrorAction SilentlyContinue)) {
            Move-Item -LiteralPath $Backup -Destination $Link
        }
        throw
    } finally {
        if (Get-Item -LiteralPath $temporaryLink -Force -ErrorAction SilentlyContinue) {
            Remove-Item -LiteralPath $temporaryLink -Force
        }
    }
    Write-Host "Linked $Link -> $Source"
}

function Find-Omp {
    $command = Get-Command oh-my-posh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($relativePath in 'Microsoft\WindowsApps\oh-my-posh.exe', 'Programs\oh-my-posh\bin\oh-my-posh.exe') {
        $candidate = Join-Path $localAppData $relativePath
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
}

function Find-Clink {
    $architecture = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
    $command = Get-Command "clink_$architecture.exe", clink.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($parent in @($env:ProgramFiles, [Environment]::GetFolderPath('ProgramFilesX86')) | Where-Object { $_ }) {
        $candidate = Join-Path $parent "clink\clink_$architecture.exe"
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
}

function Find-CmdOmp([string] $Executable) {
    $appAlias = Join-Path $localAppData 'Microsoft\WindowsApps\oh-my-posh.exe'
    if ($Executable -ne $appAlias) { return $Executable }

    $package = Get-AppxPackage -Name ohmyposh.cli | Select-Object -First 1
    if (-not $package) { return $Executable }

    # MSIX init scripts emit a bare alias that Clink's renderer can fail to launch.
    $source = Join-Path $package.InstallLocation 'oh-my-posh.exe'
    $portableDir = Join-Path $localAppData 'Programs\dotfiles-oh-my-posh'
    $portable = Join-Path $portableDir 'oh-my-posh.exe'
    Ensure-Directory $portableDir
    if (-not (Test-Path -LiteralPath $portable) -or
        (Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $portable).Hash) {
        Copy-Item -LiteralPath $source -Destination $portable -Force
    }
    return $portable
}

function Invoke-Program([string] $Executable, [string[]] $Arguments) {
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Executable $($Arguments -join ' ') returned exit code $LASTEXITCODE."
    }
}

$windowsDir = Join-Path $PSScriptRoot 'dot_config/windows'
$localAppData = [Environment]::GetFolderPath('LocalApplicationData')
$clinkDir = if ($env:CLINK_PROFILE) {
    $profileLocation = [Environment]::ExpandEnvironmentVariables($env:CLINK_PROFILE)
    if ($profileLocation.StartsWith('~\')) { $profileLocation = Join-Path $HOME $profileLocation.Substring(2) }
    [IO.Path]::GetFullPath($profileLocation)
} else {
    Join-Path $localAppData 'clink'
}
$themeSource = Join-Path $windowsDir 'gentoo.omp.json'
$profileSource = Join-Path $windowsDir 'pwsh\profile.ps1'
$clinkSource = Join-Path $windowsDir 'clink\default_settings'
$themeLink = Join-Path $HOME '.config\oh-my-posh\gentoo.omp.json'
$profileLink = $PROFILE.CurrentUserAllHosts
$profileBackup = Join-Path (Split-Path -Parent $profileLink) 'profile.pre-gentoo.ps1'
$clinkLink = Join-Path $clinkDir 'default_settings'

if ($Plan) {
    Write-Output "$themeLink -> $themeSource"
    Write-Output "$profileLink -> $profileSource"
    Write-Output "$clinkLink -> $clinkSource"
    Write-Output 'Select the Oh My Posh prompt in Clink, enable inline suggestions and register CMD AutoRun.'
    return
}

$posh = Find-Omp
$clink = Find-Clink
if (-not $posh -or -not $clink) {
    throw 'Install Oh My Posh and Clink with .\run-winget.ps1, then open a new PowerShell session.'
}
foreach ($file in $themeSource, $profileSource, $clinkSource) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing file: $file" }
}
$cmdPosh = Find-CmdOmp $posh

Get-Content -LiteralPath $themeSource -Raw | ConvertFrom-Json | Out-Null
Invoke-Program $posh @('print', 'primary', '--shell', 'uni', '--config', $themeSource) | Out-Null

Connect-ConfigFile $themeLink $themeSource "$themeLink.pre-gentoo"
Connect-ConfigFile $profileLink $profileSource $profileBackup
Connect-ConfigFile $clinkLink $clinkSource "$clinkLink.pre-gentoo"

$originalClinkProfile = $env:CLINK_PROFILE
try {
    $env:CLINK_PROFILE = $clinkDir
    $clinkSettings = Join-Path $clinkDir 'clink_settings'
    if ((Test-Path -LiteralPath $clinkSettings -PathType Leaf) -and -not (Test-Path -LiteralPath "$clinkSettings.pre-gentoo")) {
        Copy-Item -LiteralPath $clinkSettings -Destination "$clinkSettings.pre-gentoo"
    }
    Invoke-Program $clink @('config', 'prompt', 'use', 'oh-my-posh')
    Invoke-Program $clink @('set', 'ohmyposh.exepath', $cmdPosh)
    Invoke-Program $clink @('set', 'ohmyposh.theme', $themeLink)
    Invoke-Program $clink @('set', 'autosuggest.enable', 'true')
    Invoke-Program $clink @('set', 'autosuggest.inline', 'true')

    $git = Get-Command git.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $hasClinkStartup = @($clinkDir, (Split-Path -Parent $clink)) |
        Where-Object { Test-Path -LiteralPath (Join-Path $_ 'clink_start.cmd') -PathType Leaf }
    if ($git -and -not $hasClinkStartup) {
        $startupSetting = Invoke-Program $clink @('set', 'clink.autostart')
        if ($startupSetting -match '^\s*Value:\s*$') {
            $gitDir = Split-Path -Parent $git.Source
            Invoke-Program $clink @('set', 'clink.autostart', ('set "PATH={0};%PATH%"' -f $gitDir))
        }
    }

    $machineAutoRun = Get-ItemPropertyValue -LiteralPath 'HKLM:\Software\Microsoft\Command Processor' -Name AutoRun -ErrorAction SilentlyContinue
    if ($machineAutoRun -notmatch '(?i)clink(?:\.bat|(?:_x64|_x86|_arm64)\.exe)?[" ]+\s*inject\b') {
        Invoke-Program $clink @('autorun', 'install', '--', '--profile', $clinkDir)
    } else {
        Write-Host 'Clink is already registered in CMD AutoRun for all users.'
    }
} finally {
    $env:CLINK_PROFILE = $originalClinkProfile
}

if (Test-Path -LiteralPath $PROFILE.CurrentUserCurrentHost -PathType Leaf) {
    Write-Warning "The host-specific profile loads after the shared profile: $($PROFILE.CurrentUserCurrentHost)"
}
Write-Host 'Done. Open new PowerShell 7 and Command Prompt tabs to use the gentoo theme.'
