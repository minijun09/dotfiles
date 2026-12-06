#!/usr/bin/env bash

if ! which brew
then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

read -r -s -p "[sudo] sudo password for $(whoami):" pass

brew bundle --file=./Brewfile
