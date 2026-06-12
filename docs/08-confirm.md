# 08 · Confirm the fix in the real world

Goal: close the loop. A green test is local proof; this is "verify in prod after
you ship" — the habit that catches the difference between *should work* and
*does work*.

## Do this

With the PR merged, redeploy your stack from the fixed code and replay the
**same** traffic — your drawn scenario stays on (it's remembered in
`.stack.env`):

```bash
git pull       # your merged main
make deploy    # same suffix + same scenario, now with your fixed code
make traffic
```

The **`failed` count should now be zero**, even though the traffic generator is
still sending the exact triggering input you diagnosed. What "fixed" looks like
depends on the fix you shipped, and both shapes are a pass:

- **Graceful handling** — the input is valid and the code now copes (e.g. a
  guest order): the triggering requests join the `ok` count.
- **Correct rejection** — the input is genuinely invalid and the code now says
  so (e.g. an unknown promo code → 422): the triggering requests show up as
  `rejected`, not `ok`. The failures didn't vanish — they **became deliberate
  4xx rejections**, and that's what fixed looks like for bad input. What must
  disappear is the *unhandled* signature: 5xx and thrown exceptions.

Confirm it in telemetry the same way you diagnosed it — by prompting Claude,
not hand-running NRQL. Ask Claude:

> "Using the newrelic MCP, re-run the step-2 status breakdown for my stack:
> count root spans faceted by `aws.lambda.arn` and `http.statusCode` for
> `aws.lambda.arn LIKE '%ccedu-<you>-%'` over the last 15 minutes."

It runs the same query as step 2:

```sql
SELECT count(*) FROM Span
WHERE aws.lambda.arn LIKE '%ccedu-<you>-%' AND name LIKE 'WebTransaction%'
FACET aws.lambda.arn, http.statusCode SINCE 15 minutes ago
```

Before: whatever failure signature you diagnosed in step 2 (`null`-status
throws, 5xx relays). After: **no `null` rows and no 5xx**. Either everything is
`200`, or — if your fix rejects the bad input — the triggering requests now
show as the same `4xx` on *both* services (the rejecting service returns it and
edge-api relays it untouched). A `4xx` row is a pass; a `null` or 5xx row means
the fault is still firing.

## Why this matters

The scenario never changed — only your code did. That's the proof the fix is
real and robust to the triggering input, not just "the test passes now." Same
stack, clean before/after.

## Done — and cleanup

You've run the whole loop: **setup → deploy → diagnose → ticket → clear →
execute → validate → PR → confirm.**

Your stack will be removed by the Friday nuke, or tear it down now:

```bash
make destroy
```
