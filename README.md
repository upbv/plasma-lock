# Sequoia Lock for Plasma 6

An Apple Sequoia style lock screen for KDE Plasma 6, ported from the
`Apple-Sequoia-v1.Plasma6` SDDM theme.

![preview](sequoia/preview.png)

## Variants

The default branch and a normal `git clone` keep the original white disc
behind the user avatar. A transparent-avatar variant is published as a
separate release asset.

| Variant | Release | Asset |
| --- | --- | --- |
| Original avatar with the white disc | [Apple-Sequoia](https://github.com/upbv/plasma-lock/releases/tag/Apple-Sequoia) | `plasma-lock.tar.gz` |
| Transparent PNG/GIF avatar background | [Apple-Sequoia-transparent](https://github.com/upbv/plasma-lock/releases/tag/Apple-Sequoia-transparent) | `plasma-lock-transparent.tar.gz` |

Both assets have the same layout and are installed the same way.

## Install

```bash
tar -xzf plasma-lock.tar.gz   # or plasma-lock-transparent.tar.gz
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
