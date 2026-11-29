#!/usr/bin/env bash
#
# download.sh - Download every URL listed in sources.csv, one at a time.
#
# - sources.csv must sit in the same directory as this script.
# - One URL per line. Blank lines and lines starting with # are ignored.
# - Files are saved next to the script. Each download goes to a temporary
#   ".part" file and is only renamed when it has completed, so an
#   interrupted download never looks like a finished one.
# - Files that already exist are skipped, so the script can be re-run safely.
#
# Usage:  ./download.sh

set -u

# --- Locate the script directory (works when called from anywhere) ---------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCES="$SCRIPT_DIR/sources.csv"

# --- Checks -----------------------------------------------------------------
if ! command -v curl >/dev/null 2>&1; then
    echo "Error: curl is not installed. Please install it and try again." >&2
    exit 1
fi

if [ ! -f "$SOURCES" ]; then
    echo "Error: sources.csv not found in $SCRIPT_DIR" >&2
    exit 1
fi

# --- Helpers ----------------------------------------------------------------
human_size() {
    # Convert a byte count into a readable size (B, KB, MB, GB).
    awk -v b="$1" 'BEGIN {
        split("B KB MB GB TB", u, " "); i = 1
        while (b >= 1024 && i < 5) { b /= 1024; i++ }
        printf (i == 1 ? "%d %s" : "%.1f %s"), b, u[i]
    }'
}

format_time() {
    local s=$1
    printf '%02dh %02dm %02ds' $((s / 3600)) $((s % 3600 / 60)) $((s % 60))
}

line() { printf '%*s\n' 70 '' | tr ' ' '-'; }

# --- Read and clean the list of URLs ---------------------------------------
urls=()
while IFS= read -r raw || [ -n "$raw" ]; do
    url="${raw%%$'\r'}"                         # strip Windows line endings
    url="${url%%,*}"                            # keep first CSV column only
    url="$(printf '%s' "$url" | sed -e 's/^[[:space:]"]*//' -e 's/[[:space:]"]*$//')"
    [ -z "$url" ] && continue                   # skip blank lines
    case "$url" in \#*) continue ;; esac        # skip comments

    # Repair a missing leading "h" (e.g. "ttps://...") or a missing scheme.
    case "$url" in
        ttp://*|ttps://*)   url="h$url" ;;
        *://*)              ;;                  # already has a scheme
        *)                  url="https://$url" ;;
    esac
    urls+=("$url")
done < "$SOURCES"

total=${#urls[@]}
if [ "$total" -eq 0 ]; then
    echo "No URLs found in sources.csv - nothing to do."
    exit 0
fi

# --- Download loop (strictly one at a time) --------------------------------
echo
line
echo " Downloading $total file(s) into: $SCRIPT_DIR"
line

ok=0; failed=0; skipped=0
failed_list=()
start_all=$SECONDS

for i in "${!urls[@]}"; do
    n=$((i + 1))
    url="${urls[$i]}"

    # File name = last part of the URL path, without the ?query string.
    name="${url%%\?*}"
    name="${name%/}"
    name="${name##*/}"
    [ -z "$name" ] && name="download_$n"
    dest="$SCRIPT_DIR/$name"

    echo
    echo "[$n/$total] $name"
    echo "  Source: ${url%%\?*}"

    if [ -f "$dest" ]; then
        echo "  Already exists - skipped."
        skipped=$((skipped + 1))
        continue
    fi

    start=$SECONDS
    # curl runs in the foreground, so the loop waits for it to finish
    # before moving on to the next URL.
    if curl --location --fail --retry 3 --retry-delay 5 \
            --progress-bar --output "$dest.part" "$url"; then
        mv "$dest.part" "$dest"
        size=$(wc -c < "$dest" | tr -d ' ')
        echo "  Done: $(human_size "$size") in $(format_time $((SECONDS - start)))"
        ok=$((ok + 1))
    else
        code=$?
        rm -f "$dest.part"
        echo "  FAILED (curl exit code $code). The link may have expired or be unreachable."
        failed=$((failed + 1))
        failed_list+=("$name")
    fi
done

# --- Final summary ----------------------------------------------------------
echo
line
echo " All downloads finished in $(format_time $((SECONDS - start_all)))"
echo "   Succeeded: $ok"
echo "   Skipped:   $skipped (already present)"
echo "   Failed:    $failed"
if [ "$failed" -gt 0 ]; then
    for f in "${failed_list[@]}"; do echo "     - $f"; done
fi
echo " Files are in: $SCRIPT_DIR"
line

[ "$failed" -eq 0 ]   # exit status 0 only if nothing failed
