if (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $PROFILE.CurrentUserAllHosts) 'profile.pre-gentoo.ps1') -PathType Leaf) {
    . (Join-Path (Split-Path -Parent $PROFILE.CurrentUserAllHosts) 'profile.pre-gentoo.ps1')
}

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
