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
owner="${repo%%/*}"
name="${repo##*/}"

query="$(cat <<'GRAPHQL'
query($owner: String!, $name: String!, $number: Int!, $cursor: String) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $number) {
      reviewThreads(first: 100, after: $cursor) {
        pageInfo {
          hasNextPage
          endCursor
        }
        nodes {
          id
          isResolved
          isOutdated
          path
          line
          originalLine
          startLine
          comments(first: 100) {
            nodes {
              id
              author {
                login
              }
              body
              createdAt
              url
            }
          }
        }
      }
    }
  }
}
GRAPHQL
)"

cursor="null"
total_threads=0
unresolved_threads=0

while true; do
  payload="$(jq -cn \
    --arg query "$query" \
    --arg owner "$owner" \
    --arg name "$name" \
    --argjson number "$pr_number" \
    --arg cursor "$cursor" \
    '{
      query: $query,
      variables: {
        owner: $owner,
        name: $name,
        number: $number,
        cursor: (if $cursor == "null" then null else $cursor end)
      }
    }')"

  response="$(curl -fsSL \
    -H "Authorization: Bearer $GHP_TOKEN" \
    -H "Accept: application/vnd.github+json" \
    -H "Content-Type: application/json" \
    https://api.github.com/graphql \
    -d "$payload")"

  if printf '%s' "$response" | jq -e '.errors and (.errors | length > 0)' >/dev/null; then
    printf '%s\n' "$response" | jq -r '.errors[]?.message' >&2
    exit 1
  fi

  if printf '%s' "$response" | jq -e '.data.repository.pullRequest == null' >/dev/null; then
    echo "PR #$pr_number not found in $repo" >&2
    exit 1
  fi

  page_counts="$(printf '%s' "$response" | jq -r '
    .data.repository.pullRequest.reviewThreads.nodes
    | { total: length, unresolved: [.[] | select(.isResolved == false)] | length }
    | "\(.total) \(.unresolved)"
  ')"
  total_threads=$(( total_threads + ${page_counts%% *} ))
  unresolved_threads=$(( unresolved_threads + ${page_counts##* } ))

  printf '%s' "$response" | jq -c '
    .data.repository.pullRequest.reviewThreads.nodes[]
    | select(.isResolved == false)
    | {
        thread_id: .id,
        file: .path,
        line: (.line // .originalLine // .startLine),
        is_outdated: .isOutdated,
        comments: [
          .comments.nodes[]
          | {
              comment_id: .id,
              user: (.author.login // "ghost"),
              body: .body,
              created_at: .createdAt,
              url: .url
            }
        ]
      }
  '

  has_next="$(printf '%s' "$response" | jq -r '.data.repository.pullRequest.reviewThreads.pageInfo.hasNextPage')"

  if [ "$has_next" != "true" ]; then
    break
  fi

  cursor="$(printf '%s' "$response" | jq -r '.data.repository.pullRequest.reviewThreads.pageInfo.endCursor // "null"')"

  if [ "$cursor" = "null" ]; then
    break
  fi
done

echo "Fetched $total_threads threads, $unresolved_threads unresolved" >&2
