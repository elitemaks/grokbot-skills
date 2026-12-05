#!/usr/bin/env bash
# Link bin/claude-cloud into INSTALL_DIR (default ~/.local/bin). Never overwrites an existing file.
#   ./install.sh                          install
#   INSTALL_DIR=~/my-tools ./install.sh   install somewhere else
#   ./install.sh --uninstall              remove the link (only if it points at this copy)
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/bin/claude-cloud"
dir="${INSTALL_DIR:-$HOME/.local/bin}"
dest="$dir/claude-cloud"

if [ "${1:-}" = "--uninstall" ]; then
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then rm "$dest"; echo "removed $dest"
  else echo "nothing to remove: $dest is not a link to this copy"; fi
  exit 0
fi

if [ -e "$dest" ] || [ -L "$dest" ]; then
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then echo "already installed: $dest"; exit 0; fi
  echo "refusing to overwrite existing $dest" >&2
  echo "use another folder (INSTALL_DIR=...) or call $src by its full path" >&2
  exit 1
fi

mkdir -p "$dir"
chmod +x "$src"
ln -s "$src" "$dest"
echo "linked $dest -> $src"
case ":$PATH:" in
  *":$dir:"*) ;;
  *) echo "note: $dir is not on PATH; call $dest by full path or add it to PATH" ;;
esac
