# infra/bootstrap/

Shared scaffolding for the whole cohort. **Applied once, by an admin** — not by
learners. Everything here is tagged `nuke = keep`, so it survives the Friday
sandbox-nuke that tears down the per-learner stacks.

It writes three SSM parameters under `/cc-edu/newrelic/` that the per-learner
stack (`../`) reads, so a learner's `make deploy` needs nothing but a `SUFFIX`:

| Parameter | Type | Set by |
|---|---|---|
| `…/license-key` | SecureString | **you, via CLI** (placeholder created here) |
| `…/account-id`  | String | `var.nr_account_id` (default 4102417) |
| `…/layer-arn`   | String | `var.nr_layer_arn` (required) |

## Apply (once)

```bash
# admin/master SSO into the Sandbox account
cd infra/bootstrap
terraform init
terraform apply -var 'nr_layer_arn=arn:aws:lambda:eu-west-2:451483290750:layer:NewRelicNodeJS20X:<ver>'

# then set the real ingest key (kept out of Terraform state on purpose)
aws ssm put-parameter --name /cc-edu/newrelic/license-key \
  --type SecureString --value "<NR ingest license key>" --overwrite
```

Find the current layer ARN/version at <https://layers.newrelic-external.com/>
(region `eu-west-2`, `NewRelicNodeJS20X`).

## State

Local state is fine — this root is applied once and changes ~never. If you'd
rather keep it remote, point it at an S3 backend before the first apply.
