#!/usr/bin/env bash
# Opens three demo PRs, one per risk level, so you can show all the automations
# side by side:
#   1. docs   -> low risk    -> auto-merges once CI is green
#   2. pricing-> medium risk -> labeled, CodeRabbit reviews it, waits for a human
#   3. auth   -> high risk   -> flagged, never auto-merged, CodeRabbit flags the issue
#
#   scripts/create-demo-prs.sh            # open the PRs
#   scripts/create-demo-prs.sh cleanup    # close demo PRs, delete demo branches
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
BASE=main
STAMP=$(date +%H%M%S)

if [ "${1:-}" = "cleanup" ]; then
  for pr in $(gh pr list --state open --search 'head:demo/' --json number --jq '.[].number'); do
    gh pr close "$pr" --delete-branch || true
  done
  echo "Demo PRs closed."
  exit 0
fi

git checkout -q "$BASE" && git pull -q --ff-only

open_pr() { # branch title body
  git push -q -u origin "$1"
  gh pr create --base "$BASE" --head "$1" --title "$2" --body "$3"
  git checkout -q "$BASE"
}

# 1. LOW: docs-only ------------------------------------------------------------
git checkout -q -b "demo/docs-$STAMP"
cat >> docs/FAQ.md <<'EOF'

## Who do I ask if my PR is stuck?

Check the triage comment on the PR first. It says why the PR was classified the
way it was and what happens next.
EOF
git commit -qam "docs: add stuck-PR entry to FAQ"
open_pr "demo/docs-$STAMP" "docs: add stuck-PR entry to FAQ" \
  "Docs-only change. Expected: classified **low risk** and auto-merged after CI."

# 2. MEDIUM: pricing change (with a subtle bug for CodeRabbit) ------------------
git checkout -q -b "demo/bulk-discount-$STAMP"
python3 - <<'EOF'
import re, pathlib
p = pathlib.Path("src/pricing.js")
s = p.read_text()
s = s.replace(
"""function total(items, code) {
  const discounted = discount(subtotal(items), code);""",
"""// Orders of 10 or more items get 5% off.
function bulkDiscount(items, amount) {
  const count = items.reduce((n, i) => n + i.qty, 0);
  if (count > 10) return amount * 0.95;
  return amount;
}

function total(items, code) {
  const discounted = bulkDiscount(items, discount(subtotal(items), code));""")
s = s.replace("module.exports = { subtotal, discount, total, TAX_RATE };",
              "module.exports = { subtotal, discount, bulkDiscount, total, TAX_RATE };")
p.write_text(s)
EOF
cat >> test/pricing.test.js <<'EOF'

test('bulk orders get 5% off', () => {
  assert.strictEqual(total([{ price: 10, qty: 20 }]), 205.2);
});
EOF
git commit -qam "feat: add bulk discount to pricing"
open_pr "demo/bulk-discount-$STAMP" "feat: add bulk discount to pricing" \
  "Runtime change. Expected: **medium risk**, no auto-merge, CodeRabbit reviews it. (Hint: the comment says 10 or more, the code says more than 10.)"

# 3. HIGH: auth change ---------------------------------------------------------
git checkout -q -b "demo/remember-me-$STAMP"
python3 - <<'EOF'
import pathlib
p = pathlib.Path("src/auth/session.js")
s = p.read_text()
s = s.replace("const SESSION_TTL_MS = 60 * 60 * 1000; // 1 hour",
              "const SESSION_TTL_MS = 30 * 24 * 60 * 60 * 1000; // 30 days")
s = s.replace("function isExpired(session, now = Date.now()) {\n",
              "function isExpired(session, now = Date.now()) {\n  if (session.rememberMe) return false; // never expires\n")
p.write_text(s)
EOF
python3 - <<'EOF'
import pathlib
p = pathlib.Path("test/pricing.test.js")
s = p.read_text()
s = s.replace("61 * 60 * 1000", "31 * 24 * 60 * 60 * 1000").replace("59 * 60 * 1000", "29 * 24 * 60 * 60 * 1000")
p.write_text(s)
EOF
git commit -qam "feat: add remember-me sessions"
open_pr "demo/remember-me-$STAMP" "feat: add remember-me sessions" \
  "Touches \`src/auth/\`. Expected: **high risk**, never auto-merged, CodeRabbit flags the non-expiring session."

echo; gh pr list
