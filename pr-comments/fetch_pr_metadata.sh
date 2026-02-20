#!/usr/bin/env bash

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <PR_NUMBER>" >&2
  exit 1
fi

if [ -z "${GHP_TOKEN:-}" ]; then
  echo "GHP_TOKEN not defined" >&2
  exit 1
fi

pr_number="$1"

if ! printf '%s' "$pr_number" | grep -Eq '^[0-9]+$'; then
  echo "PR_NUMBER must be numeric" >&2
  exit 1
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$($script_dir/resolve_repo.sh)"

curl -fsSL \
  -H "Authorization: Bearer $GHP_TOKEN" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$repo/pulls/$pr_number" \
  | jq '{
      number,
      title,
      state,
      url: .html_url,
      author: .user.login,
      head_ref: .head.ref,
      base_ref: .base.ref,
      changed_files,
      additions,
      deletions
    }'
