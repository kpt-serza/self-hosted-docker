#!/usr/bin/env bash
# Optional host-side automated deployment. Use only a protected, reviewed main branch.
# Run from a dedicated checkout whose origin and credentials are managed by the operator.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(git branch --show-current) == main ]] || { echo 'Expected main branch'; exit 1; }
[[ -z $(git status --porcelain --untracked-files=normal) ]] || { echo 'Dirty checkout'; exit 1; }
old=$(git rev-parse HEAD)
git fetch origin main
[[ $(git rev-parse FETCH_HEAD) != "$old" ]] || { echo 'No new release'; exit 0; }
git merge --ff-only FETCH_HEAD
if ! bash scripts/test.sh || ! bash scripts/deploy.sh; then
  echo "Release failed. Previous image should remain; checkout left for investigation (previous commit $old)." >&2
  exit 1
fi
