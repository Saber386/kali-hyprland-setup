#!/usr/bin/env bash
# Optional: use the Obsidra file manager instead of Thunar. No sudo needed.
#   ./optional-obsidra.sh            install
#   ./optional-obsidra.sh --remove   go back to Thunar
set -euo pipefail
ver=0.3.1
sha=43ddb94a711a19697dbe979102b08c9d1381580c16f37fa8d602f349e451af6c
app="$HOME/.local/bin/Obsidra-$ver-x86_64.AppImage"
link="$HOME/.local/bin/obsidra"
desktop="$HOME/.local/share/applications/obsidra-local.desktop"

if [ "${1:-}" = "--remove" ]; then
  rm -f "$link" "$app" "$desktop"
  xdg-mime default thunar.desktop inode/directory
  echo "Removed Obsidra. Thunar is the default again."
  exit 0
fi

[ "$(uname -m)" = x86_64 ] || { echo "Obsidra builds are x86_64 only." >&2; exit 1; }
mkdir -p "$(dirname "$app")" "$(dirname "$desktop")" "${XDG_CONFIG_HOME:-$HOME/.config}"
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
curl -fL -o "$tmp" "https://github.com/maremon7415/obsidra/releases/download/v$ver/Obsidra-$ver-x86_64.AppImage"
echo "$sha  $tmp" | sha256sum -c -
install -m 755 "$tmp" "$app"
ln -sfn "$app" "$link"
cat > "$desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Obsidra
Exec="$link" %U
Icon=system-file-manager
Categories=System;FileManager;
MimeType=inode/directory;
DESKTOP
xdg-mime default obsidra-local.desktop inode/directory
echo "Done. SUPER+E now opens Obsidra. Undo with: $0 --remove"
