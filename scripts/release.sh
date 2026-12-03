#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Archive, sign (Developer ID), notarize, staple and package Sightline.
# Needs the Developer ID certificate in the keychain and a notarytool profile (DECISIONS D24).
set -euo pipefail

DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-D438B49WZ6}"
NOTARY_PROFILE="${NOTARY_PROFILE:-sightline-notary}"  # created by scripts/setup-signing-secrets.sh

VERSION=$(grep 'MARKETING_VERSION' project.yml | head -1 | sed -E 's/.*"(.*)".*/\1/')
OUT=build/release
rm -rf "$OUT" && mkdir -p "$OUT"

xcodegen generate
xcodebuild -project Sightline.xcodeproj -scheme Sightline -configuration Release \
  SIGHTLINE_SPARKLE_PUBLIC_KEY="${SIGHTLINE_SPARKLE_PUBLIC_KEY:-}" SIGHTLINE_APTABASE_APP_KEY="${SIGHTLINE_APTABASE_APP_KEY:-}" \
  -archivePath "$OUT/Sightline.xcarchive" archive \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" CODE_SIGN_IDENTITY="Developer ID Application"

APP="$OUT/Sightline.xcarchive/Products/Applications/Sightline.app"
DMG="$OUT/Sightline-$VERSION.dmg"
hdiutil create -volname Sightline -srcfolder "$APP" -ov -format UDZO "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$DMG"
echo "Release ready: $DMG"
