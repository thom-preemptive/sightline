#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# One-time setup of release signing (DECISIONS D24). Run it yourself; it never prints a secret.
#   1. Uploads the Developer ID certificate (.p12) and notary API key (.p8) to GitHub Actions secrets.
#   2. Saves a notarytool keychain profile ("sightline-notary") for local scripts/release.sh runs.
#   3. Offers to delete the exported files afterwards.
#
# Before running:
#   - Keychain Access → login → My Certificates → right-click
#     "Developer ID Application: preEmptive Technologies Corporation (D438B49WZ6)" → Export...
#     → save as ~/Downloads/DeveloperID.p12 with a strong password.
#   - App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys → +
#     (role: Developer) → download AuthKey_<KEYID>.p8 to ~/Downloads. Note the Issuer ID on that page.
#
# Usage: scripts/setup-signing-secrets.sh [path/to/DeveloperID.p12] [path/to/AuthKey_XXXX.p8]
set -euo pipefail

REPO="thom-preemptive/sightline"
TEAM_ID="D438B49WZ6"
PROFILE="sightline-notary"

P12="${1:-$HOME/Downloads/DeveloperID.p12}"
P8="${2:-$(ls -t "$HOME"/Downloads/AuthKey_*.p8 2>/dev/null | head -1 || true)}"

die() { echo "error: $*" >&2; exit 1; }
command -v gh >/dev/null || die "gh CLI not found"
gh auth status >/dev/null 2>&1 || die "run 'gh auth login' first"
[[ -f "$P12" ]] || die "certificate export not found at $P12"
[[ -n "$P8" && -f "$P8" ]] || die "no AuthKey_*.p8 found in ~/Downloads (pass its path as the 2nd argument)"

KEY_ID="$(basename "$P8" .p8)"; KEY_ID="${KEY_ID#AuthKey_}"
echo "Certificate: $P12"
echo "Notary key:  $P8 (Key ID $KEY_ID)"

read -r -s -p "Password you set when exporting the .p12: " P12_PASSWORD; echo
read -r -p "Issuer ID (UUID from the App Store Connect API page): " ISSUER_ID
[[ "$ISSUER_ID" =~ ^[0-9a-fA-F-]{36}$ ]] || die "that doesn't look like an Issuer ID"

# Check the password opens the .p12 before uploading anything.
TMPKC="$(mktemp -d)/check.keychain-db"
security create-keychain -p x "$TMPKC" >/dev/null
trap 'security delete-keychain "$TMPKC" >/dev/null 2>&1 || true' EXIT
security import "$P12" -k "$TMPKC" -P "$P12_PASSWORD" -T /usr/bin/codesign >/dev/null 2>&1 \
  || die "could not open the .p12 with that password"
security find-identity -p codesigning "$TMPKC" | grep -q "Developer ID Application" \
  || die "the .p12 doesn't contain a Developer ID Application identity"

echo "Uploading secrets to ${REPO}..."
gh secret set APPLE_TEAM_ID             --repo "${REPO}" --body "$TEAM_ID"
base64 -i "$P12" | gh secret set DEVELOPER_ID_P12_BASE64 --repo "${REPO}"
printf '%s' "$P12_PASSWORD" | gh secret set DEVELOPER_ID_P12_PASSWORD --repo "${REPO}"
gh secret set NOTARY_KEY_ID             --repo "${REPO}" --body "$KEY_ID"
gh secret set NOTARY_ISSUER_ID          --repo "${REPO}" --body "$ISSUER_ID"
base64 -i "$P8" | gh secret set NOTARY_KEY_P8_BASE64 --repo "${REPO}"
unset P12_PASSWORD

echo "Saving notarytool profile '${PROFILE}' (Apple validates the key now)..."
xcrun notarytool store-credentials "${PROFILE}" --key "$P8" --key-id "$KEY_ID" --issuer "$ISSUER_ID"

echo
echo "Done. Secrets set: APPLE_TEAM_ID DEVELOPER_ID_P12_BASE64 DEVELOPER_ID_P12_PASSWORD NOTARY_KEY_ID NOTARY_ISSUER_ID NOTARY_KEY_P8_BASE64"
read -r -p "Delete $P12 and $P8 now? Apple won't let you download the .p8 again; keep a copy in your password vault first. [y/N] " ans
if [[ "$ans" =~ ^[Yy]$ ]]; then rm -P "$P12" "$P8" 2>/dev/null || rm -f "$P12" "$P8"; echo "Deleted."; fi
