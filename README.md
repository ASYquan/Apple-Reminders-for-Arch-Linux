# Apple Reminders for Arch Linux

Your iPhone's Apple Reminders on a plain Arch Linux desktop (Hyprland, Sway or
any other): synced both ways with iCloud, editable as Markdown in any text
editor, with desktop notifications and a Waybar widget.

This repo is a set of small add-ons for
[**icloud-reminders**](https://github.com/ferdousbhai/icloud-for-omarchy) by
ferdousbhai, which does the actual iCloud sync. That app is built for
[Omarchy](https://omarchy.org) and runs on any Arch, but a few parts expect
Omarchy to be there. These add-ons fill those gaps and add a few conveniences.

## Features

**From icloud-reminders (the app this builds on)**

- Two-way sync with iCloud: changes on your iPhone, iPad or Mac show up here,
  and changes here show up there.
- Every list as a Markdown checklist in `~/Documents/Reminders/`, for any
  editor or for Obsidian:
  - tick `[x]` to complete, untick to reopen
  - add a line to add a reminder, remove one to delete it
  - `📅 tomorrow 9:00` sets a due date; `#tags`, `🚩` flagged, `⏫ 🔼 🔽` priority
  - indented checkboxes are subtasks
  - a list's sections (e.g. Groceries' categories) as `## Headings`, from version 0.16.0 on
- A GTK window (`icloud-reminders open`) and a scriptable CLI with JSON output.
- A background timer that syncs every 4 minutes and notifies when a reminder falls due.
- You sign in on Apple's own page; the session lives in your system keyring.
  Your password is never seen or stored.

**Added by this repo**

| Add-on | What it does |
|---|---|
| **Notifications on any desktop** | icloud-reminders sends its due-reminder pop-ups through Omarchy's `omarchy-notification-send`, so without Omarchy you get none. This stand-in passes them to `notify-send`, so they appear in dunst, mako, swaync or any other notification daemon. |
| **Sync on save** | A systemd path unit watches `~/Documents/Reminders`. When you save a list in your editor, it syncs to iCloud about two seconds later, instead of within a minute. It checks file contents first, so editor swap files and the app's own rewrites never cause an extra request to Apple. It uses no CPU or network while idle. |
| **Faster sync from your iPhone** | A timer syncs every 2 minutes instead of the app's 4, so iPhone changes arrive in about 2–3 minutes. Each sync costs about 0.1 s of CPU; the rest of its time is waiting on Apple's servers. Skip it with `--no-fast-sync`. |
| **Waybar widget** | A checkbox icon with the number of reminders due today (overdue included). Hover for the first five titles and your open count. Click to open the app, right-click to sync now. Shows "sign in" if the iCloud session has ended and dims if the background timer stopped. It reads small status files the app keeps locally, so it never contacts the network itself. |
| **`reminders` shell alias** | In zsh, `reminders` expands to your main list's file path, so you choose the editor each time: `hx reminders`, `nvim reminders`, `nano reminders`. |

### Optional: sections and subtasks in the window

The app's window shows a list flat, without its sections and with subtasks
not indented. [ASYquan/icloud-for-omarchy, branch `window-sections`](https://github.com/ASYquan/icloud-for-omarchy/tree/window-sections)
is a fork that shows each section under a heading and indents subtasks under
their parent, as the Markdown files do. See [Building the fork](#building-the-fork).

## Requirements

- Arch Linux (x86_64 or aarch64), any Wayland or X11 desktop
- An Apple ID with iCloud Reminders turned on, on your iPhone too
  (Settings → [your name] → iCloud → Reminders)
- A Chromium-family browser (Chromium, Chrome, Brave or Edge) for Apple's sign-in page
- A Secret Service keyring, e.g. `gnome-keyring` or KWallet
- A notification daemon and `libnotify` (`notify-send`), for pop-ups
- Optional: Waybar, zsh

## Install

```bash
git clone https://github.com/ASYquan/Apple-Reminders-for-Arch-Linux.git
cd Apple-Reminders-for-Arch-Linux
./install.sh --app          # installs icloud-reminders too (asks for sudo)
# or, if icloud-reminders is already installed:
./install.sh
```

Options: `--no-fast-sync` keeps the app's own 4-minute sync, and `--no-zsh` skips the alias.

Then sign in once and do a first sync:

```bash
icloud-session sign-in      # Apple's page opens: password and two-factor code
icloud-reminders sync
```

`--app` runs the upstream project's signed installer for `icloud-reminders`,
after checking it against its published SHA-256. That installer adds the
project's signed pacman repository and signing key, then runs
`pacman -Syu icloud-reminders`, which also upgrades the rest of your system.
After that, `sudo pacman -Syu` keeps the app up to date.

Run `install.sh` as your normal user. Everything it adds goes under your home folder:

| File | Purpose |
|---|---|
| `~/.local/bin/omarchy-notification-send` | notification stand-in (skipped if Omarchy's real one exists) |
| `~/.local/bin/icloud-reminders-onsave` | the content check for sync-on-save |
| `~/.config/systemd/user/icloud-reminders-onsave.{path,service}` | sync-on-save units |
| `~/.config/systemd/user/icloud-reminders-sync.{timer,service}` | the 2-minute sync (unless `--no-fast-sync`) |
| `~/.local/bin/icloud-reminders-waybar` | Waybar widget script |
| `~/.config/apple-reminders-arch/reminders.zsh` | the alias, sourced from one line added to `~/.zshrc` |

### Waybar

Bars are configured too differently to edit automatically. Add
`"custom/reminders"` to one of your module lists (e.g. `"modules-right"`),
paste the block from [`waybar/module.jsonc`](waybar/module.jsonc) into your
config, optionally append [`waybar/style.css`](waybar/style.css) to your
stylesheet, and restart Waybar. The widget uses signal 15
(`pkill -SIGRTMIN+15 waybar` refreshes it); change it in both places if
another module of yours already uses 15. The icon colour is set at the top
of `~/.local/bin/icloud-reminders-waybar`.

## How syncing works

There is no instant push between your iPhone and Linux. The iPhone uploads
to iCloud, and this computer checks iCloud.

| What | When |
|---|---|
| A list file saved here | sync starts about 2 seconds later (sync on save); a sync takes roughly 15–20 seconds, mostly waiting on Apple's servers |
| Changes from your iPhone | picked up within about 2–3 minutes (the 2-minute timer), or 4–5 minutes with `--no-fast-sync` |
| Right-click on the Waybar widget, or `icloud-reminders sync` | immediately |
| The app window open | on opening, then every minute |

Your iPhone adds its own delay, usually under a minute, before a change reaches iCloud.

## Tips and limits

- **Which file is which list:** files are named after a list's real name in
  iCloud. Apple's default list is called "Reminders" in iCloud, even if your
  phone shows it in your language (e.g. "Påminnelser"), so it is `Reminders.md`.
- **Lists under "On My iPhone"** are not in iCloud and never sync. Move them
  into the iCloud group on the phone.
- **Sections are read-only here:** they come from the iPhone. A reminder added
  in a file lands in no section, and you can move it on the phone. Moving a
  line under another heading in the file changes nothing in iCloud.
- **Completed reminders** stay in the files for 7 days, then drop out (they
  remain in iCloud).
- **Deleting a list's file deletes the list in iCloud** (to Recently Deleted).
- **Editing while a sync lands:** if your editor says the file changed on
  disk, reload it before saving so you don't overwrite incoming changes
  (`:reload` in Helix, `:e` in Vim).
- **iMessage/SMS are not possible this way:** iCloud has no web service for them.

## Building the fork

Only needed for the window's sections and indentation. It builds the upstream
package recipe from the fork's branch and needs Rust 1.92 or newer, plus the
recipe's build dependencies:

```bash
sudo pacman -S --needed base-devel rust git gtk4 libshumate
git clone -b window-sections https://github.com/ASYquan/icloud-for-omarchy.git
cd icloud-for-omarchy/packaging
makepkg --nocheck
sudo pacman -U icloud-session-*.pkg.tar.zst icloud-reminders-*.pkg.tar.zst
```

Its version sorts above the upstream release it's based on and below the
next one, so the next upstream release replaces it with a normal
`pacman -Syu`. To keep the fork across upstream releases, rebuild it on the
new release, or add `IgnorePkg = icloud-reminders icloud-session` to
`/etc/pacman.conf`.

## Uninstall

```bash
./uninstall.sh                                      # the add-ons
sudo pacman -R icloud-reminders icloud-session      # the app, if you want
```

`uninstall.sh` leaves `~/Documents/Reminders` and your iCloud data alone.
`icloud-session sign-out` forgets the sign-in.

## Privacy

Nothing in this repo stores or sends credentials. Sign-in, sessions and
syncing are entirely icloud-reminders' and icloud-session's: you sign in on
Apple's own page, and the session cookies are kept in your system keyring.
The add-ons only run `icloud-reminders` and read its local status files in
`$XDG_RUNTIME_DIR/icloud/`.

## Credits

[icloud-for-omarchy](https://github.com/ferdousbhai/icloud-for-omarchy) by
ferdousbhai (MIT) does all of the iCloud work. This repo is not affiliated
with Apple, Omarchy or that project.

## License

MIT, see [LICENSE](LICENSE).
