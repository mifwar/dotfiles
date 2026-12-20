#!/usr/bin/env bash
set -euo pipefail

# Builds (or rebuilds) the "Sidebar Profiles" custom web frontend for the
# currently installed T3 Code version on macOS.
# Source: https://github.com/1bye/t3code (branch: profiles)
# Usage: bash ~/code/dotfiles/t3code/sync-profiles-frontend.sh [version]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UPSTREAM_URL="https://github.com/pingdotgg/t3code.git"
PROFILES_URL="https://github.com/1bye/t3code.git"
PROFILES_BRANCH="profiles"
PROFILES_REPO="${T3_PROFILES_REPO:-$HOME/T3CodeFrontends/t3code-profiles}"

detect_t3_version() {
  local apps=()
  local app
  for app in /Applications/T3\ Code*.app; do
    [[ -e "$app/Contents/Info.plist" ]] && apps+=("$app")
  done
  if [[ ${#apps[@]} -eq 0 ]]; then
    echo "[t3code-profiles] ERROR: No T3 Code app found in /Applications. Pass a version explicitly." >&2
    exit 1
  fi
  if [[ ${#apps[@]} -gt 1 ]]; then
    echo "[t3code-profiles] ERROR: Multiple T3 Code apps found:" >&2
    printf '  - %s\n' "${apps[@]}" >&2
    echo "Pass the target version explicitly: $0 <version>" >&2
    exit 1
  fi
  /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "${apps[0]}/Contents/Info.plist"
}

VERSION="${1:-${T3_VERSION:-$(detect_t3_version)}}"
TAG="v${VERSION#v}"

echo "[t3code-profiles] Target T3 Code tag: $TAG"
echo "[t3code-profiles] Repo directory: $PROFILES_REPO"

if [[ ! -d "$PROFILES_REPO/.git" ]]; then
  mkdir -p "$(dirname "$PROFILES_REPO")"
  git clone --filter=blob:none "$UPSTREAM_URL" "$PROFILES_REPO"
fi

git -C "$PROFILES_REPO" fetch origin tag "$TAG" --no-tags
git -C "$PROFILES_REPO" checkout -B "profiles-$TAG" "$TAG"
git -C "$PROFILES_REPO" reset --hard "$TAG"

echo "[t3code-profiles] Fetching $PROFILES_URL ($PROFILES_BRANCH)..."
git -C "$PROFILES_REPO" fetch "$PROFILES_URL" "$PROFILES_BRANCH"
PROFILES_SHA="$(git -C "$PROFILES_REPO" rev-parse FETCH_HEAD)"

echo "[t3code-profiles] Cherry-picking $PROFILES_SHA..."
if ! git -C "$PROFILES_REPO" cherry-pick "$PROFILES_SHA"; then
  echo "[t3code-profiles] Merge conflict while cherry-picking $PROFILES_SHA." >&2
  echo "[t3code-profiles] Resolve conflicts in $PROFILES_REPO, run 'git cherry-pick --continue', then:" >&2
  echo "  cd \"$PROFILES_REPO\" && vp i && (cd apps/web && vp build)" >&2
  exit 1
fi

if [[ -f "$SCRIPT_DIR/profiles-animation.patch" ]]; then
  echo "[t3code-profiles] Applying profiles-animation.patch..."
  git -C "$PROFILES_REPO" apply "$SCRIPT_DIR/profiles-animation.patch"
fi

if [[ -f "$SCRIPT_DIR/frontend.patch" ]]; then
  echo "[t3code-profiles] Applying Neovim frontend.patch..."
  git -C "$PROFILES_REPO" apply "$SCRIPT_DIR/frontend.patch"
fi

echo "[t3code-profiles] Installing dependencies..."
if command -v vp >/dev/null 2>&1; then
  (cd "$PROFILES_REPO" && vp i)
elif command -v pnpm >/dev/null 2>&1; then
  (cd "$PROFILES_REPO" && pnpm install)
else
  echo "[t3code-profiles] ERROR: neither vp nor pnpm found." >&2
  exit 1
fi

echo "[t3code-profiles] Building apps/web/dist..."
if command -v vp >/dev/null 2>&1; then
  (cd "$PROFILES_REPO/apps/web" && vp build)
else
  (cd "$PROFILES_REPO/apps/web" && "$PROFILES_REPO/node_modules/.bin/vp" build)
fi

DIST_DIR="$PROFILES_REPO/apps/web/dist"
echo "[t3code-profiles] Done!"
echo "[t3code-profiles] Custom frontend folder: $DIST_DIR"
echo "[t3code-profiles] In T3 Code: View -> Use Custom Frontend... -> select the folder above -> Trust and Use"
