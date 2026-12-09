#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose exec -T webik php -r '$p=trim(file_get_contents(getenv("DB_PASSWORD_FILE"))); $db=new PDO("mysql:host=".getenv("DB_HOST").";dbname=".getenv("DB_NAME"),getenv("DB_USER"),$p); if($db->query("SELECT 1")->fetchColumn()!=1) exit(1); echo "DB OK\n";'
docker compose exec -T reverse-proxy wget -q -O - http://127.0.0.1/healthz
