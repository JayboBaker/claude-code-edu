# claude-code-edu

**Learn the ATG Claude Code workflow by running it once, end to end, for real.**

You'll be handed a small two-service stack with a hidden runtime bug, deploy
your own copy of it to AWS, and then do everything you'd do for a production
incident: spot the failures in New Relic, diagnose the root cause from
telemetry, write a ticket, fix it repro-first, ship a PR, and prove in the
live telemetry that the failures are gone. Claude Code does the heavy lifting
at every step — the course is about learning to **drive it well**.

This is a facilitated session — you'll be walked through each step live.
Expect roughly half a day. Nothing here is graded; the stack is disposable and
yours alone.

## Your task

The stack is two tiny TypeScript Lambdas:

```
edge-api  ──fetch──▶  pricing-svc
(public /quote)       (internal, prices an order)
```

It carries one **latent bug**, drawn at random from a bank when you deploy —
you aren't told which. The code passes its whole test suite (the bug ships
green past CI, by design) but throws at runtime on one plausible input the
tests never exercise. Traffic hits your stack, some requests fail with 5xx,
and the trail starts in New Relic.

Your job: find it, fix it properly, and confirm the fix in the real world.
By the end you'll have an open-and-merged PR in your own repo and a traffic
replay showing **zero unhandled failures** on the exact input that used to
crash it.

## What you'll learn

Each step of the session exists to teach one transferable habit — the same
ones we use on real services:

- **Wiring Claude Code into your tools** — what `.mcp.json` connectors and
  the atg plugin actually are, so you can set up the same in any repo, not
  just this one.
- **Diagnosing without drowning the context** — the highest-value skill in
  the course. You prompt Claude to query New Relic *aggregated* (`FACET`,
  `count`, `LIMIT`), never to dump raw spans into the conversation. Reading a
  distributed trace across a service boundary — "the symptom is in `edge-api`
  but the throw is in `pricing-svc`" — is the whole reason the stack has two
  services.
- **Tickets as the durable handoff** — you turn the diagnosis into a JIRA
  ticket with checkable acceptance criteria, then `/clear` and pick it up
  cold. If the work flounders after the clear, the ticket wasn't good
  enough — exactly the bar an async agent or a teammate needs.
- **Repro-first execution** — write the failing test that proves you found
  *the* bug, watch it go red, then make it green. "The code looks fixed" is
  never the proof.
- **Validation against acceptance criteria** — every AC checked with
  evidence before the PR opens, not "tests pass, ship it."
- **Verify in prod after you ship** — redeploy, replay the same traffic, and
  watch the unhandled-failure count hit zero in telemetry. The habit that
  separates *should work* from *does work*.

## The loop you'll run

```
0  setup      wire MCP connectors + the atg plugin, authenticate
1  deploy     stand up your own stack (your own API-Gateway URL)
2  diagnose   find the bug from New Relic — without drowning in context
3  ticket     turn the diagnosis into a JIRA ticket (CCEDU project)
4  clear      /clear, then pick the ticket up cold — the ticket is the
              handoff, not the chat history
5  execute    write the failing repro test, then make it pass
6  validate   prove it runs and meets the acceptance criteria
7  PR         open the pull request
8  confirm    redeploy, replay traffic, watch unhandled failures hit zero
```

## Before the session

> **This is a GitHub _template_ repo.** Click **"Use this template"** to make
> your own copy and clone that — you'll open and merge a real PR in it, and
> the template stays intact for the next person.

You'll need `git`, `node` (20+), `pnpm`, `terraform`, `aws`, `gh`, and
`claude` in one shell, plus AWS SSO access to the Sandbox account. Run
`make verify` in your clone — it checks every tool and minimum version, and
points you at setup instructions for anything missing. On a fresh machine
(new Mac, new starter) that setup is 30–45 minutes of mostly downloads, so do
it **before** the session.

## Quickstart

```bash
make verify     # check your local toolchain (tools + minimum versions)
make install
make test       # green: the bug is invisible to the suite, by design
```

Two rules that keep the exercise honest:

- **Don't peek at `.stack.env`'s `SCENARIO` line** — diagnosing from
  telemetry, not from the answer key, is the point.
- **Drive every step by prompting Claude Code** — not by hand-writing NRQL or
  clicking around UIs. Learning what to ask for is the skill you're here for.
