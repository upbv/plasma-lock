# Sequoia Lock for Plasma 6

An Apple Sequoia style lock screen for KDE Plasma 6, ported from the
[`Apple-Sequoia-v1.Plasma6`](../../README.md) SDDM theme.

![preview](preview.png)

Plasma's lock screen is not a switchable "theme" like SDDM: the UI lives in
the Plasma shell package at
`/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/`.
This package installs a **user-level copy** of that shell package, replacing
only `contents/lockscreen/`. The package name stays
`org.kde.plasma.desktop`, so the desktop layout config
(`plasma-org.kde.plasma.desktop-appletsrc`) does not change.

## Requirements

- KDE Plasma 6 with `kscreenlocker` and `plasma-workspace`
- The stock shell package at `/usr/share/plasma/shells/org.kde.plasma.desktop`

No root is needed; everything is installed into
`${XDG_DATA_HOME:-$HOME/.local/share}/plasma/shells/`.

## Install

```bash
cd plasma-lock/sequoia
./install.sh
```

The script:

1. copies the stock `org.kde.plasma.desktop` shell package into the user data
   directory;
2. replaces its `contents/lockscreen` with this theme;
3. backs up any existing `org.kde.plasma.desktop` user package that was not
   installed by this script.

The new lock screen is used the next time the session locks (`Meta+L`), not
immediately. To verify the override without locking:

```bash
/usr/lib/kscreenlocker_greet --testing --shell=org.kde.plasma.desktop
```

Press `Ctrl+C` to leave the test.

### Preview only

To try it without touching the real lock screen:

```bash
./install.sh --preview
/usr/lib/kscreenlocker_greet --testing \
    --shell="$HOME/.local/share/plasma/shells/sequoia-lock-preview"
```

## Avatar background

The default branch draws the avatar with a transparent background: the
original white disc and mask drop shadow are removed, so transparent PNG/GIF
avatars show the lock screen wallpaper. The `plasma-lock-transparent.tar.gz`
asset in the
[Apple-Sequoia-transparent release](https://github.com/upbv/plasma-lock/releases/tag/Apple-Sequoia-transparent)
matches this default.

If you prefer the classic look with the white disc, download
`plasma-lock.tar.gz` from the
[Apple-Sequoia release](https://github.com/upbv/plasma-lock/releases/tag/Apple-Sequoia).
Both tarballs have the same layout and are installed with the same
`sequoia/install.sh`.

## Uninstall

```bash
./uninstall.sh
```

This removes the override; the stock lock screen returns. If `install.sh`
backed up a previous user shell package, the backup path is printed and can
be restored manually.

## After a Plasma update

The user-level shell package is a copy of the stock shell at install time.
After a Plasma upgrade, re-run `./install.sh` to refresh the base package
(the lock screen files are reapplied automatically).

## Differences from the SDDM theme

- A lock screen can only unlock the **current user**. There is no multi-user
  login list and no session chooser; the circled user-head button starts a
  new session (switch user).
- No on-screen virtual keyboard button.
- The background image is bundled, so Plasma's lock screen wallpaper setting
  is not used.
- Shutdown/reboot buttons execute directly (no confirmation), like the SDDM
  theme.
- Errors such as `Login failed` are shown inside the password field, like
  the SDDM theme.

## Layout

```text
install.sh
uninstall.sh
package/
  metadata.json                 # preview package metadata
  contents/lockscreen/
    LockScreen.qml              # UI + PAM authentication
    components/IconButton.qml
    components/TextConstants.qml
    assets/                     # background, font, icons, fallback avatar
```

## Credits and licensing

- Original SDDM theme: `Apple-Sequoia-v1.Plasma6` by zayronxio. The original
  license is included as [`LICENSE-SDDM-theme`](LICENSE-SDDM-theme).
- The Plasma 6 port (QML changes) is GPL-3.0-or-later.
- The bundled background image and `SFUIText-Semibold.otf` come from the
  original theme. They may be subject to third-party rights (Apple wallpaper
  / font). Check before publishing this directory publicly; replace them
  with your own assets if needed.
