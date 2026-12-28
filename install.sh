#!/usr/bin/env bash
# Links the widget from this repo into place, so edits here take effect without reinstalling.
set -euo pipefail
repo=$(cd "$(dirname "$0")" && pwd)
target="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/io.github.bumprdlik.panelspace"
if [ -e "$target" ] && [ ! -L "$target" ]; then
    echo "Panel Liftoff is already installed in $target; uninstall it first."
    exit 1
fi
mkdir -p "$(dirname "$target")"
ln -sfn "$repo/package" "$target"
echo "Installed. Right-click a panel → Add or Manage Widgets… → \"Panel Liftoff\"."
echo "After editing the QML or the shader: systemctl --user restart plasma-plasmashell"
