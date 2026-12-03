#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# One-time: copy the Sparkle EdDSA private key from the login keychain into the GitHub Actions
# secret SPARKLE_PRIVATE_KEY, so tagged releases can sign update entries (DECISIONS D23).
# Run it yourself; macOS asks to allow keychain access. The key is never printed.
set -euo pipefail

REPO="thom-preemptive/sightline"
BIN=$(find ~/Library/Developer/Xcode/DerivedData build -path '*artifacts/sparkle/Sparkle/bin' -type d 2>/dev/null | head -1 || true)
[[ -x "$BIN/generate_keys" ]] || { echo "error: build Sightline once so Sparkle's tools are downloaded" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "error: run 'gh auth login' first" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -P "$TMP/key" 2>/dev/null; rm -rf "$TMP"' EXIT
"$BIN/generate_keys" -x "$TMP/key" >/dev/null
gh secret set SPARKLE_PRIVATE_KEY --repo "$REPO" < "$TMP/key"
echo "SPARKLE_PRIVATE_KEY set on $REPO. Back up the key: Keychain Access → login → 'Private key for signing Sparkle updates' (or generate_keys -x) into your password vault."
