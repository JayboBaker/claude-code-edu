# infra/

Terraform for one **per-learner, disposable** stack:

```
<api-id>.execute-api.eu-west-2.amazonaws.com   (raw API Gateway URL, v1)
  └── edge-api (HTTP API)
        └── pricing-svc (its own HTTP API; edge-api calls it over HTTP)
```

> **Why API Gateway and not a Lambda function URL?** The Sandbox org SCP blocks
> public function URLs — `AuthType NONE` returns 403 even with a public resource
> policy. API Gateway → Lambda is allowed, and it preserves the edge→pricing
> HTTP hop the New Relic trace lesson follows. (Verified by a real Sandbox
> deploy: GOLD → 200, the unknown-tier edge input → 502 with a 500 originating
> in pricing-svc.)

Both Lambdas are wrapped with the New Relic layer and emit into NR account
**4102417 (EU)**, faceted by `appName` (`ccedu-<suffix>-{edge-api,pricing-svc}`).

Nothing here is tagged `nuke = keep`, so the **Friday sandbox-nuke is the
teardown**. `make destroy` removes it sooner.

## Preconditions

1. **`infra/bootstrap` applied** (once, by an admin) — it writes the shared NR
   parameters under `/cc-edu/newrelic/` that this stack reads. Without it,
   `terraform plan` fails on the SSM data sources.
2. **AWS access** via SSO (the `aws-account-runner` path into the Sandbox
   account). `make deploy` runs `terraform apply` from your machine.

That's it — no per-learner cert, DNS, or Cloudflare record. NR config comes from
SSM, so a learner passes only `SUFFIX`.

## v1 scope: no custom domain

The stack serves on the raw API Gateway invoke URL. A pretty
`ccedu-<suffix>.theatgdigital.com` would need a wildcard ACM cert plus a
per-suffix Cloudflare CNAME (each stack has a distinct regional target, so a
single wildcard CNAME won't do). It adds hosting burden for zero teaching value,
so it's deferred. New Relic, the traffic generator, and `curl` work identically
on the raw URL.

## State

Local state is fine for v1: deploy → work → confirm within the week, and the
Friday nuke bounds any orphaned resources. Move to an S3 backend keyed by
`suffix` only when you want returning/cross-machine learners.

## Status

Written and `terraform fmt`-clean. **Not yet applied** — first apply (after
bootstrap) is the go/no-go milestone: does NR ingest from a per-learner Lambda
produce a findable cross-service trace?
