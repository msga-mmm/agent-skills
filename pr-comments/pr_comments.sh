#!/usr/bin/env bash

set -euo pipefail

if [ -z "${GHP_TOKEN:-}" ]; then
  echo "GHP_TOKEN not defined"
  exit 1
fi

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -n "${1:-}" ]; then
  PR_NUMBER="$1"
else
  PR_NUMBER="$($script_dir/detect_pr_number.sh)"
fi

REPO="$($script_dir/resolve_repo.sh)"

echo "Repo: $REPO"
echo "PR: $PR_NUMBER"

$script_dir/fetch_review_threads.sh "$PR_NUMBER" \
  | jq -c '
      . as $thread
      | ($thread.comments[-1] // {}) as $latest
      | {
          user: ($latest.user // "unknown"),
          body: ($latest.body // ""),
          file: $thread.file,
          line: $thread.line,
          thread_id: $thread.thread_id,
          thread_comments: $thread.comments
        }
    '
