# claude-code-edu — learner-facing commands.
# The flow only needs: make deploy -> make traffic -> (do the work) -> make traffic.

# Both are auto-chosen by `make deploy`: SUFFIX is generated from your
# username, and the scenario (which latent bug your traffic will trigger) is
# DRAWN AT RANDOM from the fault bank — that's the thing you'll diagnose.
# Explicit overrides (make deploy SUFFIX=rp FAULT=pricing-edge) still work,
# for facilitators and the owner smoke-test.
SUFFIX ?=
FAULT  ?=

# AWS is the third OAuth login (alongside the New Relic / Atlassian connectors).
# We ship the SSO profile in-repo and point the CLI at it, so nothing here
# touches your own ~/.aws/config and you never need to know the account id.
# `make login` does the browser flow; everything else just exports these.
export AWS_CONFIG_FILE := $(CURDIR)/infra/aws-config
export AWS_PROFILE     := sandbox

# After a deploy we remember the stack URL, suffix and (base64-encoded) drawn
# scenario here, so `traffic` and `destroy` need no arguments. (gitignored)
-include .stack.env

.DEFAULT_GOAL := help

.PHONY: help login install typecheck test build deploy traffic destroy verify _require-login

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS=":.*?## "} {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

login: ## Log in to AWS (installs the CLI if needed, then a browser OAuth)
	@bash scripts/aws-bootstrap.sh
	@# Always run `aws sso login`: it's idempotent (skips the browser when the
	@# cached token is still valid) but, when the token has expired, it rewrites
	@# the on-disk token file. A `get-caller-identity` guard would mask expiry —
	@# the CLI silently refreshes for its own use without rewriting that file, so
	@# the guard passes while terraform (which reads the file directly, and won't
	@# use the refresh token) still sees an expired token and fails.
	@aws sso login --profile $(AWS_PROFILE)
	@aws sts get-caller-identity --query Account --output text \
	  | sed 's/^/  logged in to account /'

install: ## Install dependencies
	pnpm install

typecheck: ## Static typecheck (a CI gate)
	pnpm -r typecheck

test: ## Run unit tests (the deterministic gate the agent loops on)
	pnpm -r test

build: ## Bundle the Lambda handlers
	pnpm build

# Sandbox account id — the only account this course ever touches. Kept in step
# with infra/aws-config and the terraform allowed_account_ids guard.
SANDBOX_ACCOUNT := 582962404261

_require-login:
	@acct=$$(aws sts get-caller-identity --query Account --output text 2>/dev/null); \
	  if [ -z "$$acct" ]; then \
	    echo "Not logged in to AWS. Run:  make login"; exit 1; \
	  elif [ "$$acct" != "$(SANDBOX_ACCOUNT)" ]; then \
	    echo "Refusing to continue: AWS creds resolve to account $$acct,"; \
	    echo "not Sandbox ($(SANDBOX_ACCOUNT)). Check for an exported"; \
	    echo "AWS_ACCESS_KEY_ID/AWS_PROFILE, then:  make login"; exit 1; \
	  fi

deploy: _require-login build ## Deploy your stack (suffix + scenario auto-chosen): make deploy
	@suffix="$(SUFFIX)"; \
	  [ -n "$$suffix" ] || suffix="$$(whoami | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9' | cut -c1-8)-$$(od -An -N2 -tx1 /dev/urandom | tr -d ' \n')"; \
	  fault="$(FAULT)"; \
	  [ -n "$$fault" ] || fault="$$(printf '%s' '$(SCENARIO)' | base64 --decode 2>/dev/null)"; \
	  [ -n "$$fault" ] || fault="$$(pnpm --silent fault:pick)"; \
	  ( cd infra && terraform init -input=false && \
	    terraform apply -auto-approve -var "suffix=$$suffix" ) || exit 1; \
	  url=$$(cd infra && terraform output -raw edge_api_url); \
	  inst=$$(cd infra && terraform output -raw instrumented); \
	  nracct=$$(cd infra && terraform output -raw nr_account_id); \
	  scenario=$$(printf '%s' "$$fault" | base64); \
	  { echo '# Your drawn scenario is encoded in SCENARIO. Decoding it before'; \
	    echo '# you have diagnosed the bug (docs/02) spoils the exercise.'; \
	    printf 'STACK_URL=%s\nSUFFIX=%s\nSCENARIO=%s\n' "$$url" "$$suffix" "$$scenario"; \
	  } > .stack.env; \
	  echo ""; \
	  echo "Deployed  ccedu-$$suffix  ->  $$url"; \
	  echo "Scenario  drawn at random and saved (encoded) to .stack.env — don't peek."; \
	  if [ "$$inst" = "true" ]; then \
	    echo "Telemetry instrumented -> New Relic account $$nracct (query this in docs/02)"; \
	    echo "Next:     make traffic   (then diagnose in New Relic — docs/02)"; \
	  else \
	    echo "!! Telemetry NOT instrumented — bootstrap nr_layer_arn is \"none\"."; \
	    echo "!! docs/02 will have NO span data. Set a real NR layer ARN in"; \
	    echo "!! infra/bootstrap before learners deploy. (See infra/bootstrap/README.md.)"; \
	  fi

traffic: ## Send a burst so the drawn fault shows up in New Relic
	@test -n "$(STACK_URL)" || (echo "No STACK_URL — run 'make deploy' first." && exit 1)
	@fault="$(FAULT)"; \
	  [ -n "$$fault" ] || fault="$$(printf '%s' '$(SCENARIO)' | base64 --decode 2>/dev/null)"; \
	  [ -n "$$fault" ] || fault="none"; \
	  STACK_URL=$(STACK_URL) FAULT=$$fault pnpm traffic

destroy: _require-login ## Tear your stack down early (otherwise the Friday nuke does it)
	@test -n "$(SUFFIX)" || (echo "No SUFFIX known (no .stack.env). Pass it explicitly: make destroy SUFFIX=<suffix>" && exit 1)
	cd infra && terraform destroy -auto-approve -var "suffix=$(SUFFIX)"
	@rm -f .stack.env

verify: ## Check your local toolchain (presence + minimum versions)
	@miss=0; \
	for bin in git node pnpm terraform aws gh claude; do \
	  if command -v $$bin >/dev/null 2>&1; then echo "  ok       $$bin"; \
	  else echo "  MISSING  $$bin"; miss=1; fi; \
	done; \
	if command -v node >/dev/null 2>&1; then \
	  major=$$(node -v | sed 's/^v//' | cut -d. -f1); \
	  if [ "$$major" -lt 20 ]; then \
	    echo "  TOO OLD  node $$(node -v) (need >= 20)"; miss=1; \
	  fi; \
	fi; \
	if command -v terraform >/dev/null 2>&1; then \
	  tfv=$$(terraform version -json 2>/dev/null \
	    | sed -n 's/.*"terraform_version": *"\([^"]*\)".*/\1/p'); \
	  tfmaj=$$(echo "$$tfv" | cut -d. -f1); tfmin=$$(echo "$$tfv" | cut -d. -f2); \
	  if [ -n "$$tfv" ] && [ "$$tfmaj" -eq 1 ] && [ "$$tfmin" -lt 6 ]; then \
	    echo "  TOO OLD  terraform $$tfv (need >= 1.6 — install from the hashicorp/tap, see docs/pre-course.md)"; miss=1; \
	  fi; \
	fi; \
	if [ $$miss -eq 0 ]; then echo "All good."; \
	else echo ""; echo "Fix the items above — fresh machine? see docs/pre-course.md"; exit 1; fi
