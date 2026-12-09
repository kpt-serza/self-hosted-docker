#!/usr/bin/env bash
set -euo pipefail
umask 022
URL=${STATS_URL:-http://shoutcast:8001/stats?sid=1}
HISTORY_FILE=${HISTORY_FILE:-history.json}
INTERVAL=${POLL_INTERVAL:-10}
update_history() {
  local song=$1 tmp last
  [[ -n "$song" ]] || return 0
  last=$(jq -r '.[-1].title // empty' "$HISTORY_FILE")
  [[ "$song" != "$last" ]] || return 0
  tmp=$(mktemp "${HISTORY_FILE}.XXXXXX")
  if jq --arg t "$song" --arg time "$(date +%H:%M)" \
      '. + [{time:$time,title:$t}] | .[-20:]' "$HISTORY_FILE" > "$tmp"; then
    chmod 644 "$tmp"
    mv -f -- "$tmp" "$HISTORY_FILE"
  else
    rm -f -- "$tmp"
    return 1
  fi
}
init_history() {
  if [[ ! -s "$HISTORY_FILE" ]]; then
    printf '[]\n' > "$HISTORY_FILE"
  elif ! jq -e 'type == "array" and all(.[]; type == "object" and (.title|type == "string"))' "$HISTORY_FILE" >/dev/null; then
    echo 'Neplatná historie; zachovávám soubor, vyžaduje ruční opravu.' >&2
    return 1
  fi
}
init_history
if [[ ${1:-} == --record ]]; then update_history "${2:?song}"; exit; fi
while true; do
  if xml=$(curl -fsS --connect-timeout 4 --max-time 8 "$URL") && \
     song=$(printf '%s' "$xml" | xmlstarlet sel -t -v '/SHOUTCASTSERVER/SONGTITLE' 2>/dev/null); then
    update_history "$song"
  fi
  sleep "$INTERVAL"
done
