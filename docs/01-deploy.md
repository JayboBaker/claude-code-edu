# 01 · Deploy your stack

Goal: stand up your own disposable copy of the (broken) stack and put some
traffic through it so there's something to diagnose.

## Do this

(If you haven't yet, `make login` first — `make deploy` will stop and remind you
if your AWS session has expired.)

```bash
make deploy
```

No arguments. This builds the Lambda bundles, picks a stack name for you, **draws
one scenario at random from the fault bank**, applies the Terraform, and prints:

```
Deployed  ccedu-rp-3f2a  ->  https://a1b2c3d4e5.execute-api.eu-west-2.amazonaws.com
Scenario  drawn at random and saved (encoded) to .stack.env — don't peek.
```

(v1 serves on the raw API Gateway URL — no custom domain. NR doesn't care about
the hostname.) The URL, suffix and scenario are saved to `.stack.env`, so the
next commands need no arguments. Then generate traffic:

```bash
make traffic
```

You'll see a non-zero failure rate — that's your drawn bug firing on its
triggering input:

```
Sent 150 requests to https://a1b2c3d4e5.execute-api.eu-west-2.amazonaws.com
  ok:       125
  rejected: 0  (4xx — input deliberately refused; not a fault)
  failed:   25  (16.7% — 5xx or network: unhandled)
```

(`rejected` counts 4xx responses — inputs the service *deliberately* refused.
It's 0 now because nothing validates yet; it matters in step 8, where a fix
that correctly rejects bad input moves requests from `failed` to `rejected`.)

## What just happened

- You deployed **two** Lambdas: a public `edge-api` and an internal
  `pricing-svc` it calls. Both emit spans to New Relic, carrying the function
  in `aws.lambda.arn` (`…function:ccedu-<suffix>-edge-api`,
  `…function:ccedu-<suffix>-pricing-svc`).
- The traffic generator sent mostly-healthy orders plus a few carrying the
  triggering input for **your drawn scenario**. Those few fail. *Which* scenario
  you drew — what fails, where, and on what input — is exactly what you'll
  work out from New Relic in the next step.
- The drawn scenario sits base64-encoded in `.stack.env` so `make traffic` can
  replay it. **Don't decode it** — that's the answer key, and peeking turns a
  diagnosis exercise into a reading exercise.
- Your stack is **disposable** — untagged, so the Friday sandbox-nuke removes
  it. `make destroy` removes it sooner.

## Notes

- One stack per person, named by a generated suffix (your username + a random
  tail). No collisions, no shared state.
- The scenario only changes *what traffic is sent*. Every latent bug is always
  present in the code; the draw decides which one gets triggered. Re-running
  `make deploy` keeps your drawn scenario (it's remembered in `.stack.env`).
- Facilitators / the smoke-test can still force a scenario explicitly:
  `make deploy FAULT=<id>`.

Next: **`docs/02-diagnose.md`** — find the bug from New Relic.
