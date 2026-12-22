#!/usr/bin/env bash
# Build LeadForge in Release and install it to /Applications.
# Re-run this script after app changes to update the installed copy.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCHEME="LeadForge"
CONFIGURATION="Release"
DERIVED_DATA="$ROOT/build"
APP_NAME="LeadForge.app"
BUILT_APP="$DERIVED_DATA/Build/Products/${CONFIGURATION}/${APP_NAME}"
INSTALL_PATH="/Applications/${APP_NAME}"
LAUNCH_AFTER_INSTALL="${LAUNCH_AFTER_INSTALL:-1}"

cd "$ROOT"

echo "Building ${SCHEME} (${CONFIGURATION}) for macOS..."
xcodebuild \
  -scheme "$SCHEME" \
  -destination "platform=macOS" \
  -configuration "$CONFIGURATION" \
  -derivedDataPath "$DERIVED_DATA" \
  build

if [[ ! -d "$BUILT_APP" ]]; then
  echo "error: expected app bundle not found at ${BUILT_APP}" >&2
  exit 1
fi

if pgrep -x "LeadForge" >/dev/null 2>&1; then
  echo "Quitting running LeadForge..."
  osascript -e 'quit app "LeadForge"' >/dev/null 2>&1 || true
  for _ in {1..20}; do
    if ! pgrep -x "LeadForge" >/dev/null 2>&1; then
      break
    fi
    sleep 0.25
  done
  if pgrep -x "LeadForge" >/dev/null 2>&1; then
    echo "LeadForge did not quit; forcing exit..."
    killall LeadForge >/dev/null 2>&1 || true
    sleep 0.5
  fi
fi

echo "Installing to ${INSTALL_PATH}..."
rm -rf "$INSTALL_PATH"
ditto "$BUILT_APP" "$INSTALL_PATH"

echo "Installed ${INSTALL_PATH}"

if [[ "$LAUNCH_AFTER_INSTALL" == "1" ]]; then
  echo "Launching LeadForge..."
  open "$INSTALL_PATH"
fi
