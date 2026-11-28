#!/usr/bin/env bash
#
# Enable transparent PNG/GIF avatar backgrounds in the Sequoia lock screen.
#
# Patches the theme source and, when installed, the user-level lock screen.
# Run as the desktop user; no root is required. Idempotent; keeps a
# .bak-transparent backup next to each patched file.
#
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
package_qml="$script_dir/package/contents/lockscreen/LockScreen.qml"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
installed_dir="$data_home/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"
installed_qml="$installed_dir/LockScreen.qml"

[[ -f "$package_qml" ]] || { echo "error: missing $package_qml" >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "error: python3 is required" >&2; exit 1; }

patch_qml() {
    local file="$1"
    local backup="$file.bak-transparent"
    python3 -I - "$file" "$backup" <<'PY'
import os
import re
import shutil
import sys

path, backup = sys.argv[1], sys.argv[2]
text = open(path, encoding='utf-8').read()
original = text

# Remove the white avatar background disc and its comment.
text = re.sub(
    r"\n[ \t]*// The user's avatar is often a transparent GIF\..*?"
    r"\n[ \t]*// behind it so transparent pixels read as white, like the original\.\n"
    r"[ \t]*Rectangle \{[^}]*?id: avatarBackground[^}]*?\n[ \t]*\}\n",
    "\n", text, flags=re.S)
# Fallback if the comment differs from the expected wording.
if 'id: avatarBackground' in text:
    text = re.sub(
        r"\n[ \t]*Rectangle \{[^}]*?id: avatarBackground[^}]*?\n[ \t]*\}\n",
        "\n", text, flags=re.S)

# Remove the avatar's mask-based DropShadow. Qt5Compat renders the white
# mask itself on Qt 6.12, which puts a white disc behind transparent images.
if re.search(r"DropShadow \{[^}]*?source: avatarMask", text, flags=re.S):
    text = re.sub(
        r"\n[ \t]*DropShadow \{[^}]*?source: avatarMask[^}]*?\n[ \t]*\}\n",
        "\n", text, flags=re.S)

# Collapse the blank lines left by the removed blocks.
text = re.sub(r"\n{3,}", "\n\n", text)

if text == original:
    print(f"already transparent: {path}")
    raise SystemExit(0)

# Keep a short note where the disc used to be.
text = text.replace(
    "        AnimatedImage {\n            id: avatar\n",
    "        // No solid disc or mask-based drop shadow behind the avatar:\n"
    "        // transparent PNG/GIF backgrounds should show the wallpaper through\n"
    "        // the circular mask. (Qt5Compat DropShadow draws the white mask\n"
    "        // itself, which produced a white disc here.)\n"
    "        AnimatedImage {\n            id: avatar\n",
    1)

if not os.path.exists(backup):
    shutil.copy2(path, backup)
open(path, 'w', encoding='utf-8').write(text)
print(f"patched: {path}")
print(f"backup:  {backup}")
PY
}

patch_qml "$package_qml"

if [[ -f "$installed_qml" ]]; then
    if [[ -f "$installed_dir/.sequoia-lock" ]] || grep -q "Apple Sequoia style lock screen" "$installed_qml"; then
        patch_qml "$installed_qml"
    else
        echo "skip: $installed_qml is not a Sequoia lock screen"
    fi
else
    echo "not installed yet: $installed_qml"
fi

cat <<'EOF'

Transparent avatar background enabled.

Next:
  - If the lock screen is already installed, lock the session (Meta+L) to use it.
  - Otherwise run ./install.sh from this directory, then lock the session.
EOF
