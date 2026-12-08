#!/usr/bin/env bash

set -e

repo_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
source_rc="$repo_dir/bash/.bashrc"
target_rc="$HOME/.bashrc"

if [[ ! -f "$source_rc" ]]; then
  printf 'Bash configuration missing at %s\n' "$source_rc" >&2
  exit 1
fi

if [[ -d "$target_rc" && ! -L "$target_rc" ]]; then
  printf 'Cannot replace directory %s\n' "$target_rc" >&2
  exit 1
fi

if [[ ! -f "$HOME/.oh-my-bash/oh-my-bash.sh" ]]; then
  installer=$(curl -fsSL https://raw.githubusercontent.com/ohmybash/oh-my-bash/master/tools/install.sh)
  bash -c "$installer" -- --unattended
fi

if [[ -L "$target_rc" && "$target_rc" -ef "$source_rc" ]]; then
  exit 0
fi

if [[ -e "$target_rc" || -L "$target_rc" ]]; then
  backup_dir=$(mktemp -d "$HOME/.bashrc.backup.XXXXXXXX")
  mv "$target_rc" "$backup_dir/.bashrc"
  printf 'Previous Bash configuration saved at %s\n' "$backup_dir/.bashrc"
fi

ln -s "$source_rc" "$target_rc"
