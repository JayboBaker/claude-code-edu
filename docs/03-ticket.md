# 03 · Write the ticket

Goal: turn the diagnosis digest into a well-scoped JIRA ticket in the **CCEDU**
sandbox project. The ticket — not your chat history — becomes the durable
handoff to the execution step.

## Do this

Ask Claude to run the ATG ticketing skill:

```
/atg:creating-jira-tickets
```

Feed it your diagnosis digest from step 2. It will help you produce a ticket
with a clear summary, description, and **acceptance criteria**. Aim for ACs that
are checkable, e.g.:

- An unknown/unlisted loyalty tier returns a successful quote (no 5xx).
- The quote falls back to a 0% loyalty discount for unknown tiers.
- A regression test covers the unknown-tier case.

Create it in **CCEDU** (the sandbox project — practice tickets live here, not on
a team board).

## Why ACs matter here

Steps 5–8 are driven by these acceptance criteria: the executor implements
against them, `validating-changes` checks each one with evidence, and step 8
confirms them in telemetry. Vague ACs ("fix the bug") make every later step
fuzzy. Spend the extra minute now.

> Optional: if the scope feels soft, run `/atg:grilling-jira-tickets` first to
> pressure-test it before you create the ticket.

## Checkpoint

A `CCEDU-###` ticket exists with crisp, testable acceptance criteria.

Next: **`docs/04-clear-context.md`**.
