# 02 · Diagnose from New Relic

Goal: find the root cause using the New Relic MCP — and do it **without
flooding your context** with raw telemetry. This is the highest-value skill in
the whole loop.

You don't know which scenario you drew — that's deliberate. The fault bank
(`packages/faults`) tells you what *could* be wrong; only the telemetry tells
you what *is*. Diagnose from New Relic, not by reading the answer out of
`.stack.env`.

You do this **by prompting Claude Code** — not by hand-writing NRQL or clicking
around the New Relic UI. Claude calls the `newrelic` MCP (`execute_nrql_query`,
account `4102417`, EU) for you. The NRQL in the boxes below is what Claude
*composes and runs* — read it so you learn the shape and can tell when it's
querying the wrong thing, but the thing you actually type is the **prompt**, not
the SQL.

> **Query account `4102417`, not `4829566`.** Your APM spans (from the NR
> layer) land in **4102417** — that's what docs and the MCP target. You may also
> see a *second*, **uninstrumented** entity for the same function in account
> **4829566**: that's just the Sandbox AWS/CloudWatch integration's infra view,
> with no span data. If a query in 4102417 looks empty, the fix is a fresh
> instrumented `make deploy` (it prints `Telemetry instrumented -> 4102417`) —
> *not* switching to 4829566.

> **The discipline lives in the prompt.** "Aggregate, don't dump" is something
> you *ask for*. Say "show me the errors" and the MCP may try to hand back
> thousands of raw spans and poison your context. Tell it to roll up — `FACET`,
> `count`, `LIMIT`, `SINCE` — so it returns a handful of rows. Filter spans by
> **`aws.lambda.arn`** (it ends in your function name, e.g.
> `…function:ccedu-rp-3f2a-pricing-svc`) — that attribute is on every span from
> the first minute. (NR's nicer `entity.name` only appears once entity
> synthesis catches up, which can lag a *fresh* stack by a long while — don't
> wait for it.) Replace `rp-3f2a` with your suffix (it's in `.stack.env` — the
> suffix is safe to read, the `SCENARIO` line is not).

## Layer 1 — make the MCP scrub at the source

**Is there a problem, and where?**

Ask Claude:

> "Using the newrelic MCP, query NR for my stack. Count root spans
> (`name LIKE 'WebTransaction%'`) faceted by `aws.lambda.arn` and
> `http.statusCode` over the last 30 minutes for
> `aws.lambda.arn LIKE '%ccedu-rp-3f2a-%'`. Aggregate in the query — I want a
> few rows back, not raw spans."

It runs something like:

```sql
SELECT count(*) FROM Span
WHERE aws.lambda.arn LIKE '%ccedu-rp-3f2a-%' AND name LIKE 'WebTransaction%'
FACET aws.lambda.arn, http.statusCode SINCE 30 minutes ago
```

(The `WebTransaction%` filter keeps it to one root span per invocation —
without it the counts drown in `dns.lookup`-style child spans.)

**How to read what comes back.** Two attributes carry the story:

- A **5xx** status on a service means it *returned* a failure.
- A **`null`** status means the handler **threw** before returning anything —
  that's where the exception actually lives.

So ask: which service shows `null`s (the thrower)? Which shows 5xx (relaying a
failure it received)? The failing service is not always the one furthest
downstream — an edge that crashes before it ever calls its upstream is a
different story from an upstream that blows up, and this query is what tells
them apart.

**Does the failure cross the service boundary?**

Ask Claude:

> "Now count distinct functions per trace for the *failing* traces — facet by
> `trace.id`, limit 10 — so we can see whether they involve one service or
> both."

≈

```sql
SELECT uniqueCount(aws.lambda.arn) AS services FROM Span
WHERE aws.lambda.arn LIKE '%ccedu-rp-3f2a-%' FACET trace.id SINCE 30 minutes ago LIMIT 10
```

Healthy traces always show `services = 2` (edge-api called pricing-svc). What
the *failing* traces show is evidence: `2` means the request made the hop and
died downstream; `1` means it never left the first service. Have Claude pick
one failing `trace.id` to follow.

**What's the actual error — and what triggered it?**

Two things you need are deliberately **not on the span**: the exception text,
and the *input that caused it*. A span carries `HTTP 500` but neither the error
message nor the request body (NR doesn't record bodies). Both live in the
function logs the NR layer forwards to **New Relic Logs** — because both
services emit one structured error log on their failure path, naming the
message *and* the relevant input field(s). So you get the whole picture from
NR, no CloudWatch hop.

The hop from span to log rides the **Lambda request id**: a failing root span
carries `aws.requestId`, and the forwarded log lines carry the same value as
`aws.lambda_request_id`. (Log events do *not* carry `trace.id` — don't let
Claude guess that join.) Ask Claude:

> "Take one failing root span from that trace, read its `aws.requestId`, then
> query NR Logs for `aws.lambda_request_id = <that id>` and give me the error
> and the input fields from the structured log line."

≈

```sql
SELECT message FROM Log
WHERE aws.lambda_request_id = '<aws.requestId from the failing span>'
SINCE 30 minutes ago LIMIT 5
```

One of those messages is the service's structured error line — JSON naming the
exception and the offending input field (depending on the scenario: a
`loyaltyId`, a `promoCode`, a `customerId`, …). The fields live *inside* the
JSON text of `message` (the Lambda runtime prefixes log lines, so NR doesn't
lift them into queryable attributes) — Claude reads them out of the line it
gets back. That pairing — *this error, on this input, in this service* — is
the diagnosis. Be precise here: two different bugs can look identical at
Layer 1 and only differ in the error message and the field it names.

> **This works because the failure path was instrumented to self-describe.** Out
> of the box you'd be stuck at "HTTP 500, no message, no body" and have to drop
> to CloudWatch — and even there the *input* isn't logged unless someone captured
> it. Both handlers do (`console.error` with the relevant request fields, which
> the NR extension forwards). The lesson cuts both ways: when your own services
> leave you guessing at the triggering input, that's the gap to close.

> **Probe, don't assume — and tell Claude to.** Exactly how failures are
> represented varies by NR setup. Here it's `http.statusCode` (5xx / `null`) on
> `Span`, *not* an `error IS true` boolean, and the message + input fields live
> in `Log`, not on the span. When a query comes back empty, don't let Claude
> guess attribute names — prompt it to confirm what's actually there first:
>
> > "That came back empty. Before retrying, run
> > `SELECT keyset() FROM Span WHERE aws.lambda.arn LIKE '%ccedu-rp-3f2a-%' SINCE 30 minutes ago`
> > and rebuild the query from the attribute names that actually exist."
>
> (These very queries were corrected this way against the live stack — twice.
> The first drafts faceted `appName` + `error IS true` and returned nothing;
> the second keyed on `entity.name`, which doesn't exist until entity synthesis
> catches up with a fresh stack.)

## Layer 2 — isolate big results in a subagent

Some queries are irreducibly large — pulling **all spans for one trace** to see
the cross-service shape can be tens of thousands of tokens. Dumping that into
your main session poisons everything downstream ("large context is harmful").

So **don't**. Prompt Claude to spawn a subagent that does the noisy work and
hands back only a digest:

> "Spawn a diagnosis subagent. Have it use the newrelic MCP to: (1) find one
> failing trace id for my stack (`aws.lambda.arn LIKE '%ccedu-rp-3f2a-%'`),
> (2) pull that trace's spans to confirm which service the failure originates
> in and whether the request crossed the service boundary, (3) take the failing
> span's `aws.requestId` and query NR `Log` by `aws.lambda_request_id` to get
> the error message and the input field(s) from the structured log line,
> (4) return ONLY a short digest — the root-cause service, the error message,
> the triggering input, and the trace id. Do not return the raw spans or logs."

The subagent burns the 30k-token trace dump in *its* context and returns four
lines. Your main session stays clean for the work that follows.

A good digest looks like:

```
root cause:   ccedu-<suffix>-<service>
error:        <exception message>
trigger:      <field> = <value> (why the code can't handle it)
trace id:     1a2b3c…
```

## Checkpoint

You can state, in one sentence and from evidence: **what** fails, in **which
service**, on **what input** — and your main context isn't full of span JSON.
And you did it all by *prompting* the MCP, not hand-writing NRQL.

Next: **`docs/03-ticket.md`** — write that up as a ticket.
