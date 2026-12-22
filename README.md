# pr-automation-demo

A small repo for demoing pull request automations end to end.

| Automation | Where | What it does |
|---|---|---|
| Risk triage | `.github/workflows/pr-triage.yml`, `scripts/classify-risk.js` | Classifies every PR as `risk:low/medium/high`, adds a `size:*` label, posts a sticky explanation comment |
| **Auto-merge low-risk PRs** | `scripts/triage.sh` | Docs/tests-only PRs get auto-merge enabled and squash-merge once CI passes |
| CI | `.github/workflows/ci.yml` | `npm test`; the `test` check is required on `main` |
| PR title lint | `.github/workflows/pr-title.yml` | Enforces conventional-commit titles |
| Stale PRs | `.github/workflows/stale.yml` | Nudges then closes inactive PRs |
| AI review | `.coderabbit.yaml` | CodeRabbit reviews every PR with path-specific instructions |
| Ownership | `.github/CODEOWNERS` | Auth and CI changes request the owner's review |

## Risk rules

- **Low**: only docs (`docs/`, `*.md`) and/or tests changed, and under 300 lines. Auto-merged.
- **Medium**: any other code change. Waits for a human.
- **High**: touches `src/auth/`, `src/payments/`, `.github/`, `scripts/`, `infra/`, `migrations/`, `package.json`/lockfile, `.env*`, `Dockerfile`, or 300+ lines. Never auto-merged.

Edit `RULES` at the top of `scripts/classify-risk.js` to change them.

## Setup

```bash
./scripts/setup-repo.sh     # enables auto-merge, protects main with the "test" check
```

Then install the CodeRabbit GitHub app on the repo.

## Try it

```bash
npm test
./scripts/create-demo-prs.sh           # opens one low, one medium, one high risk PR
./scripts/create-demo-prs.sh cleanup   # close demo PRs
```

See [DEMO.md](DEMO.md) for a talk track.
