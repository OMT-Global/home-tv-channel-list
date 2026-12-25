#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="$ROOT_DIR/outputs"
CONFIG_PATH="$ROOT_DIR/config.demo.yaml"

mkdir -p "$OUTPUT_DIR"

# Build in isolation so an earlier PDF cannot satisfy this run's smoke check.
stage="$(mktemp -d "$OUTPUT_DIR/.demo.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
mkdir "$stage/outputs"
ln -s "$ROOT_DIR/channels.csv" "$stage/channels.csv"
(
  cd "$stage"
  python3 "$ROOT_DIR/build_tv_channel_sheet.py" "$CONFIG_PATH"
)

pdf="$stage/outputs/demo_tv_channels.pdf"
if [[ ! -s "$pdf" ]]; then
  echo "Demo build produced no PDF or an empty file" >&2
  exit 1
fi

python3 - "$pdf" <<'PY'
from pathlib import Path
import sys

data = Path(sys.argv[1]).read_bytes()
if not data.startswith(b"%PDF-") or not data.rstrip().endswith(b"%%EOF"):
    raise SystemExit("Demo PDF is missing its header or end marker")
PY

mv "$pdf" "$OUTPUT_DIR/demo_tv_channels.pdf"
echo "Demo PDF created at $OUTPUT_DIR/demo_tv_channels.pdf"
