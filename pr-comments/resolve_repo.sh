#!/usr/bin/env bash

set -euo pipefail

remote_url="$(git config --get remote.origin.url || true)"

if [ -z "$remote_url" ]; then
  echo "Unable to determine repository: remote.origin.url is not configured" >&2
  exit 1
fi

repo="$(printf '%s' "$remote_url" | sed -E 's#(git@|https?://)([^/:]+)[:/]([^/]+/[^/.]+)(\.git)?#\3#')"

if ! printf '%s' "$repo" | grep -Eq '^[^/]+/[^/]+$'; then
  echo "Unable to parse owner/repo from remote URL: $remote_url" >&2
  exit 1
fi

printf '%s\n' "$repo"
