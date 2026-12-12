#!/bin/zsh
# Lumen uninstaller: removes the app and undoes every change its installer or settings made.
#   curl -fsSL https://raw.githubusercontent.com/SamayW/lumen-releases/main/uninstall.sh | zsh

print "Removing Lumen..."
pkill -x Lumen 2>/dev/null; pkill -x GlowNotch 2>/dev/null

# Lumen Bar (older versions) hid the macOS menu bar: bring it back only if it was on
if [ "$(defaults read local.glow.notch glowBar 2>/dev/null)" = "1" ]; then
  defaults write -g _HIHideMenuBar -bool NO
  defaults write com.apple.controlcenter AutoHideMenuBarOption -int 2
  osascript -e 'tell application "System Events" to set autohide menu bar of dock preferences to false' >/dev/null 2>&1
fi

rm -rf "$HOME/Applications/Lumen.app" "$HOME/Applications/Glow Notch.app" "$HOME/Library/Application Support/Glow Notch"
defaults delete local.glow.notch 2>/dev/null
defaults delete com.samaywadhwani.lumen 2>/dev/null

# the installer could send screenshots to the notch shelf: send them back to the Desktop
if [ "$(defaults read com.apple.screencapture location 2>/dev/null)" = "$HOME/Pictures/Screenshots/Shelf" ]; then
  defaults delete com.apple.screencapture location
  defaults write com.apple.screencapture show-thumbnail -bool true
fi

# Claude Code hooks Lumen added (a backup of settings.json is kept)
F="$HOME/.claude/settings.json"
if [ -f "$F" ] && grep -qE 'Glow Notch|permission-hook\.sh' "$F"; then
  if command -v jq >/dev/null; then
    cp "$F" "$F.bak-before-lumen-uninstall"
    jq 'if .hooks then .hooks |= (with_entries(.value |= map(select((.hooks // []) | all(.command | test("Glow Notch|permission-hook\\.sh") | not)))) | with_entries(select(.value | length > 0))) else . end' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
  else
    print "Note: remove the Lumen hooks from ~/.claude/settings.json by hand (jq is not installed)."
  fi
fi

killall SystemUIServer ControlCenter Dock 2>/dev/null
print "Lumen removed. If the menu bar is still hidden, log out and back in."
