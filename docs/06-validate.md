# 06 · Validate

Goal: prove the change runs and meets every acceptance criterion — not just
"tests pass."

## Do this

```
/atg:validating-changes
```

The skill isolates your diff, runs the affected scope (static → tests → build →
runtime), and walks each acceptance criterion with evidence. The first time it
meets this repo it learns the recipe and caches it to `.claude/validation.md`,
then goes quiet on later runs.

For this stack the runtime check is API-level, not UI:

```bash
pnpm build
# call the handler with the edge input and confirm a 200 + sane quote,
# rather than asserting from the code
```

## Checkpoint

Each AC from `CCEDU-###` is marked **met**, with evidence (a test name, a
response body). If anything fails, go back to step 5 — don't ship.

Next: **`docs/07-pr.md`**.
