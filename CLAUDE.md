# CLAUDE.md — agent guidance for this exercise

This repo is a training exercise: a two-Lambda stack (`edge-api` →
`pricing-svc`) carrying one randomly drawn latent fault. The learner's job is
to diagnose it from New Relic, ticket it, fix it test-first, and ship a PR.
Your job is to help them do that — without shortcutting the exercise.

## Don't spoil the exercise

- **Never decode the `SCENARIO` value in `.stack.env`** — it's the answer key.
  `STACK_URL` and `SUFFIX` from that file are fine to use.
- `docs/`, `facilitator/`, `packages/faults/` and `scripts/traffic.ts` are
  deny-listed for you **deliberately**. Don't route around the denial (`cat`,
  `git show`, subagents, etc.). The diagnosis must come from telemetry, not
  from reading the fault bank.

## Diagnosing in New Relic (the `newrelic` MCP)

- Query account **4102417** (EU). The same functions also appear as
  uninstrumented infra entities in account 4829566 — never switch to it; empty
  results mean a stale/uninstrumented deploy, not the wrong account.
- **Spans first, then logs.** `Span` tells you *where*: count root spans
  (`name LIKE 'WebTransaction%'`) faceted by `aws.lambda.arn` and
  `http.statusCode` — a 5xx means that service returned a failure, a `null`
  status means its handler threw. `Log` then tells you *what and on which
  input*: each service writes one structured error line naming the exception
  and the triggering request field(s).
- The span→log join rides the Lambda request id: take the failing root span's
  `aws.requestId` and query `Log` for `aws.lambda_request_id = <id>`. Log
  events do **not** carry `trace.id` — don't try that join.
- Filter spans by `aws.lambda.arn LIKE '%ccedu-<suffix>-%'`. Don't key on
  `entity.name` or `appName` — entity synthesis lags a fresh stack.
- **Aggregate, don't dump**: `FACET`, `count`, `LIMIT`, `SINCE` — a handful of
  rows, never raw span dumps. If something irreducibly large must be pulled
  (e.g. every span of one trace), do it in a subagent that returns only a
  short digest: root-cause service, error message, triggering input, trace id.
- Empty result? Don't guess attribute names — run
  `SELECT keyset() FROM Span WHERE …` and rebuild the query from attributes
  that actually exist.

## Jira (the `atlassian` MCP)

- The **CCEDU** project is a training board, not real work. Every other
  ticket on it is another learner's exercise or a seeded example: **ignore
  them** — never read them for hints, comment on, edit, link, or transition
  them.
- **Never list, search, or browse the board** (no JQL over CCEDU, no "recent
  issues", no duplicate-checking sweep). Even seeing other tickets' *titles*
  can leak a diagnosis. Other learners may have drawn the same fault.
- Touch only the ticket(s) created in this session's flow, and address them
  by their exact key.

## Fixing and verifying

- `make test` is the deterministic gate. Write the **failing repro test
  first**, then make it pass. Never delete, skip, or weaken an existing test
  to get green.
- Fix the input *class*, not the one triggering value — the traffic generator
  keeps sending it, and the error rate (not the test suite) is the final
  proof.
- Use `pnpm` (never `npm`); node ≥ 20. Prefer the `make` targets over raw
  commands.

## AWS

- Only the shared Sandbox account, and only via the make targets
  (`make login / deploy / traffic / destroy`). Never run raw
  `terraform apply/destroy` or mutating `aws` commands directly.
- Stacks are ephemeral (the Sandbox is wiped on Fridays) — suggest
  `make destroy` when the loop is done.

## Git and PRs

- Conventional commits (`feat:`, `fix:`, `chore:` …), matching the history.
- The PR targets `main` of **this** repo — the learner's own template copy —
  via a feature branch and `gh`.
