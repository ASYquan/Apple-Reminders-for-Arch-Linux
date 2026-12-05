#!/usr/bin/env bash
# Apple Reminders for Arch Linux: installs the add-ons that make icloud-reminders
# (from ferdousbhai/icloud-for-omarchy) work well on plain Arch without Omarchy.
#
#   ./install.sh            add-ons only (icloud-reminders must already be installed)
#   ./install.sh --app      also install icloud-reminders first, with the upstream signed installer (asks for sudo)
#   ./install.sh --no-zsh   skip the `reminders` zsh alias
#   ./install.sh --no-fast-sync   keep the app's own 4-minute sync instead of every 2 minutes
#
# Run as your normal user, not root. Everything goes under your home directory;
# ./uninstall.sh removes it again.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
with_app=0
with_zsh=1
with_fast=1
for arg in "$@"; do
  case $arg in
    --app) with_app=1 ;;
    --no-zsh) with_zsh=0 ;;
    --no-fast-sync) with_fast=0 ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg (see --help)" >&2; exit 2 ;;
  esac
done

(( EUID != 0 )) || { echo "Run this as your normal user, not root." >&2; exit 1; }
say() { printf '\033[1m==>\033[0m %s\n' "$*"; }

# 1. The app itself (optional): the upstream installer, checked against its published SHA-256.
if (( with_app )); then
  say "Installing icloud-reminders with the upstream signed installer (sudo)"
  sudo bash -c 'f=$(mktemp) && trap "rm -f $f" EXIT &&
    curl -fsSLo "$f" https://github.com/ferdousbhai/icloud-for-omarchy/releases/download/v0.15.1/install.sh &&
    echo "f29c8437689072603c92cce18e13ec3b89a878d24f02307e8406287b3de7bbb8  $f" | sha256sum -c && bash "$f" icloud-reminders'
fi
command -v icloud-reminders >/dev/null || {
  echo "icloud-reminders is not installed. Run ./install.sh --app, or see the README." >&2
  exit 1
}

bin="$HOME/.local/bin"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
mkdir -p "$bin" "$units"

# 2. Due-reminder pop-ups through any notification daemon (dunst, mako, swaync...).
if command -v omarchy-notification-send >/dev/null && [[ $(command -v omarchy-notification-send) != "$bin/omarchy-notification-send" ]]; then
  say "Omarchy's notifier is present; leaving it alone"
else
  command -v notify-send >/dev/null || echo "warning: notify-send not found (install libnotify) - pop-ups won't show" >&2
  install -m755 "$here/bin/omarchy-notification-send" "$bin/omarchy-notification-send"
  say "Installed the notification stand-in: $bin/omarchy-notification-send"
fi

# 3. Sync right after a list file is saved.
install -m755 "$here/bin/icloud-reminders-onsave" "$bin/icloud-reminders-onsave"
install -m644 "$here/systemd/icloud-reminders-onsave.path" "$here/systemd/icloud-reminders-onsave.service" "$units/"
mkdir -p "$HOME/Documents/Reminders"
"$bin/icloud-reminders-onsave" record
systemctl --user daemon-reload
systemctl --user enable --now icloud-reminders-onsave.path
say "Enabled sync-on-save for ~/Documents/Reminders"

# 4. The app's own background timer (the package enables it; make sure it runs now).
systemctl --user start icloud-reminders-background.timer 2>/dev/null || true

# 4b. Sync every 2 minutes instead of 4 (iPhone changes arrive sooner; ~0.1 s CPU per sync).
if (( with_fast )); then
  install -m644 "$here/systemd/icloud-reminders-sync.timer" "$here/systemd/icloud-reminders-sync.service" "$units/"
  systemctl --user daemon-reload
  systemctl --user enable --now icloud-reminders-sync.timer
  say "Enabled the 2-minute sync timer"
fi

# 5. Waybar widget script (the config snippet is added by hand: bars differ too much).
install -m755 "$here/waybar/icloud-reminders-waybar" "$bin/icloud-reminders-waybar"
say "Installed the Waybar widget script: $bin/icloud-reminders-waybar"

# 6. zsh alias.
if (( with_zsh )); then
  zdir="${XDG_CONFIG_HOME:-$HOME/.config}/apple-reminders-arch"
  mkdir -p "$zdir"
  install -m644 "$here/zsh/reminders.zsh" "$zdir/reminders.zsh"
  line="source \"$zdir/reminders.zsh\"  # apple-reminders-arch"
  if [[ -f $HOME/.zshrc ]] && grep -qF '# apple-reminders-arch' "$HOME/.zshrc"; then
    say "zsh alias already sourced from ~/.zshrc"
  else
    printf '\n%s\n' "$line" >> "$HOME/.zshrc"
    say "Added the 'reminders' alias to ~/.zshrc (open a new terminal to use it)"
  fi
fi

cat <<EOF

Done. Next:
  1. Sign in to iCloud once, if you haven't:   icloud-session sign-in
  2. First sync:                               icloud-reminders sync
  3. Waybar (optional): add the block in waybar/module.jsonc to your bar config,
     then restart Waybar. Styling hints are in waybar/style.css.
EOF
