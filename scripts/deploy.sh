#!/usr/bin/env bash
# Run from the trusted host checkout; the application must be in web/app/.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -f .env ]] || { echo 'Run init.py first' >&2; exit 1; }
exec 9>runtime/deploy.lock
flock -n 9 || { echo 'Deployment already running' >&2; exit 1; }
old=$(docker compose config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["services"]["webik"]["image"])')
new="homelab-web:$(date -u +%Y%m%d%H%M%S)-$$"
docker image inspect "$old" >/dev/null || { echo 'Initial installation required before deploy' >&2; exit 1; }
docker build -t "$new" web
if WEB_IMAGE="$new" docker compose up -d --no-deps --no-build --wait --wait-timeout 120 webik && WEB_IMAGE="$new" bash scripts/smoke.sh; then
  python3 - "$new" <<'PY2'
from pathlib import Path
import sys,os
p=Path('.env'); lines=[l for l in p.read_text().splitlines() if not l.startswith('WEB_IMAGE=')]; tmp=Path('.env.deploy.tmp'); tmp.write_text('\n'.join(lines+['WEB_IMAGE='+sys.argv[1]])+'\n'); tmp.chmod(0o600); os.replace(tmp,p)
PY2
  echo "Deployed $new (previous $old retained)."
else
  echo 'Deployment failed; restoring previous image.' >&2
  WEB_IMAGE="$old" docker compose up -d --no-deps --no-build --wait --wait-timeout 120 webik
  exit 1
fi
