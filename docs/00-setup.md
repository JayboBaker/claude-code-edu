# 00 · Setup — connectors, plugin, auth

Goal: get from a fresh clone to "all connectors green" in ~5 minutes, while
understanding *what* you're wiring so you can do the same in your own repos.

> **Fresh machine?** The ~5 minutes assumes your laptop already has the
> toolchain. If it doesn't (new Mac, new starter), do
> **[`docs/pre-course.md`](pre-course.md)** first — it's 30–45 minutes of
> mostly downloads, designed to happen *before* the session.

## Prerequisites — one environment with the whole toolchain

Run the entire flow from a single shell that has **all** of these on `PATH`:
`git`, `node` (20+), `pnpm`, `terraform` (≥ 1.6), `aws` (CLI), `gh`, and
`claude`. Plus **AWS SSO access to the Sandbox account**. `make verify` checks
the tools and minimum versions — start there.

> ⚠️ A bare dev container/distrobox often has `node`/`pnpm` but **not**
> `terraform`/`aws`/`gh`. If `make verify` shows any as `MISSING`, switch to an
> environment that has them (typically your host) before `make deploy` — install
> and tests will pass without them, but the deploy will fail.

## What ships in this repo (and why)

You don't hand-author any of this — it's committed. Read it so you can
replicate it elsewhere.

### `.mcp.json` — the connectors

```jsonc
{
  "mcpServers": {
    "atlassian": { "type": "sse",  "url": "https://mcp.atlassian.com/v1/sse" },
    "newrelic":  { "type": "http", "url": "https://mcp.eu.newrelic.com/mcp/" }
  }
}
```

Both connectors authenticate by **OAuth** — no keys, no env vars, nothing
secret in the repo. The first time you use each (or via `/mcp`), Claude Code
opens a browser to log you in:

- **atlassian** — the official Atlassian remote MCP (Jira/Confluence).
- **newrelic** — New Relic's hosted MCP. You log in with the New Relic account
  you already have (acct **4102417**, EU); the browser flow handles the rest.

> **The only New Relic secret is one you never touch.** The deployed Lambdas
> *send* telemetry using a shared **ingest license key** that lives in SSM and
> is wired in by `infra/bootstrap` — not by you. Your MCP login above is a
> separate, read-only OAuth session for *querying*. (See `infra/README.md`.)

**GitHub** isn't an MCP here — the PR step uses the `gh` CLI, which you've
already authenticated.

### `.claude/settings.json` — the plugin + permissions

```jsonc
{ "enabledPlugins": { "atg@atg": true }, "permissions": { "allow": [ … ] } }
```

`atg@atg` is the universal ATG plugin (from the `atg-digital/claude-skills`
marketplace). It provides the skills that drive steps 3–7:
`grilling-jira-tickets`, `creating-jira-tickets`, `executing-jira-tickets`,
`validating-changes`, `creating-pull-requests`.

## Do this

1. **Add the marketplace once** (if you haven't on this machine):
   ```
   /plugin marketplace add atg-digital/claude-skills
   ```
   Reopening this repo will prompt you to install the `atg@atg` plugin — accept.

2. **Authenticate the three connectors** — all OAuth, no keys to copy:
   - **newrelic** / **atlassian**: in Claude Code, run `/mcp`, select each, and
     follow the browser login. (Or let atlassian prompt on the first Jira action.)
   - **aws** is the *third OAuth*, same shape as the other two:
     ```bash
     make login
     ```
     This installs the AWS CLI if you don't have it, then opens a browser to log
     you into the shared **Sandbox** account (`582962404261`) so `make deploy`
     can reach AWS. The SSO profile ships *in this repo* (`infra/aws-config`) and
     is pointed at via `AWS_CONFIG_FILE` — it never touches your `~/.aws/config`,
     and there's no account id to look up. Nothing secret is stored: the
     credentials are vended per-login and time-limited. (Everyone on the course
     already has the Sandbox permission set in IAM Identity Center.)

3. **Toolchain check:**
   ```bash
   make verify    # node, pnpm, terraform, aws, gh
   make install
   ```
   `make verify` checks for tools but doesn't install them; `make login` is what
   gets you `aws` if it's missing. `node`, `pnpm` and `terraform` you provide.

## Checkpoint

- `make verify` shows all tools `ok`.
- In Claude Code, `/mcp` lists **atlassian** and **newrelic** as connected.
- `make login` prints `logged in to account 582962404261`.
- `make test` is green.

Next: **`docs/01-deploy.md`**.
