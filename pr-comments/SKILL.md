---
name: pr-comments
description: Fetch and triage unresolved PR review threads using GitHub API.
---

# PR Comments Skill

Fetch unresolved PR review threads, deduplicate across bots,
triage by severity, and propose a fix plan.

Uses the GitHub token stored in:

GHP_TOKEN

## Invocation

/pr-comments
Auto-detect PR from current branch

/pr-comments 608
Use PR number 608

## Behavior

1. Determine repository:

bash resolve_repo.sh

2. Determine PR (if number not provided):

bash detect_pr_number.sh

3. Fetch unresolved review threads:

bash pr_comments.sh <PR_NUMBER>

Additional helper scripts:

- bash fetch_review_threads.sh <PR_NUMBER> (raw unresolved-thread payload)
- bash fetch_pr_metadata.sh <PR_NUMBER> (PR context)

4. Produce:

- Deduplicated issues
- Severity classification
- Fix plan
- Ignored threads list

## Severity Mapping

Unified scale:

Critical
Major
Medium
Minor
Nitpick

### coderabbitai[bot]

🔴 Critical
🟠 Major
🟡 Minor

### gemini-code-assist[bot]

![high] → Critical
![medium] → Medium
![low] → Minor

### chatgpt-codex-connector[bot]

P1 → Critical
P2 → Major
P3 → Minor

### devin-ai-integration[bot]

Parse JSON:

devin-review-comment.severity

Map:

critical → Critical
major → Major
medium → Medium
minor → Minor

## Output Format

### Critical

- issue description
- file
- suggested fix

### Major

...

### Fix Plan

Step-by-step plan for approval.
