#!/usr/bin/env bash
# PR triage: classify risk, label, post a sticky summary comment, and enable
# auto-merge for low-risk PRs. Runs from the base branch (never executes PR code).
#
# Usage: GITHUB_REPOSITORY=owner/repo GH_TOKEN=... scripts/triage.sh <pr-number>
set -euo pipefail

PR="${1:?usage: triage.sh <pr-number>}"
REPO="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY not set}"
MARKER='<!-- pr-triage -->'
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"

# 1. Changed files -> classification ------------------------------------------
gh api --paginate "repos/$REPO/pulls/$PR/files" \
  --jq '.[] | {filename, additions, deletions}' | jq -s . > "$WORK/files.json"
node "$HERE/classify-risk.js" "$WORK/files.json" > "$WORK/result.json"

RISK=$(jq -r .risk "$WORK/result.json")
SIZE=$(jq -r .size "$WORK/result.json")
LINES=$(jq -r .totalLines "$WORK/result.json")
REASONS=$(jq -r '.reasons[] | "- " + .' "$WORK/result.json")
DRAFT=$(gh pr view "$PR" --repo "$REPO" --json isDraft --jq .isDraft)

echo "PR #$PR -> risk:$RISK size:$SIZE ($LINES lines) draft:$DRAFT"

# 2. Labels (replace any previous risk:/size: labels) -------------------------
gh label create "risk:low"    --repo "$REPO" --color 0e8a16 --description "Safe to auto-merge" --force >/dev/null
gh label create "risk:medium" --repo "$REPO" --color fbca04 --description "Needs a human review" --force >/dev/null
gh label create "risk:high"   --repo "$REPO" --color d93f0b --description "Sensitive area: careful review" --force >/dev/null
for s in XS S M L XL; do
  gh label create "size:$s" --repo "$REPO" --color c5def5 --force >/dev/null
done

for l in risk:low risk:medium risk:high size:XS size:S size:M size:L size:XL; do
  if [ "$l" != "risk:$RISK" ] && [ "$l" != "size:$SIZE" ]; then
    gh pr edit "$PR" --repo "$REPO" --remove-label "$l" >/dev/null 2>&1 || true
  fi
done
gh pr edit "$PR" --repo "$REPO" --add-label "risk:$RISK" --add-label "size:$SIZE" >/dev/null

# 3. Auto-merge decision --------------------------------------------------------
if [ "$RISK" = "low" ] && [ "$DRAFT" = "false" ]; then
  if gh pr merge "$PR" --repo "$REPO" --auto --squash >/dev/null 2>&1; then
    NEXT="Auto-merge **enabled**. This PR will squash-merge as soon as required checks pass."
  elif [ "$(gh pr view "$PR" --repo "$REPO" --json mergeStateStatus --jq .mergeStateStatus)" = "CLEAN" ]; then
    gh pr merge "$PR" --repo "$REPO" --squash
    NEXT="Checks were already green: **merged**."
  else
    NEXT="Low risk, but auto-merge could not be enabled (is it turned on for this repo?)."
  fi
else
  gh pr merge "$PR" --repo "$REPO" --disable-auto >/dev/null 2>&1 || true
  if [ "$DRAFT" = "true" ]; then
    NEXT="Draft PR: auto-merge is off until it is marked ready for review."
  else
    NEXT="Auto-merge is **off**. A human reviewer needs to approve and merge this one."
  fi
fi

# 4. Sticky comment -------------------------------------------------------------
case "$RISK" in
  low) EMOJI="🟢" ;;
  medium) EMOJI="🟡" ;;
  *) EMOJI="🔴" ;;
esac

BODY="$MARKER
### $EMOJI PR triage: **${RISK} risk**

| | |
|---|---|
| Size | \`$SIZE\` ($LINES lines changed) |
| Risk | \`$RISK\` |

**Why**
$REASONS

**Next step:** $NEXT

<sub>Rules live in <code>scripts/classify-risk.js</code>. Low = docs/tests only. High = auth, payments, CI, infra, dependencies, or 300+ lines.</sub>"

CID=$(gh api --paginate "repos/$REPO/issues/$PR/comments" \
  --jq ".[] | select(.body | contains(\"$MARKER\")) | .id" | head -n1 || true)
if [ -n "$CID" ]; then
  gh api -X PATCH "repos/$REPO/issues/comments/$CID" -f body="$BODY" >/dev/null
else
  gh api -X POST "repos/$REPO/issues/$PR/comments" -f body="$BODY" >/dev/null
fi
echo "done"
