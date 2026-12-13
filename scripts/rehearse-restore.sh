#!/usr/bin/env bash
set -euo pipefail
umask 077

# Use a fresh repository and generated data for each run.
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
cd "$workdir"
mkdir -p source/projects source/empty-directory cache
printf 'project instructions\n' >source/projects/README.txt
printf 'version=1\n' >source/settings
chmod 750 source/projects
chmod 640 source/projects/README.txt
ln -s projects/README.txt source/latest

export RESTIC_REPOSITORY="$workdir/repository"
export RESTIC_PASSWORD_FILE="$workdir/repository-password"
export RESTIC_CACHE_DIR="$workdir/cache"
head -c 32 /dev/urandom | base64 >"$RESTIC_PASSWORD_FILE"
unset RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND

restic init
restic backup source
restic check --read-data
restic restore latest --target restored

diff -r --no-dereference source restored/source
for path in settings projects projects/README.txt; do
  original_mode=$(stat -c '%a' "source/$path")
  restored_mode=$(stat -c '%a' "restored/source/$path")
  if [[ $original_mode != "$restored_mode" ]]; then
    printf 'Mode mismatch for %s: expected %s, restored %s.\n' "$path" "$original_mode" "$restored_mode" >&2
    exit 1
  fi
done
printf 'Restored fixture matches the original contents, symlink and checked permissions.\n'
