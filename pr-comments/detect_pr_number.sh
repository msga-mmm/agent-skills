#!/usr/bin/env bash

set -euo pipefail

if [ -z "${GHP_TOKEN:-}" ]; then
  echo "GHP_TOKEN not defined" >&2
  exit 1
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$($script_dir/resolve_repo.sh)"
owner="${repo%%/*}"
branch="${1:-$(git rev-parse --abbrev-ref HEAD)}"

if [ -z "$branch" ] || [ "$branch" = "HEAD" ]; then
  echo "Unable to detect current branch name for PR lookup" >&2
  exit 1
fi

head_ref="$(jq -rn --arg owner "$owner" --arg branch "$branch" '$owner + ":" + $branch | @uri')"
response="$(curl -fsSL \
  -H "Authorization: Bearer $GHP_TOKEN" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$repo/pulls?state=open&head=$head_ref&per_page=1")"

pr_number="$(printf '%s' "$response" | jq -r '.[0].number // empty')"

if [ -z "$pr_number" ]; then
  echo "No open PR found for branch '$branch' in repo '$repo'" >&2
  exit 1
fi

printf '%s\n' "$pr_number"
