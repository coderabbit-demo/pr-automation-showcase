# Demo guide (about 10 minutes)

## Before the call

1. `./scripts/setup-repo.sh` (once).
2. CodeRabbit GitHub app installed on this repo.
3. Confirm `main` is green and there are no open PRs. `./scripts/create-demo-prs.sh cleanup` resets things.

## The pitch

"Most PRs are boring. Docs, tests, typos. They should not wait on a human.
But you never want that same shortcut to touch auth or CI. So we classify
every PR by risk and let policy decide what happens next."

## Flow

1. **Open all three PRs** with `./scripts/create-demo-prs.sh`. Open the PR list.
2. **Low-risk docs PR.** Show the `risk:low` and `size:XS` labels and the triage comment explaining *why*. Show that auto-merge is enabled. Watch CI go green and the PR squash-merge itself. Branch deleted.
3. **Medium-risk pricing PR.** Labeled `risk:medium`, auto-merge off. Open CodeRabbit's review: summary plus the line comment that the comment says "10 or more" but the code uses `> 10`. It is using the path instructions for `src/pricing.js`.
4. **High-risk auth PR.** `risk:high`, CODEOWNER requested, no auto-merge. CodeRabbit flags the non-expiring `rememberMe` session and the 30-day TTL, using the `src/auth/**` instructions.
5. **Show the policy.** Open `scripts/classify-risk.js`. The rules are short and readable. Changes to `scripts/` are themselves high risk, so nobody can quietly loosen the policy.
6. **Optional live edit.** Open a PR that edits `docs/FAQ.md` and `src/pricing.js` together: it is medium, because one runtime file outweighs the docs. Then a docs-only PR: low, merges itself.

## Questions to expect

- *Can we require approvals too?* Yes. Add a required review in branch protection; auto-merge then waits for it. Low-risk can be exempted with a ruleset bypass.
- *Is it safe from malicious PRs?* The triage workflow uses `pull_request_target` but never checks out PR code; it reads the file list via the API only.
- *Can classification use more than paths?* Yes: author, labels, CodeRabbit's own findings (for example, skip auto-merge if CodeRabbit left a Critical comment), or a service owner map.
- *What about forks?* `pull_request_target` gives the token write access on fork PRs, so triage works there; CI still runs in the restricted fork context.

## Reset

`./scripts/create-demo-prs.sh cleanup`
