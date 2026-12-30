#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 0 ]] || { echo 'Usage: ./run-brew.sh' >&2; exit 2; }
[[ $(uname -s) == Darwin ]] || { echo 'This Brewfile requires macOS.' >&2; exit 1; }
here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
if ! command -v brew >/dev/null; then
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
fi
if ! command -v brew >/dev/null; then
    echo 'Install Homebrew from https://brew.sh first.' >&2
    exit 1
fi
exec brew bundle install --file="$here/dot_config/Brewfile" --no-upgrade
