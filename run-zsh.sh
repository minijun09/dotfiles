#!/usr/bin/env bash
set -euo pipefail

root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
command -v chezmoi >/dev/null || { echo 'Install chezmoi first.' >&2; exit 1; }
apply=(chezmoi -S "$root" apply "$HOME/.zshrc")
framework="$HOME/.oh-my-zsh"

if [[ $# -eq 1 && ( $1 == -n || $1 == --dry-run ) ]]; then
    [[ -f "$framework/oh-my-zsh.sh" ]] || echo "Would install Oh My Zsh in $framework"
    exec "${apply[@]}" --dry-run --verbose
fi
[[ $# -eq 0 ]] || { echo 'Usage: ./run-zsh.sh [-n | --dry-run]' >&2; exit 2; }

if [[ ! -f "$framework/oh-my-zsh.sh" ]]; then
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$framework"
fi
exec "${apply[@]}"
