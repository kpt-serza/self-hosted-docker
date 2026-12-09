#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for f in scripts/*.sh radio/history/*.sh; do bash -n "$f"; done
find web -type f -name '*.php' -print0 | xargs -0 -r -n1 php -l
python3 scripts/test_config.py
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
export HISTORY_FILE="$D/history.json"
touch "$HISTORY_FILE"
for n in $(seq 1 25); do bash radio/history/fetcher.sh --record "Song $n"; done
bash radio/history/fetcher.sh --record 'Song 25'
jq -e 'length==20 and .[0].title=="Song 6" and .[-1].title=="Song 25"' "$HISTORY_FILE" >/dev/null
printf 'invalid' > "$HISTORY_FILE"
if bash radio/history/fetcher.sh --record new 2>/dev/null; then echo 'Invalid JSON accepted'; exit 1; fi
[[ $(cat "$HISTORY_FILE") == invalid ]]
echo 'Tests OK: JSON cap, duplicate, empty initialization, invalid JSON preservation.'
