#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose --profile '*' ps -a
bash scripts/smoke.sh
# Any enabled container that is unhealthy, restarting or exited is a failure.
docker compose --profile '*' ps -a --format json | python3 -c '
import sys,json
raw=sys.stdin.read().strip()
if not raw: raise SystemExit(1)
try: rows=json.loads(raw); rows=rows if isinstance(rows,list) else [rows]
except json.JSONDecodeError: rows=[json.loads(l) for l in raw.splitlines()]
bad=[r.get("Service") for r in rows if r.get("State")!="running" or r.get("Health")=="unhealthy"]
if bad: print("Check services:", ", ".join(str(x) for x in bad)); raise SystemExit(1)
print("Running containers OK")'
