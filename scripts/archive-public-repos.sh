#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ $# -ne 1 || ! -d ${1:-} ]]; then
  printf 'Usage: bash %s EXISTING_ARCHIVE_DIRECTORY\n' "$0" >&2
  exit 2
fi

destination=$(cd -- "$1" && pwd -P)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/archive"
printf 'source\tbundle\tdefault_branch\tcommit\n' >"$scratch/archive/HEADS.tsv"

public_repositories=(.github infra website workshops cluster services scoifactl discord compute)
archive_files=(HEADS.tsv)
for repo in "${public_repositories[@]}"; do
  source_url="https://github.com/scoifa/$repo.git"
  bundle_name="${repo#.}.bundle"
  bundle="$scratch/archive/$bundle_name"
  original="$scratch/$repo.git"
  restored="$scratch/$repo.restored.git"

  env -u GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT=0 GIT_CONFIG_GLOBAL=/dev/null \
    GIT_CONFIG_NOSYSTEM=1 GIT_ASKPASS=/bin/false GIT_TERMINAL_PROMPT=0 \
    git -C "$scratch" clone --quiet --bare "$source_url" "$original"
  default_branch=$(git -C "$original" symbolic-ref --short HEAD)
  commit=$(git -C "$original" rev-parse HEAD)
  git -C "$original" bundle create "$bundle" --branches --tags HEAD

  git clone --quiet --bare --branch "$default_branch" "$bundle" "$restored"
  git -C "$restored" fsck --full --strict --no-dangling
  git -C "$original" show-ref >"$scratch/original.refs"
  git -C "$restored" show-ref >"$scratch/restored.refs"
  cmp "$scratch/original.refs" "$scratch/restored.refs"
  test "$(git -C "$restored" symbolic-ref --short HEAD)" = "$default_branch"
  test "$(git -C "$restored" rev-parse HEAD)" = "$commit"

  printf '%s\t%s\t%s\t%s\n' "$source_url" "$bundle_name" "$default_branch" "$commit" >>"$scratch/archive/HEADS.tsv"
  archive_files+=("$bundle_name")
  printf 'Restored and verified %s at %s\n' "$repo" "$commit"
done

pending=$(mktemp -d "$destination/.scoifa-source-$(date -u +%Y%m%dT%H%M%SZ).XXXXXX")
trap 'rm -rf -- "$scratch" "$pending"' EXIT
cp -- "$scratch/archive/"* "$pending/"
(
  cd "$pending"
  sha256sum "${archive_files[@]}" >SHA256SUMS
)
archive="$destination/${pending##*/.}"
mv --no-clobber --no-target-directory -- "$pending" "$archive"
test ! -e "$pending"
printf 'Verified source archive saved in %s\n' "$archive"
