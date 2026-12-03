#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Verifies speech-follow without a microphone: speaks text with `say`, runs it through
# Apple's on-device SpeechAnalyzer and prints where the aligner places the reader.
set -euo pipefail
cd "$(dirname "$0")/.."
SCRIPT=${1:-examples/welcome.md}
TEXT=${2:-"Hi, I'm glad you're here. This strip sits right under your camera, so when you read these words your eyes stay on the lens. Sightline listens to your voice on this Mac and follows along word by word."}
OUT=$(mktemp -d)
say -o "$OUT/read.aiff" "$TEXT"
swiftc -enable-bare-slash-regex -o "$OUT/speech-check" Sightline/Model/Script.swift Sightline/Model/ScriptAligner.swift Tools/SpeechCheck/main.swift
"$OUT/speech-check" "$SCRIPT" "$OUT/read.aiff"
