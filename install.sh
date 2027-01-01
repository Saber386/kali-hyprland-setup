#!/usr/bin/env bash
# Copies dotfiles into $HOME, backing up anything it would overwrite to ~/.dotfiles-backup/<timestamp>
set -e
here="$(cd "$(dirname "$0")" && pwd)"; bk="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
find "$here" -type f -not -path '*/.git/*' -not -name install.sh -not -name README.md -not -name 'system-setup*.sh' -not -name 'optional-*.sh' -not -path '*/screenshots/*' | while read -r f; do
  rel="${f#$here/}"; dest="$HOME/$rel"
  [ -e "$dest" ] && ! cmp -s "$f" "$dest" && { mkdir -p "$bk/$(dirname "$rel")"; cp -p "$dest" "$bk/$rel"; }
  mkdir -p "$(dirname "$dest")"; cp -p "$f" "$dest"
done
echo "Installed. Backups (if any): $bk"
echo "Optional system setup (packages, firewall, zram): sudo bash system-setup.sh"
