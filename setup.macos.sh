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


# iTerm2
restore_iterm_profiles() (
    set -eo pipefail
    local saved_profiles=$1 domain=com.googlecode.iterm2 stored_profiles
    local saved_count stored_count index slot profile_name profile_guid entry default_guid

    stored_profiles=$(/usr/bin/mktemp)
    trap '/bin/rm -f -- "$stored_profiles"' EXIT
    /usr/bin/plutil -create xml1 "$stored_profiles"
    if entry=$(/usr/bin/defaults export "$domain" - 2>/dev/null |
        /usr/bin/plutil -extract 'New Bookmarks' xml1 -o - - 2>/dev/null); then
        /usr/bin/plutil -insert Profiles -xml "$entry" "$stored_profiles"
    else
        /usr/bin/plutil -insert Profiles -array "$stored_profiles"
    fi

    saved_count=$(/usr/bin/plutil -extract Profiles raw -expect array "$saved_profiles")
    for ((index = 0; index < saved_count; index++)); do
        profile_name=$(/usr/bin/plutil -extract "Profiles.$index.Name" raw "$saved_profiles")
        profile_guid=$(/usr/bin/plutil -extract "Profiles.$index.Guid" raw "$saved_profiles")
        entry=$(/usr/bin/plutil -extract "Profiles.$index" xml1 -o - "$saved_profiles")
        stored_count=$(/usr/bin/plutil -extract Profiles raw -expect array "$stored_profiles")
        for ((slot = 0; slot < stored_count; slot++)); do
            if [[ $(/usr/bin/plutil -extract "Profiles.$slot.Guid" raw "$stored_profiles") == "$profile_guid" ||
                  $(/usr/bin/plutil -extract "Profiles.$slot.Name" raw "$stored_profiles") == "$profile_name" ]]; then
                break
            fi
        done
        if ((slot < stored_count)); then
            /usr/bin/plutil -remove "Profiles.$slot" "$stored_profiles"
        fi
        /usr/bin/plutil -insert "Profiles.$slot" -xml "$entry" "$stored_profiles"
    done

    entry=$(/usr/bin/plutil -extract Profiles xml1 -o - "$stored_profiles")
    default_guid=$(/usr/bin/plutil -extract 'Default Bookmark Guid' raw "$saved_profiles")
    /usr/bin/defaults write "$domain" 'New Bookmarks' "$entry"
    /usr/bin/defaults write "$domain" 'Default Bookmark Guid' -string "$default_guid"
    /usr/bin/defaults write "$domain" 'PromptOnQuit' -bool false
    /usr/bin/defaults write "$domain" 'QuitWhenAllWindowsClosed' -bool false
    /usr/bin/defaults write "$domain" 'AppleWindowTabbingMode' -string 'manual'
    /usr/bin/defaults write "$domain" 'NSAutomaticCapitalizationEnabled' -bool false
    /usr/bin/defaults write "$domain" 'NSAutomaticSpellingCorrectionEnabled' -bool false
    /usr/bin/defaults write "$domain" 'NSAutomaticPeriodSubstitutionEnabled' -bool false
    /usr/bin/defaults write "$domain" 'NSAutomaticQuoteSubstitutionEnabled' -bool false
    /usr/bin/defaults write "$domain" 'NSAutomaticDashSubstitutionEnabled' -bool false
)

# macOS Terminal
restore_apple_terminal_profiles() (
    set -e
    local saved_profiles=$1 domain=com.apple.Terminal profile_names name entry
    local -a profiles=()

    profile_names=$(/usr/bin/plutil -extract 'Window Settings' raw -expect dictionary "$saved_profiles")
    while IFS= read -r name; do
        entry=$(/usr/bin/plutil -extract "Window Settings.$name" xml1 -o - "$saved_profiles")
        profiles+=("$name" "$entry")
    done <<< "$profile_names"

    /usr/bin/defaults write "$domain" 'Window Settings' -dict-add "${profiles[@]}"
    for name in 'Default Window Settings' 'Startup Window Settings' 'Man Page Window Settings'; do
        entry=$(/usr/bin/plutil -extract "$name" raw -expect string "$saved_profiles")
        /usr/bin/defaults write "$domain" "$name" -string "$entry"
    done
)

terminal_config_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/terminal"
restore_iterm_profiles "$terminal_config_dir/iterm2-profiles.json"
if [[ $? -ne 0 ]]; then
    printf '%s\n' 'Unable to restore iTerm2 preferences.' >&2
    exit 1
fi
restore_apple_terminal_profiles "$terminal_config_dir/apple-terminal.plist"
if [[ $? -ne 0 ]]; then
    printf '%s\n' 'Unable to restore macOS Terminal preferences.' >&2
    exit 1
fi

if ! which brew
then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

read -r -s -p "[sudo] sudo password for $(whoami):" pass
brew bundle --file=./Brewfile