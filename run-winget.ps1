#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'WinGet requires Windows.' }
$ids = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'dot_config/winget.txt')
foreach ($line in $ids) {
    $id = $line.Trim()
    if (-not $id -or $id.StartsWith('#')) { continue }
    if (-not $PSCmdlet.ShouldProcess($id, 'Install via WinGet if missing')) { continue }

    # 'list' returns APPINSTALLER_CLI_ERROR_NO_APPLICATIONS_FOUND when absent.
    & winget.exe list --id $id --exact --source winget | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Already installed: $id"
        continue
    }
    if ($LASTEXITCODE -ne -1978335212) { throw "WinGet lookup failed for $id ($LASTEXITCODE)." }
    & winget.exe install --id $id --exact --source winget --no-upgrade
    if ($LASTEXITCODE -ne 0) { throw "WinGet failed for $id ($LASTEXITCODE)." }
}
