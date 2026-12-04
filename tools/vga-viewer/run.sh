#!/usr/bin/env bash
# run.sh — construit et lance la visionneuse VGA+OCR. Modèles OCR téléchargés au premier lancement.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"
mkdir -p models
[ -f models/text-detection.rten ]   || curl -sL -o models/text-detection.rten   https://github.com/robertknight/ocrs-models/raw/main/models/text-detection.rten
[ -f models/text-recognition.rten ] || curl -sL -o models/text-recognition.rten https://github.com/robertknight/ocrs-models/raw/main/models/text-recognition.rten
cargo build --release
exec ./target/release/vga-viewer "${1:-/dev/video5}" "$HERE/models"
