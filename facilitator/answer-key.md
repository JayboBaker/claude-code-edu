# Answer key — ⚠️ SPOILERS

Facilitators only. One section per fault in the bank (`packages/faults`): the
triggering input, what New Relic shows, the root cause, the fix, and the repro
test the learner should end up writing. Also the assertion reference for the
owner smoke-test (`make deploy FAULT=<id>` forces a scenario).

Layer-1 query used throughout (docs/02):

```sql
SELECT count(*) FROM Span
WHERE aws.lambda.arn LIKE '%ccedu-<suffix>-%' AND name LIKE 'WebTransaction%'
FACET aws.lambda.arn, http.statusCode SINCE 30 minutes ago
```

Span→Log hop: failing root span's `aws.requestId` = the log's
`aws.lambda_request_id`. The structured fields below live *inside* the JSON
text of the log `message` (the Lambda runtime prefix defeats NR's JSON
attribute lifting) — read them out of the line, don't `FACET` on them. Don't
key anything on `entity.name`: on a fresh stack entity synthesis lags far
behind a live session.

---

**Two valid fix shapes — know which to expect at step 8.** A fault can be
fixed by *gracefully handling* the input (it was valid all along → the
triggering requests become `200`/`ok`) or by *correctly rejecting* it (it was
genuinely invalid → they become a `4xx`, which edge-api relays untouched and
`make traffic` counts as `rejected`, not `failed`). Both zero out the unhandled
signature (5xx/`null` spans), and both are a pass. Learners — and Claude
executing the ticket — will legitimately produce either; each section below
names the expected shape and the acceptable alternative.

## `pricing-edge` — unknown loyalty tier

- **Trigger:** order with `customer.loyaltyId: "PLATINUM"` (plausible tier,
  absent from the table).
- **Layer 1:** `edge-api` rows with `502`; `pricing-svc` rows with `null`
  status (it threw before returning). Failing traces have
  `uniqueCount(aws.lambda.arn) = 2` — the request crossed the boundary and died
  downstream.
- **NR Log:** `error: "Cannot read properties of undefined (reading 'rate')"`,
  `loyaltyId: "PLATINUM"`, `promoCode: null`, from `ccedu-<sfx>-pricing-svc`.
- **Root cause:** `services/pricing-svc/src/pricing.ts` — `LOYALTY_TIERS[id]`
  is indexed unguarded (`noUncheckedIndexedAccess` is off, so it type-checks).
- **Fix (expected: graceful):** fall back to a zero discount for unknown tiers, e.g.
  `const tier = LOYALTY_TIERS[customer.loyaltyId]; discountRate = tier?.rate ?? 0;`
  An unrecognised tier just means "no discount we know of" — the order itself
  is fine. Rejecting with a 4xx is defensible too (accept it if argued); step 8
  then shows `rejected` instead of all-`ok`.
- **Repro test:** in `services/pricing-svc/test/pricing.test.ts` — an order
  with `loyaltyId: 'PLATINUM'` returns a quote (red → green).

## `guest-checkout` — anonymous order crashes the edge

- **Trigger:** order with items but **no `customer`** (a guest quote).
- **Layer 1:** `edge-api` rows with `null` status — *edge-api itself threw*.
  No 5xx relay, and the failing traces have `uniqueCount(aws.lambda.arn) = 1`:
  pricing-svc was never called. This is the "error is NOT downstream" scenario.
- **NR Log:** `error: "Cannot read properties of undefined (reading 'id')"`,
  `customerId: null`, from `ccedu-<sfx>-edge-api`.
- **Root cause:** `services/edge-api/src/handler.ts` — the request-metering
  log line reads `req.order.customer.id` unguarded; guests have no `customer`.
- **Fix (graceful is the ONLY right shape here):**
  `req.order?.customer?.id ?? 'anonymous'` on the metering line. A guest is a
  valid customer — a learner who "fixes" this by rejecting guest orders with a
  4xx has misread the requirement; push back.
- **Repro test:** in `services/edge-api/test/handler.test.ts` — a guest order
  (no `customer`) gets a 200 relayed (fetch mocked healthy), instead of
  throwing.

## `promo-unknown` — unknown promo code

- **Trigger:** order with a **valid** tier (`GOLD`) plus
  `promoCode: "WELCOME20"` (plausible promo, absent from the table).
- **Layer 1:** identical to `pricing-edge` — `edge-api` `502`, `pricing-svc`
  `null`, 2-entity traces. **Deliberate:** two different bugs with the same
  span signature; only the Logs discriminate. Watch for learners who stop at
  Layer 1 and ticket "the PLATINUM bug" from pattern-matching.
- **NR Log:** `error: "Cannot read properties of undefined (reading 'percentOff')"`,
  `loyaltyId: "GOLD"`, `promoCode: "WELCOME20"`, from `ccedu-<sfx>-pricing-svc`.
- **Root cause:** `services/pricing-svc/src/pricing.ts` — `PROMOS[code]`
  indexed unguarded, same idiom as the tier bug.
- **Fix (expected: rejection):** an unknown promo code is *invalid input* —
  silently ignoring it means the customer believes WELCOME20 applied when it
  didn't. Validate and reject: throw a typed error from `priceOrder` (e.g.
  `UnknownPromoCodeError`) and map it to a **422** in the pricing-svc handler's
  catch; edge-api relays the 422 untouched. Step 8 then shows the triggering
  requests as `rejected` (and `422` rows on both services in NR) — that's the
  pass state, not all-`ok`. The lenient alternative
  (`PROMOS[code]?.percentOff ?? 0`) is acceptable if the learner argues it, but
  flag the silent-discount-mismatch problem.
- **Repro test:** in `services/pricing-svc/test/pricing.test.ts` — an order
  with an unknown `promoCode` is rejected (or, lenient: returns a quote with no
  promo discount). Either way, decide and assert the chosen behaviour.

---

## Adding a fault to the bank

1. Plant latent code that's green for every tested input but throws (or
   misbehaves visibly in NR) on one plausible input. Keep the failure path
   self-describing: one structured error log naming the relevant input field.
2. Add the entry + trigger request(s) to `packages/faults/src/index.ts`
   (extend `FaultId`).
3. Make sure healthy traffic doesn't trip it, each other fault's trigger
   doesn't trip it, and its trigger trips nothing else.
4. Add healthy-path tests only — the coverage gap *is* the bug. Add the
   per-fault section here.
5. Decide the expected fix shape up front — graceful handling (→ `ok`) or
   correct rejection (→ 4xx `rejected`; edge-api relays 4xx untouched) — and
   name it in the per-fault section, so step 8's outcome is never a surprise.
