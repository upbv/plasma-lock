#!/usr/bin/env bash
#
# Remove the Sequoia Lock user-level shell override and return to the stock
# Plasma lock screen. Backups made by install.sh are listed, not restored.
#
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
shells_dir="$data_home/plasma/shells"
target="$shells_dir/org.kde.plasma.desktop"
marker=".sequoia-lock"

if [[ -f "$target/contents/lockscreen/$marker" ]]; then
    rm -rf "$target"
    printf 'Removed:\n  %s\n' "$target"
    printf 'The stock Plasma lock screen will be used again.\n'
else
    printf 'No Sequoia Lock override found at:\n  %s\n' "$target"
fi

shopt -s nullglob
backups=("$target".backup-*)
if ((${#backups[@]} > 0)); then
    printf '\nBackups found:\n'
    printf '  %s\n' "${backups[@]}"
    printf '\nRestore one with:\n  mv <backup> %q\n' "$target"
fi
