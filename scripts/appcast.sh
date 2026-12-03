#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Add a released DMG to the Sparkle update feed (DECISIONS D23) and publish it on the gh-pages
# branch, served at https://thom-preemptive.github.io/sightline/appcast.xml.
#
# Usage: scripts/appcast.sh <tag> <path/to/Sightline-x.y.z.dmg>
# Run after the GitHub release for <tag> exists (the feed links to its DMG asset).
# Signing key: SPARKLE_PRIVATE_KEY env var (CI), else the login keychain (generate_keys).
set -euo pipefail

TAG="${1:?usage: appcast.sh <tag> <dmg>}"
DMG="${2:?usage: appcast.sh <tag> <dmg>}"
REPO="thom-preemptive/sightline"

# Sparkle's tools ship in the SwiftPM artifact bundle; resolve packages first if missing.
BIN=$(find build ~/Library/Developer/Xcode/DerivedData -path '*artifacts/sparkle/Sparkle/bin' -type d 2>/dev/null | head -1 || true)
if [[ -z "$BIN" ]]; then
  xcodebuild -project Sightline.xcodeproj -scheme Sightline -derivedDataPath build -resolvePackageDependencies >/dev/null
  BIN=$(find build -path '*artifacts/sparkle/Sparkle/bin' -type d | head -1)
fi
[[ -x "$BIN/generate_appcast" ]] || { echo "error: Sparkle generate_appcast not found" >&2; exit 1; }

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
git fetch -q origin gh-pages
git worktree add -q "$WORK/pages" origin/gh-pages
mkdir -p "$WORK/archives"
cp "$DMG" "$WORK/archives/"
[[ -f "$WORK/pages/appcast.xml" ]] && cp "$WORK/pages/appcast.xml" "$WORK/archives/"

KEYARGS=()
if [[ -n "${SPARKLE_PRIVATE_KEY:-}" ]]; then
  printf '%s' "$SPARKLE_PRIVATE_KEY" > "$WORK/ed.key"
  KEYARGS=(--ed-key-file "$WORK/ed.key")
fi
"$BIN/generate_appcast" "${KEYARGS[@]}" \
  --download-url-prefix "https://github.com/$REPO/releases/download/$TAG/" \
  --link "https://github.com/$REPO" \
  "$WORK/archives"
rm -f "$WORK/ed.key"

cp "$WORK/archives/appcast.xml" "$WORK/pages/appcast.xml"
git -C "$WORK/pages" add appcast.xml
git -C "$WORK/pages" -c user.name="Sightline Release" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
  commit -q -m "appcast: $TAG"
git -C "$WORK/pages" push -q origin HEAD:gh-pages
git worktree remove --force "$WORK/pages"
echo "Appcast updated for $TAG"
