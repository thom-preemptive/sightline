#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Archive, sign (Developer ID), notarize, staple and package Sightline.
# Needs the Developer ID certificate in the keychain and a notarytool profile (DECISIONS D24).
set -euo pipefail

DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-D438B49WZ6}"
NOTARY_PROFILE="${NOTARY_PROFILE:-sightline-notary}"  # created by scripts/setup-signing-secrets.sh

VERSION=$(grep 'MARKETING_VERSION' project.yml | head -1 | sed -E 's/.*"(.*)".*/\1/')
OUT=build/release
# Sparkle compares CFBundleVersion, so it must grow with every release: use the commit count.
BUILD=$(git rev-list --count HEAD)
rm -rf "$OUT" && mkdir -p "$OUT"

xcodegen generate
# Archive with the project's own (ad-hoc) signing, then let exportArchive re-sign the app and
# every nested framework (Sparkle, Aptabase) for Developer ID with hardened runtime + timestamps.
# A command-line CODE_SIGN_IDENTITY override would also hit SwiftPM resource-bundle targets.
xcodebuild -project Sightline.xcodeproj -scheme Sightline -configuration Release \
  SIGHTLINE_APTABASE_APP_KEY="${SIGHTLINE_APTABASE_APP_KEY:-}" CURRENT_PROJECT_VERSION="$BUILD" \
  -archivePath "$OUT/Sightline.xcarchive" archive

cat > "$OUT/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>developer-id</string>
  <key>signingStyle</key><string>manual</string>
  <key>signingCertificate</key><string>Developer ID Application</string>
  <key>teamID</key><string>$DEVELOPMENT_TEAM</string>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$OUT/Sightline.xcarchive" \
  -exportOptionsPlist "$OUT/ExportOptions.plist" -exportPath "$OUT/export"

APP="$OUT/export/Sightline.app"
codesign --verify --deep --strict "$APP"
DMG="$OUT/Sightline-$VERSION.dmg"
hdiutil create -volname Sightline -srcfolder "$APP" -ov -format UDZO "$DMG"
codesign --sign "Developer ID Application" --timestamp "$DMG"
NOTARY_OUT=$(xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait | tee /dev/stderr)
if ! grep -q "status: Accepted" <<<"$NOTARY_OUT"; then
  SUB_ID=$(awk '/^  id:/{print $2; exit}' <<<"$NOTARY_OUT")
  xcrun notarytool log "$SUB_ID" --keychain-profile "$NOTARY_PROFILE" >&2 || true
  echo "Notarization was not accepted." >&2; exit 1
fi
xcrun stapler staple "$DMG"
spctl --assess --type open --context context:primary-signature -v "$DMG"
echo "Release ready: $DMG (version $VERSION, build $BUILD)"
