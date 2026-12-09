#!/usr/bin/env bash
# Offline snapshot; stops only running services, then restores exactly those.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
exec 9>runtime/deploy.lock
flock -n 9 || { echo "Deployment or backup already running" >&2; exit 1; }
mkdir -p backups
stamp=$(date -u +%Y%m%dT%H%M%SZ)
out="$PWD/backups/$stamp"
mkdir "$out"
mapfile -t active < <(docker compose --profile '*' ps --services --filter status=running)
((${#active[@]})) || { echo 'No running services; verify project name' >&2; exit 1; }
resume() { docker compose --profile '*' start "${active[@]}"; }
trap resume EXIT
docker compose --profile '*' stop "${active[@]}"
for volume in db_data gitea_data runner_data portainer_data; do
  name="kolej-infra_$volume"
  if docker volume inspect "$name" >/dev/null 2>&1; then
    docker run --rm --network none -v "$name:/source:ro" debian:trixie-slim tar -C /source -czf - . > "$out/$volume.tar.gz"
  fi
done
tar -czf "$out/local-config.tar.gz" .env runtime
(cd "$out" && sha256sum ./*.tar.gz > SHA256SUMS)
echo "Backup $out; contains secrets; protect and copy off-host."
