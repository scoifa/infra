#!/usr/bin/env bash
set -euo pipefail

# Use a fresh repository and generated data for each run.
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT
cd "$workdir"
mkdir -p source/projects source/empty-directory cache
printf 'project instructions\n' >source/projects/README.txt
printf 'version=1\n' >source/settings
ln -s projects/README.txt source/latest

export RESTIC_REPOSITORY="$workdir/repository"
export RESTIC_PASSWORD_FILE="$workdir/repository-password"
export RESTIC_CACHE_DIR="$workdir/cache"
umask 077
head -c 32 /dev/urandom | base64 >"$RESTIC_PASSWORD_FILE"
unset RESTIC_PASSWORD RESTIC_PASSWORD_COMMAND

restic init
restic backup source
restic check --read-data
restic restore latest --target restored

diff -r --no-dereference source restored/source
printf 'Restored fixture matches the original files, directories and symlink.\n'
