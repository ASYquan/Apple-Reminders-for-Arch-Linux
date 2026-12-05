# Apple Reminders for Arch Linux: `reminders` is the synced list's path, for any editor:
#   hx reminders    nvim reminders    nano reminders    cat reminders
# A global alias, so zsh expands it as an argument too (not inside quotes or longer words).
# Saving the file syncs it to iCloud within a few seconds.
alias -g reminders="$HOME/Documents/Reminders/Reminders.md"
