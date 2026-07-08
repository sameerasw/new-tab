#!/usr/bin/env bash
# build.sh — packages separate Chrome and Firefox zips for store submission.
# Shared metadata (name, version, description, etc.) is read from package.json
# and injected into the manifest templates at build time.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PKG="$ROOT/package.json"
DIST="$ROOT/dist"

# Read shared metadata from package.json
VERSION=$(jq -r '.version' "$PKG")
EXT_NAME=$(jq -r '.ext.name' "$PKG")
SHORT_NAME=$(jq -r '.ext.short_name' "$PKG")
DESCRIPTION=$(jq -r '.ext.description' "$PKG")
GECKO_ID=$(jq -r '.ext.gecko_id' "$PKG")
GECKO_MIN=$(jq -r '.ext.gecko_min_version' "$PKG")

echo "Building Glance v${VERSION}..."

# Files included in both builds
COMMON_FILES=(
  newtab.html
  newtab.js
  options.html
  options.js
  style.css
  background.js
  browser-polyfill.js
  bookmark_folder.svg
  default_url.svg
  file.svg
  internals.svg
  icon16.png
  icon48.png
  icon128.png
  sameerasw.jpeg
)

rm -rf "$DIST"
mkdir -p "$DIST/chrome" "$DIST/firefox"

# --- Chrome build ---
echo "Building Chrome package..."
for f in "${COMMON_FILES[@]}"; do
  cp "$ROOT/$f" "$DIST/chrome/$f"
done

# Inject shared metadata into the Chrome manifest template
jq \
  --arg name "$EXT_NAME" \
  --arg short_name "$SHORT_NAME" \
  --arg version "$VERSION" \
  --arg desc "$DESCRIPTION" \
  '. + {name: $name, short_name: $short_name, version: $version, description: $desc}' \
  "$ROOT/manifest.chrome.json" > "$DIST/chrome/manifest.json"

cd "$DIST/chrome"
zip -r "$DIST/glance-chrome.zip" . -x "*.DS_Store" > /dev/null
echo "  → dist/glance-chrome.zip"

# --- Firefox build ---
echo "Building Firefox package..."
for f in "${COMMON_FILES[@]}"; do
  cp "$ROOT/$f" "$DIST/firefox/$f"
done

# Inject shared metadata + gecko block into the Firefox manifest template
# data_collection_permissions must live INSIDE browser_specific_settings.gecko
jq \
  --arg name "$EXT_NAME" \
  --arg short_name "$SHORT_NAME" \
  --arg version "$VERSION" \
  --arg desc "$DESCRIPTION" \
  --arg gecko_id "$GECKO_ID" \
  --arg gecko_min "$GECKO_MIN" \
  '. + {
    name: $name,
    short_name: $short_name,
    version: $version,
    description: $desc,
    browser_specific_settings: {
      gecko: {
        id: $gecko_id,
        strict_min_version: $gecko_min,
        data_collection_permissions: { required: ["none"] }
      }
    }
  }' \
  "$ROOT/manifest.firefox.json" > "$DIST/firefox/manifest.json"

cd "$DIST/firefox"
zip -r "$DIST/glance-firefox.zip" . -x "*.DS_Store" > /dev/null
echo "  → dist/glance-firefox.zip"

echo ""
echo "Done! Glance v${VERSION} ready to upload:"
echo "  Chrome Web Store: dist/glance-chrome.zip"
echo "  Firefox AMO:      dist/glance-firefox.zip"
