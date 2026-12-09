#!/usr/bin/env bash
# Restore into a NEW volume only; does not attach it or overwrite production.
set -euo pipefail
[[ $# == 2 ]] || { echo 'Usage: restore-volume.sh archive.tar.gz new_volume'; exit 2; }
archive=$(realpath "$1"); volume=$2
[[ "$volume" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]] || exit 2
[[ -f "$archive" ]] || exit 2
if docker volume inspect "$volume" >/dev/null 2>&1; then echo 'Refusing existing volume'; exit 1; fi
# Use only trusted backups from backup.sh; reject traversal and links escaping archive.
python3 - "$archive" <<'PY2'
import tarfile,sys,posixpath
with tarfile.open(sys.argv[1]) as t:
 for m in t:
  n=posixpath.normpath(m.name)
  if n.startswith('/') or n=='..' or n.startswith('../') or m.isdev(): raise SystemExit('Unsafe archive')
  if m.issym() or m.islnk():
   dest=posixpath.normpath(posixpath.join(posixpath.dirname(n) if m.issym() else '',m.linkname))
   if dest.startswith('/') or dest=='..' or dest.startswith('../'): raise SystemExit('Unsafe link')
PY2
docker volume create "$volume" >/dev/null
docker run --rm -i --network none -v "$volume:/restore" debian:trixie-slim tar -C /restore -xzf - < "$archive"
echo "Restored into $volume; attach only after inspection on test stack."
