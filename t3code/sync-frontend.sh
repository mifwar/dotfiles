#!/usr/bin/env bash
set -euo pipefail

# Syncs T3 Code Neovim themes, keybindings, and custom frontend build onto this machine.
# Usage: bash ~/code/dotfiles/t3code/sync-frontend.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T3_USERDATA="${T3_USERDATA:-$HOME/.t3/userdata}"
T3_REPO="${T3_REPO:-$HOME/code/t3code}"
UPSTREAM_URL="https://github.com/pingdotgg/t3code.git"
BASE_TAG="v0.1.16-nightly.20261208.5941"
BASE_SHA="7970cede13"

echo "[t3code-sync] Copying themes and linking keybindings into $T3_USERDATA..."
mkdir -p "$T3_USERDATA/themes"
for theme_file in "$SCRIPT_DIR"/themes/neovim*; do
  [[ -e "$theme_file" ]] || continue
  rm -f "$T3_USERDATA/themes/$(basename "$theme_file")"
  cp -f "$theme_file" "$T3_USERDATA/themes/$(basename "$theme_file")"
done
if [[ -f "$SCRIPT_DIR/keybindings.json" ]]; then
  ln -sfn "$SCRIPT_DIR/keybindings.json" "$T3_USERDATA/keybindings.json"
fi

echo "[t3code-sync] Preparing $T3_REPO at $BASE_TAG..."
if [[ ! -d "$T3_REPO/.git" ]]; then
  mkdir -p "$(dirname "$T3_REPO")"
  git clone --filter=blob:none --origin upstream "$UPSTREAM_URL" "$T3_REPO"
fi

git -C "$T3_REPO" fetch upstream tag "$BASE_TAG" --no-tags || git -C "$T3_REPO" fetch upstream "$BASE_SHA"
git -C "$T3_REPO" checkout -B neovim "$BASE_TAG"
git -C "$T3_REPO" reset --hard "$BASE_TAG"
git -C "$T3_REPO" clean -fd apps/web/src

echo "[t3code-sync] Applying frontend.patch..."
git -C "$T3_REPO" apply --index "$SCRIPT_DIR/frontend.patch"
git -C "$T3_REPO" reset HEAD --quiet

echo "[t3code-sync] Building custom web frontend..."
if [[ ! -x "$T3_REPO/node_modules/.bin/vp" ]]; then
  if command -v pnpm >/dev/null 2>&1; then
    (cd "$T3_REPO" && pnpm install)
  elif command -v vp >/dev/null 2>&1; then
    (cd "$T3_REPO" && vp install)
  else
    echo "[t3code-sync] ERROR: neither pnpm nor vp found to install dependencies." >&2
    exit 1
  fi
fi

(cd "$T3_REPO/apps/web" && "$T3_REPO/node_modules/.bin/vp" build)

DIST_DIR="$T3_REPO/apps/web/dist"
SETTINGS_FILE="$T3_USERDATA/desktop-settings.json"
echo "[t3code-sync] Pointing desktop-settings.json customFrontend -> $DIST_DIR"
python3 - "$SETTINGS_FILE" "$DIST_DIR" <<'PY'
import json, os, sys

settings_path, dist_dir = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(settings_path):
    with open(settings_path, "r") as f:
        data = json.load(f)
data["customFrontend"] = {"directory": dist_dir}
os.makedirs(os.path.dirname(settings_path), exist_ok=True)
with open(settings_path, "w") as f:
    json.dump(data, f)
PY

echo "[t3code-sync] Done! Reload T3 Code (Cmd+R) or restart the desktop app."
