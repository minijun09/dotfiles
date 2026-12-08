#!/usr/bin/env bash

if ! which omb
then
    bash -c "$(curl -fsSL https://raw.githubusercontent.com/ohmybash/oh-my-bash/master/tools/install.sh)"
fi

rm ../.bashrc
ln -s "$PWD/bash/.bashrc" "$HOME/.bashrc"

if [[ -f ~/.bashrc ]]; then
  source ~/.bashrc
fi