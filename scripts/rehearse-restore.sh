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
cp -a source expected

export RESTIC_REPOSITORY="$workdir/repository"
export RESTIC_PASSWORD_FILE="$workdir/repository-password"
export RESTIC_CACHE_DIR="$workdir/cache"
head -c 32 /dev/urandom | base64 >"$RESTIC_PASSWORD_FILE"
unset RESTIC_REPOSITORY_FILE RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND

restic init
restic backup --tag lab-known-good source
printf 'version=2\n' >source/settings
restic backup --tag lab-newer source
rm -- source/projects/README.txt
test ! -e source/projects/README.txt
printf 'Synthetic project note is missing from the source.\n'
restic check --read-data
restic snapshots --tag lab-known-good
restic restore latest --tag lab-known-good --target restored

diff -r --no-dereference expected restored/source
test "$(cat source/settings)" = 'version=2'
test "$(cat restored/source/settings)" = 'version=1'
for path in settings projects projects/README.txt; do
  original_mode=$(stat -c '%a' "expected/$path")
  restored_mode=$(stat -c '%a' "restored/source/$path")
  if [[ $original_mode != "$restored_mode" ]]; then
    printf 'Mode mismatch for %s: expected %s, restored %s.\n' "$path" "$original_mode" "$restored_mode" >&2
    exit 1
  fi
done
printf 'Recovered the known-good project note, version 1, symlink and checked permissions.\n'
