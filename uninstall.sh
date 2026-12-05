#!/usr/bin/env bash
# Removes what install.sh added. Leaves icloud-reminders itself, your iCloud
# sign-in and ~/Documents/Reminders alone (remove the app with: sudo pacman -R icloud-reminders).
set -euo pipefail

bin="$HOME/.local/bin"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
zdir="${XDG_CONFIG_HOME:-$HOME/.config}/apple-reminders-arch"

systemctl --user disable --now icloud-reminders-onsave.path icloud-reminders-sync.timer 2>/dev/null || true
rm -f "$units/icloud-reminders-onsave.path" "$units/icloud-reminders-onsave.service" \
  "$units/icloud-reminders-sync.timer" "$units/icloud-reminders-sync.service"
systemctl --user daemon-reload
rm -f "$bin/icloud-reminders-onsave" "$bin/icloud-reminders-waybar"
# The notification stand-in, only if it is ours (not Omarchy's real one).
if grep -q 'Stand-in for Omarchy' "$bin/omarchy-notification-send" 2>/dev/null; then
  rm -f "$bin/omarchy-notification-send"
fi
rm -rf "$zdir"
if [[ -f $HOME/.zshrc ]]; then
  sed -i '/# apple-reminders-arch$/d' "$HOME/.zshrc"
fi
echo "Removed. If you added the Waybar block, remove \"custom/reminders\" from your bar config too."
