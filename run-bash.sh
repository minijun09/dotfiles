#!/usr/bin/env bash
set -euo pipefail

root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
command -v chezmoi >/dev/null || { echo 'Install chezmoi first.' >&2; exit 1; }
apply=(chezmoi -S "$root" apply "$HOME/.bashrc" "$HOME/.bash_profile")
framework="$HOME/.oh-my-bash"

if [[ $# -eq 1 && ( $1 == -n || $1 == --dry-run ) ]]; then
    [[ -f "$framework/oh-my-bash.sh" ]] || echo "Would install Oh My Bash in $framework"
    exec "${apply[@]}" --dry-run --verbose
fi
[[ $# -eq 0 ]] || { echo 'Usage: ./run-bash.sh [-n | --dry-run]' >&2; exit 2; }

if [[ ! -f "$framework/oh-my-bash.sh" ]]; then
    git clone --depth=1 https://github.com/ohmybash/oh-my-bash.git "$framework"
fi
exec "${apply[@]}"
