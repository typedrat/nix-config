#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq gnused coreutils
# shellcheck shell=bash

set -euo pipefail

cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
start_directory=$OLDPWD

repository=https://github.com/anomalyco/blood

prefetch() {
  nix --extra-experimental-features nix-command store prefetch-file --json "$@" | jq -r .hash
}

read_version() {
  sed -nE 's/^ *version = "([^"]+)";$/\1/p' "$1"
}

current_version=$(read_version package.nix)
latest_version=$(
  curl -fsS ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
    https://api.github.com/repos/anomalyco/blood/releases/latest |
    jq -er '.tag_name | ltrimstr("v")'
)

if [[ $latest_version == "$current_version" ]]; then
  echo "blood-lang is up to date at $current_version" >&2
  exit 0
fi

source_hash=$(prefetch --unpack "$repository/archive/refs/tags/v$latest_version.tar.gz")

# The release that compiles the new one.
seed=$(curl -fsS "https://raw.githubusercontent.com/anomalyco/blood/v$latest_version/.github/release/seed.json")

sed -i -E \
  -e "s|^( *version = \")[^\"]*|\1$latest_version|" \
  -e "s|^( *hash = \")[^\"]*|\1$source_hash|" \
  package.nix

echo "$seed" >seed.json

echo "blood-lang: $current_version -> $latest_version" >&2

if [[ -n ${COMMIT_MESSAGE_FILE:-} ]]; then
  cd "$start_directory"
  echo "blood-lang: $current_version -> $latest_version" >"$COMMIT_MESSAGE_FILE"
fi
