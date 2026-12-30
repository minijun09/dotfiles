# dotfiles

dotfiles for me. not yours.

## Contents

- homebrew and winget package lists
- macOS defaults config
- macOS Terminal and iTerm2 profiles
- PowerShell config
- cmd config

## Setup

Run only the scripts you need from the repository root.

| Command | What it does |
| --- | --- |
| `./run-bash.sh` | Install Oh My Bash and apply `.bashrc` and `.bash_profile` |
| `./run-zsh.sh` | Install Oh My Zsh and apply `.zshrc` |
| `./run-brew.sh` | Install packages from `dot_config/Brewfile` with Homebrew on macOS |
| `./run-macos.sh` | Apply macOS defaults and restore Terminal and iTerm2 profiles and defaults |
| `.\run-winget.ps1` | Install missing packages from `dot_config/winget.txt` |
| `.\run-win.ps1` | Link PowerShell, Oh My Posh and Clink configs and register Clink in CMD AutoRun |

The Bash and Zsh scripts use Git and [chezmoi](https://www.chezmoi.io/) on macOS and Linux.
Pass `-n` to either script to preview changes.

On macOS, `./run-macos.sh` restarts Dock and Finder and quits Messages.
It updates matching terminal profiles and sets the default profiles.

On Windows, use PowerShell 7. If Oh My Posh or Clink is missing, run `.\run-winget.ps1`
and open a new session before running `.\run-win.ps1`. The latter requires permission
to create symbolic links. Preview with `.\run-winget.ps1 -WhatIf` or `.\run-win.ps1 -Plan`.

## Terminal

- macOS Terminal
- [iTerm2](https://iterm2.com)
- [Windows Terminal](https://github.com/microsoft/terminal)

### Fonts

- [FiraCode Nerd Font](https://github.com/ryanoasis/nerd-fonts/tree/master/patched-fonts/FiraCode)
- [SF Mono](https://developer.apple.com/fonts/)


## Shell

### bash

- [Oh My Bash](https://ohmybash.github.io)

### zsh

- [Oh My Zsh](https://ohmyz.sh)
- [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- [zsh-autocomplete](https://github.com/marlonrichert/zsh-autocomplete)

### PowerShell

- [Oh My Posh](https://ohmyposh.dev)

### cmd

- [Clink](https://github.com/chrisant996/clink)
