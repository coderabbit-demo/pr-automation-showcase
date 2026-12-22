# FAQ

## What counts as a low-risk PR?

Changes that only touch documentation or tests, and are small. These are merged
automatically once CI passes.

## What happens to everything else?

Medium-risk PRs (runtime code) get a label, a triage comment and a CodeRabbit
review, and wait for a human. High-risk PRs (auth, payments, CI, infra,
dependencies, or 300+ lines) are flagged and never auto-merged.

## Who do I ask if my PR is stuck?

Check the triage comment on the PR first. It says why the PR was classified the
way it was and what happens next.
