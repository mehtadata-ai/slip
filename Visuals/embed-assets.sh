#!/bin/bash
# Copies the scans, skies and baked lighting into a built app so it runs from anywhere, then re-signs it.
# Usage, from the project folder:  bash Visuals/embed-assets.sh Slip.app
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
app="${1:?usage: bash Visuals/embed-assets.sh <App.app>}"
test -d "$app/Contents/MacOS" || { echo "Not an app bundle: $app" >&2; exit 1; }
mkdir -p "$app/Contents/Resources/SlipVisuals"
rsync -a --delete "$here/Assets/" "$app/Contents/Resources/SlipVisuals/"
xattr -cr "$app"
codesign --no-strict -fs - "$app"
echo "Embedded $(du -sh "$app/Contents/Resources/SlipVisuals" | cut -f1) of assets in $app"
