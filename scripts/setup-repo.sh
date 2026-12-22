#!/usr/bin/env bash
# One-time repo settings the automations depend on:
#  - allow auto-merge, squash only, delete branch after merge
#  - protect main: the "test" CI check must pass before anything merges
set -euo pipefail

REPO="${1:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"

gh repo edit "$REPO" \
  --enable-auto-merge \
  --delete-branch-on-merge \
  --enable-squash-merge \
  --enable-merge-commit=false \
  --enable-rebase-merge=false

gh api -X PUT "repos/$REPO/branches/main/protection" --input - <<'JSON'
{
  "required_status_checks": { "strict": false, "contexts": ["test"] },
  "enforce_admins": false,
  "required_pull_request_reviews": null,
  "restrictions": null
}
JSON

echo "Repo $REPO configured: auto-merge on, main protected by required check 'test'."
