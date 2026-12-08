#!/usr/bin/env zsh

if ! which omz
then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

rm ../.zshrc
ln -s "$PWD/zsh/.zshrc" "$HOME/.zshrc"

if [[ -f ~/.zshrc ]]; then
  source ~/.zshrc
fi