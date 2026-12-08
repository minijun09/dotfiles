#!/usr/bin/env bash

# Appearance
defaults write NSGlobalDomain "AppleInterfaceStyleSwitchesAutomatically" -bool true

# Dock
defaults write com.apple.dock "orientation" -string "bottom"
defaults write com.apple.dock "autohide" -bool "true"
defaults write com.apple.dock "tilesize" -int "50"
defaults write com.apple.dock "autohide-delay" -float "0"
defaults write com.apple.dock "mineffect" -string "suck"
killall Dock

# Finder
defaults write com.apple.finder "QuitMenuItem" -bool "true"
defaults write NSGlobalDomain "AppleShowAllExtensions" -bool "true"
defaults write com.apple.finder "ShowPathbar" -bool "true"
defaults write com.apple.universalaccess "showWindowTitlebarIcons" -bool "true"
defaults write NSGlobalDomain "NSToolbarTitleViewRolloverDelay" -float "0"
defaults write com.apple.finder "ShowStatusBar" -bool "true"
defaults write com.apple.finder "ShowHardDrivesOnDesktop" -bool "true"
defaults write com.apple.finder "ShowMountedServersOnDesktop" -bool "true"
defaults write com.apple.finder "ShowExternalHardDrivesOnDesktop" -bool true
defaults write com.apple.finder "ShowRemovableMediaOnDesktop" -bool true
defaults write com.apple.finder "ShowSidebar" -bool true
defaults write com.apple.finder "FXPreferredViewStyle" -string "clmv" # Column view
killall Finder

# Trackpad
defaults write com.apple.AppleMultitouchTrackpad "FirstClickThreshold" -int "0"
defaults write com.apple.AppleMultitouchTrackpad "Clicking" -int 0 # Tap to click
defaults write com.apple.AppleMultitouchTrackpad "TrackpadRightClick" -bool true
defaults write com.apple.AppleMultitouchTrackpad "TrackpadTwoFingerDoubleTapGesture" -int 1 # Smart zoom

# Keyboard
defaults write NSGlobalDomain AppleKeyboardUIMode -int "2"
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false


# Window Tiling
defaults write com.apple.WindowManager "EnableTilingByEdgeDrag" -bool false
defaults write com.apple.WindowManager "EnableTopTilingByEdgeDrag" -bool false
defaults write com.apple.WindowManager "EnableTilingOptionAccelerator" -bool false
defaults write com.apple.WindowManager "EnableTiledWindowMargins" -bool false

# Menu Bar
defaults write com.apple.menuextra.clock "ShowDayOfWeek" -bool true
defaults -currentHost write com.apple.controlcenter "BatteryShowPercentage" -bool false

# Message
defaults write com.apple.MobileSMS "MMSShowSubject" -bool "true" && killall Messages


if ! which brew
then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

read -r -s -p "[sudo] sudo password for $(whoami):" pass
brew bundle --file=./Brewfile