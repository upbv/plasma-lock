# Sequoia Lock for Plasma 6

An Apple Sequoia style lock screen for KDE Plasma 6, ported from the
`Apple-Sequoia-v1.Plasma6` SDDM theme.

![preview](sequoia/preview.png)

## Avatar background

The default theme keeps the original white disc behind the user avatar.
To let transparent PNG/GIF backgrounds show the lock screen wallpaper, run
the included script:

```bash
cd plasma-lock/sequoia
./enable-transparent-avatar.sh
```

The script patches the theme source and, if already installed, the
user-level lock screen. Then run `./install.sh` if needed and lock the
session. It is idempotent and keeps a `.bak-transparent` backup.

## Install

```bash
tar -xzf plasma-lock.tar.gz
cd plasma-lock/sequoia
./install.sh
```

No root is needed: the script installs a user-level override of the Plasma
shell package. The new lock screen is used the next time the session locks.

See [sequoia/README.md](sequoia/README.md) for requirements, preview mode,
testing without locking, uninstall and implementation notes.

## Credits and licensing

- Original SDDM theme: `Apple-Sequoia-v1.Plasma6` by zayronxio. The original
  license is included in [sequoia/LICENSE-SDDM-theme](sequoia/LICENSE-SDDM-theme).
- The Plasma 6 port (QML changes) is GPL-3.0-or-later.
- The bundled background image and font come from the original theme and may
  be subject to third-party rights; check before publishing.
