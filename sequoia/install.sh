#!/usr/bin/env bash
#
# Sequoia Lock — install the Apple Sequoia style lock screen for KDE Plasma 6.
#
# Default: install a user-level override of the stock Plasma shell package
#          (org.kde.plasma.desktop). Only contents/lockscreen is replaced;
#          the rest of the shell is copied from the system package.
# --preview: install a standalone preview package that is only loaded by
#            kscreenlocker_greet --testing, without touching the real lock screen.
#
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
package_dir="$script_dir/package"
lockscreen_src="$package_dir/contents/lockscreen"
marker=".sequoia-lock"

data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
shells_dir="$data_home/plasma/shells"
target="$shells_dir/org.kde.plasma.desktop"
preview_target="$shells_dir/sequoia-lock-preview"
system_shell="/usr/share/plasma/shells/org.kde.plasma.desktop"

greeter=""
for candidate in /usr/lib/kscreenlocker_greet /usr/libexec/kscreenlocker_greet; do
    if [[ -x "$candidate" ]]; then
        greeter="$candidate"
        break
    fi
done

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<EOF
Usage: $(basename "$0") [--preview] [--help]

  (no option)  Install the lock screen as a user-level replacement for
               org.kde.plasma.desktop. The current lock screen is backed up
               if the package was not installed by this script.
  --preview    Install the standalone preview package instead. It does not
               affect the normal lock screen; test it with the printed
               kscreenlocker_greet --testing command.
  --help       Show this help.
EOF
}

[[ -d "$lockscreen_src" ]] || die "missing $lockscreen_src"
[[ -f "$lockscreen_src/LockScreen.qml" ]] || die "missing LockScreen.qml"

mode="install"
case "${1:-}" in
    "") ;;
    --preview) mode="preview" ;;
    --help|-h) usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
esac

mkdir -p "$shells_dir"

if [[ "$mode" == "preview" ]]; then
    rm -rf "$preview_target"
    cp -a "$package_dir" "$preview_target"
    printf 'Preview installed at:\n  %s\n\n' "$preview_target"
    if [[ -n "$greeter" ]]; then
        printf 'Test without touching the real lock screen:\n  %q --testing --shell=%q\n' \
            "$greeter" "$preview_target"
        printf 'Press Ctrl+C in the terminal to stop the test.\n'
    else
        printf 'kscreenlocker_greet was not found; install plasma-workspace/kscreenlocker first.\n'
    fi
    exit 0
fi

[[ -d "$system_shell" ]] || die "stock Plasma shell package not found: $system_shell"
[[ -f "$system_shell/metadata.json" ]] || die "invalid stock shell package: $system_shell"

if [[ -e "$target" && ! -d "$target" ]]; then
    die "$target exists but is not a directory"
fi

staging="$(mktemp -d "$shells_dir/.org.kde.plasma.desktop.XXXXXX")"
cleanup() {
    rm -rf "$staging"
}
trap cleanup EXIT

# Start from the stock shell package for this Plasma version, then replace
# only the lock screen component.
cp -a "$system_shell"/. "$staging"/
rm -rf "$staging/contents/lockscreen"
cp -a "$lockscreen_src" "$staging/contents/lockscreen"
printf 'Sequoia Lock for Plasma 6\n' > "$staging/contents/lockscreen/$marker"
chmod 755 "$staging"

backup=""
if [[ -e "$target" ]]; then
    if [[ -f "$target/contents/lockscreen/$marker" ]]; then
        rm -rf "$target"
    else
        backup="$target.backup-$(date +%Y%m%d-%H%M%S)"
        mv "$target" "$backup"
        printf 'Existing user shell package backed up to:\n  %s\n\n' "$backup"
    fi
fi

mv "$staging" "$target"
trap - EXIT

# No kpackagetool6 registration is needed: Plasma scans
# ~/.local/share/plasma/shells directly. Do not run
# "kpackagetool6 --upgrade" on this directory; it expects a registered package
# and will delete the directory when it is not registered.

printf 'Installed lock screen at:\n  %s\n\n' "$target"
printf 'The stock shell was copied as the base; only contents/lockscreen was replaced.\n'
printf 'The package name stays org.kde.plasma.desktop so the desktop layout config\n'
printf '(plasma-org.kde.plasma.desktop-appletsrc) is unchanged.\n\n'

if [[ -n "$greeter" ]]; then
    printf 'Verify the override is picked up without locking:\n'
    printf '  %q --testing --shell=org.kde.plasma.desktop\n\n' "$greeter"
fi
printf 'Then lock the session (Meta+L) to use it for real.\n'
printf 'Rollback:\n  %q\n' "$script_dir/uninstall.sh"
