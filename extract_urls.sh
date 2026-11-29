#!/usr/bin/env bash
#
# extract_urls.sh - Pull the video download links out of the CSV export
# that Vimeo sends you, and write them to sources.csv (one URL per line).
#
# Usage:
#   ./extract_urls.sh vimeo_export.csv              # auto-detect download links
#   ./extract_urls.sh vimeo_export.csv "Column"     # use a named column instead
#
# sources.csv is written next to this script, ready for download.sh.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$SCRIPT_DIR/sources.csv"

if [ $# -lt 1 ] || [ ! -f "$1" ]; then
    echo "Usage: $0 <vimeo_export.csv> [column name]" >&2
    exit 1
fi
IN="$1"
COLUMN="${2:-}"

if [ -n "$COLUMN" ]; then
    # Read the named column with a CSV parser that handles quoted fields.
    if ! command -v python3 >/dev/null 2>&1; then
        echo "Error: python3 is needed to read a named column." >&2
        exit 1
    fi
    python3 - "$IN" "$COLUMN" > "$OUT" <<'PY' || exit 1
import csv, sys
path, col = sys.argv[1], sys.argv[2]
with open(path, newline="", encoding="utf-8-sig") as f:
    reader = csv.DictReader(f)
    if col not in (reader.fieldnames or []):
        sys.exit("Column '%s' not found. Available columns:\n  %s"
                 % (col, "\n  ".join(reader.fieldnames or [])))
    for row in reader:
        v = (row.get(col) or "").strip()
        if v:
            print(v)
PY
else
    # Auto-detect: keep every Vimeo file-download link found anywhere in the file.
    grep -oE 'h?ttps?://player\.vimeo\.com/[^",[:space:]]*download[^",[:space:]]*' "$IN" \
        | awk '!seen[$0]++' > "$OUT"
fi

count=$(grep -c . "$OUT" || true)
if [ "$count" -eq 0 ]; then
    echo "No download links found. Open the CSV, find the column holding the"
    echo "download links, and run:  $0 \"$IN\" \"<column name>\""
    exit 1
fi
echo "Wrote $count URL(s) to $OUT"
echo "Next step: ./download.sh"
