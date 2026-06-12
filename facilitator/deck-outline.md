# Facilitator deck outline

A running order for a live session. The repo is the substrate; learners run the
commands on their own machines, you narrate the *why* and unblock. Same commands
as `docs/00..08` — this is the overlay, not a second source of truth.

Target: ~90 minutes, hands-on throughout. Suffixes are auto-generated and every
learner **draws a random scenario** at `make deploy`, so nobody can copy a
neighbour — different people in the room are diagnosing different bugs. Answers
per scenario live in `answer-key.md` (spoilers — facilitators only). To force a
specific scenario for a live demo: `make deploy FAULT=<id>`.

| # | Beat | Project / say | Time | Common stumbles |
|---|------|---------------|------|-----------------|
| — | **Open** | The loop diagram from the README. "We do the whole thing once, for real, on a stack you each own." | 5m | — |
| 0 | **Setup** | `/mcp` → both connectors OAuth-login in the browser (no keys). | 10m | Marketplace not added; OAuth popup blocked; no NR account access. |
| 1 | **Deploy** | A live `make deploy` + `make traffic` showing a non-zero failure rate. | 10m | SSO expired; first deploy slow. |
| 2 | **Diagnose** | Layer-1 NRQL live; then spawn the **diagnosis subagent** and show the 4-line digest vs the raw trace. This is the headline lesson — spend time here. | 20m | Reaching for raw `SELECT *`; assuming event/attribute names. |
| 3 | **Ticket** | `/atg:creating-jira-tickets`; insist on testable ACs. | 10m | ACs too vague → later steps get fuzzy. |
| 4 | **Clear** | `/clear` live. "If the ticket can't survive this, it wasn't a handoff." | 5m | Reluctance to throw away context — that's the point. |
| 5 | **Execute** | `/atg:executing-jira-tickets`; **red test first**, then the small fix, then green. | 15m | Fixing before writing the repro; trusting "looks fixed". |
| 6 | **Validate** | `/atg:validating-changes`; AC-by-AC with evidence. | 5m | Treating "tests pass" as validation. |
| 7 | **PR** | `/atg:creating-pull-requests`; note it targets their own repo. | 5m | — |
| 8 | **Confirm** | Redeploy + replay; `failed` → 0 with the flag still on (a correct-rejection fix shows `rejected` 4xx — also a pass). | 10m | Forgetting `git pull` before redeploy. |
| — | **Close** | The arc on one slide; where to self-serve again (`docs/`); how to add a fault to the bank. | 5m | — |

## Facilitator pre-flight (once per cohort)

See `infra/README.md` operator preconditions: wildcard cert, SSM ingest key, NR
layer ARN, Cloudflare DNS, SSO access — all provisioned before the room arrives.
