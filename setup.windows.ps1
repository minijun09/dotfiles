#Requires -Version 7.0
[CmdletBinding()]
param(
    [string] $Dotfiles = (Join-Path $HOME 'dotfiles'),
    [switch] $Plan
)

$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'This setup requires PowerShell 7 on Windows.' }

function Ensure-Directory([string] $Path) {
    [IO.Directory]::CreateDirectory($Path) | Out-Null
}

function Initialize-ConfigFile([string] $Path, [string] $Content) {
    if (-not (Test-Path -LiteralPath $Path)) {
        Ensure-Directory (Split-Path -Parent $Path)
        Set-Content -LiteralPath $Path -Value $Content -Encoding utf8
    }
}

function Connect-ConfigFile([string] $Link, [string] $Source, [string] $Backup) {
    $existing = Get-Item -LiteralPath $Link -Force -ErrorAction SilentlyContinue
    if ($existing.LinkType -eq 'SymbolicLink') {
        $target = [IO.Path]::GetFullPath($existing.Target, (Split-Path -Parent $Link))
        if ($target -eq $Source) { return }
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

function Install-Package([string] $PackageId) {
    $winget = Get-Command winget.exe -CommandType Application
    Invoke-Program $winget.Source @(
        'install', '--id', $PackageId, '--exact', '--source', 'winget', '--silent',
        '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity'
    )
    $env:Path = @(
        $env:Path
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
    ) -join ';'
}

$dotfilesRoot = (Get-Item -LiteralPath $Dotfiles).FullName
if (-not (Test-Path -LiteralPath $dotfilesRoot -PathType Container)) { throw "Expected a dotfiles directory: $Dotfiles" }
$windowsDir = Join-Path $dotfilesRoot 'windows'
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
    Write-Output 'Packages if missing: JanDeDobbeleer.OhMyPosh, chrisant996.Clink'
    Write-Output "$themeLink -> $themeSource"
    Write-Output "$profileLink -> $profileSource"
    Write-Output "$clinkLink -> $clinkSource"
    Write-Output 'Select the Oh My Posh prompt in Clink, enable inline suggestions and register CMD AutoRun.'
    return
}

$themeJson = @'
{
  "$schema": "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/schema.json",
  "version": 4,
  "final_space": true,
  "blocks": [
    {
      "type": "prompt",
      "alignment": "left",
      "segments": [
        {
          "type": "session",
          "style": "plain",
          "foreground": "green",
          "foreground_templates": [
            "{{ if .Root }}red{{ end }}"
          ],
          "template": "<b>{{ if not .Root }}{{ .UserName }}@{{ end }}{{ first (splitList \".\" .HostName) }}</b> "
        },
        {
          "type": "path",
          "style": "plain",
          "foreground": "blue",
          "options": {
            "style": "full",
            "home_icon": "~",
            "folder_separator_icon": "/"
          },
          "template": "<b>{{ if and .Root (ne .Path \"~\") (not .RootDir) }}{{ .Folder }}{{ else }}{{ .Path }}{{ end }}</b> "
        },
        {
          "type": "git",
          "style": "plain",
          "foreground": "magenta",
          "options": {
            "branch_icon": "",
            "commit_icon": "",
            "tag_icon": "",
            "no_commits_icon": ""
          },
          "template": "<b>(<green>{{ if .Rebase }}{{ .Rebase.HEAD }}{{ else if or .Merge .CherryPick .Revert }}{{ .Ref }}{{ else }}{{ .HEAD }}{{ end }}</>{{ if .Rebase }}<yellow>|</><red>rebase</>{{ else if .Merge }}<yellow>|</><red>merge</>{{ else if .CherryPick }}<yellow>|</><red>cherry-pick</>{{ else if .Revert }}<yellow>|</><red>revert</>{{ end }}{{ if .Staging.Changed }}<yellow>+</>{{ end }}{{ if or .Working.Modified .Working.Added .Working.Deleted .Working.Unmerged }}<red>*</>{{ end }}{{ if .Working.Untracked }}<red>?</>{{ end }})</b> "
        },
        {
          "type": "text",
          "style": "plain",
          "foreground": "blue",
          "template": "<b>$</b>"
        }
      ]
    }
  ]
}
'@
$profileCode = @'
$dotfilesGit = Get-Command git.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($dotfilesGit) {
    $dotfilesGitDirectory = Split-Path -Parent $dotfilesGit.Source
    if (($env:Path -split ';', 2)[0] -ne $dotfilesGitDirectory) {
        $env:Path = "$dotfilesGitDirectory;$env:Path"
    }
}
$dotfilesPosh = Join-Path $env:LOCALAPPDATA 'Programs\dotfiles-oh-my-posh\oh-my-posh.exe'
if (-not (Test-Path -LiteralPath $dotfilesPosh -PathType Leaf)) {
    $dotfilesPosh = (Get-Command oh-my-posh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $dotfilesPosh) {
        $dotfilesPosh = Join-Path $env:LOCALAPPDATA 'Programs\oh-my-posh\bin\oh-my-posh.exe'
    }
}
$dotfilesPoshTheme = Join-Path $HOME '.config\oh-my-posh\gentoo.omp.json'
if ((Test-Path -LiteralPath $dotfilesPosh -PathType Leaf) -and (Test-Path -LiteralPath $dotfilesPoshTheme -PathType Leaf)) {
    $dotfilesPoshInit = & $dotfilesPosh init pwsh --config $dotfilesPoshTheme
    if ($LASTEXITCODE -eq 0 -and $dotfilesPoshInit) {
        $dotfilesPoshInit | Out-String | Invoke-Expression
    }
}
Remove-Variable dotfilesGit, dotfilesGitDirectory, dotfilesPosh, dotfilesPoshTheme, dotfilesPoshInit -ErrorAction SilentlyContinue
'@
# Load the original profile in the same scope before putting Oh My Posh in charge of the prompt.
$profilePrelude = @'
if (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $PROFILE.CurrentUserAllHosts) 'profile.pre-gentoo.ps1') -PathType Leaf) {
    . (Join-Path (Split-Path -Parent $PROFILE.CurrentUserAllHosts) 'profile.pre-gentoo.ps1')
}

'@
$clinkDefaults = @'
# Clink defaults from dotfiles
autosuggest.enable = True
autosuggest.inline = True
'@
if (-not (Test-Path -LiteralPath $clinkSource) -and (Test-Path -LiteralPath $clinkLink -PathType Leaf)) {
    $clinkDefaults = (Get-Content -LiteralPath $clinkLink -Raw).TrimEnd() + [Environment]::NewLine + $clinkDefaults
}

$posh = Find-Omp
if (-not $posh) {
    Install-Package 'JanDeDobbeleer.OhMyPosh'
    $posh = Find-Omp
    if (-not $posh) { throw 'Oh My Posh was installed but its executable could not be found.' }
}
$clink = Find-Clink
if (-not $clink) {
    Install-Package 'chrisant996.Clink'
    $clink = Find-Clink
    if (-not $clink) { throw 'Clink was installed but its executable could not be found.' }
}
$cmdPosh = Find-CmdOmp $posh

Initialize-ConfigFile $themeSource $themeJson
Initialize-ConfigFile $profileSource ($profilePrelude + [Environment]::NewLine + $profileCode)
Initialize-ConfigFile $clinkSource $clinkDefaults
if (-not (Test-Json -LiteralPath $themeSource)) { throw "Invalid theme JSON: $themeSource" }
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

$repoSetup = Join-Path $dotfilesRoot 'setup.windows.ps1'
if (-not (Test-Path -LiteralPath $repoSetup)) {
    Copy-Item -LiteralPath $PSCommandPath -Destination $repoSetup
}
if (Test-Path -LiteralPath $PROFILE.CurrentUserCurrentHost -PathType Leaf) {
    Write-Warning "The host-specific profile loads after the shared profile: $($PROFILE.CurrentUserCurrentHost)"
}
Write-Host 'Done. Open new PowerShell 7 and Command Prompt tabs to use the gentoo theme.'
