# 04 · Clear context, then pick the ticket up cold

Goal: internalize that **the ticket is the handoff** — not the conversation that
produced it. This is a deliberate, slightly uncomfortable step.

## Do this

```
/clear
```

Yes, really — throw away the diagnosis conversation. Then start fresh:

```
Pick up CCEDU-### and implement it.
```

Claude re-reads the ticket (via the Atlassian MCP) and works from *that*.

## Why

- **Large/old context is harmful.** A long session is full of dead ends, raw
  query output, and superseded reasoning. Carrying it into implementation makes
  the model slower, more distractible, and more likely to "remember" something
  that's no longer true.
- **It forces good tickets.** If the ticket can't stand on its own after a
  `/clear`, it wasn't a real handoff. This is exactly what an async agent — or a
  teammate — gets. If step 5 flounders, the fix is usually in the *ticket*, not
  the prompt.
- **It mirrors production.** The executor (and later, a headless/cloud agent)
  starts from the ticket, not your screen.

## Checkpoint

A clean session that has loaded `CCEDU-###` and nothing else.

Next: **`docs/05-execute.md`**.
